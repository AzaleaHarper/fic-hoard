# The Fic Hoard server, with the app it serves to a browser. Data lives in /data (a SQLite file).
#   docker build -t fic-hoard .
#   docker run -p 8787:8787 -v fic-hoard-data:/data fic-hoard
#
# The app is built here, from this checkout, with the Flutter the repository names. Where it has
# been built already (apps/app/tool/build-web.sh), that build can be handed in instead, and
# nothing of Flutter is fetched:
#   docker build --build-context web=apps/app/build/web -t fic-hoard .

# The same as apps/app/mise.toml.
ARG FLUTTER_VERSION=3.50.1

FROM debian:bookworm-slim AS flutter
ARG FLUTTER_VERSION
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils \
 && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git /flutter
ENV PATH=/flutter/bin:$PATH
RUN git config --global --add safe.directory /flutter \
 && flutter config --no-analytics --no-cli-animations \
 && flutter precache --web
WORKDIR /src/apps/app
COPY apps/app/pubspec.yaml apps/app/pubspec.lock ./
RUN flutter pub get --enforce-lockfile
COPY apps/app ./
RUN flutter build web --no-web-resources-cdn

# The fonts the app may need for writing it has no font of its own for, put beside it: each
# checked against the list in the repository.
FROM node:22-alpine AS web-fonts
WORKDIR /src
COPY --from=flutter /src/apps/app/build/web apps/app/build/web
COPY apps/app/tool/web-fonts.ts apps/app/tool/web-fonts.lock.json apps/app/tool/web-fonts-licence.txt apps/app/tool/
RUN node --disable-warning=ExperimentalWarning apps/app/tool/web-fonts.ts

FROM scratch AS web
COPY --from=web-fonts /src/apps/app/build/web /

FROM node:22-alpine
WORKDIR /app
COPY package.json package-lock.json ./
COPY packages/core/package.json packages/core/
COPY apps/server/package.json apps/server/
# The server has no third-party runtime dependencies; this only links the workspaces.
RUN npm ci --omit=dev --ignore-scripts --no-audit --no-fund
COPY packages/core/src packages/core/src
COPY apps/server/src apps/server/src
COPY --from=web / web
COPY assets assets
ENV HOST=0.0.0.0 PORT=8787 FICHOARD_DB=/data/fic-hoard.db FICHOARD_WEB=/app/web NODE_OPTIONS=--disable-warning=ExperimentalWarning
RUN mkdir /data && chown node:node /data
USER node
VOLUME /data
EXPOSE 8787
HEALTHCHECK --interval=60s --timeout=5s --start-period=20s --start-interval=2s CMD wget -q -O /dev/null http://127.0.0.1:8787/v1/health || exit 1
CMD ["node", "apps/server/src/main.ts"]
