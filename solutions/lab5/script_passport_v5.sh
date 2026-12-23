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
    echo "$1" >> "$REPORT_FILE" || die "Не удалось открыть файл отчёта"
    cat "$2" >> "$REPORT_FILE" || die "Не удалось открыть файл отчёта"
    echo "" >> "$REPORT_FILE" || die "Не удалось открыть файл отчёта"
}

log_run() {
    echo "Скрипт был запущен: $(date). Версия файла репорта - v5." >> PASSPORT/log/report.log
}

usage() {
    echo 'Скрипт собирает отчёт о системе по этапам: сбор данных, формирование отчёта, логирование.'
    echo 'В параметрах введите имя файла, куда должен сохраниться отчёт.'
}

cleanup() {
    rm -rf -- "$TMP_DIR"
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

mkdir -p PASSPORT/log PASSPORT/tmp || die "Не удалось создать рабочие каталоги"
mkdir -p "$(dirname "$REPORT_FILE")" || die "Не удалось создать каталог отчёта"
TMP_DIR=$(mktemp -d PASSPORT/tmp/run.XXXXXXXX) || die "Не удалось создать временный каталог"

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# =========================
# СБОР СЫРЫХ ДАННЫХ
# =========================

date > "$TMP_DIR/info.tmp"
hostname > "$TMP_DIR/host.tmp"
who > "$TMP_DIR/users.tmp"
whoami > "$TMP_DIR/user.tmp"
pwd > "$TMP_DIR/catalog.tmp"
ls > "$TMP_DIR/files.tmp"
uname -svm > "$TMP_DIR/yadro.tmp"
cat /etc/os-release > "$TMP_DIR/os.tmp"
lscpu -e=MODELNAME > "$TMP_DIR/cpu.tmp"
lscpu -e=MHZ >> "$TMP_DIR/cpu.tmp"
nproc > "$TMP_DIR/logicalnum.tmp"
lscpu -C > "$TMP_DIR/cache.tmp"
free -h > "$TMP_DIR/memory.tmp"

sudo dmidecode -t baseboard | grep -E 'Manufacturer:|Product Name:|Version:' > "$TMP_DIR/motherplate.tmp"
sudo dmidecode -t bios | grep -E 'Version:|Release Date:' > "$TMP_DIR/bios.tmp"

lspci > "$TMP_DIR/pci.tmp"

# =========================
# ПОЛЬЗОВАТЕЛИ
# =========================

getent passwd | awk -F: '$3 == 0 || $3 >= 1000 {print $1 ":" $3}' > "$TMP_DIR/userlist.tmp"

> "$TMP_DIR/inventory_users.tmp"

while IFS=: read -r username uid; do

    echo "Имя: $username" >> "$TMP_DIR/inventory_users.tmp"
    echo "UID: $uid" >> "$TMP_DIR/inventory_users.tmp"
    echo "Группы: $(id -nG "$username")" >> "$TMP_DIR/inventory_users.tmp"

    echo "Последняя смена пароля:" >> "$TMP_DIR/inventory_users.tmp"
    sudo chage -l "$username" | grep "Last password change" >> "$TMP_DIR/inventory_users.tmp"

    echo "Последний вход:" >> "$TMP_DIR/inventory_users.tmp"
    sudo lastlog2 -u "$username" >> "$TMP_DIR/inventory_users.tmp"

    echo "" >> "$TMP_DIR/inventory_users.tmp"

done < "$TMP_DIR/userlist.tmp"

# =========================
# ПАРАМЕТРЫ SSH
# =========================

sudo sshd -T | grep -E '^(permitrootlogin|port|logingracetime|maxauthtries|passwordauthentication|pubkeyauthentication)' > "$TMP_DIR/sshd.tmp"

grep -RiE '^[[:space:]]*(PermitRootLogin|Port|LoginGraceTime|MaxAuthTries|PasswordAuthentication|PubkeyAuthentication)' /etc/ssh/sshd_config /etc/ssh/sshd_config.d >> "$TMP_DIR/sshd_config.tmp" 2>/dev/null

# =========================
# ТОП-5 ПРОЦЕССОВ
# =========================

ps -eo pid,ppid,user,%mem,args --sort=-%mem | head -n 6 > "$TMP_DIR/top_processes.tmp"

# =========================
# ПОДОЗРИТЕЛЬНЫЕ УЧЁТНЫЕ ЗАПИСИ
# =========================

echo "Пользователи с пустым паролем:" > "$TMP_DIR/suspicious_users.tmp"

sudo awk -F: '$2 == "" {print $1}' /etc/shadow >> "$TMP_DIR/suspicious_users.tmp"

echo "" >> "$TMP_DIR/suspicious_users.tmp"
echo "Пользователи с UID 0, кроме root:" >> "$TMP_DIR/suspicious_users.tmp"

getent passwd | awk -F: '$3 == 0 && $1 != "root" {print $1}' >> "$TMP_DIR/suspicious_users.tmp"

# =========================
# ФАЙЛЫ С SUID
# =========================

find /usr/bin /usr/sbin -type f -perm -4000 -print > "$TMP_DIR/suid_files.tmp"

# =========================
# ДИСКИ
# =========================

> "$TMP_DIR/disks.tmp"

while read -r name size model; do

    sector=$(sudo blockdev --getss "/dev/$name")
    sectors=$(sudo blockdev --getsz "/dev/$name")

    echo "Имя: $name" >> "$TMP_DIR/disks.tmp"
    echo "Объём: $size" >> "$TMP_DIR/disks.tmp"
    echo "Размер сектора: $sector" >> "$TMP_DIR/disks.tmp"
    echo "Количество секторов: $sectors" >> "$TMP_DIR/disks.tmp"
    echo "Модель: ${model:--}" >> "$TMP_DIR/disks.tmp"
    echo "" >> "$TMP_DIR/disks.tmp"

done < <(LC_ALL=C lsblk -dn -e7,11 -o NAME,SIZE,MODEL)

# =========================
# РАЗДЕЛЫ
# =========================

> "$TMP_DIR/partitions.tmp"

while read -r name type; do

    if [ "$type" = "part" ]; then

        parent=$(lsblk -no PKNAME "$name")
        size=$(lsblk -no SIZE "$name")
        table=$(sudo blkid -s PTTYPE -o value "/dev/$parent")
        partuuid=$(sudo blkid -s PARTUUID -o value "$name")

        echo "Имя: $name" >> "$TMP_DIR/partitions.tmp"
        echo "Родительский диск: ${parent:--}" >> "$TMP_DIR/partitions.tmp"
        echo "Размер: ${size:--}" >> "$TMP_DIR/partitions.tmp"
        echo "Тип таблицы разделов: ${table:--}" >> "$TMP_DIR/partitions.tmp"
        echo "PARTUUID: ${partuuid:--}" >> "$TMP_DIR/partitions.tmp"
        echo "" >> "$TMP_DIR/partitions.tmp"

    fi

done < <(LC_ALL=C lsblk -nrpo NAME,TYPE)

# =========================
# ФАЙЛОВЫЕ СИСТЕМЫ
# =========================

> "$TMP_DIR/filesystems.tmp"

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

        echo "Устройство: $name" >> "$TMP_DIR/filesystems.tmp"
        echo "Тип: $type" >> "$TMP_DIR/filesystems.tmp"
        echo "UUID: ${uuid:--}" >> "$TMP_DIR/filesystems.tmp"
        echo "Метка: ${label:--}" >> "$TMP_DIR/filesystems.tmp"
        echo "Размер: ${size:--}" >> "$TMP_DIR/filesystems.tmp"
        echo "Занято: ${used:--}" >> "$TMP_DIR/filesystems.tmp"
        echo "Использование: ${percent:--}" >> "$TMP_DIR/filesystems.tmp"
        echo "" >> "$TMP_DIR/filesystems.tmp"

    fi

done < <(LC_ALL=C lsblk -nrpo NAME)

# =========================
# ТОЧКИ МОНТИРОВАНИЯ
# =========================

> "$TMP_DIR/mounts.tmp"

echo "Смонтированные файловые системы:" >> "$TMP_DIR/mounts.tmp"

while read -r source target type options; do

    case "$source" in
        /dev/*)
            echo "Источник: $source" >> "$TMP_DIR/mounts.tmp"
            echo "Точка монтирования: $target" >> "$TMP_DIR/mounts.tmp"
            echo "Тип: $type" >> "$TMP_DIR/mounts.tmp"
            echo "Опции: $options" >> "$TMP_DIR/mounts.tmp"
            echo "" >> "$TMP_DIR/mounts.tmp"
            ;;
    esac

done < <(LC_ALL=C findmnt -rn -o SOURCE,TARGET,FSTYPE,OPTIONS)

echo "Несмонтированные записи из fstab:" >> "$TMP_DIR/mounts.tmp"

while read -r source target; do

    if ! findmnt -rn -M "$target" > /dev/null 2>&1; then
        echo "$source -> $target (не смонтирована)" >> "$TMP_DIR/mounts.tmp"
    fi

done < <(LC_ALL=C findmnt --fstab -rn -o SOURCE,TARGET)

# =========================
# LVM
# =========================

> "$TMP_DIR/lvm.tmp"

if sudo pvs > /dev/null 2>&1; then

    pvs_info=$(sudo pvs --noheadings --separator '|' -o pv_name,pv_size,pv_free,vg_name 2>/dev/null)
    vgs_info=$(sudo vgs --noheadings --separator '|' -o vg_name,vg_size,vg_free 2>/dev/null)
    lvs_info=$(sudo lvs -a --noheadings --separator '|' -o lv_name,vg_name,lv_size,segtype -o+devices 2>/dev/null)

    if [ -n "$pvs_info" ] || [ -n "$vgs_info" ] || [ -n "$lvs_info" ]; then

        echo "Физические тома:" >> "$TMP_DIR/lvm.tmp"
        echo "$pvs_info" >> "$TMP_DIR/lvm.tmp"

        echo "" >> "$TMP_DIR/lvm.tmp"
        echo "Группы томов:" >> "$TMP_DIR/lvm.tmp"
        echo "$vgs_info" >> "$TMP_DIR/lvm.tmp"

        echo "" >> "$TMP_DIR/lvm.tmp"
        echo "Логические тома:" >> "$TMP_DIR/lvm.tmp"
        echo "$lvs_info" >> "$TMP_DIR/lvm.tmp"

    else
        echo "LVM не используется" >> "$TMP_DIR/lvm.tmp"
    fi

else
    echo "LVM не используется" >> "$TMP_DIR/lvm.tmp"
fi
# =========================
# DOCKER
# =========================

{
    if ! command -v docker > /dev/null 2>&1; then
        echo "Docker не установлен"
    elif ! systemctl is-active --quiet docker; then
        echo "Docker установлен, служба не запущена"
    else
        if client_version=$(sudo docker version --format '{{.Client.Version}}'); then
            printf 'Версия клиента: %s\n' "$client_version"
        else
            echo "Не удалось получить версию клиента Docker"
        fi
        if server_version=$(sudo docker version --format '{{.Server.Version}}'); then
            printf 'Версия сервера: %s\n' "$server_version"
        else
            echo "Не удалось получить версию сервера Docker"
        fi

        printf '\nОбразы Docker:\n'
        if images=$(sudo docker images --format '{{.Repository}}\t{{.Tag}}\t{{.ID}}\t{{.Size}}'); then
            if [ -n "$images" ]; then
                printf 'Репозиторий\tТег\tID\tРазмер\n%s\n' "$images"
            else
                echo "Образов нет"
            fi
        else
            echo "Не удалось получить список образов"
        fi

        printf '\nЗапущенные контейнеры Docker:\n'
        if containers=$(sudo docker ps --format '{{.ID}}\t{{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'); then
            if [ -n "$containers" ]; then
                printf 'ID\tИмя\tОбраз\tСтатус\tПорты\n%s\n' "$containers"
            else
                echo "Запущенных контейнеров нет"
            fi
        else
            echo "Не удалось получить список запущенных контейнеров"
        fi
    fi
} > "$TMP_DIR/docker.tmp"


# =========================
# ФОРМИРОВАНИЕ ОТЧЁТА
# =========================

> "$REPORT_FILE" || die "Не удалось открыть файл отчёта"

write_section '===ИНФОРМАЦИЯ О ДАТЕ===' "$TMP_DIR/info.tmp"
write_section '===ИНФОРМАЦИЯ О ХОСТЕ===' "$TMP_DIR/host.tmp"
write_section '===ИНФОРМАЦИЯ О ПОЛЬЗОВАТЕЛЯХ, ВОШЕДШИХ В СИСТЕМУ===' "$TMP_DIR/users.tmp"
write_section '===ИНФОРМАЦИЯ О ПОЛЬЗОВАТЕЛЕ===' "$TMP_DIR/user.tmp"
write_section '===ИНФОРМАЦИЯ О КАТАЛОГЕ===' "$TMP_DIR/catalog.tmp"
write_section '===ИНФОРМАЦИЯ О ФАЙЛАХ===' "$TMP_DIR/files.tmp"
write_section '===ИНФОРМАЦИЯ О ЯДРЕ===' "$TMP_DIR/yadro.tmp"
write_section '===ИНФОРМАЦИЯ ОБ ОПЕРАЦИОННОЙ СИСТЕМЕ===' "$TMP_DIR/os.tmp"
write_section '===ИНФОРМАЦИЯ О ПРОЦЕССОРЕ===' "$TMP_DIR/cpu.tmp"
write_section '===КОЛИЧЕСТВО ЛОГИЧЕСКИХ ЯДЕР ПРОЦЕССОРА===' "$TMP_DIR/logicalnum.tmp"
write_section '===РАЗМЕРЫ КЭША ПРОЦЕССОРА ВСЕХ УРОВНЕЙ===' "$TMP_DIR/cache.tmp"
write_section '===ОБЪЁМ ФИЗИЧЕСКОЙ ПАМЯТИ===' "$TMP_DIR/memory.tmp"
write_section '===ИНФОРМАЦИЯ О МАТЕРИНСКОЙ ПЛАТЕ===' "$TMP_DIR/motherplate.tmp"
write_section '===ИНФОРМАЦИЯ О BIOS===' "$TMP_DIR/bios.tmp"
write_section '===ИНФОРМАЦИЯ ОБ УСТРОЙСТВАХ, ПОДКЛЮЧЕННЫХ К PCI===' "$TMP_DIR/pci.tmp"

write_section '===ПОЛЬЗОВАТЕЛИ===' "$TMP_DIR/inventory_users.tmp"
write_section '===ПАРАМЕТРЫ SSHD: ЭФФЕКТИВНЫЕ ЗНАЧЕНИЯ===' "$TMP_DIR/sshd.tmp"
write_section '===ЯВНО ПРОПИСАННЫЕ ПАРАМЕТРЫ SSHD===' "$TMP_DIR/sshd_config.tmp"
write_section '===ТОП-5 ПРОЦЕССОВ ПО ПОТРЕБЛЕНИЮ ПАМЯТИ===' "$TMP_DIR/top_processes.tmp"
write_section '===ПОДОЗРИТЕЛЬНЫЕ УЧЁТНЫЕ ЗАПИСИ===' "$TMP_DIR/suspicious_users.tmp"
write_section '===ФАЙЛЫ С SUID===' "$TMP_DIR/suid_files.tmp"

write_section '===ДИСКИ===' "$TMP_DIR/disks.tmp"
write_section '===РАЗДЕЛЫ===' "$TMP_DIR/partitions.tmp"
write_section '===ФАЙЛОВЫЕ СИСТЕМЫ===' "$TMP_DIR/filesystems.tmp"
write_section '===ТОЧКИ МОНТИРОВАНИЯ===' "$TMP_DIR/mounts.tmp"
write_section '===LVM===' "$TMP_DIR/lvm.tmp"
write_section '===Docker===' "$TMP_DIR/docker.tmp"

# =========================
# ЛОГИРОВАНИЕ
# =========================

log_run
