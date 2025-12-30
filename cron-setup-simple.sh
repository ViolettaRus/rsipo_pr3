#!/bin/sh
# Упрощенная версия настройки репликации без cron (использует sleep loop)

REPLICATION_INTERVAL=${REPLICATION_INTERVAL:-3600}  # По умолчанию каждый час

echo "Настройка автоматической репликации (интервал: ${REPLICATION_INTERVAL} секунд)..."

# Выполнение первой репликации сразу
echo "Выполнение первоначальной репликации..."
/replicate.sh

# Бесконечный цикл репликации
while true; do
    sleep "$REPLICATION_INTERVAL"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Запуск автоматической репликации..."
    if /replicate.sh >> /var/log/replication.log 2>&1; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] Успешно отработанная репликация" >> /var/log/replication.log
    else
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] Ошибка при выполнении репликации" >> /var/log/replication.log
    fi
done
