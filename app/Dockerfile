FROM node:22-alpine AS base
WORKDIR /app
COPY package.json yarn.lock ./

# Étape de test : le build échoue si un test échoue
FROM base AS test
RUN yarn install --frozen-lockfile
COPY . .
RUN yarn test

# Image finale, sans les outils de développement
FROM base AS prod
ENV NODE_ENV=production
RUN yarn install --frozen-lockfile --production
COPY src ./src
EXPOSE 3000
CMD ["node", "src/index.js"]
