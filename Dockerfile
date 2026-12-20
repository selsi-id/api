# Build stage
FROM node:24-alpine AS builder

RUN npm install -g pnpm@10

WORKDIR /app

COPY package*.json pnpm-*.yaml ./
RUN pnpm install --frozen-lockfile

COPY . .
RUN pnpm run build

# Production Run
FROM node:24-alpine AS runner

RUN npm install -g pnpm@10

WORKDIR /app

COPY package*.json pnpm-*.yaml ./
RUN pnpm install --frozen-lockfile --prod

COPY --from=builder --chown=node:node /app/dist ./dist
COPY --from=builder --chown=node:node /app/proto ./proto
COPY --from=builder --chown=node:node /app/src/core/email/templates ./src/core/email/templates

RUN chown -R node:node /app

ENV NODE_ENV=production
ENV PORT=9000

USER node

EXPOSE 9000

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD wget -qO- http://127.0.0.1:9000/api/ping > /dev/null || exit 1

CMD [ "node", "dist/main.js" ]
