# Using multi stage build
#### Build stage for compiling Typescript files ####
FROM node:26.15.1-alpine3.25 AS builder

# Create app directory
WORKDIR /usr/src/app

# Install app dependencies
# A wildcard is used to ensure both package.json AND package-lock.json are copied
# where available (npm@5+)
COPY package*.json ./

# Install dev and app dependencies
RUN npm ci

# Copy all files to current dir
COPY . .

# Run build to compile typescript to javascript in 'dist' folder
RUN npm run build

#### Build stage for running the Javascript in production ####
FROM node:26.15.1-alpine3.25

ENV NODE_ENV=production

# Install timezone database to allow setting timezone through TZ environment variable
RUN apk add --no-cache tzdata

# Create app directory
WORKDIR /usr/src/app

COPY package*.json ./

# Install app dependencies only. Install scripts are skipped, as 'prepare' is only relevant for development
RUN npm ci --omit=dev --ignore-scripts && npm cache clean --force

# Copy compiled files from 'dist' directory to current
COPY --from=builder /usr/src/app/dist .

# Don’t run Node.js apps as root
USER node

# Default port, can be overridden with the PORT environment variable
EXPOSE 3001

# Only check that the port accepts connections, since each HTTP request calls the Skistar API
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD node -e "require('net').connect(process.env.PORT || 3001, '127.0.0.1').on('connect', () => process.exit(0)).on('error', () => process.exit(1))"

CMD [ "node", "index.js" ]
