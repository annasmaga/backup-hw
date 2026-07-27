-- Тестовая база для демонстрации полного и инкрементного бэкапа MySQL.
SET NAMES utf8mb4;
USE shop;

CREATE TABLE payments (
    payment_id  INT PRIMARY KEY AUTO_INCREMENT,
    client      VARCHAR(100)  NOT NULL,
    amount      DECIMAL(12,2) NOT NULL,
    paid_at     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO payments (client, amount) VALUES
    ('Иванов И. И.',    15000.00),
    ('Петрова А. С.',    3200.50),
    ('Сидоров П. Н.',   87400.00);
