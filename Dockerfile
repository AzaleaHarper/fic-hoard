# The Fic Hoard server. Data lives in /data (a SQLite file).
#   docker build -t fic-hoard .
#   docker run -p 8787:8787 -v fic-hoard-data:/data fic-hoard
FROM node:22-alpine
WORKDIR /app
COPY package.json package-lock.json ./
COPY packages/core/package.json packages/core/
COPY apps/server/package.json apps/server/
# The server has no third-party runtime dependencies; this only links the workspaces.
RUN npm ci --omit=dev --ignore-scripts --no-audit --no-fund
COPY packages/core/src packages/core/src
COPY apps/server/src apps/server/src
COPY apps/web apps/web
COPY assets assets
ENV HOST=0.0.0.0 PORT=8787 FICHOARD_DB=/data/fic-hoard.db NODE_OPTIONS=--disable-warning=ExperimentalWarning
RUN mkdir /data && chown node:node /data
USER node
VOLUME /data
EXPOSE 8787
HEALTHCHECK --interval=60s --timeout=5s --start-period=20s --start-interval=2s CMD wget -q -O /dev/null http://127.0.0.1:8787/v1/health || exit 1
CMD ["node", "apps/server/src/main.ts"]
