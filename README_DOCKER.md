# Guía de Inicio Rápido con Docker

Esta guía explica cómo levantar TractoTag localmente para pruebas de desarrollo usando `docker-compose`.

## Requisitos Previos

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) (o Docker Engine + Compose)
- [Git](https://git-scm.com/)

## Instrucciones de Lanzamiento

1. **Clonar el repositorio:**
   ```bash
   git clone <URL_DEL_REPOSITORIO>
   cd tractotag
   ```

2. **Claves locales** (solo la primera vez): `make setup` crea `.env` con contraseñas aleatorias. El repositorio no trae claves.

3. **Base de datos con la flota ficticia, y luego la API** (el orden importa: la API necesita la base migrada):
   ```bash
   make db    # o: docker compose up -d --wait db && docker compose run --rm migrar && docker compose run --rm semillas
   make api   # o: docker compose up -d --build --wait api
   ```
   Para mostrar la app con más vehículos, historial y vencimientos ficticios: `make demo`.
   - `db`: PostgreSQL 16 en `127.0.0.1:5432`.
   - `api`: NestJS en `127.0.0.1:3000`.

## La app en un celular conectado por USB

Con la depuración USB activa y `adb` instalado (Android platform-tools). La API debe estar corriendo.

- **Con Flutter instalado** (la versión está en `FLUTTER_VERSION`, en `.github/workflows/ci.yml`): `make app`.
- **Sin Flutter:** descargar el artefacto `tractotag-debug-apk` de una corrida de CI y luego:
  ```bash
  adb reverse tcp:3000 tcp:3000
  adb install -r app-debug.apk
  ```

`adb reverse` se pierde al desconectar el cable: hay que repetirlo.

## Pruebas de Funcionamiento

- **API Healthcheck:**
  Verifica que el servicio esté arriba:
  ```bash
  curl -i http://localhost:3000/health
  ```
  *(Deberías recibir `{"estado":"ok", ...}`)*

- **Inicio de sesión y sincronización** (requieren token; usuarios ficticios en `apps/api/README.md`):
  ```bash
  curl -s -X POST localhost:3000/v1/auth/login -H 'content-type: application/json' \
    -d '{"usuario":"jefe@demo.tractotag.test","clave":"tractotag-dev"}'
  curl -s 'localhost:3000/v1/sync/pull?cursor=0&limite=50' -H "authorization: Bearer <token_acceso>"
  ```
  `POST /v1/sync/push` exige además el `dispositivo_id` con que se hizo login.

- **Pruebas de la API** (necesitan Node 20 o superior): `make api-aislamiento`, `api-crud`, `api-roles`, `api-mantenimiento` y `api-reglas`.

## Conexión desde el Mobile App (Flutter)

Para conectar tu aplicación Flutter con este entorno local de desarrollo, usa la dirección IP local de tu máquina o `10.0.2.2` si usas el emulador de Android.

Si lanzas la app mediante CLI, puedes inyectar la URL base:

```bash
flutter run --dart-define=API_URL=http://10.0.2.2:3000
```

*Nota: la API solo escucha en `127.0.0.1` de tu computador. El emulador la alcanza con `10.0.2.2`; un celular físico no, a propósito (las claves de desarrollo no deben quedar expuestas en la red). Para un celular físico usa `adb reverse tcp:3000 tcp:3000` y `http://127.0.0.1:3000`.*
