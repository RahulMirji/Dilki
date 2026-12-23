FROM node:24.17.0-bookworm-slim AS build

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates openssl \
    && rm -rf /var/lib/apt/lists/* \
    && npm install --global pnpm@11.25.0
WORKDIR /app
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
COPY apps/backend/package.json apps/backend/package.json
COPY apps/admin/package.json apps/admin/package.json
COPY apps/web/package.json apps/web/package.json
RUN pnpm --filter @dilki/backend install --frozen-lockfile
COPY apps/backend apps/backend
# Prisma generation reads configuration but does not connect to this unused URL.
RUN MIGRATE_DATABASE_URL=postgresql://unused@127.0.0.1:5432/unused pnpm backend:build

FROM node:24.17.0-bookworm-slim AS runtime
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates openssl ffmpeg \
    && rm -rf /var/lib/apt/lists/*
ENV NODE_ENV=production
WORKDIR /app/apps/backend
COPY --from=build --chown=node:node /app/node_modules /app/node_modules
COPY --from=build --chown=node:node /app/apps/backend/node_modules ./node_modules
COPY --from=build --chown=node:node /app/apps/backend/package.json /app/apps/backend/prisma.config.ts ./
COPY --from=build --chown=node:node /app/apps/backend/prisma ./prisma
COPY --from=build --chown=node:node /app/apps/backend/dist ./dist
COPY --chown=node:node packages/media/avatars /app/packages/media/avatars
USER node
# Prisma can report no migrations when their directory is unreadable.
RUN node --input-type=module -e "import {readdir} from 'node:fs/promises'; if (!(await readdir('prisma/migrations')).some(name => /^\\d/.test(name))) throw new Error('Migrations unavailable to runtime user');"
CMD ["node", "dist/src/main.js"]
