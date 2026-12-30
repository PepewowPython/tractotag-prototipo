#!/usr/bin/env bash
# Comprueba el APK de la demostración, el mismo que se descarga, en el emulador conectado: sin red, elige una persona, anota un
# kilometraje, cierra la app y revisa que siga ahí. Maneja la app desde afuera, como lo haría una persona.
# Uso: ./scripts/probar-demo.sh ruta/al.apk
set -euo pipefail
APP=co.tractotag.tractotag.demo
ADB=(adb -e)
SALIDA=emulador
mkdir -p "$SALIDA"

pantalla() { "${ADB[@]}" shell uiautomator dump /sdcard/u.xml >/dev/null 2>&1 && "${ADB[@]}" shell cat /sdcard/u.xml | sed 's:>:>\n:g' > "$SALIDA/pantalla.xml"; }
foto() { "${ADB[@]}" exec-out screencap -p > "$SALIDA/$1.png"; }
fallar() { echo "FALLA: $1"; foto falla || true; grep -o 'content-desc="[^"]\+"\|text="[^"]\+"' "$SALIDA/pantalla.xml" | head -40; "${ADB[@]}" logcat -d | grep -a 'FATAL\|AndroidRuntime\|flutter ' | tail -40; exit 1; }
ver() { # texto
  for _ in $(seq 40); do pantalla && grep -q "$1" "$SALIDA/pantalla.xml" && return; sleep 1; done
  fallar "no apareció \"$1\""
}
tocar() { # texto
  ver "$1"
  sleep 1; pantalla || true
  local b; b=$(grep "$1" "$SALIDA/pantalla.xml" | grep -o 'bounds="[^"]*"' | tail -1 | grep -o '[0-9]\+' | tr '\n' ' ')
  read -r x1 y1 x2 y2 <<< "$b"
  "${ADB[@]}" shell input tap $(((x1 + x2) / 2)) $(((y1 + y2) / 2))
}
# Desliza la pantalla hasta que aparezca: en una baja, lo de abajo no está a la vista.
bajar_hasta() {
  local ancho alto; read -r ancho alto <<< "$("${ADB[@]}" shell wm size | tail -1 | grep -o '[0-9]\+' | tr '\n' ' ')"
  for _ in $(seq 8); do
    pantalla && grep -q "$1" "$SALIDA/pantalla.xml" && return
    "${ADB[@]}" shell input swipe $((ancho / 2)) $((alto * 65 / 100)) $((ancho / 2)) $((alto * 35 / 100)) 400; sleep 1
  done
  fallar "no apareció \"$1\""
}
abrir() { "${ADB[@]}" shell am start -W -n "$APP/co.tractotag.tractotag.MainActivity" >/dev/null; }

"${ADB[@]}" uninstall "$APP" >/dev/null 2>&1 || true
"${ADB[@]}" install -g "$1"
# El teclado del emulador pide ver los contactos la primera vez que se escribe y tapa la app.
"${ADB[@]}" shell pm grant com.android.inputmethod.latin android.permission.READ_CONTACTS || true
"${ADB[@]}" shell svc wifi disable; "${ADB[@]}" shell svc data disable
"${ADB[@]}" logcat -c || true
abrir
# La app arranca en el idioma del emulador, que suele ser inglés: se cambia como lo haría una persona (RF-41).
tocar 'English\|Español'
ver 'Deutsch'; tocar 'Español'
ver 'Jefa de taller'; foto 1-elegir
tocar 'Jefa de taller'
ver 'TDM 101'; foto 2-flota
tocar 'TDM 101'
ver 'Actualizar kilometraje'; foto 3-vehiculo
tocar 'Actualizar kilometraje'
ver 'Total del tablero'
sleep 2
"${ADB[@]}" shell input text 412500
sleep 1
# En una pantalla baja el teclado tapa "Guardar". Atrás lo cierra; sin teclado cerraría la ventana, por eso se revisa antes.
if "${ADB[@]}" shell dumpsys input_method | grep -q 'mInputShown=true'; then "${ADB[@]}" shell input keyevent 4; sleep 1; fi
tocar 'content-desc="Guardar"'
ver '412.500 km'; foto 4-guardado
"${ADB[@]}" shell am force-stop "$APP"
sleep 1
abrir
ver '412.500 km'; foto 5-otra-vez
# Lo que ve quien administra (CAM-19).
tocar 'content-desc="Resumen'
ver 'Gasto de'; bajar_hasta 'Papeles'; foto 5b-resumen
# Lo que solo tiene la demostración (CAM-11): el aviso de ejemplo, trabajar sin señal, el reporte en pantalla y los pagos.
tocar 'Perfil'
tocar 'Ver un aviso de ejemplo'
"${ADB[@]}" shell input keyevent 3 # sale de la app: así llega el aviso
for _ in $(seq 20); do "${ADB[@]}" shell dumpsys notification --noredact | grep -q "pkg=$APP" && break; sleep 1; done
"${ADB[@]}" shell dumpsys notification --noredact | grep -q "pkg=$APP" || fallar "no llegó el aviso de ejemplo"
abrir
tocar 'Simular que no hay señal'
ver 'Por enviar'
tocar 'Flota'; tocar 'TFA 210'; tocar 'Actualizar kilometraje'; tocar 'Solo lo recorrido'
sleep 2; "${ADB[@]}" shell input text 200; sleep 1
ver 'Queda en 845.400 km'
if "${ADB[@]}" shell dumpsys input_method | grep -q 'mInputShown=true'; then "${ADB[@]}" shell input keyevent 4; sleep 1; fi
tocar 'content-desc="Guardar"'
ver '845.400 km'
tocar 'Volver'; tocar 'Perfil'; ver '1 por enviar'; foto 6-sin-senal
tocar 'Simular que no hay señal'
for _ in $(seq 20); do pantalla && ! grep -q '1 por enviar' "$SALIDA/pantalla.xml" && break; sleep 1; done
! grep -q '1 por enviar' "$SALIDA/pantalla.xml" || fallar "lo guardado sin señal no se envió al volver"
# El informe de costos y la lista de precios (CAM-16).
tocar 'Repuestos'; bajar_hasta 'Costos'; tocar 'Costos'
ver 'Costos en repuestos'; bajar_hasta 'cada 1.000 km'; foto 7-costos
tocar 'Atrás'; bajar_hasta 'Lista de precios'; tocar 'Lista de precios'
bajar_hasta 'AM-8300'; foto 8-precios
tocar 'Atrás'; tocar 'Perfil'
# Tema oscuro y millas: cambian al tocarlos y siguen al reabrir (CAM-13, CAM-14).
bajar_hasta 'Configuración'; tocar 'Configuración'
bajar_hasta 'Oscuro'; tocar 'Oscuro'; bajar_hasta 'Millas'; tocar 'Millas'
sleep 1; foto 9-configuracion
"${ADB[@]}" shell am force-stop "$APP"
sleep 1
abrir
ver '256.316 mi'; foto 10-oscuro-y-millas # los 412.500 km de TDM 101
echo "Todo pasó."
