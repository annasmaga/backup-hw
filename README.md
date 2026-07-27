# Домашнее задание к занятию «Резервное копирование баз данных»

**Студент:** Смага Анна

Решение — в файле
**[12.8-rezervnoe-kopirovanie-baz-dannyh-Smaga.md](12.8-rezervnoe-kopirovanie-baz-dannyh-Smaga.md)**
(задания 1, 2, 3 и дополнительные пункты со звёздочкой).

Команды из заданий 2 и 3 выполнены на практике в Docker — PostgreSQL 16 и MySQL 8.0,
скриншоты выполнения приложены в решении.

| Файл | Назначение |
|---|---|
| `12.8-rezervnoe-kopirovanie-baz-dannyh-Smaga.md` | ответы на все задания |
| `docker-compose.yml` | PostgreSQL 16 (архивирование WAL) и MySQL 8.0 (бинарный лог) |
| `pg-backup.sh` | `pg_dump` → удаление базы → `pg_restore` |
| `mysql-backup.sh` | полный + инкрементный бэкап и восстановление на момент времени |
| `sql/` | тестовые данные |
| `screenshots/` | скриншоты выполнения |
