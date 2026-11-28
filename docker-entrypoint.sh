#!/bin/sh
set -e

# Томи на Railway/Fly/Render монтуються з root-власником — перед запуском
# передаємо їх користувачу bot, інакше /guard_add не зможе зберегти конфіг.
if [ -n "$DATA_DIR" ]; then
    mkdir -p "$DATA_DIR"
    chown -R bot:bot "$DATA_DIR"
fi

exec gosu bot "$@"
