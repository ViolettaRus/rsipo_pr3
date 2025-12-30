#!/bin/bash
# Скрипт для создания пользователей в уже запущенных контейнерах
# В PostgreSQL Docker каждый контейнер - отдельный кластер, поэтому пользователи создаются в каждом контейнере отдельно

echo "Создание пользователей в postgres_db1..."

# Создание пользователей в postgres_db1 (в базе postgres, так как это уровень кластера)
docker exec postgres_db1 psql -U postgres -d postgres <<EOF
-- Создание пользователя для репликации
DO \$\$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'replicator') THEN
        CREATE USER replicator WITH REPLICATION PASSWORD 'replicator_password';
    END IF;
END
\$\$;

-- Создание локального пользователя db1
DO \$\$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'db1_user') THEN
        CREATE USER db1_user WITH PASSWORD 'db1_password';
    END IF;
END
\$\$;

-- Создание общего пользователя app_user
DO \$\$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'app_user') THEN
        CREATE USER app_user WITH PASSWORD 'app_password';
    END IF;
END
\$\$;
EOF

# Предоставление прав в database1
docker exec postgres_db1 psql -U postgres -d database1 <<EOF
GRANT CONNECT ON DATABASE database1 TO db1_user, app_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO db1_user, app_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO db1_user, app_user;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO replicator;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO replicator;
EOF

echo ""
echo "Создание пользователей в postgres_db2..."

# Создание пользователей в postgres_db2 (в базе postgres, так как это уровень кластера)
docker exec postgres_db2 psql -U postgres -d postgres <<EOF
-- Создание пользователя для репликации
DO \$\$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'replicator') THEN
        CREATE USER replicator WITH REPLICATION PASSWORD 'replicator_password';
    END IF;
END
\$\$;

-- Создание локального пользователя db2
DO \$\$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'db2_user') THEN
        CREATE USER db2_user WITH PASSWORD 'db2_password';
    END IF;
END
\$\$;

-- Создание общего пользователя app_user
DO \$\$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'app_user') THEN
        CREATE USER app_user WITH PASSWORD 'app_password';
    END IF;
END
\$\$;
EOF

# Предоставление прав в database2
docker exec postgres_db2 psql -U postgres -d database2 <<EOF
GRANT CONNECT ON DATABASE database2 TO db2_user, app_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO db2_user, app_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO db2_user, app_user;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO replicator;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO replicator;
EOF

echo ""
echo "Проверка созданных пользователей:"
echo ""
echo "Пользователи в postgres_db1:"
docker exec postgres_db1 psql -U postgres -d database1 -c "\du"

echo ""
echo "Пользователи в postgres_db2:"
docker exec postgres_db2 psql -U postgres -d database2 -c "\du"

echo ""
echo "Тестирование доступа:"
echo ""
echo "db1_user в database1:"
docker exec postgres_db1 psql -U db1_user -d database1 -c "SELECT COUNT(*) as users_count FROM users; SELECT COUNT(*) as orders_count FROM orders;" 2>&1 | head -5

echo ""
echo "db2_user в database2:"
docker exec postgres_db2 psql -U db2_user -d database2 -c "SELECT COUNT(*) as products_count FROM products; SELECT COUNT(*) as shipments_count FROM shipments;" 2>&1 | head -5

echo ""
echo "app_user в database1:"
docker exec postgres_db1 psql -U app_user -d database1 -c "SELECT COUNT(*) as users_count FROM users;" 2>&1 | head -3

echo ""
echo "app_user в database2:"
docker exec postgres_db2 psql -U app_user -d database2 -c "SELECT COUNT(*) as products_count FROM products;" 2>&1 | head -3

echo ""
echo "Пользователи созданы и настроены успешно!"
