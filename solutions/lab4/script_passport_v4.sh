#!/bin/bash

REPORT_FILE="${1:-PASSPORT/inventory.txt}"

# =========================
# ФУНКЦИИ
# =========================

check_privileges() {
    if [ "$(id -u)" -eq 0 ]; then
        return 0
    fi

    if ! sudo -v &>/dev/null; then
        echo "Для запуска скрипта необходимы права root или sudo."
        exit 1
    fi
}

check_tool() {
    if [ -z "$(which lastlog2)" ]; then
        echo "Установите пакет lastlog2"
        exit 1
    fi
}

die() {
    echo "$1"
    exit 1
}

write_section() {
    echo "$1" >> "$REPORT_FILE"
    cat "$2" >> "$REPORT_FILE"
    echo "" >> "$REPORT_FILE"
}

log_run() {
    echo "Скрипт был запущен: $(date). Версия файла репорта - v4." >> PASSPORT/log/report.log
}

usage() {
    echo 'Скрипт собирает отчёт о системе по этапам: сбор данных, формирование отчёта, логирование.'
    echo 'В параметрах введите имя файла, куда должен сохраниться отчёт.'
}

cleanup() {
    find PASSPORT -name '*.tmp' -delete
}

# =========================
# ПРОВЕРКИ
# =========================

if [ "$1" == "-h" ]; then
    usage
    exit 0
fi

check_privileges
check_tool

mkdir -p PASSPORT/log PASSPORT/tmp
mkdir -p "$(dirname "$REPORT_FILE")"

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# =========================
# СБОР СЫРЫХ ДАННЫХ
# =========================

date > PASSPORT/tmp/info.tmp
hostname > PASSPORT/tmp/host.tmp
who > PASSPORT/tmp/users.tmp
whoami > PASSPORT/tmp/user.tmp
pwd > PASSPORT/tmp/catalog.tmp
ls > PASSPORT/tmp/files.tmp
uname -svm > PASSPORT/tmp/yadro.tmp
cat /etc/os-release > PASSPORT/tmp/os.tmp
lscpu -e=MODELNAME > PASSPORT/tmp/cpu.tmp
lscpu -e=MHZ >> PASSPORT/tmp/cpu.tmp
nproc > PASSPORT/tmp/logicalnum.tmp
lscpu -C > PASSPORT/tmp/cache.tmp
free -h > PASSPORT/tmp/memory.tmp

sudo dmidecode -t baseboard | grep -E 'Manufacturer:|Product Name:|Version:' > PASSPORT/tmp/motherplate.tmp
sudo dmidecode -t bios | grep -E 'Version:|Release Date:' > PASSPORT/tmp/bios.tmp

lspci > PASSPORT/tmp/pci.tmp

# =========================
# ПОЛЬЗОВАТЕЛИ
# =========================

getent passwd | awk -F: '$3 == 0 || $3 >= 1000 {print $1 ":" $3}' > PASSPORT/tmp/userlist.tmp

> PASSPORT/tmp/inventory_users.tmp

while IFS=: read -r username uid; do

    echo "Имя: $username" >> PASSPORT/tmp/inventory_users.tmp
    echo "UID: $uid" >> PASSPORT/tmp/inventory_users.tmp
    echo "Группы: $(id -nG "$username")" >> PASSPORT/tmp/inventory_users.tmp

    echo "Последняя смена пароля:" >> PASSPORT/tmp/inventory_users.tmp
    sudo chage -l "$username" | grep "Last password change" >> PASSPORT/tmp/inventory_users.tmp

    echo "Последний вход:" >> PASSPORT/tmp/inventory_users.tmp
    sudo lastlog2 -u "$username" >> PASSPORT/tmp/inventory_users.tmp

    echo "" >> PASSPORT/tmp/inventory_users.tmp

done < PASSPORT/tmp/userlist.tmp

# =========================
# ПАРАМЕТРЫ SSH
# =========================

sudo sshd -T | grep -E '^(permitrootlogin|port|logingracetime|maxauthtries|passwordauthentication|pubkeyauthentication)' > PASSPORT/tmp/sshd.tmp

grep -RiE '^[[:space:]]*(PermitRootLogin|Port|LoginGraceTime|MaxAuthTries|PasswordAuthentication|PubkeyAuthentication)' /etc/ssh/sshd_config /etc/ssh/sshd_config.d >> PASSPORT/tmp/sshd_config.tmp 2>/dev/null

# =========================
# ТОП-5 ПРОЦЕССОВ
# =========================

ps -eo pid,ppid,user,%mem,args --sort=-%mem | head -n 6 > PASSPORT/tmp/top_processes.tmp

# =========================
# ПОДОЗРИТЕЛЬНЫЕ УЧЁТНЫЕ ЗАПИСИ
# =========================

echo "Пользователи с пустым паролем:" > PASSPORT/tmp/suspicious_users.tmp

sudo awk -F: '$2 == "" {print $1}' /etc/shadow >> PASSPORT/tmp/suspicious_users.tmp

echo "" >> PASSPORT/tmp/suspicious_users.tmp
echo "Пользователи с UID 0, кроме root:" >> PASSPORT/tmp/suspicious_users.tmp

getent passwd | awk -F: '$3 == 0 && $1 != "root" {print $1}' >> PASSPORT/tmp/suspicious_users.tmp

# =========================
# ФАЙЛЫ С SUID
# =========================

find /usr/bin /usr/sbin -type f -perm -4000 -print > PASSPORT/tmp/suid_files.tmp

# =========================
# ДИСКИ
# =========================

> PASSPORT/tmp/disks.tmp

while read -r name size model; do

    sector=$(sudo blockdev --getss "/dev/$name")
    sectors=$(sudo blockdev --getsz "/dev/$name")

    echo "Имя: $name" >> PASSPORT/tmp/disks.tmp
    echo "Объём: $size" >> PASSPORT/tmp/disks.tmp
    echo "Размер сектора: $sector" >> PASSPORT/tmp/disks.tmp
    echo "Количество секторов: $sectors" >> PASSPORT/tmp/disks.tmp
    echo "Модель: ${model:--}" >> PASSPORT/tmp/disks.tmp
    echo "" >> PASSPORT/tmp/disks.tmp

done < <(LC_ALL=C lsblk -dn -e7,11 -o NAME,SIZE,MODEL)

# =========================
# РАЗДЕЛЫ
# =========================

> PASSPORT/tmp/partitions.tmp

while read -r name type; do

    if [ "$type" = "part" ]; then

        parent=$(lsblk -no PKNAME "$name")
        size=$(lsblk -no SIZE "$name")
        table=$(sudo blkid -s PTTYPE -o value "/dev/$parent")
        partuuid=$(sudo blkid -s PARTUUID -o value "$name")

        echo "Имя: $name" >> PASSPORT/tmp/partitions.tmp
        echo "Родительский диск: ${parent:--}" >> PASSPORT/tmp/partitions.tmp
        echo "Размер: ${size:--}" >> PASSPORT/tmp/partitions.tmp
        echo "Тип таблицы разделов: ${table:--}" >> PASSPORT/tmp/partitions.tmp
        echo "PARTUUID: ${partuuid:--}" >> PASSPORT/tmp/partitions.tmp
        echo "" >> PASSPORT/tmp/partitions.tmp

    fi

done < <(LC_ALL=C lsblk -nrpo NAME,TYPE)

# =========================
# ФАЙЛОВЫЕ СИСТЕМЫ
# =========================

> PASSPORT/tmp/filesystems.tmp

while read -r name; do

    type=$(lsblk -no FSTYPE "$name")

    if [ -n "$type" ]; then

        uuid=$(sudo blkid -s UUID -o value "$name")
        label=$(sudo blkid -s LABEL -o value "$name")

        info=$(df -hT "$name" 2>/dev/null | awk 'NR==2 {print $3, $4, $6}')

        if [ -n "$info" ]; then
          read -r size used percent <<< "$info"
        else
          size=$(lsblk -no SIZE "$name")
          used="—"
          percent="—"
        fi

        echo "Устройство: $name" >> PASSPORT/tmp/filesystems.tmp
        echo "Тип: $type" >> PASSPORT/tmp/filesystems.tmp
        echo "UUID: ${uuid:--}" >> PASSPORT/tmp/filesystems.tmp
        echo "Метка: ${label:--}" >> PASSPORT/tmp/filesystems.tmp
        echo "Размер: ${size:--}" >> PASSPORT/tmp/filesystems.tmp
        echo "Занято: ${used:--}" >> PASSPORT/tmp/filesystems.tmp
        echo "Использование: ${percent:--}" >> PASSPORT/tmp/filesystems.tmp
        echo "" >> PASSPORT/tmp/filesystems.tmp

    fi

done < <(LC_ALL=C lsblk -nrpo NAME)

# =========================
# ТОЧКИ МОНТИРОВАНИЯ
# =========================

> PASSPORT/tmp/mounts.tmp

echo "Смонтированные файловые системы:" >> PASSPORT/tmp/mounts.tmp

while read -r source target type options; do

    case "$source" in
        /dev/*)
            echo "Источник: $source" >> PASSPORT/tmp/mounts.tmp
            echo "Точка монтирования: $target" >> PASSPORT/tmp/mounts.tmp
            echo "Тип: $type" >> PASSPORT/tmp/mounts.tmp
            echo "Опции: $options" >> PASSPORT/tmp/mounts.tmp
            echo "" >> PASSPORT/tmp/mounts.tmp
            ;;
    esac

done < <(LC_ALL=C findmnt -rn -o SOURCE,TARGET,FSTYPE,OPTIONS)

echo "Несмонтированные записи из fstab:" >> PASSPORT/tmp/mounts.tmp

while read -r source target; do

    if ! findmnt -rn -M "$target" > /dev/null 2>&1; then
        echo "$source -> $target (не смонтирована)" >> PASSPORT/tmp/mounts.tmp
    fi

done < <(LC_ALL=C findmnt --fstab -rn -o SOURCE,TARGET)

# =========================
# LVM
# =========================

> PASSPORT/tmp/lvm.tmp

if sudo pvs > /dev/null 2>&1; then

    pvs_info=$(sudo pvs --noheadings --separator '|' -o pv_name,pv_size,pv_free,vg_name 2>/dev/null)
    vgs_info=$(sudo vgs --noheadings --separator '|' -o vg_name,vg_size,vg_free 2>/dev/null)
    lvs_info=$(sudo lvs -a --noheadings --separator '|' -o lv_name,vg_name,lv_size,segtype -o+devices 2>/dev/null)

    if [ -n "$pvs_info" ] || [ -n "$vgs_info" ] || [ -n "$lvs_info" ]; then

        echo "Физические тома:" >> PASSPORT/tmp/lvm.tmp
        echo "$pvs_info" >> PASSPORT/tmp/lvm.tmp

        echo "" >> PASSPORT/tmp/lvm.tmp
        echo "Группы томов:" >> PASSPORT/tmp/lvm.tmp
        echo "$vgs_info" >> PASSPORT/tmp/lvm.tmp

        echo "" >> PASSPORT/tmp/lvm.tmp
        echo "Логические тома:" >> PASSPORT/tmp/lvm.tmp
        echo "$lvs_info" >> PASSPORT/tmp/lvm.tmp

    else
        echo "LVM не используется" >> PASSPORT/tmp/lvm.tmp
    fi

else
    echo "LVM не используется" >> PASSPORT/tmp/lvm.tmp
fi
# =========================
# ФОРМИРОВАНИЕ ОТЧЁТА
# =========================

> "$REPORT_FILE"

write_section '===ИНФОРМАЦИЯ О ДАТЕ===' PASSPORT/tmp/info.tmp
write_section '===ИНФОРМАЦИЯ О ХОСТЕ===' PASSPORT/tmp/host.tmp
write_section '===ИНФОРМАЦИЯ О ПОЛЬЗОВАТЕЛЯХ, ВОШЕДШИХ В СИСТЕМУ===' PASSPORT/tmp/users.tmp
write_section '===ИНФОРМАЦИЯ О ПОЛЬЗОВАТЕЛЕ===' PASSPORT/tmp/user.tmp
write_section '===ИНФОРМАЦИЯ О КАТАЛОГЕ===' PASSPORT/tmp/catalog.tmp
write_section '===ИНФОРМАЦИЯ О ФАЙЛАХ===' PASSPORT/tmp/files.tmp
write_section '===ИНФОРМАЦИЯ О ЯДРЕ===' PASSPORT/tmp/yadro.tmp
write_section '===ИНФОРМАЦИЯ ОБ ОПЕРАЦИОННОЙ СИСТЕМЕ===' PASSPORT/tmp/os.tmp
write_section '===ИНФОРМАЦИЯ О ПРОЦЕССОРЕ===' PASSPORT/tmp/cpu.tmp
write_section '===КОЛИЧЕСТВО ЛОГИЧЕСКИХ ЯДЕР ПРОЦЕССОРА===' PASSPORT/tmp/logicalnum.tmp
write_section '===РАЗМЕРЫ КЭША ПРОЦЕССОРА ВСЕХ УРОВНЕЙ===' PASSPORT/tmp/cache.tmp
write_section '===ОБЪЁМ ФИЗИЧЕСКОЙ ПАМЯТИ===' PASSPORT/tmp/memory.tmp
write_section '===ИНФОРМАЦИЯ О МАТЕРИНСКОЙ ПЛАТЕ===' PASSPORT/tmp/motherplate.tmp
write_section '===ИНФОРМАЦИЯ О BIOS===' PASSPORT/tmp/bios.tmp
write_section '===ИНФОРМАЦИЯ ОБ УСТРОЙСТВАХ, ПОДКЛЮЧЕННЫХ К PCI===' PASSPORT/tmp/pci.tmp

write_section '===ПОЛЬЗОВАТЕЛИ===' PASSPORT/tmp/inventory_users.tmp
write_section '===ПАРАМЕТРЫ SSHD: ЭФФЕКТИВНЫЕ ЗНАЧЕНИЯ===' PASSPORT/tmp/sshd.tmp
write_section '===ЯВНО ПРОПИСАННЫЕ ПАРАМЕТРЫ SSHD===' PASSPORT/tmp/sshd_config.tmp
write_section '===ТОП-5 ПРОЦЕССОВ ПО ПОТРЕБЛЕНИЮ ПАМЯТИ===' PASSPORT/tmp/top_processes.tmp
write_section '===ПОДОЗРИТЕЛЬНЫЕ УЧЁТНЫЕ ЗАПИСИ===' PASSPORT/tmp/suspicious_users.tmp
write_section '===ФАЙЛЫ С SUID===' PASSPORT/tmp/suid_files.tmp

write_section '===ДИСКИ===' PASSPORT/tmp/disks.tmp
write_section '===РАЗДЕЛЫ===' PASSPORT/tmp/partitions.tmp
write_section '===ФАЙЛОВЫЕ СИСТЕМЫ===' PASSPORT/tmp/filesystems.tmp
write_section '===ТОЧКИ МОНТИРОВАНИЯ===' PASSPORT/tmp/mounts.tmp
write_section '===LVM===' PASSPORT/tmp/lvm.tmp

# =========================
# ЛОГИРОВАНИЕ
# =========================

log_run
cleanup
