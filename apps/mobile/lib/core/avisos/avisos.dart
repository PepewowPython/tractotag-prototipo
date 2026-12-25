import '../../features/flota/resumen.dart';
import '../db/base_local.dart';
import '../domain/tablero.dart';
import '../domain/vencimientos.dart';
import '../idioma.dart';

/// Algo que la persona debe saber aunque no tenga la app abierta (RF-15).
class Noticia {
  const Noticia(this.titulo, this.texto);
  final String titulo;
  final String texto;
}

/// Compara cómo están las tareas con la última revisión y devuelve lo que cambió. Una sola vez por cambio (HU-16).
///
/// Al técnico, lo que tiene asignado: cuando se lo asignan y cuando pasa a próximo o vencido. Al jefe, lo de toda la flota y las
/// novedades que reportan los conductores. A los demás no se les avisa.
Future<List<Noticia>> revisarNoticias(BaseLocal base, {required String usuarioId, required String rol, DateTime? ahora}) =>
    base.transaction(() async {
      if (rol != 'tecnico' && rol != 'jefe_taller') return const [];
      final previos = {for (final a in await base.select(base.avisados).get()) a.id: a.estado};
      final flota = resumirFlota(await base.flota().get(), await base.tareasAbiertas().get(), const [], ahora ?? DateTime.now());
      final actuales = <String, String>{'': ''};
      final noticias = <Noticia>[];

      for (final v in flota) {
        for (final p in v.pendientes) {
          if (rol == 'tecnico' && p.asignadaA != usuarioId) continue;
          actuales[p.tareaId!] = p.estado.name;
          final antes = previos[p.tareaId!];
          final donde = [placa(v.datos.placa), if (p.posicion case final x?) trDato(x)].join(', ');
          if (antes == null && rol == 'tecnico') {
            noticias.add(Noticia(tr('Nueva tarea: {0}', [trDato(p.titulo)]), '$donde. ${p.detalle}'));
          } else if (p.estado.index > Estado.values.byName(antes ?? 'verde').index) {
            noticias.add(Noticia(trDato(p.titulo), '$donde. ${p.detalle}'));
          }
        }
      }
      if (rol == 'jefe_taller') {
        for (final n in await base.novedadesAbiertas().get()) {
          actuales['n:${n.id}'] = '';
          if (!previos.containsKey('n:${n.id}') && n.reportadoPor != usuarioId) {
            noticias.add(Noticia(tr('Novedad en {0}', [placa(n.placa)]), mostrarNovedad(n.descripcion)));
          }
        }
      }

      await base.delete(base.avisados).go();
      await base.batch((b) {
        b.insertAll(base.avisados, [
          for (final MapEntry(key: id, value: estado) in actuales.entries) AvisadosCompanion.insert(id: id, estado: estado),
        ]);
      });
      return previos.containsKey('') ? noticias : const [];
    });

/// Más de tres avisos juntos estorban: se resumen en uno.
List<Noticia> agrupar(List<Noticia> noticias) => noticias.length <= 3
    ? noticias
    : [
        Noticia(
          tr('{0} avisos del taller', [noticias.length]),
          [for (final n in noticias.take(4)) n.titulo, if (noticias.length > 4) '…'].join('\n'),
        ),
      ];
