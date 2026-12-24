# Imagen de la API. Se compila con tsc y en la imagen final quedan solo las dependencias de producción.
FROM node:24-alpine AS compilar
WORKDIR /app
COPY package*.json ./
# Con package-lock.json (commitearlo tras el primer npm install) la instalación es reproducible.
RUN if [ -f package-lock.json ]; then npm ci --no-audit --no-fund; else npm install --no-audit --no-fund; fi
COPY tsconfig*.json ./
COPY src ./src
RUN npm run build && npm prune --omit=dev

FROM node:24-alpine
ENV NODE_ENV=production
WORKDIR /app
COPY --from=compilar /app/node_modules ./node_modules
COPY --from=compilar /app/dist ./dist
COPY package.json ./
# Fotos y reportes. Es una carpeta local: en producción hace falta un almacenamiento permanente.
ENV CARPETA_ARCHIVOS=/datos
RUN mkdir /datos && chown node:node /datos
VOLUME /datos
USER node
EXPOSE 3000
CMD ["node", "dist/main.js"]
