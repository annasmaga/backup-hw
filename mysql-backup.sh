#!/usr/bin/env bash
# MySQL: полный бэкап (mysqldump) + инкрементный бэкап (бинарный лог)
# и восстановление на момент времени (point-in-time recovery).
#
# Запуск: bash mysql-backup.sh      — весь сценарий целиком
#         bash mysql-backup.sh 1    — полный бэкап и новые данные после него
#         bash mysql-backup.sh 2    — авария и инкрементный бэкап
#         bash mysql-backup.sh 3    — восстановление на момент до аварии
set -e
# Git Bash на Windows иначе превращает /backup в C:/Program Files/Git/backup
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'
C="docker exec -i mysql-backup-demo"
MY="$C mysql -uroot -proot --default-character-set=utf8mb4"
Q() { $MY --table -e "$1" shop 2>/dev/null; }
SHOW() { Q "SELECT payment_id AS \`ID\`, client AS \`Клиент\`, amount AS \`Сумма\` FROM payments ORDER BY payment_id;"; }

part1() {
    echo "=== 1. Состояние базы на момент полного бэкапа ==="
    SHOW

    echo "=== 2. ПОЛНЫЙ бэкап: mysqldump --single-transaction --flush-logs --source-data=2 ==="
    $C mysqldump -uroot -proot --databases shop \
        --single-transaction --flush-logs --source-data=2 --default-character-set=utf8mb4 \
        > backup/mysql-full.sql 2>/dev/null
    ls -lh backup/mysql-full.sql
    echo "Позиция бинарного лога, с которой начинается инкремент:"
    grep -m1 "CHANGE MASTER" backup/mysql-full.sql
    grep -m1 -o "MASTER_LOG_FILE='[^']*'" backup/mysql-full.sql | cut -d"'" -f2 > backup/binlog-name.txt
    grep -m1 -o "MASTER_LOG_POS=[0-9]*"   backup/mysql-full.sql | cut -d= -f2 > backup/start-pos.txt

    echo
    echo "=== 3. После бэкапа появились новые платежи ==="
    $MY -e "INSERT INTO payments (client, amount) VALUES ('Орлова Е. Д.', 5400.00), ('Новиков А. А.', 22750.30);" shop 2>/dev/null
    SHOW
}

# список файлов бинлога от того, что записан в полном бэкапе, до текущего:
# за время работы лог мог ротироваться несколько раз, нужны все файлы подряд
binlog_range() {
    local first=$1 last=$2 prefix n1 n2 i
    prefix=${first%.*}
    n1=$((10#${first##*.})); n2=$((10#${last##*.}))
    for i in $(seq "$n1" "$n2"); do printf "%s.%06d\n" "$prefix" "$i"; done
}

part2() {
    # позиция и файл ДО ошибочной операции — до этого момента и будем восстанавливать
    STATUS=$($C mysql -uroot -proot -N -B -e "SHOW MASTER STATUS;" 2>/dev/null)
    echo "$STATUS" | awk '{print $1}' > backup/cur-binlog.txt
    echo "$STATUS" | awk '{print $2}' > backup/pos.txt
    POS=$(cat backup/pos.txt); CUR=$(cat backup/cur-binlog.txt); FIRST=$(cat backup/binlog-name.txt)
    echo "=== 4. Авария: ошибочный DELETE удалил все платежи ==="
    echo "Позиция в бинлоге перед ошибочной операцией: $CUR : $POS"
    $MY -e "DELETE FROM payments;" shop 2>/dev/null
    Q "SELECT count(*) AS \`Осталось строк\` FROM payments;"

    echo
    echo "=== 5. ИНКРЕМЕНТНЫЙ бэкап: сохраняем бинарные логи ==="
    $C mysqladmin -uroot -proot flush-logs 2>/dev/null
    for f in $(binlog_range "$FIRST" "$CUR"); do
        $C cp "/var/lib/mysql/$f" "/backup/$f"
    done
    ls -lh backup/mysql-bin.*
    echo "Что записано в инкременте:"
    $C sh -c "mysqlbinlog --base64-output=DECODE-ROWS -v /backup/$CUR" 2>/dev/null |
        grep -E "^### (INSERT|DELETE)" | head -8
}

part3() {
    POS=$(cat backup/pos.txt); CUR=$(cat backup/cur-binlog.txt)
    FIRST=$(cat backup/binlog-name.txt); START=$(cat backup/start-pos.txt)
    FILES=$(binlog_range "$FIRST" "$CUR" | sed 's|^|/backup/|' | tr '\n' ' ')
    echo "=== 6. Восстановление: полный бэкап + накат бинлога до позиции $POS ==="
    $MY -e "DROP DATABASE shop;" 2>/dev/null
    $C sh -c "mysql -uroot -proot --default-character-set=utf8mb4 < /backup/mysql-full.sql" 2>/dev/null
    echo "   6.1 после полного бэкапа — данные на вчерашний вечер:"
    Q "SELECT count(*) AS \`Строк\` FROM payments;"
    $C sh -c "mysqlbinlog --start-position=$START --stop-position=$POS --database=shop $FILES | mysql -uroot -proot" 2>/dev/null
    echo "   6.2 после наката инкремента — состояние за секунду до ошибочного DELETE:"
    SHOW
}

case "${1:-all}" in
    1) part1 ;;
    2) part2 ;;
    3) part3 ;;
    *) part1; echo; part2; echo; part3 ;;
esac
