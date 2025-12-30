# Кластер PostgreSQL с репликацией

Проект настройки кластера из двух контейнеров с базами данных PostgreSQL, заполненных данными, с настроенными доступами и автоматической репликацией.

## Структура проекта

```
pr3/
├── docker-compose.yml          # Конфигурация Docker Compose
├── replicate.sh                # Скрипт репликации данных
├── cron-setup-simple.sh        # Скрипт автоматической репликации
├── init/
│   ├── db1/
│   │   └── 01-init.sql        # Инициализация database1 (users, orders)
│   └── db2/
│       └── 01-init.sql        # Инициализация database2 (products, shipments)
└── README.md                   # Документация
```

## Компоненты кластера

1. **postgres_db1** - Первая база данных (database1)
   - Таблицы: `users`, `orders`
   - Порт: 5432

2. **postgres_db2** - Вторая база данных (database2)
   - Таблицы: `products`, `shipments`
   - Порт: 5433

3. **postgres_replica** - База данных для репликации (replica_db)
   - Схемы: `db1` (данные из database1), `db2` (данные из database2)
   - Порт: 5434

4. **postgres_replicator** - Контейнер для автоматической репликации
   - Запускает репликацию каждые 3600 секунд (1 час) по умолчанию

## Настройка доступов

### Пользователи

- **postgres** - администратор (пароль: `postgres`)
- **replicator** - пользователь для репликации (пароль: `replicator_password`)
- **app_user** - пользователь для приложений (пароль: `app_password`)

### Права доступа

- `replicator`: права на чтение (SELECT) всех таблиц
- `app_user`: полные права (SELECT, INSERT, UPDATE, DELETE) на все таблицы

## Запуск кластера

```bash
# Запуск всех контейнеров
docker-compose up -d

# Просмотр логов
docker-compose logs -f

# Остановка кластера
docker-compose down

# Остановка с удалением volumes
docker-compose down -v
```

## Проверка инициализации баз данных

```bash
# Проверка database1
docker exec -it postgres_db1 psql -U postgres -d database1 -c "\dt"

# Проверка database2
docker exec -it postgres_db2 psql -U postgres -d database2 -c "\dt"
```

## Проверка репликации

```bash
# Просмотр логов репликации
docker exec postgres_replicator cat /var/log/replication.log

# Просмотр в реальном времени
docker exec postgres_replicator tail -f /var/log/replication.log

# Проверка данных в реплике
docker exec -it postgres_replica psql -U postgres -d replica_db -c "\dn"
docker exec -it postgres_replica psql -U postgres -d replica_db -c "SELECT * FROM db1.users;"
docker exec -it postgres_replica psql -U postgres -d replica_db -c "SELECT * FROM db2.products;"
```

## Ручной запуск репликации

```bash
# Запуск репликации вручную
docker exec postgres_replicator /replicate.sh
```

## Настройка интервала репликации

По умолчанию репликация выполняется каждые 3600 секунд (1 час). Для изменения интервала:

```bash
# Запуск с другим интервалом (например, каждые 30 минут = 1800 секунд)
REPLICATION_INTERVAL=1800 docker-compose up -d postgres_replicator
```

## Подключение к базам данных

```bash
# Подключение к database1
docker exec -it postgres_db1 psql -U postgres -d database1

# Подключение к database2
docker exec -it postgres_db2 psql -U postgres -d database2

# Подключение к replica_db
docker exec -it postgres_replica psql -U postgres -d replica_db
```

## Структура данных

### database1
- **users**: id, username, email, created_at
- **orders**: id, user_id, order_date, total_amount, status

### database2
- **products**: id, name, description, price, stock_quantity, created_at
- **shipments**: id, product_id, quantity, shipment_date, destination, status

### replica_db
- **db1.users** - реплика таблицы users из database1
- **db1.orders** - реплика таблицы orders из database1
- **db2.products** - реплика таблицы products из database2
- **db2.shipments** - реплика таблицы shipments из database2

