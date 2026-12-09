# Exercício 02: result sem root, sem segredos e sem vulnerabilidades CRITICAL corrigíveis.
# Build (da raiz):
#   antes:  docker build -t result:before --build-arg NODE_IMAGE=node:20 exercises/02-image-security/exercise/result
#   depois: docker build -t result:2.0 exercises/02-image-security/exercise/result

# Tarefa 3: a imagem base é um argumento para poder comparar node:20 com a atual.
ARG NODE_IMAGE=node:22-alpine

FROM ${NODE_IMAGE} AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN mkdir -p public && npm run build


FROM ${NODE_IMAGE}
# Em runtime só é preciso o node: tira os gestores de pacotes da imagem base
# (o npm embutido trazia um CRITICAL no cross-spawn e não faz falta para correr a app).
RUN rm -rf /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/corepack \
           /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack \
           /opt/yarn* /usr/local/bin/yarn /usr/local/bin/yarnpkg
WORKDIR /app
COPY --from=build /app/.next/standalone/ ./
COPY --from=build /app/.next/static/ ./.next/static/
COPY --from=build /app/public/ ./public/
ENV NODE_ENV=production
ENV PORT=8080
ENV HOSTNAME=0.0.0.0
EXPOSE 8080

# Tarefa 1: utilizador "node" das imagens oficiais, em forma numérica.
USER 1000

CMD ["node", "server.js"]
