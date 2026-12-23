#!/usr/bin/env bash
# Prueba la app en el emulador conectado, contra la API de este computador (make db && make api).
# Usa el APK de integration_test/celular_test.dart. Entre fases cierra el proceso y corta la señal.
# Deja registros y capturas en emulador/. Borra la app y sus datos del emulador.
set -euo pipefail
cd "$(dirname "$0")/.."

APP=co.tractotag.tractotag
APK=apps/mobile/build/app/outputs/flutter-apk/app-debug.apk
SALIDA=emulador
ADB=(adb -e) # solo emuladores: nunca un celular conectado por USB
mkdir -p "$SALIDA"

senal() { "${ADB[@]}" shell svc wifi "$1"; "${ADB[@]}" shell svc data "$1"; }

en_servidor() {
  docker compose exec -T db psql -U postgres -d tractotag -Atc \
    "SELECT v.km_actual || ' ' || (SELECT count(*) FROM tt.lecturas_km l WHERE l.vehiculo_id = v.id AND l.km = 412345) || ' ' || (SELECT estado FROM tt.tareas_programadas WHERE id = '00000000-0000-7000-8000-000000005001') || ' ' || (SELECT count(*) FROM tt.intervenciones WHERE tarea_id = '00000000-0000-7000-8000-000000005001')
      || ' ' || (SELECT count(*) FROM tt.fotos f JOIN tt.novedades n ON n.id = f.novedad_id WHERE n.vehiculo_id = v.id AND f.subida AND f.bytes < 500000) FROM tt.vehiculos v WHERE v.placa = 'TDM101'"
}

comprobar() { # esperado
  local hay; hay=$(en_servidor)
  [ "$hay" = "$1" ] || { echo "FALLA: en el servidor TDM101 tiene '$hay' (km, lecturas nuevas, tarea, requinteos y fotos) y se esperaba '$1'"; exit 1; }
}

fase() { # nombre
  local registro="$SALIDA/$1.txt" hechas=" " c pid=
  "${ADB[@]}" shell am force-stop "$APP"
  "${ADB[@]}" shell am start -W -n "$APP/.MainActivity" >/dev/null
  for _ in $(seq 20); do
    pid=$("${ADB[@]}" shell pidof "$APP" | tr -d '\r') && [ -n "$pid" ] && break
    sleep .5
  done
  for _ in $(seq 240); do
    # Solo este proceso: el registro conserva lo de las fases anteriores.
    "${ADB[@]}" logcat -d --pid="$pid" > "$registro" || true
    for c in $(grep -oP 'CAPTURA \K[\w-]+' "$registro" || true); do
      [[ "$hechas" == *" $c "* ]] && continue
      "${ADB[@]}" exec-out screencap -p > "$SALIDA/$c.png"
      hechas+="$c "
    done
    if grep -q 'Some tests failed\|\[E\]\|FATAL EXCEPTION' "$registro"; then break; fi
    if grep -q 'All tests passed' "$registro"; then
      grep -q "FASE $1 LISTA" "$registro" && { echo "ok: $1"; return; }
      break
    fi
    sleep 1
  done
  echo "FALLA en la fase $1:"
  grep -a 'flutter \|FATAL\|AndroidRuntime' "$registro" | tail -80
  "${ADB[@]}" exec-out screencap -p > "$SALIDA/falla-$1.png" || true
  exit 1
}

trap 'senal enable || true' EXIT
"${ADB[@]}" uninstall "$APP" >/dev/null 2>&1 || true
# -g: el permiso de avisos concedido, para que Android no ponga su pregunta encima de la app.
"${ADB[@]}" install -r -g "$APK"

senal enable
comprobar '412300 0 pendiente 0 0'
fase ingreso
senal disable
fase sin-senal
comprobar '412300 0 pendiente 0 0'

# Con la app cerrada: al volver la señal, Android la despierta, envía la cola y avisa de lo que le asignaron.
# am kill y no force-stop: detenerla a la fuerza también cancela sus trabajos pendientes.
"${ADB[@]}" shell input keyevent KEYCODE_HOME
# Android ignora la orden mientras no considere que la app pasó a segundo plano; en un emulador lento eso tarda.
for _ in $(seq 30); do
  "${ADB[@]}" shell am kill "$APP"
  sleep 2
  "${ADB[@]}" shell pidof "$APP" >/dev/null || break
done
if "${ADB[@]}" shell pidof "$APP" >/dev/null; then echo "FALLA: la app sigue viva y no probaría nada"; exit 1; fi
docker compose exec -T db psql -q -U postgres -d tractotag -c \
  "UPDATE tt.tareas_programadas SET asignada_a = '00000000-0000-7000-8000-000000000102' WHERE id = '00000000-0000-7000-8000-000000005002'"
senal enable
for _ in $(seq 90); do
  [ "$(en_servidor)" = '412345 1 cerrada 1 1' ] && break
  sleep 2
done
comprobar '412345 1 cerrada 1 1'
for _ in $(seq 15); do
  "${ADB[@]}" shell dumpsys notification --noredact > "$SALIDA/avisos.txt" || true
  grep -q 'Nueva tarea: Inspección de ballestas' "$SALIDA/avisos.txt" && break
  sleep 2
done
grep -q 'Nueva tarea: Inspección de ballestas' "$SALIDA/avisos.txt" || { echo "FALLA: no apareció el aviso de la tarea asignada"; grep -a "$APP" "$SALIDA/avisos.txt" | head -20; exit 1; }
"${ADB[@]}" shell cmd statusbar expand-notifications || true
sleep 2
"${ADB[@]}" exec-out screencap -p > "$SALIDA/8-aviso.png" || true
"${ADB[@]}" shell cmd statusbar collapse || true
echo "ok: cerrada"

fase envio
comprobar '412345 1 cerrada 1 1'
echo "Todo pasó."
