#!/usr/bin/env bash
# PostgreSQL: логический бэкап pg_dump и восстановление pg_restore.
#
# Запуск: bash pg-backup.sh        — весь сценарий целиком
#         bash pg-backup.sh 1      — только бэкап и «авария»
#         bash pg-backup.sh 2      — только восстановление и проверка
set -e
# Git Bash на Windows иначе превращает /backup в C:/Program Files/Git/backup
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'
C="docker exec -i pg-backup-demo"
PSQL="$C psql -U postgres -d shop"

part1() {
    echo "=== 1. Данные до аварии ==="
    $PSQL -c "SELECT client_id, fio, account, balance FROM clients ORDER BY client_id;"

    echo "=== 2. Резервное копирование ==="
    $C pg_dump -U postgres -F c -b -f /backup/shop.dump shop            # бинарный custom-формат
    $C pg_dump -U postgres -F p -f /backup/shop.sql shop                # тот же дамп обычным SQL
    $C pg_dumpall -U postgres --globals-only -f /backup/globals.sql     # роли и права кластера
    $C ls -lh /backup/shop.dump /backup/shop.sql /backup/globals.sql

    echo
    echo "=== 3. Авария: база данных удалена ==="
    $C psql -U postgres -d postgres -c "DROP DATABASE shop WITH (FORCE);"
    $C psql -U postgres -d postgres -lqt | cut -d'|' -f1 | grep -qw shop || echo "базы shop больше нет"
}

part2() {
    echo "=== 4. Восстановление: pg_restore из custom-дампа ==="
    $C psql -U postgres -d postgres -c "CREATE DATABASE shop;"
    $C pg_restore -U postgres -d shop -v /backup/shop.dump 2>&1 | tail -3

    echo
    echo "=== 5. Данные после восстановления ==="
    $PSQL -c "SELECT client_id, fio, account, balance FROM clients ORDER BY client_id;"
}

case "${1:-all}" in
    1) part1 ;;
    2) part2 ;;
    *) part1; echo; part2 ;;
esac
