FROM --platform=$BUILDPLATFORM node:26.15.1-alpine@sha256:5f34ae846dc28d3666d2929d94301a3cf79ca946c36f467525ee869dfb171e33 AS build
USER node
WORKDIR /home/node/app
ENV PATH="/home/node/app/node_modules/.bin:${PATH}"

COPY apps/frontend/package.json apps/frontend/package-lock.json ./
RUN --mount=type=cache,target=/home/node/.npm,uid=1000,gid=1000 \
    npx --yes npm@12.2.3 ci --prefer-offline --ignore-scripts --no-audit --no-fund

COPY apps/frontend/index.html apps/frontend/tsconfig.json apps/frontend/vite.config.ts apps/frontend/dev-env.ts ./
COPY apps/frontend/src ./src
RUN --network=none tsc --noEmit && vite build

FROM nginxinc/nginx-unprivileged:1.30.6-alpine-slim@sha256:5d8bb9437d74a600ec5dbf90c035451c724dc33eac8d3a71078f6f8612c345f6 AS runtime
COPY apps/frontend/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /home/node/app/dist /srv/www
USER 101:101
EXPOSE 8080
