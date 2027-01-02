import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../db/base_local.dart';
import '../network/cliente_api.dart';

enum Problema { sinConexion, sesionVencida, cuentaLimitada, servidor }

@immutable
class AvanceSync {
  const AvanceSync({this.enCurso = false, this.problema});
  final bool enCurso;
  final Problema? problema;
}

/// Envía la cola, trae los cambios y sube las fotos, en ese orden y nunca dos veces a la vez. Ver docs/sincronizacion.md.
class MotorSync {
  MotorSync(this._base, this._api, {required this.dispositivoId, this.primeraEspera = const Duration(seconds: 30), this.subeFotos = true});

  static const _maxPorLote = 500;
  static const _maxEspera = Duration(minutes: 30);

  final BaseLocal _base;
  final ApiSync _api;
  final String dispositivoId;
  final Duration primeraEspera;

  /// false en la demostración: sin servidor, las fotos se quedan en el celular.
  final bool subeFotos;

  final ValueNotifier<AvanceSync> avance = ValueNotifier(const AvanceSync());
  Future<void>? _ciclo;
  bool _repetir = false;
  bool _detenido = false;
  Timer? _reintento;
  late Duration _espera = primeraEspera;

  /// Sincroniza ahora. Si ya hay una en curso, hace otra al terminar, para incluir lo que se acaba de guardar.
  Future<void> sincronizar() {
    if (_detenido) return Future.value();
    if (_ciclo != null) {
      _repetir = true;
      return _ciclo!;
    }
    return _ciclo = _correr().whenComplete(() => _ciclo = null);
  }

  /// Espera a que termine lo que esté en curso; después se puede cerrar la base.
  Future<void> detener() async {
    _detenido = true;
    _reintento?.cancel();
    await _ciclo;
  }

  Future<void> _correr() async {
    _reintento?.cancel();
    do {
      _repetir = false;
      _avisar(const AvanceSync(enCurso: true));
      Problema? problema;
      try {
        try {
          await _enviar();
        } on ErrorApi catch (e) {
          // Con un pago atrasado el servidor no recibe registros (RF-44). La cola espera y lo demás sigue igual.
          if (e.estado != 402) rethrow;
          problema = Problema.cuentaLimitada;
        }
        await _traer();
        if (subeFotos) await _subirFotos();
      } on SinConexion {
        problema = Problema.sinConexion;
      } on SesionVencida {
        problema = Problema.sesionVencida;
      } on ErrorApi catch (e) {
        debugPrint('Sincronización: $e');
        problema = Problema.servidor;
      }
      _avisar(AvanceSync(problema: problema));
      if (problema == null) {
        _espera = primeraEspera;
      } else {
        _repetir = false;
        // Sin sesión no sirve insistir: se reanuda cuando el usuario vuelve a entrar.
        if (problema != Problema.sesionVencida) _programarReintento();
      }
    } while (_repetir && !_detenido);
  }

  void _avisar(AvanceSync a) {
    if (!_detenido) avance.value = a;
  }

  void _programarReintento() {
    if (_detenido) return;
    _reintento = Timer(_espera, sincronizar);
    _espera = _espera * 2 > _maxEspera ? _maxEspera : _espera * 2;
  }

  Future<void> _enviar() async {
    while (!_detenido) {
      final lote = await _siguienteLote();
      if (lote.isEmpty) return;
      final Map<String, dynamic> r;
      try {
        r = await _api.push({
          'lote_id': lote.first.loteId,
          'dispositivo_id': dispositivoId,
          'cambios': [
            for (final c in lote)
              {'tabla': c.tabla, 'operacion': c.operacion, 'id': c.filaId, 'datos': jsonDecode(c.datos), 'hecho_en': c.hechoEn},
          ],
        });
      } on ErrorApi catch (e) {
        if (!await _repararLote(lote, e)) rethrow;
        continue;
      }
      // Por índice: varios cambios pueden ser de la misma fila y fallar solo uno. Un servidor anterior solo manda el id.
      final motivos = {
        for (final x in (r['rechazados'] as List).cast<Map<String, dynamic>>())
          for (final (i, c) in lote.indexed)
            if (x['indice'] == null ? c.filaId == x['id'] : i == x['indice']) c.n: x['motivo'] as String? ?? 'No cumple una regla',
      };
      await _base.transaction(() async {
        await _base.rechazar(motivos);
        await (_base.delete(_base.outbox)..where(
              (o) => o.n.isIn([
                for (final c in lote)
                  if (!motivos.containsKey(c.n)) c.n,
              ]),
            ))
            .go();
      });
    }
  }

  /// El lote que quedó a medias, con su mismo lote_id, o uno nuevo. El id se guarda antes de enviar:
  /// si se corta la red, el reenvío es idéntico y el servidor no lo aplica dos veces.
  Future<List<OutboxData>> _siguienteLote() => _base.transaction(() async {
    final cola = await _base.porEnviar().get();
    if (cola.isEmpty) return const [];
    final empezado = cola.first.loteId;
    if (empezado != null) return cola.where((c) => c.loteId == empezado).toList();

    final lote = <OutboxData>[];
    for (var i = 0; i < cola.length;) {
      var j = i;
      while (j < cola.length && cola[j].grupo == cola[i].grupo) {
        j++;
      }
      // Lo que se guardó junto viaja junto.
      if (cola[i].loteId != null || (lote.isNotEmpty && lote.length + j - i > _maxPorLote)) break;
      lote.addAll(cola.sublist(i, j));
      i = j;
    }
    return _marcar(lote);
  });

  Future<List<OutboxData>> _marcar(List<OutboxData> cambios) async {
    final id = nuevoId();
    await (_base.update(_base.outbox)..where((o) => o.n.isIn([for (final c in cambios) c.n]))).write(OutboxCompanion(loteId: Value(id)));
    return [for (final c in cambios) c.copyWith(loteId: Value(id))];
  }

  /// Un lote que el servidor no puede leer bloquearía la cola para siempre. Se divide hasta encontrar el
  /// registro que falla, y ese queda como rechazado. Devuelve false si el error no es del lote.
  Future<bool> _repararLote(List<OutboxData> lote, ErrorApi e) async {
    if (!const {400, 409, 413}.contains(e.estado)) return false;
    final grupos = <String, List<OutboxData>>{};
    for (final c in lote) {
      (grupos[c.grupo] ??= []).add(c);
    }
    await _base.transaction(() async {
      if (grupos.length > 1 || e.estado == 409) {
        for (final g in grupos.values) {
          await _marcar(g);
        }
      } else {
        await _base.rechazar({for (final c in lote) c.n: e.detalle ?? 'El servidor no pudo leer este registro'});
      }
    });
    return true;
  }

  /// Van al final: pesan más, y lo urgente es que el registro llegue. Una foto que el servidor no acepta no frena a las demás.
  Future<void> _subirFotos() async {
    while (!_detenido) {
      final f = await _base.siguienteFoto().getSingleOrNull();
      if (f == null) return;
      try {
        await _api.subirFoto(f.id, f.jpeg);
      } on ErrorApi catch (e) {
        if (!const {400, 403, 404, 409, 413}.contains(e.estado)) rethrow;
        if (e.estado != 409) {
          await (_base.update(
            _base.fotosPendientes,
          )..where((x) => x.id.equals(f.id))).write(FotosPendientesCompanion(error: Value(e.detalle ?? 'El servidor no aceptó la foto')));
          continue;
        }
      }
      await _base.fotoSubida(f.id);
    }
  }

  Future<void> _traer() async {
    final estado = await _base.leerEstado().getSingleOrNull();
    var cursor = estado?.cursor ?? 0;
    // El servidor sabe desde dónde cargó este celular; con otro identificador hay que empezar de nuevo.
    if (cursor > 0 && estado?.dispositivoId != dispositivoId) {
      await _base.vaciarDescargado();
      cursor = 0;
    }
    var reinicios = 0;
    for (var hayMas = true; hayMas && !_detenido;) {
      final Map<String, dynamic> r;
      try {
        r = await _api.pull(cursor);
      } on ErrorApi catch (e) {
        // Cambió lo que este usuario puede ver.
        if (e.estado != 410 || ++reinicios > 3) rethrow;
        await _base.vaciarDescargado();
        cursor = 0;
        continue;
      }
      cursor = r['siguiente_cursor'] as int;
      hayMas = r['hay_mas'] as bool;
      await _base.aplicarPagina(r['cambios'] as Map<String, dynamic>, cursor, ultima: !hayMas, dispositivoId: dispositivoId);
    }
  }
}
