#!/usr/bin/env bash
# Publica una base y una API desechables, con datos ficticios, en una dirección temporal de Cloudflare y prueba la app contra ella.
# No necesita cuenta ni cuesta. Al terminar borra todo. Con ESPERAR=1 deja la dirección viva hasta pulsar Enter.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/setup.sh >/dev/null
set -a; . ./.env; set +a
export TT_DB_PUERTO=5444 TT_API_PUERTO=3012 JWT_SECRET; JWT_SECRET=$(openssl rand -hex 32)
unset SMTP_URL CORREO_DE; export SMTP_URL='' CORREO_DE='' GOOGLE_CLIENT_ID='' REGISTRO_ABIERTO=0 COBROS=0
CLAVE_DEV=$(openssl rand -hex 12); export CLAVE_DEV
P=tractotag-internet TUNEL=tractotag-internet-tunel
dc() { docker compose -p $P --profile herramientas "$@"; }
limpiar() { docker rm -f $TUNEL >/dev/null 2>&1 || true; dc down -v >/dev/null 2>&1 || true; }
trap limpiar EXIT
limpiar

dc build -q api
dc up -d --wait db >/dev/null 2>&1
dc run --rm migrar >/dev/null 2>&1
dc run --rm semillas >/dev/null 2>&1

# El túnel va primero: la API necesita saber su dirección pública para firmar la de las fotos.
docker run -d --name $TUNEL --network ${P}_default cloudflare/cloudflared:latest tunnel --no-autoupdate --url http://api:3000 >/dev/null
URL=
for _ in $(seq 40); do
  URL=$(docker logs $TUNEL 2>&1 | grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' | grep -v '//api\.' | head -1 || true)
  [ -n "$URL" ] && break; sleep 1
done
[ -n "$URL" ] || { docker logs $TUNEL 2>&1 | tail -5; echo 'Cloudflare no dio una dirección. Intente más tarde.'; exit 1; }
export TT_URL_PUBLICA=$URL
# Las claves de las semillas están en el repositorio: se cambian antes de que la API salga a internet.
HASH=$(dc run --rm -T --no-deps -e CLAVE="$CLAVE_DEV" api node -e "require('argon2').hash(process.env.CLAVE).then(h=>console.log(h))" 2>/dev/null | tail -1)
[[ "$HASH" == \$argon2id* ]] || { echo 'No se pudo cambiar la clave de los usuarios de prueba'; exit 1; }
printf "UPDATE tt.usuarios SET hash_clave = '%s' WHERE hash_clave IS NOT NULL;" "$HASH" | dc exec -T db psql -X -q -U postgres -d tractotag -v ON_ERROR_STOP=1
dc up -d --wait api >/dev/null 2>&1
for _ in $(seq 40); do curl -fsS -m 5 "$URL/health" >/dev/null 2>&1 && break; sleep 1; done
curl -fsS -m 5 "$URL/health" >/dev/null || { echo "La dirección pública no responde: $URL"; exit 1; }
echo "Servidor en internet: $URL"

export API_URL=$URL CONTENEDOR_API=$P-api-1 PATH="$PATH:$HOME/development/flutter/bin"
[ "$(curl -s -o /dev/null -w '%{http_code}' "$URL/v1/sync/pull?cursor=0")" = 401 ] && echo 'ok: sin sesión no entrega datos'
[ "$(curl -s -o /dev/null -w '%{http_code}' -H 'content-type: application/json' -d '{"usuario":"jefe@demo.tractotag.test","clave":"tractotag-dev"}' "$URL/v1/auth/login")" != 200 ] && echo 'ok: la clave del repositorio no abre'
cd apps/mobile
mal=0
flutter test test/contra_api_test.dart > /tmp/tt-internet.$$ 2>&1 || mal=1
grep -E '\[E\]|All tests|Some tests|Expected|Actual' /tmp/tt-internet.$$ || true
flutter test tool/medir_internet.dart > /tmp/tt-medir.$$ 2>&1 || mal=1
grep -E 'MEDIDA|\[E\]|All tests|Some tests|Expected|Actual' /tmp/tt-medir.$$ || true
[ "${GUARDAR:-}" ] && cp /tmp/tt-internet.$$ "$GUARDAR/contra.log" && cp /tmp/tt-medir.$$ "$GUARDAR/medir.log"
rm -f /tmp/tt-internet.$$ /tmp/tt-medir.$$
if [ "${ESPERAR:-}" ]; then echo "Dirección: $URL  Clave de los usuarios de prueba: $CLAVE_DEV"; read -rp 'Enter para apagar y borrar todo '; fi
exit $mal
