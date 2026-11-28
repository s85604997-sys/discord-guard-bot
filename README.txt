NICK GENERATOR + CHAT GUARD v7 — локальний Discord-бот

1. Встанови залежності: відкрий CMD у цій папці та виконай:
   python -m pip install -r requirements.txt

2. Скопіюй .env.example та назви копію .env, встав токен після DISCORD_TOKEN=
   (ID каналу 1570087256050507956 вже прописано за замовчуванням).

3. У Discord Developer Portal (вкладка Bot -> Privileged Gateway Intents):
   Увімкни "Message Content Intent" та "Server Members Intent", натисни Save Changes.
   Видай боту права: Manage Messages, Moderate Members, Ban Members, Kick Members, Manage Roles.

4. Запусти start.bat. Для зупинки закрий вікно або запусти stop.bat.

ДЕПЛОЙ НА ХОСТИНГ (Railway / Fly.io / Render):
Відкрий DEPLOY.md — там покрокова інструкція, Dockerfile, тому й збереження
налаштувань фільтра. .env із токеном НЕ завантажуй у GitHub!
