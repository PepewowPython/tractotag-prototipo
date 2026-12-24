#!/usr/bin/env bash
# Crea la llave con la que se firma la demo (ADR 021). Con ella, Android instala cada versión sobre la anterior sin borrar los datos.
# La corre el dueño del proyecto, una sola vez:
#
#   ./scripts/crear-llave-demo.sh           # crea la llave en ~/.tractotag
#   ./scripts/crear-llave-demo.sh --subir   # además la guarda en los secretos del repositorio público, que es donde se arma la demo
#
# Si ya existe, no la reemplaza: con otra llave, Android obliga a desinstalar. Guarde una copia de la carpeta fuera del computador.
set -euo pipefail

carpeta="${TRACTOTAG_CARPETA_LLAVE:-$HOME/.tractotag}"
repo="${TRACTOTAG_REPO_DEMO:-PepewowPython/tractotag-prototipo}"
llave="$carpeta/demo.jks"
clave="$carpeta/demo.clave"

case "${1:-}" in '' | --subir) ;; *) echo "Uso: $0 [--subir]" >&2; exit 2 ;; esac
command -v keytool >/dev/null || { echo "Falta keytool: instale Java (JDK 17 o más nuevo)." >&2; exit 1; }

umask 077
mkdir -p "$carpeta"
if [ -f "$llave" ] && [ -f "$clave" ]; then
  echo "La llave ya existe en $carpeta. No se cambia."
elif [ -e "$llave" ] || [ -e "$clave" ]; then
  echo "En $carpeta está solo uno de los dos archivos (demo.jks y demo.clave). Recupere el otro de su copia antes de seguir." >&2
  exit 1
else
  # Se arma con otro nombre: si algo falla, no queda una llave a medias.
  temporal="$(mktemp -d "$carpeta/.nueva.XXXXXX")"
  trap 'rm -rf "$temporal"' EXIT
  openssl rand -hex 24 | tr -d '\n' > "$temporal/demo.clave"
  keytool -genkeypair -keystore "$temporal/demo.jks" -storetype PKCS12 -storepass:file "$temporal/demo.clave" \
    -alias tractotag -keyalg RSA -keysize 4096 -validity 10950 -dname "CN=Tractotag demo" 2>/dev/null
  mv "$temporal/demo.clave" "$clave"
  mv "$temporal/demo.jks" "$llave"
  echo "Llave creada en $carpeta."
fi
keytool -list -v -keystore "$llave" -storepass:file "$clave" -alias tractotag 2>/dev/null | grep 'SHA256:'

if [ "${1:-}" = --subir ]; then
  # Por la entrada estándar: así la clave no queda en la lista de procesos ni en el historial.
  base64 -w0 "$llave" | gh secret set DEMO_LLAVE_B64 -R "$repo"
  gh secret set DEMO_LLAVE_CLAVE -R "$repo" < "$clave"
  echo "Secretos guardados en $repo. La próxima demo sale firmada con esta llave."
fi
echo "Guarde una copia de $carpeta fuera de este computador: sin ella no se puede actualizar la app ya instalada."
