#!/usr/bin/env bash
# Prepara el ambiente local. La primera vez crea .env con claves aleatorias; si .env ya existe, no lo toca.
# Las claves solo sirven para la base y la API de este computador. Nunca se versionan.
set -euo pipefail

cd "$(dirname "$0")/.."

if [ ! -f .env ]; then
  cp .env.example .env
  echo "Creado .env a partir de .env.example"
fi

for var in TT_DB_PASSWORD TT_API_DB_PASSWORD JWT_SECRET; do
  if grep -q "^${var}=cambiar-me\$" .env; then
    valor="$(openssl rand -hex 24)"
    sed -i "s/^${var}=cambiar-me\$/${var}=${valor}/" .env
    echo "Generada $var"
  fi
done

echo "Listo. Siguiente paso: make db"
