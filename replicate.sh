#!/bin/sh
# Скрипт репликации данных из database1 и database2 в replica_db

set -e

# Установка пароля для всех PostgreSQL команд
export PGPASSWORD=postgres

# Создание .pgpass файла для надежной аутентификации
echo "*:*:*:postgres:postgres" > ~/.pgpass
chmod 600 ~/.pgpass
SOURCE_HOST1=postgres_db1
SOURCE_HOST2=postgres_db2
TARGET_HOST=postgres_replica
SOURCE_PORT=5432
TARGET_PORT=5432
SOURCE_USER=postgres
TARGET_USER=postgres

echo "[$(date '+%Y-%m-%d %H:%M:%S')] Начало репликации..."

# Ожидание готовности баз данных
echo "Ожидание готовности source баз данных..."
until pg_isready -h "$SOURCE_HOST1" -p "$SOURCE_PORT" -U "$SOURCE_USER" >/dev/null 2>&1; do
    echo "Ожидание $SOURCE_HOST1..."
    sleep 2
done

until pg_isready -h "$SOURCE_HOST2" -p "$SOURCE_PORT" -U "$SOURCE_USER" >/dev/null 2>&1; do
    echo "Ожидание $SOURCE_HOST2..."
    sleep 2
done

until pg_isready -h "$TARGET_HOST" -p "$TARGET_PORT" -U "$TARGET_USER" >/dev/null 2>&1; do
    echo "Ожидание $TARGET_HOST..."
    sleep 2
done

# Создание базы данных replica_db, если не существует
PGPASSWORD=postgres psql -h "$TARGET_HOST" -p "$TARGET_PORT" -U "$TARGET_USER" -d postgres <<EOF
SELECT 'CREATE DATABASE replica_db'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'replica_db')\gexec
EOF

# Очистка и создание схем
PGPASSWORD=postgres psql -h "$TARGET_HOST" -p "$TARGET_PORT" -U "$TARGET_USER" -d replica_db <<EOF
DROP SCHEMA IF EXISTS db1 CASCADE;
DROP SCHEMA IF EXISTS db2 CASCADE;
CREATE SCHEMA db1;
CREATE SCHEMA db2;
EOF

# Репликация database1 -> replica_db
echo "[$(date '+%Y-%m-%d %H:%M:%S')] Репликация database1..."

# Используем pg_dump для экспорта структуры и данных, затем модифицируем для схемы db1
PGPASSWORD=postgres pg_dump -h "$SOURCE_HOST1" -p "$SOURCE_PORT" -U "$SOURCE_USER" -d database1 \
    --schema=public --no-owner --no-privileges \
    --table=users --table=orders > /tmp/db1_dump.sql

# Модификация дампа для использования схемы db1
sed -i 's/public\./db1./g' /tmp/db1_dump.sql
sed -i 's/SET search_path = public/SET search_path = db1/g' /tmp/db1_dump.sql
sed -i 's/CREATE TABLE users/CREATE TABLE IF NOT EXISTS db1.users/g' /tmp/db1_dump.sql
sed -i 's/CREATE TABLE orders/CREATE TABLE IF NOT EXISTS db1.orders/g' /tmp/db1_dump.sql

# Импорт в replica_db
PGPASSWORD=postgres psql -h "$TARGET_HOST" -p "$TARGET_PORT" -U "$TARGET_USER" -d replica_db < /tmp/db1_dump.sql 2>&1 | grep -v "already exists" || true

# Очистка временного файла
rm -f /tmp/db1_dump.sql

# Репликация database2 -> replica_db
echo "[$(date '+%Y-%m-%d %H:%M:%S')] Репликация database2..."

# Используем pg_dump для экспорта структуры и данных, затем модифицируем для схемы db2
PGPASSWORD=postgres pg_dump -h "$SOURCE_HOST2" -p "$SOURCE_PORT" -U "$SOURCE_USER" -d database2 \
    --schema=public --no-owner --no-privileges \
    --table=products --table=shipments > /tmp/db2_dump.sql

# Модификация дампа для использования схемы db2
sed -i 's/public\./db2./g' /tmp/db2_dump.sql
sed -i 's/SET search_path = public/SET search_path = db2/g' /tmp/db2_dump.sql
sed -i 's/CREATE TABLE products/CREATE TABLE IF NOT EXISTS db2.products/g' /tmp/db2_dump.sql
sed -i 's/CREATE TABLE shipments/CREATE TABLE IF NOT EXISTS db2.shipments/g' /tmp/db2_dump.sql

# Импорт в replica_db
PGPASSWORD=postgres psql -h "$TARGET_HOST" -p "$TARGET_PORT" -U "$TARGET_USER" -d replica_db < /tmp/db2_dump.sql 2>&1 | grep -v "already exists" || true

# Очистка временного файла
rm -f /tmp/db2_dump.sql

echo "[$(date '+%Y-%m-%d %H:%M:%S')] Репликация завершена успешно"
exit 0
