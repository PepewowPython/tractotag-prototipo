#!/usr/bin/env bash
# Mide cuánto tarda en aparecer el diagrama (RNF-06) en el celular o emulador conectado y falla si pasa de 2 segundos.
# Usa la versión de demostración con datos ficticios. No toca la app normal, y se detiene si ya hay una demostración instalada.
# Uso: ./scripts/medir-diagrama.sh        Con SIN_COMPILAR=1 usa el APK que ya se compiló.
set -euo pipefail
cd "$(dirname "$0")/.."
APP=co.tractotag.tractotag.demo
APK=apps/mobile/build/app/outputs/flutter-apk/app-profile.apk

[ "$(adb devices | grep -cw 'device$')" = 1 ] || { echo "Debe haber un solo celular o emulador conectado y autorizado (adb devices)."; exit 1; }
if adb shell pm list packages "$APP" | grep -q "$APP"; then
  echo "Ya está instalada la demostración. Desinstálela primero: esta prueba la reemplaza y borraría lo que tenga."; exit 1
fi
case "$(adb shell getprop ro.product.cpu.abi | tr -d '\r')" in
  x86_64) plataforma=android-x64 ;;
  arm64-v8a) plataforma=android-arm64 ;;
  *) plataforma=android-arm ;;
esac
[ "${SIN_COMPILAR:-}" = 1 ] || (cd apps/mobile && TRACTOTAG_DEMO=1 flutter build apk --profile --target-platform "$plataforma" --dart-define=DEMO=true -t integration_test/diagrama_test.dart)

trap 'adb uninstall "$APP" >/dev/null 2>&1 || true' EXIT
adb install -g "$APK" >/dev/null
adb logcat -c || true
adb shell am start -W -n "$APP/co.tractotag.tractotag.MainActivity" >/dev/null
echo "$(adb shell getprop ro.product.model | tr -d '\r'), Android $(adb shell getprop ro.build.version.release | tr -d '\r')"
for _ in $(seq 180); do
  registro=$(adb logcat -d | grep -a 'flutter \|FATAL EXCEPTION' || true)
  if grep -q 'All tests passed\|Some tests failed\|\[E\]\|FATAL EXCEPTION' <<< "$registro"; then break; fi
  sleep 1
done
grep -o 'DIAGRAMA .*' <<< "$registro" || true # milisegundos
if grep -q 'All tests passed' <<< "$registro"; then echo "Todo pasó."; exit; fi
echo "FALLA:"; grep -m1 -A12 'EXCEPTION' <<< "$registro" || tail -40 <<< "$registro"; exit 1
