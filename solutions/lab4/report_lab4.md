# Практическая работа №4
# Выполнил: Паршаков Иван Владимирович, К3141
## Подсистема хранения Linux: диски, файловые системы, LVM

# Часть 1. Подключение диска и монтирование файловой системы

### 1. Определение имени нового диска, его объёма и параметров секторов

Выполнена команда:

```bash
lsblk
```

Результат:

```text
NAME   MAJ:MIN RM  SIZE RO TYPE MOUNTPOINTS
sda      8:0    0   20G  0 disk
├─sda1   8:1    0 18,9G  0 part /
├─sda2   8:2    0    1K  0 part
└─sda5   8:5    0  1,1G  0 part [SWAP]
sdb      8:16   0    2G  0 disk
sr0     11:0    1 1024M  0 rom
```

Новый диск имеет имя `/dev/sdb`, его объём — 2 ГБ.

Для определения количества секторов и размера сектора выполнены команды:

```bash
sudo blockdev --getsz /dev/sdb
sudo blockdev --getss /dev/sdb
```

Результат:

```text
4194304
512
```

Количество секторов — 4 194 304, размер сектора — 512 байт.

### 2. Проверка свободного места на смонтированных файловых системах

Выполнена команда:

```bash
df -h
```

Результат:

```text
Файловая система  Размер Использовано Дост Использовано% Смонтировано в
udev                951M            0  951M            0% /dev
tmpfs               198M         1,3M  197M            1% /run
/dev/sda1            19G         6,7G   11G           39% /
tmpfs               987M          12K  987M            1% /dev/shm
tmpfs               5,0M            0  5,0M            0% /run/lock
tmpfs               1,0M            0  1,0M            0% /run/credentials/systemd-journald.service
tmpfs               987M          16K  987M            1% /tmp
tmpfs               198M         100K  198M            1% /run/user/1000
/dev/sdb1            974M         284K  906M            1% /mnt/disk1
```

Файловая система раздела `/dev/sdb1` смонтирована в `/mnt/disk1`. Её размер — 974 МБ, использовано 284 КБ, свободно 906 МБ.


# Часть 2. Получение информации и изменение параметров файловой системы

### 1. Определение устройства корневой файловой системы

Сначала определяется устройство, на котором находится корневая файловая система, с помощью команды `findmnt -no SOURCE /`. В данном случае используется `/dev/sda1`.

### 2. Получение параметров корневой файловой системы

Для просмотра параметров файловой системы выполнена команда:

```bash
sudo tune2fs -l /dev/sda1
```

Для вывода требуемых параметров использована фильтрация:

```bash
sudo tune2fs -l /dev/sda1 | grep -Ei 'magic number|filesystem state|inode count|block count|reserved block count|free blocks|free inodes|last write time|mount count'
```

Результат:

```text
Filesystem magic number:  0xEF53
Filesystem state:         clean
Inode count:              1240320
Block count:              4960256
Reserved block count:     248012
Free blocks:              3108313
Free inodes:              1080126
Last write time:          Tue Dec  8 12:04:54 2026
Mount count:              43
```

### 3. Получение информации об inode корневой файловой системы

Выполнена команда:

```bash
df -i /dev/sda1
```

Результат:

```text
Файловая система  Inodes  Использовано  Свободно  Использовано%  Смонтировано в
/dev/sda1         1240320 160170         1080150   13%            /
```

### 4. Изменение размера резерва для файловой системы нового раздела

Для файловой системы раздела `/dev/sdb1`, смонтированной в `/mnt/disk1`, проверено количество зарезервированных блоков:

```bash
sudo tune2fs -l /dev/sdb1 | grep 'Reserved block count'
```

Результат до изменения:

```text
Reserved block count: 131070
```

Резервируемая доля блоков изменена на 1%:

```bash
sudo tune2fs /dev/sdb1 -m 1
```

Результат выполнения:

```text
tune2fs 1.47.2 (1-Jan-2025)
Setting reserved blocks percentage to 1% (2621 blocks)
```

После изменения повторно проверено количество зарезервированных блоков:

```bash
sudo tune2fs -l /dev/sdb1 | grep 'Reserved block count'
```

Результат:

```text
Reserved block count: 2621
```



# Часть 3. Изменение размера раздела и файловой системы

### 1. Изменение размера раздела

Файловая система нового диска размонтируется. С помощью `fdisk` раздел удаляется и создаётся заново с тем же начальным сектором и до конца диска. При запросе об удалении сигнатуры файловой системы необходимо сохранить её, ответив `N`.

Размер раздела до изменения:

```bash
sudo fdisk -l /dev/sdb1
```

```text
Disk /dev/sdb1: 1 GiB, 1073741824 bytes, 2097152 sectors
Units: sectors of 1 * 512 = 512 bytes
Sector size (logical/physical): 512 bytes / 512 bytes
I/O size (minimum/optimal): 512 bytes / 512 bytes
```

### 2. Проверка и увеличение файловой системы

После изменения раздела файловая система проверяется командой `e2fsck -f`, затем увеличивается до доступного размера с помощью `resize2fs`.

Выполнена команда:

```bash
sudo resize2fs /dev/sdb1
```

Результат:

```text
resize2fs 1.47.2 (1-Jan-2025)
Resizing the filesystem on /dev/sdb1 to 524032 (4k) blocks.
The filesystem on /dev/sdb1 is now 524032 (4k) blocks long.
```

### 3. Проверка нового размера раздела

Повторно выполнена команда:

```bash
sudo fdisk -l /dev/sdb1
```

Результат:

```text
Disk /dev/sdb1: 2 GiB, 2146435072 bytes, 4192256 sectors
Units: sectors of 1 * 512 = 512 bytes
Sector size (logical/physical): 512 bytes / 512 bytes
I/O size (minimum/optimal): 512 bytes / 512 bytes
```



# Часть 4. Управление логическими томами LVM

### 1. Создание физических томов и групп томов

На семи дополнительных дисках созданы разделы типа Linux LVM. Разделы инициализированы как физические тома с помощью `pvcreate`.

Созданы три группы томов:
- `gr01` — на основе двух физических томов для линейного логического тома;
- `gr02` — на основе двух физических томов для чередующегося логического тома;
- `gr03` — на основе двух физических томов для зеркального логического тома.

### 2. Создание логических томов

В группах томов созданы логические тома:
- `gr01/lv_linear` — линейный том размером 3 ГБ;
- `gr02/lv_stripe` — чередующийся том с распределением данных по двум дискам;
- `gr03/lv_mirror` — зеркальный том RAID1 размером 1 ГБ.

На логических томах созданы файловые системы ext4, затем тома смонтированы в каталоги `/mnt/vol1`, `/mnt/vol2` и `/mnt/vol3`.

### 3. Проверка структуры LVM

Выполнена команда:

```bash
lsblk
```

Результат:

```text
NAME                       MAJ:MIN RM  SIZE RO TYPE MOUNTPOINTS
sda                          8:0    0   20G  0 disk
├─sda1                       8:1    0 18,9G  0 part /
├─sda2                       8:2    0    1K  0 part
└─sda5                       8:5    0  1,1G  0 part [SWAP]
sdb                          8:16   0    2G  0 disk
└─sdb1                       8:17   0    2G  0 part
sdc                          8:32   0    2G  0 disk
└─sdc1                       8:33   0    2G  0 part
  └─gr01-lv_linear          254:0    0    3G  0 lvm  /mnt/vol1
sdd                          8:48   0    2G  0 disk
└─sdd1                       8:49   0    2G  0 part
  └─gr01-lv_linear          254:0    0    3G  0 lvm  /mnt/vol1
sde                          8:64   0    2G  0 disk
└─sde1                       8:65   0    2G  0 part
  └─gr02-lv_stripe           254:1   0    4G  0 lvm  /mnt/vol2
sdf                          8:80   0    2G  0 disk
└─sdf1                       8:81   0    2G  0 part
  └─gr02-lv_stripe           254:1   0    4G  0 lvm  /mnt/vol2
sdg                          8:96   0    2G  0 disk
└─sdg1                       8:97   0    2G  0 part
  ├─gr03-lv_mirror_rmeta_0   254:2   0    4M  0 lvm
  │ └─gr03-lv_mirror         254:6   0    1G  0 lvm  /mnt/vol3
  ├─gr03-lv_mirror           254:6   0    1G  0 lvm  /mnt/vol3
  └─gr03-lv_mirror_rimage_0  254:3   0    1G  0 lvm
    └─gr03-lv_mirror         254:6   0    1G  0 lvm  /mnt/vol3
sdh                          8:112  0    2G  0 disk
└─sdh1                       8:113  0    2G  0 part
  ├─gr03-lv_mirror_rmeta_1   254:4   0    4M  0 lvm
  │ └─gr03-lv_mirror         254:6   0    1G  0 lvm  /mnt/vol3
  └─gr03-lv_mirror_rimage_1  254:5   0    1G  0 lvm
    └─gr03-lv_mirror         254:6   0    1G  0 lvm  /mnt/vol3
```

### 4. Проверка групп томов

Выполнена команда:

```bash
sudo vgs
```

Результат:

```text
VG    #PV #LV #SN Attr   VSize  VFree
gr01    2   1   0 wz--n- 3,99g 1016,00m
gr02    2   1   0 wz--n- 3,99g      0
gr03    2   1   0 wz--n- 3,99g 1,98g
```

### 5. Проверка логических томов

Выполнена команда:

```bash
sudo lvs
```

Результат:

```text
LV        VG    Attr       LSize Pool Origin Data% Meta% Move Log Cpy%Sync Convert
lv_linear gr01  -wi-ao---- 3,00g
lv_stripe gr02  -wi-ao---- 3,99g
lv_mirror gr03  rwi-aor--- 1,00g                       100,00
```

### 6. Расширение линейного логического тома

К группе томов `gr01` добавлен дополнительный физический том `/dev/sde1`. После этого логический том `lv_linear` расширен на 1 ГБ с помощью `lvextend -r`, одновременно увеличена файловая система.

После расширения выполнена команда:

```bash
lsblk
```

Фрагмент результата:

```text
sdc
└─sdc1
  └─gr01-lv_linear          254:1   0    4G  0 lvm
sde
└─sde1
  └─gr01-lv_linear          254:1   0    4G  0 lvm
```

Проверка размера логических томов:

```bash
sudo lvs
```

Результат:

```text
LV        VG    Attr       LSize Pool Origin Data% Meta% Move Log Cpy%Sync Convert
lv_linear gr01  -wi-ao---- 4,00g
lv_stripe gr02  -wi-ao---- 3,99g
lv_mirror gr03  rwi-aor--- 1,00g                       100,00
```

Проверка смонтированных файловых систем:

```bash
df -h
```

Результат:

```text
Файловая система              Размер Использовано Дост Использовано% Смонтировано в
udev                            949M            0 949M            0% /dev
tmpfs                           198M         1,4M 197M            1% /run
/dev/sda1                        19G         6,8G  12G           37% /
tmpfs                           987M          12K 987M            1% /dev/shm
tmpfs                           5,0M            0 5,0M            0% /run/lock
tmpfs                           1,0M            0 1,0M            0% /run/credentials/systemd-journald.service
/dev/mapper/gr01-lv_linear      3,9G         796K 3,7G            1% /mnt/vol1
/dev/mapper/gr02-lv_stripe      3,9G         1,1M 3,7G            1% /mnt/vol2
tmpfs                           987M          16K 987M            1% /tmp
tmpfs                           198M         100K 198M            1% /run/user/1000
/dev/mapper/gr03-lv_mirror      974M         284K 906M            1% /mnt/vol3
```


# Часть 5. Автоматическое монтирование файловых систем

### 1. Настройка автоматического монтирования

В файл `/etc/fstab` добавлены записи для автоматического монтирования логических томов. В качестве параметров указаны файловая система ext4, опции `defaults,nofail`, значение `dump` — `0` и проверка файловой системы при загрузке — `2`.

Содержимое добавленных строк:

```text
/dev/mapper/gr01-lv_linear /mnt/vol1 ext4 defaults,nofail 0 2
/dev/mapper/gr02-lv_stripe /mnt/vol2 ext4 defaults,nofail 0 2
/dev/mapper/gr03-lv_mirror /mnt/vol3 ext4 defaults,nofail 0 2
```

### 2. Проверка автоматического монтирования

После настройки `/etc/fstab` файловые системы размонтируются, затем выполняется команда `mount -a` для монтирования всех записей из файла. Корректность конфигурации проверяется командой `findmnt --verify`.

После перезагрузки системы выполнена команда:

```bash
findmnt
```

В выводе подтверждено монтирование логических томов:

```text
TARGET     SOURCE                     FSTYPE OPTIONS
/mnt/vol1  /dev/mapper/gr01-lv_linear ext4   rw,relatime
/mnt/vol2  /dev/mapper/gr02-lv_stripe ext4   rw,relatime,stripe=32
/mnt/vol3  /dev/mapper/gr03-lv_mirror ext4   rw,relatime
```


# Часть 6. Отказоустойчивость и снапшоты

## Сценарий А. Восстановление зеркального тома после отказа диска

После отключения одного из дисков зеркального тома добавлен новый диск `/dev/sdi`. На нём создан раздел:

```bash
sudo fdisk /dev/sdi
```

В интерактивном режиме `fdisk` введена последовательность:

```text
n -> p -> 1 -> Enter -> Enter -> w
```

Новый раздел инициализирован как физический том LVM и добавлен в группу `gr03`:

```bash
sudo pvcreate /dev/sdi1
sudo vgextend gr03 /dev/sdi1
```

Для восстановления зеркального логического тома выполнена команда:

```bash
sudo lvconvert --repair gr03/lv_mirror
```

После подтверждения операции удалена информация об отсутствующем физическом томе:

```bash
sudo vgreduce --removemissing gr03
```

Состояние зеркального тома проверено командой:

```bash
sudo lvs -a -o name,copy_percent,devices
```

После восстановления том смонтирован, содержимое каталога проверено:

```bash
sudo mount /dev/gr03/lv_mirror /mnt/vol3
ls /mnt/vol3
```

## Сценарий Б. Создание снапшота работающего логического тома

Для создания снапшота размером 1 ГБ выполнена команда:

```bash
sudo lvcreate -s -L 1G -n snap1 /dev/gr01/lv_linear
```

Создан каталог для монтирования снапшота и выполнено его монтирование:

```bash
sudo mkdir -p /mnt/snap
sudo mount /dev/gr01/snap1 /mnt/snap
```

Состояние монтирования проверено командой:

```bash
findmnt
```

Затем снапшот перемонтирован в режиме только для чтения:

```bash
sudo umount /mnt/snap
sudo mount -o ro /dev/gr01/snap1 /mnt/snap
```

Содержимое каталогов проверено командами:

```bash
ls -lah /mnt/snap
ls -lah /mnt/vol1
```

Для сравнения количества строк в файлах выполнены команды:

```bash
wc -l /mnt/snap/live.txt
wc -l /mnt/vol1/live.txt
```

Результат:

```text
57 /mnt/snap/live.txt
114 /mnt/vol1/live.txt
```

Файлы сравнены с помощью команды:

```bash
diff -u /mnt/snap/live.txt /mnt/vol1/live.txt
```

Результат:

```diff
--- /mnt/snap/live.txt    2026-12-08 22:49:18.430400141 +0300
+++ /mnt/vol1/live.txt    2026-12-08 22:52:16.721258046 +0300
@@ -55,3 +55,60 @@
```

В выводе `diff` показаны различия между файлом из снапшота и текущим файлом исходного тома. На скриншоте также видно, что в снапшоте 57 строк, а в исходном файле — 114.


# Часть 7. Расширение скрипта инвентаризации системы

## 1. Назначение доработки

Скрипт `script_passport_v3.sh` расширен до версии `script_passport_v4.sh`. Добавлен сбор информации о дисках, разделах, файловых системах, точках монтирования и LVM.

Данные сначала сохраняются во временные файлы, затем объединяются в итоговый отчёт. Имя отчёта можно указать при запуске; по умолчанию используется `PASSPORT/inventory.txt`.

## 2. Новые блоки скрипта

### 2.1. Диски

Команда `lsblk` получает список дисков, их размер и модель. `blockdev` дополнительно определяет размер сектора и количество секторов.

### 2.2. Разделы

Для каждого раздела скрипт определяет родительский диск, размер, тип таблицы разделов и `PARTUUID`. Данные собираются с помощью `lsblk` и `blkid`.

### 2.3. Файловые системы

Скрипт определяет тип файловой системы, UUID и метку через `lsblk` и `blkid`, а размер и занятое место — через `df`. Для несмонтированных файловых систем недоступные значения обозначаются `—`.

### 2.4. Точки монтирования

`findmnt` собирает сведения об источнике, каталоге, типе и параметрах монтирования. Также проверяются записи `/etc/fstab`, чтобы выявить точки, которые указаны в конфигурации, но не смонтированы.

### 2.5. LVM

Команды `pvs`, `vgs` и `lvs` собирают информацию о физических томах, группах томов и логических томах. Если LVM не настроен или данные получить не удалось, скрипт выводит `LVM не используется`.

### 2.6. Формирование отчёта и очистка

Результаты каждого этапа сохраняются во временный файл. Функция `write_section` добавляет его содержимое в нужный раздел итогового отчёта, а `cleanup` удаляет временные файлы после завершения работы.

### 2.7. Проверки и логирование

`check_privileges` проверяет наличие прав root или sudo, `check_tool` — наличие `lastlog2`, а `usage` выводит справку. Функция `log_run` записывает дату, время и версию скрипта в `PASSPORT/log/report.log`.

## 3. Полный текст скрипта `script_passport_v4.sh`

```bash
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
```

## 4. Результат выполнения скрипта

Скрипт запущен с LVM. Полученный файл `script_passport_v4_output.txt` содержит сведения о системе, пользователях, настройках SSH, процессах, подозрительных учётных записях, SUID-файлах, дисках, разделах, файловых системах, точках монтирования и LVM.

Полное содержимое результата:

```text
===ИНФОРМАЦИЯ О ДАТЕ===
Вт 08 дек 2026 23:46:50 MSK

===ИНФОРМАЦИЯ О ХОСТЕ===
debian

===ИНФОРМАЦИЯ О ПОЛЬЗОВАТЕЛЯХ, ВОШЕДШИХ В СИСТЕМУ===
vanya    sshd pts/2   2026-12-08 22:40 (10.0.2.2)
vanya    seat0        2026-12-08 22:24
vanya    tty2         2026-12-08 22:24
vanya    sshd pts/1   2026-12-08 22:24 (10.0.2.2)

===ИНФОРМАЦИЯ О ПОЛЬЗОВАТЕЛЕ===
root

===ИНФОРМАЦИЯ О КАТАЛОГЕ===
/home/vanya

===ИНФОРМАЦИЯ О ФАЙЛАХ===
iii
ivan
nohup.out
PASSPORT
script221
script222
script223
script224
script225
script226
script23
script31.txt
script32
script32.log
script_beta.txt
script_passport.sh
script_passport_v2.sh
script_passport_v3.sh
script_passport_v4.sh
scrrr.sh
Документы
Загрузки
Изображения
Музыка
Общедоступные
отчёт.txt
Рабочий стол

===ИНФОРМАЦИЯ О ЯДРЕ===
Linux #1 SMP PREEMPT_DYNAMIC Debian 6.12.107-1 (2026-08-29) x86_64

===ИНФОРМАЦИЯ ОБ ОПЕРАЦИОННОЙ СИСТЕМЕ===
PRETTY_NAME="Debian GNU/Linux 13 (trixie)"
NAME="Debian GNU/Linux"
VERSION_ID="13"
VERSION="13 (trixie)"
VERSION_CODENAME=trixie
DEBIAN_VERSION_FULL=13.7
ID=debian
HOME_URL="https://www.debian.org/"
SUPPORT_URL="https://www.debian.org/support"
BUG_REPORT_URL="https://bugs.debian.org/"

===ИНФОРМАЦИЯ О ПРОЦЕССОРЕ===
MODELNAME
13th Gen Intel(R) Core(TM) i7-13645HX
13th Gen Intel(R) Core(TM) i7-13645HX
      MHZ
2803,1980
2803,1980

===КОЛИЧЕСТВО ЛОГИЧЕСКИХ ЯДЕР ПРОЦЕССОРА===
2

===РАЗМЕРЫ КЭША ПРОЦЕССОРА ВСЕХ УРОВНЕЙ===
NAME ONE-SIZE ALL-SIZE WAYS TYPE        LEVEL  SETS PHY-LINE COHERENCY-SIZE
L1d       32K      64K    8 Data            1    64        1             64
L1i       64K     128K    8 Instruction     1   128        1             64
L2         4M       8M   16 Unified         2  4096        1             64
L3        24M      48M   12 Unified         3 32768        1             64

===ОБЪЁМ ФИЗИЧЕСКОЙ ПАМЯТИ===
               total        used        free      shared  buff/cache   available
Mem:           1,9Gi       1,1Gi       216Mi       8,2Mi       849Mi       897Mi
Swap:          1,1Gi          0B       1,1Gi

===ИНФОРМАЦИЯ О МАТЕРИНСКОЙ ПЛАТЕ===
        Manufacturer: Oracle Corporation
        Product Name: VirtualBox
        Version: 1.2

===ИНФОРМАЦИЯ О BIOS===
        Version: VirtualBox
        Release Date: 12/01/2006

===ИНФОРМАЦИЯ ОБ УСТРОЙСТВАХ, ПОДКЛЮЧЕННЫХ К PCI===
00:00.0 Host bridge: Intel Corporation 440FX - 82441FX PMC [Natoma] (rev 02)
00:01.0 ISA bridge: Intel Corporation 82371SB PIIX3 ISA [Natoma/Triton II]
00:01.1 IDE interface: Intel Corporation 82371AB/EB/MB PIIX4 IDE (rev 01)
00:02.0 VGA compatible controller: VMware SVGA II Adapter
00:03.0 Ethernet controller: Intel Corporation 82540EM Gigabit Ethernet Controller (rev 02)
00:04.0 System peripheral: InnoTek Systemberatung GmbH VirtualBox Guest Service
00:05.0 Multimedia audio controller: Intel Corporation 82801AA AC'97 Audio Controller (rev 01)
00:06.0 USB controller: Apple Inc. KeyLargo/Intrepid USB
00:07.0 Bridge: Intel Corporation 82371AB/EB/MB PIIX4 ACPI (rev 08)
00:0b.0 USB controller: Intel Corporation 82801FB/FBM/FR/FW/FRW (ICH6 Family) USB2 EHCI Controller
00:0d.0 SATA controller: Intel Corporation 82801HM/HEM (ICH8M/ICH8M-E) SATA Controller [AHCI mode] (rev 02)

===ПОЛЬЗОВАТЕЛИ===
Имя: root
UID: 0
Группы: root
Последняя смена пароля:
Последний вход:
Username         Port     From                                       Latest
root             pts/2                                               Tue Dec  8 22:41:59 +0300 2026

Имя: nobody
UID: 65534
Группы: nogroup
Последняя смена пароля:
Последний вход:
Username         Port     From                                       Latest
nobody                                                               **Never logged in**

Имя: vanya
UID: 1000
Группы: vanya cdrom floppy audio dip video plugdev users netdev scanner bluetooth lpadmin
Последняя смена пароля:
Последний вход:
Username         Port     From                                       Latest
vanya            ssh      10.0.2.2                                   Tue Dec  8 22:40:26 +0300 2026

Имя: piv-1
UID: 1001
Группы: piv-1 users
Последняя смена пароля:
Последний вход:
Username         Port     From                                       Latest
piv-1            pts/1    10.0.2.2                                   Sun Nov 22 15:06:01 +0300 2026

Имя: u1
UID: 1002
Группы: u1 users project
Последняя смена пароля:
Последний вход:
Username         Port     From                                       Latest
u1               pts/1                                               Tue Dec  8 12:10:37 +0300 2026

Имя: u2
UID: 1003
Группы: u2 users project
Последняя смена пароля:
Последний вход:
Username         Port     From                                       Latest
u2                                                                   **Never logged in**

Имя: u3
UID: 1004
Группы: u3 users
Последняя смена пароля:
Последний вход:
Username         Port     From                                       Latest
u3                                                                   **Never logged in**

Имя: u4
UID: 1005
Группы: u4 users sec2
Последняя смена пароля:
Последний вход:
Username         Port     From                                       Latest
u4                                                                   **Never logged in**

Имя: u5
UID: 1006
Группы: u5 users sec2
Последняя смена пароля:
Последний вход:
Username         Port     From                                       Latest
u5                                                                   **Never logged in**


===ПАРАМЕТРЫ SSHD: ЭФФЕКТИВНЫЕ ЗНАЧЕНИЯ===
port 22
logingracetime 30
maxauthtries 2
permitrootlogin no
pubkeyauthentication yes
passwordauthentication no

===ЯВНО ПРОПИСАННЫЕ ПАРАМЕТРЫ SSHD===
/etc/ssh/sshd_config:LoginGraceTime 30
/etc/ssh/sshd_config:PermitRootLogin no
/etc/ssh/sshd_config:MaxAuthTries 2
/etc/ssh/sshd_config:PubkeyAuthentication yes
/etc/ssh/sshd_config:PasswordAuthentication no

===ТОП-5 ПРОЦЕССОВ ПО ПОТРЕБЛЕНИЮ ПАМЯТИ===
    PID    PPID USER     %MEM COMMAND
   1616    1445 vanya    16.3 /usr/bin/gnome-shell
   1723    1589 vanya    10.5 /usr/bin/gnome-software --gapplication-service
   2089    1616 vanya     6.3 /usr/libexec/mutter-x11-frames
   1742    1589 vanya     4.3 /usr/libexec/evolution-data-server/evolution-alarm-notify
   2030    1445 vanya     3.8 /usr/libexec/gsd-xsettings

===ПОДОЗРИТЕЛЬНЫЕ УЧЁТНЫЕ ЗАПИСИ===
Пользователи с пустым паролем:

Пользователи с UID 0, кроме root:

===ФАЙЛЫ С SUID===
/usr/bin/fusermount3
/usr/bin/pkexec
/usr/bin/chsh
/usr/bin/mount
/usr/bin/newgrp
/usr/bin/ntfs-3g
/usr/bin/umount
/usr/bin/su
/usr/bin/chfn
/usr/bin/sudo
/usr/bin/passwd
/usr/bin/gpasswd
/usr/sbin/pppd

===ДИСКИ===
Имя: sda
Объём: 20G
Размер сектора: 512
Количество секторов: 41943040
Модель: VBOX HARDDISK

Имя: sdb
Объём: 2G
Размер сектора: 512
Количество секторов: 4194304
Модель: VBOX HARDDISK

Имя: sdc
Объём: 2G
Размер сектора: 512
Количество секторов: 4194304
Модель: VBOX HARDDISK

Имя: sdd
Объём: 2G
Размер сектора: 512
Количество секторов: 4194304
Модель: VBOX HARDDISK

Имя: sde
Объём: 2G
Размер сектора: 512
Количество секторов: 4194304
Модель: VBOX HARDDISK

Имя: sdf
Объём: 2G
Размер сектора: 512
Количество секторов: 4194304
Модель: VBOX HARDDISK

Имя: sdg
Объём: 2G
Размер сектора: 512
Количество секторов: 4194304
Модель: VBOX HARDDISK

Имя: sdh
Объём: 2G
Размер сектора: 512
Количество секторов: 4194304
Модель: VBOX HARDDISK

Имя: sdi
Объём: 2G
Размер сектора: 512
Количество секторов: 4194304
Модель: VBOX HARDDISK


===РАЗДЕЛЫ===
Имя: /dev/sda1
Родительский диск: sda
Размер: 18,9G
Тип таблицы разделов: dos
PARTUUID: fce5089d-01

Имя: /dev/sda2
Родительский диск: sda
Размер:    1K
Тип таблицы разделов: dos
PARTUUID: fce5089d-02

Имя: /dev/sda5
Родительский диск: sda
Размер:  1,1G
Тип таблицы разделов: dos
PARTUUID: fce5089d-05

Имя: /dev/sdb1
Родительский диск: sdb
Размер:    2G
Тип таблицы разделов: dos
PARTUUID: 40afea3a-01

Имя: /dev/sdc1
Родительский диск: sdc
sdc1
Размер:    2G
   4G
Тип таблицы разделов: -
PARTUUID: e371bae6-01

Имя: /dev/sdd1
Родительский диск: sdd
sdd1
sdd1
dm-6
dm-7
Размер:    2G
   4M
   1G
   1G
   1G
Тип таблицы разделов: -
PARTUUID: a3684b7f-01

Имя: /dev/sde1
Родительский диск: sde
sde1
Размер:    2G
   4G
Тип таблицы разделов: -
PARTUUID: 5e493551-01

Имя: /dev/sdf1
Родительский диск: sdf
sdf1
Размер:    2G
   4G
Тип таблицы разделов: -
PARTUUID: aed2e043-01

Имя: /dev/sdg1
Родительский диск: sdg
sdg1
Размер:    2G
   4G
Тип таблицы разделов: -
PARTUUID: aa850a85-01

Имя: /dev/sdh1
Родительский диск: sdh
sdh1
Размер:    2G
   4G
Тип таблицы разделов: -
PARTUUID: 6bce6862-01

Имя: /dev/sdi1
Родительский диск: sdi
dm-10
dm-9
sdi1
sdi1
Размер:    2G
   1G
   1G
   4M
   1G
Тип таблицы разделов: -
PARTUUID: 37bf781b-01


===ФАЙЛОВЫЕ СИСТЕМЫ===
Устройство: /dev/sda
Тип:
ext4

swap
UUID: -
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/sda1
Тип: ext4
UUID: 48237c93-c1d3-43c3-91ec-65b0a65140f5
Метка: -
Размер: 19G
Занято: 6,8G
Использование: 39%

Устройство: /dev/sda5
Тип: swap
UUID: 7d74bc72-71dc-4601-9d9e-a17b0d850696
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/sdb
Тип:
ext4
UUID: -
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/sdb1
Тип: ext4
UUID: 7047eb15-cacb-4a45-8191-32d1b2e668fc
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/sdc
Тип:
LVM2_member
ext4
UUID: -
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/sdc1
Тип: LVM2_member
ext4
UUID: oMh4Gw-ioQM-KJQV-03lY-EJPP-uyHq-vDv1Zd
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/mapper/gr01-lv_linear
Тип: ext4
UUID: 8578d834-ba67-4a4c-96c4-3213f36bab35
Метка: -
Размер: 3,9G
Занято: 796K
Использование: 1%

Устройство: /dev/sdd
Тип:
LVM2_member


ext4
ext4
UUID: -
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/sdd1
Тип: LVM2_member


ext4
ext4
UUID: SmdMca-raAP-b3Mn-1VZG-j5it-FAZw-UbS8gT
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/mapper/gr03-lv_mirror_rmeta_1
Тип:
ext4
UUID: -
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/mapper/gr03-lv_mirror
Тип: ext4
UUID: 4db37b6e-db11-49f0-bd49-32ea5f498b76
Метка: -
Размер: 974M
Занято: 284K
Использование: 1%

Устройство: /dev/mapper/gr03-lv_mirror_rimage_1
Тип:
ext4
UUID: 4db37b6e-db11-49f0-bd49-32ea5f498b76
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/mapper/gr03-lv_mirror
Тип: ext4
UUID: 4db37b6e-db11-49f0-bd49-32ea5f498b76
Метка: -
Размер: 974M
Занято: 284K
Использование: 1%

Устройство: /dev/sde
Тип:
LVM2_member
ext4
UUID: -
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/sde1
Тип: LVM2_member
ext4
UUID: dw76YP-8knT-w92u-lCIO-mbek-lGXk-CEPzfa
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/mapper/gr01-lv_linear
Тип: ext4
UUID: 8578d834-ba67-4a4c-96c4-3213f36bab35
Метка: -
Размер: 3,9G
Занято: 796K
Использование: 1%

Устройство: /dev/sdf
Тип:
LVM2_member
ext4
UUID: -
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/sdf1
Тип: LVM2_member
ext4
UUID: tXmCcl-P2v0-MZHl-C4og-auQ6-ntbu-mhre0k
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/mapper/gr02-lv_stripe
Тип: ext4
UUID: 3817071f-0081-4cd7-a166-9b35e913e6fd
Метка: -
Размер: 3,9G
Занято: 1,1M
Использование: 1%

Устройство: /dev/sdg
Тип:
LVM2_member
ext4
UUID: -
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/sdg1
Тип: LVM2_member
ext4
UUID: 7gxgjs-liAw-JrUX-d3oL-J3Bk-5lxN-ISMWm1
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/mapper/gr01-lv_linear
Тип: ext4
UUID: 8578d834-ba67-4a4c-96c4-3213f36bab35
Метка: -
Размер: 3,9G
Занято: 796K
Использование: 1%

Устройство: /dev/sdh
Тип:
LVM2_member
ext4
UUID: -
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/sdh1
Тип: LVM2_member
ext4
UUID: mQ7COG-ERFv-hkyC-1IsS-7EOZ-BQ5j-grXdYD
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/mapper/gr02-lv_stripe
Тип: ext4
UUID: 3817071f-0081-4cd7-a166-9b35e913e6fd
Метка: -
Размер: 3,9G
Занято: 1,1M
Использование: 1%

Устройство: /dev/sdi
Тип:
LVM2_member
ext4
ext4
UUID: -
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/sdi1
Тип: LVM2_member
ext4
ext4
UUID: mAVn3m-6ZcI-Cn3n-UPyl-py0D-iU9j-6d3fq1
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/mapper/gr03-lv_mirror_rmeta_0
Тип: ext4
UUID: -
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/mapper/gr03-lv_mirror
Тип: ext4
UUID: 4db37b6e-db11-49f0-bd49-32ea5f498b76
Метка: -
Размер: 974M
Занято: 284K
Использование: 1%

Устройство: /dev/mapper/gr03-lv_mirror_rimage_0
Тип: ext4
UUID: 4db37b6e-db11-49f0-bd49-32ea5f498b76
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/mapper/gr03-lv_mirror
Тип: ext4
UUID: 4db37b6e-db11-49f0-bd49-32ea5f498b76
Метка: -
Размер: 974M
Занято: 284K
Использование: 1%


===ТОЧКИ МОНТИРОВАНИЯ===
Смонтированные файловые системы:
Источник: /dev/sda1
Точка монтирования: /
Тип: ext4
Опции: rw,relatime,errors=remount-ro

Источник: /dev/mapper/gr01-lv_linear
Точка монтирования: /mnt/vol1
Тип: ext4
Опции: rw,relatime

Источник: /dev/mapper/gr02-lv_stripe
Точка монтирования: /mnt/vol2
Тип: ext4
Опции: rw,relatime,stripe=32

Источник: /dev/mapper/gr03-lv_mirror
Точка монтирования: /mnt/vol3
Тип: ext4
Опции: rw,relatime

Несмонтированные записи из fstab:
UUID=7d74bc72-71dc-4601-9d9e-a17b0d850696 -> none (не смонтирована)
/dev/sr0 -> /media/cdrom0 (не смонтирована)

===LVM===
Физические тома:
  /dev/sdc1|<2,00g|0 |gr01
  /dev/sdd1|<2,00g|1016,00m|gr03
  /dev/sde1|<2,00g|0 |gr01
  /dev/sdf1|<2,00g|0 |gr02
  /dev/sdg1|<2,00g|<1,99g|gr01
  /dev/sdh1|<2,00g|0 |gr02
  /dev/sdi1|<2,00g|1016,00m|gr03

Группы томов:
  gr01|<5,99g|<1,99g
  gr02|3,99g|0
  gr03|3,99g|1,98g

Логические тома:
  lv_linear|gr01|4,00g|linear|/dev/sdc1(0)
  lv_linear|gr01|4,00g|linear|/dev/sde1(0)
  lv_linear|gr01|4,00g|linear|/dev/sdg1(0)
  lv_stripe|gr02|3,99g|striped|/dev/sdf1(0),/dev/sdh1(0)
  lv_mirror|gr03|1,00g|raid1|lv_mirror_rimage_0(0),lv_mirror_rimage_1(0)
  [lv_mirror_rimage_0]|gr03|1,00g|linear|/dev/sdi1(1)
  [lv_mirror_rimage_1]|gr03|1,00g|linear|/dev/sdd1(1)
  [lv_mirror_rmeta_0]|gr03|4,00m|linear|/dev/sdi1(0)
  [lv_mirror_rmeta_1]|gr03|4,00m|linear|/dev/sdd1(0)
```

## 5. Лог выполнения

В файле `report.log` сохраняются дата и время запусков скрипта, а также версия формируемого отчёта.

Полное содержимое файла:

```text
Скрипт был запущен: Пн 14 сен 2026 21:06:27 MSK
Скрипт был запущен: Вт 13 окт 2026 11:06:32 MSK
Скрипт был запущен: Вт 13 окт 2026 11:06:43 MSK
Скрипт был запущен: Вт 13 окт 2026 11:07:25 MSK
Скрипт был запущен: Вт 13 окт 2026 21:47:31 MSK
Скрипт был запущен: Пн 23 ноя 2026 21:13:55 MSK. Версия файла репорта - v3.
Скрипт был запущен: Вт 08 дек 2026 23:19:14 MSK. Версия файла репорта - v4.
Скрипт был запущен: Вт 08 дек 2026 23:20:09 MSK. Версия файла репорта - v4.
Скрипт был запущен: Вт 08 дек 2026 23:34:07 MSK. Версия файла репорта - v4.
Скрипт был запущен: Вт 08 дек 2026 23:37:09 MSK. Версия файла репорта - v4.
Скрипт был запущен: Вт 08 дек 2026 23:42:12 MSK. Версия файла репорта - v4.
Скрипт был запущен: Вт 08 дек 2026 23:47:09 MSK. Версия файла репорта - v4.
```

В логе присутствуют записи о предыдущих запусках и несколько запусков версии v4. Последняя запись соответствует запуску 8 декабря 2026 года в 23:47:09 MSK.

# Ответы на контрольные вопросы

### 1. Что такое inode? Какие поля он содержит в ext4?

**Inode** — структура файловой системы, которая хранит метаданные файла или каталога, но не его имя и содержимое.

В ext4 inode содержит:
- тип файла и права доступа;
- UID и GID владельца;
- размер файла;
- временные метки создания, изменения и доступа;
- количество жёстких ссылок;
- указатели на блоки с данными файла.

### 2. Что такое блок и чем он отличается от сектора диска?

**Блок** — единица хранения данных, используемая файловой системой. В ext4 обычно размер блока составляет 4 КБ.

**Сектор** — минимальная адресуемая единица диска. В нашей работе размер сектора составлял 512 байт.

Один блок файловой системы может занимать несколько секторов диска.

### 3. Как вы увеличили раздел в Части 3? Какие команды использовали? В чём состояла суть действий и почему порядок важен?

Использовались следующие команды: `sudo fdisk /dev/sdb`, `sudo e2fsck -f /dev/sdb1`, `sudo resize2fs /dev/sdb1`.

Сначала файловая система была размонтирована. Затем с помощью `fdisk` раздел удалён и создан заново с тем же начальным сектором, но с конечным сектором в конце диска. При запросе об удалении сигнатуры файловой системы было выбрано её сохранение.

После этого выполнена проверка файловой системы командой `e2fsck`, а затем её расширение с помощью `resize2fs`.

Порядок важен: сначала увеличивается раздел, затем файловая система, чтобы она могла использовать дополнительное пространство.

### 4. Почему лучше указывать в fstab UUID или имя LVM-тома, а не /dev/sdX? Для чего нужна опция nofail?

Имена `/dev/sdX` могут изменяться при подключении или отключении дисков. UUID и имена LVM-томов позволяют надёжнее идентифицировать нужное устройство.

Опция `nofail` позволяет системе продолжить загрузку, даже если указанное устройство недоступно.

### 5. Чем различаются линейный, чередующийся и зеркальный тома? Что произойдёт при отказе одного диска?

- **Линейный (linear)** — объединяет пространство нескольких дисков последовательно. При отказе одного диска часть данных может быть потеряна, а том может стать недоступным.
- **Чередующийся (striped)** — распределяет данные блоками между несколькими дисками для повышения производительности. При отказе одного диска том становится недоступен.
- **Зеркальный (mirrored, RAID1)** — хранит копии данных на разных дисках. При отказе одного диска данные остаются доступны с другого.

### 6. Можно ли расширить lv_stripe ещё одним диском с единственным разделом? Почему нет и что для этого нужно?

Одного дополнительного диска недостаточно для сохранения структуры чередования. В нашем случае том использует два диска, поэтому для расширения с сохранением числа полос необходимо добавить ещё два физических тома.

### 7. Почему при расширении тома в Части 4 не потребовалось размонтировать файловую систему, а при изменении раздела в Части 3 потребовалось?

LVM поддерживает расширение логического тома во время работы системы. Команда `lvextend -r` позволяет увеличить логический том и файловую систему без размонтирования.

При изменении раздела через `fdisk` требуется размонтирование, чтобы избежать повреждения данных во время изменения структуры раздела.

### 8. Почему снапшота размером 1 ГБ хватило для тома большего объёма? Что произойдёт, если снапшот заполнится?

Снапшот LVM не копирует весь исходный том. Он сохраняет старые версии блоков, которые изменяются после создания снапшота.

Поэтому для него достаточно места, соответствующего объёму изменённых данных. Если выделенное пространство заполнится, снапшот станет недействительным и перестанет работать.

### 9. Отличались ли файлы в снапшоте и оригинале в Части 6? Почему?

Да. В снапшоте находилось 57 строк, а в исходном файле — 114 строк.

Это произошло потому, что после создания снапшота исходный файл продолжал изменяться. Снапшот сохранил состояние файла на момент своего создания.

### 10. Почему зеркало RAID1 не заменяет резервное копирование?

Зеркало хранит одинаковые данные на нескольких дисках, но изменения синхронно распространяются на все копии. Поэтому случайное удаление файла, повреждение данных или заражение вредоносным ПО затронет и зеркальную копию.

Резервная копия позволяет восстановить более раннее состояние данных.

### 11. Как скрипт определяет, что в системе нет LVM? Как он поведёт себя без прав root?

Скрипт проверяет возможность выполнить команду `sudo pvs`. Если команда недоступна или не возвращает данные, в отчёт добавляется сообщение `LVM не используется`.

Функция `check_privileges` проверяет наличие прав root. Если скрипт запущен не от root, он пытается получить доступ через `sudo -v`. Если это не удаётся, выполнение прекращается с сообщением о необходимости прав администратора.
