-- Тестовая база для демонстрации pg_dump / pg_restore.
\connect shop

CREATE TABLE clients (
    client_id  serial PRIMARY KEY,
    fio        varchar(100) NOT NULL,
    account    varchar(20)  NOT NULL,
    balance    numeric(12,2) NOT NULL,
    opened_at  date NOT NULL DEFAULT CURRENT_DATE
);

INSERT INTO clients (fio, account, balance) VALUES
    ('Иванов И. И.',   '40817810001', 152300.50),
    ('Петрова А. С.',  '40817810002',  47800.00),
    ('Сидоров П. Н.',  '40817810003', 903150.75),
    ('Кузнецова М. В.','40817810004',  12000.00);
