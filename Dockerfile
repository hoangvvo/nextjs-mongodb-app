# Security-focused multi-stage Dockerfile for Next.js Application
# Based on security requirements for non-root containers and minimal base images

# Stage 1: Dependencies installation
FROM node:18.20.8-alpine AS deps
# Check https://github.com/nodejs/docker-node/tree/b4117f9333da4138b03a546ec926ef50a31506c3#nodealpine
RUN apk add --no-cache libc6-compat

RUN npm install -g npm

WORKDIR /app

# Copy package files
COPY package.json yarn.lock* package-lock.json* pnpm-lock.yaml* ./

# Install dependencies based on the preferred package manager
RUN \
  if [ -f yarn.lock ]; then \
    echo "Installing dependencies with yarn..." && \
    yarn install --frozen-lockfile --network-timeout 300000; \
  elif [ -f package-lock.json ]; then \
    echo "Installing dependencies with npm..." && \
    npm ci; \
  elif [ -f pnpm-lock.yaml ]; then \
    echo "Installing dependencies with pnpm..." && \
    yarn global add pnpm && pnpm i --frozen-lockfile; \
  else \
    echo "Lockfile not found." && exit 1; \
  fi

# Stage 2: Build stage
FROM node:18.20.8-alpine AS builder

RUN npm install -g npm

WORKDIR /app

# Copy dependencies from previous stage
COPY --from=deps /app/node_modules ./node_modules
COPY . .

# Build the application
# Disable telemetry for security
ENV NEXT_TELEMETRY_DISABLED 1
RUN yarn run build

# Stage 3: Production runner
FROM node:18.20.8-alpine AS runner

# Security: Install security updates and minimal required packages
RUN apk update && apk upgrade && \
    apk add --no-cache curl tini && \
    rm -rf /var/cache/apk/*

RUN npm install -g npm && \
    npm cache clean --force

WORKDIR /app

# Security: Create non-root user
RUN addgroup --system --gid 1001 nodejs
RUN adduser --system --uid 1001 nextjs

# Security: Set production environment
ENV NODE_ENV production
ENV NEXT_TELEMETRY_DISABLED 1

# Copy built application
COPY --from=builder /app/public ./public

# Security: Set ownership to non-root user
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static

# Security: Create required directories with proper permissions
RUN mkdir -p /app/.next/cache && \
    chown -R nextjs:nodejs /app/.next/cache && \
    chmod 755 /app/.next/cache

# Security: Switch to non-root user
USER nextjs

# Expose port
EXPOSE 3000

# Security: Set environment variable for port
ENV PORT 3000
ENV HOSTNAME "0.0.0.0"

# Health check for container health monitoring
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD curl --fail http://localhost:3000/api/health || exit 1

# Security: Use tini as init system to handle signals properly
ENTRYPOINT ["/sbin/tini", "--"]

# Start the application
CMD ["node", "server.js"]
