# Деплой Discord-бота (Nick Generator + Chat Guard)

Бот запускается в Docker, поэтому одинаково работает на Railway, Fly.io и Render.
Конфиг фильтра сохраняется либо на постоянном томе, либо в Upstash Redis.

---

## 0. Перед началом (важно)

1. **Никогда не загружай `.env` в GitHub** — там реальный токен. Файл уже добавлен в `.gitignore` и `.dockerignore`.
2. Если токен где-то светился (в чате, скриншоте, публичном репозитории) — перегенерируй его:
   Discord Developer Portal → твой бот → **Bot → Reset Token**.
3. В Developer Portal → **Bot → Privileged Gateway Intents** включи:
   - ✅ Message Content Intent
   - ✅ Server Members Intent
   → **Save Changes**

4. Пригласи бота через OAuth2 URL Generator:
   - Scopes: `bot` + `applications.commands`
   - Permissions: `Manage Messages`, `Moderate Members`, `Ban Members`, `Kick Members`, `Manage Roles`, `Read Message History`, `Send Messages`, `Embed Links`
   - Роль бота должна быть **выше** роли, которую он выдаёт/модерирует.

---

## 1. GitHub

```bat
git init
git add .
git commit -m "Discord bot deploy"
git branch -M main
git remote add origin https://github.com/<твой-логин>/<репозиторий>.git
git push -u origin main
```

Проверь перед коммитом: `git status` — в списке не должно быть `.env`.

---

## 2. Переменные окружения (одинаково для всех хостингов)

| Переменная | Значение |
|---|---|
| `DISCORD_TOKEN` | токен бота (обязательно) |
| `GUARD_CHANNEL_ID` | `1570087256050507956` |
| `LOG_CHANNEL_ID` | `1570088059666702497` |
| `AUTO_ROLE_ID` | `1570090148606124115` |
| `DATA_DIR` | `/data` (если подключаешь том) |
| `UPSTASH_REDIS_REST_URL` | только если используешь Upstash |
| `UPSTASH_REDIS_REST_TOKEN` | только если используешь Upstash |

Локально ничего менять не нужно — всё читается из `.env`.

---

## 3А. Railway (рекомендую)

1. https://railway.com → **New Project → Deploy from GitHub repo** → выбери репозиторий.
2. railway.toml уже настроен на Dockerfile и `restartPolicyType = always`.
3. Открой сервис → **Variables** → добавь таблицу выше (`DISCORD_TOKEN` и остальные).
4. **Settings → Volumes → Add Volume**:
   - Mount Path: `/data`
   - Size: 1 GB
   - Region: тот же, что у сервиса
5. ** redeploy** (Settings → Redeploy). Логи: сервис → **Deployments → Logs**.
6. Убедись, что в логах есть `Синхронізовано slash-команд` и `Бот запущений`.

> Том на Railway платный (списывается с кредита/баланса), но бот тогда реально 24/7 и `/guard_add` сохраняется навсегда.

---

## 3Б. Fly.io

```bat
fly auth login
fly apps create nick-generator-guard
fly volumes create guard_data --region fra --size 1
fly secrets set DISCORD_TOKEN="твой_токен"
fly secrets set GUARD_CHANNEL_ID=1570087256050507956 LOG_CHANNEL_ID=1570088059666702497 AUTO_ROLE_ID=1570090148606124115
fly deploy
fly logs
```

- Имя приложения в `fly.toml` должно быть уникальным — замени `nick-generator-guard`, если занято.
- Том `guard_data` создаётся в том же регионе, что и `primary_region` в `fly.toml` (`fra` = Франкфурт).
- `DATA_DIR=/data` и `[mounts]` уже прописаны в `fly.toml`, отдельно ничего не делай.

---

## 3В. Render

1. Новый **Background Worker** (обычный Web Service не подходит: засыпает и ждёт порт).
2. Runtime: **Docker**, репозиторий с `Dockerfile`.
3. Добавь **Persistent Disk**: Mount Path `/data`, Size 1 GB.
4. Добавь переменные из таблицы выше.
5. Создай сервис. Альтернативно — `render.yaml` уже лежит в репозитории (**Blueprint → Create from repo**).

---

## 4. Как именно сохраняется конфиг `/guard_add` / `/guard_remove`

Приоритет при старте:

1. **Upstash Redis** — если заданы `UPSTASH_REDIS_REST_URL` и `UPSTASH_REDIS_REST_TOKEN`.
2. **Файл на томе** — `$DATA_DIR/guard_config.json` (по умолчанию `/data` на хостинге).
3. **Стартовый конфиг из репозитория** — при первом запуске копируется в том.

Если хостинг бесплатный и том подключить нельзя — используй вариант с Redis (бесплатный tier Upstash подходит):

1. https://console.upstash.com/redis → **Create Database** → Regional.
2. Скопируй **REST URL** и **Token** в переменные окружения.
3. Том можно не подключать — конфиг будет жить в Redis.

---

## 5. Проверка после деплоя

- `/nick` — 15 ников + кнопка «Ще 15» (раньше всегда был `lostXXX` — баг исправлен).
- `/guard_list` — список настроек и ID охроняемого канала.
- Написать запрещённое слово в канале `GUARD_CHANNEL_ID` — сообщение удалится, придёт предупреждение.
- `/clear`, `/ban`, `/kick`, `/mute`, `/unmute`, `/guard_add`, `/guard_remove` — у админов.
- В канале `LOG_CHANNEL_ID` должны появляться логи модерации.
- Новый участник получает роль `AUTO_ROLE_ID`.

Слэш-команды синхронизируются в `on_ready`; глобальное распространение может занять до часа. Если не появились — перезапусти сервис.

---

## 6. Частые проблемы

| Симптом | Причина / решение |
|---|---|
| `Не знайдено токен!` | Не задан `DISCORD_TOKEN` в переменных хостинга |
| `401 Unauthorized`, `Improper token` | Токен старый — Reset Token в Developer Portal |
| Слэш-команд нет | Не включён scope `applications.commands`, либо жди синка до 1 часа |
| `Missing Permissions` / `Forbidden` | права бота или его роль ниже целевой |
| `/guard_add` не сохраняется | нет тома / Redis, либо `DATA_DIR` указывает не туда |
| Бот отключается через 15 мин | это Web Service на бесплатном тарифе — нужен Background Worker/постоянный процесс |
| Бот не видит сообщения | не включён Message Content Intent |
