FROM node:20-alpine
LABEL org.opencontainers.image.source="https://github.com/muhammadbilalll380/docnow-api-deployment"
ENV NODE_ENV=production
WORKDIR /app
COPY package*.json ./
RUN npm install --omit=dev
COPY src ./src
EXPOSE 3000
CMD ["node", "src/server.js"]
