# TeenRise — один слой зависимостей, один слой кода.
# Сборки нет: ассеты собирает скрипт при старте образа, а не бандлер.
FROM node:24-alpine

ENV NODE_ENV=production
WORKDIR /app

# Зависимости отдельным слоем: пока package-lock не изменился, слой берётся из кэша.
COPY package.json package-lock.json ./
RUN npm ci --omit=dev

COPY . .

# Ассеты (иконки, og-картинка, манифест, robots, sitemap, метка сборки).
# SITE_URL нужен здесь: он попадает в sitemap.xml и robots.txt.
ARG SITE_URL=https://teenrise.uz
RUN SITE_URL=$SITE_URL npm run build

# База лежит в томе: без него прогресс исчезает при каждом деплое.
ENV DATABASE_FILE=/data/teenrise.db
VOLUME ["/data"]

# Внутри контейнера слушаем все адреса, иначе снаружи не достучаться.
ENV HOST=0.0.0.0
ENV PORT=3000
EXPOSE 3000

# node уже есть в образе непривилегированным пользователем.
RUN mkdir -p /data && chown -R node:node /data
USER node

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:'+(process.env.PORT||3000)+'/healthz').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"

# Без prestart: ассеты уже собраны на этапе образа.
CMD ["node", "--disable-warning=ExperimentalWarning", "src/server.js"]
