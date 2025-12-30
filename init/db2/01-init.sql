-- Инициализация database2
-- Создание таблицы products
CREATE TABLE IF NOT EXISTS products (
    id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    price DECIMAL(10, 2) NOT NULL,
    stock_quantity INTEGER DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Создание таблицы shipments
CREATE TABLE IF NOT EXISTS shipments (
    id SERIAL PRIMARY KEY,
    product_id INTEGER NOT NULL REFERENCES products(id),
    quantity INTEGER NOT NULL,
    shipment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    destination VARCHAR(255) NOT NULL,
    status VARCHAR(50) DEFAULT 'pending'
);

-- Вставка тестовых данных в products
INSERT INTO products (name, description, price, stock_quantity) VALUES
    ('Laptop', 'High-performance laptop', 999.99, 15),
    ('Mouse', 'Wireless mouse', 29.99, 50),
    ('Keyboard', 'Mechanical keyboard', 79.99, 30),
    ('Monitor', '27-inch 4K monitor', 399.99, 20),
    ('Headphones', 'Noise-cancelling headphones', 199.99, 25),
    ('Webcam', 'HD webcam', 49.99, 40),
    ('USB Drive', '256GB USB drive', 39.99, 60)
ON CONFLICT DO NOTHING;

-- Вставка тестовых данных в shipments
INSERT INTO shipments (product_id, quantity, destination, status) VALUES
    (1, 5, 'Warehouse A', 'completed'),
    (2, 20, 'Warehouse B', 'completed'),
    (3, 10, 'Warehouse A', 'pending'),
    (4, 8, 'Warehouse C', 'completed'),
    (5, 15, 'Warehouse B', 'pending'),
    (1, 3, 'Warehouse C', 'completed'),
    (6, 25, 'Warehouse A', 'pending')
ON CONFLICT DO NOTHING;

-- Создание пользователей (выполняется на уровне кластера)
-- Создание пользователя для репликации
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'replicator') THEN
        CREATE USER replicator WITH REPLICATION PASSWORD 'replicator_password';
    END IF;
END
$$;

-- Предоставление прав на чтение
GRANT SELECT ON ALL TABLES IN SCHEMA public TO replicator;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO replicator;

-- Создание пользователя для приложения (локальный пользователь db2)
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'db2_user') THEN
        CREATE USER db2_user WITH PASSWORD 'db2_password';
    END IF;
END
$$;

GRANT CONNECT ON DATABASE database2 TO db2_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO db2_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO db2_user;

-- Создание пользователя для приложения (общий - видит обе БД)
-- Примечание: app_user будет создан в обеих БД, что даст ему доступ к обеим
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'app_user') THEN
        CREATE USER app_user WITH PASSWORD 'app_password';
    END IF;
END
$$;

GRANT CONNECT ON DATABASE database2 TO app_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO app_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO app_user;

