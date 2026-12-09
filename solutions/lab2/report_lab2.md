# Отчёт по лабораторной работе

## Работа с командной оболочкой Bash в Linux

**Выполнил:** Паршаков Иван Владимирович 
**Группа:** TIP 1.2
**Дата:** 13.10.2026

------------------------------------------------------------------------


## Часть 1. Настройка Bash

### Артефакт 1. Строка `PS1`

Команда `echo "$PS1"` выводит текущее значение переменной `PS1`, которая
задаёт формат приглашения командной строки Bash.

![Вывод значения PS1](assets/task1_alias.png)


### Артефакт 2. Проверка псевдонима `name`

Выполнение команды `name` запускает заданный псевдоним и выводит
приветствие с именем текущего пользователя.

![Результат работы псевдонима name](assets/task1_name.png)

## Часть 2. Скрипты Bash

### Задание 2.1. Сравнение двух строк

``` bash
if [ "$#" -ne 2 ]; then
    echo "Ошибка: необходимо передать две строки"
    exit 1
fi

if [ "$1" = "$2" ]; then
  echo "Строки равны"
else
  echo "Строки не равны"
fi
```

Скрипт проверяет количество переданных аргументов. Если аргументов не
два, выводится сообщение об ошибке. В противном случае сравниваются две
строки и выводится результат.

### Задание 2.2. Поиск максимума из трёх чисел

``` bash
if [ "$#" -ne 3 ]; then
    echo "Ошибка: необходимо передать три числа"
    exit 1
fi

if [ "$1" -ge "$2" ] && [ "$1" -ge "$3" ]; then
  echo "$1"

elif [ "$2" -ge "$1" ] && [ "$2" -ge "$3" ]; then
  echo "$2"

else
  echo "$3"
fi
```

Скрипт проверяет количество аргументов, затем сравнивает три числа и
выводит максимальное из них.

### Задание 2.3. Объединение введённых строк

``` bash
read -p "Введите: " var
name="$var"

if [ -z "$var" ]; then
  echo "Cтрока должна быть не пустой"
  exit 1
fi

while [ $var != "q" ]; do
  read -p "Введите: " var
  if [ -z "$var" ]; then
    echo "Cтрока должна быть не пустой"
    exit 1
  fi
  name="$name$var"
done

echo $name
```

Скрипт считывает строки и объединяет их в одну переменную. Цикл
продолжается, пока введённое значение не равно `q`. Если введена пустая
строка, скрипт завершает работу с сообщением об ошибке.

### Задание 2.4. Подсчёт количества введённых чисел до чётного

``` bash
read -p "Введите число: " num

while [[ ! "$num" =~ ^-?[0-9]+$ ]]; do
    echo "Ошибка! Введите целое число."
    read -p "Введите число: " num
done

i=1
while (( num % 2 != 0 )); do
    ((i++))
    read -p "Введите число: " num

    while [[ ! "$num" =~ ^-?[0-9]+$ ]]; do
        echo "Ошибка! Введите целое число."
        read -p "Введите число: " num
    done
done

echo "$i"
```

Скрипт проверяет, что ввод содержит целое число. Пока введённое число
нечётное, запрашивается следующее, а счётчик увеличивается. После ввода
чётного числа выводится значение счётчика.

### Задание 2.5. Меню запуска программ

``` bash
echo "1: Nano"
echo "2: Vi"
echo "3: Links"
echo "4: Exit"

if [ -z "$(which nano)" ]  [ -z "$(which vi)" ]   [ -z "$(which links)" ]; then
  echo "У вас не установлены нужные программы"
  exit 1
fi

read -p "Введите число от 1 до 4: " number

case $number in
  1) nano ;;
  2) vi ;;
  3) links ;;
  4) exit 1 ;;
  *) echo "Вы ввели неверное число. Запустите программу заново и попробуйте еще раз"
     exit 1

esac
```

Скрипт выводит меню с выбором программы. Конструкция `case` выполняет
действие в зависимости от введённого номера.

### Задание 2.6. Вывод начала или конца файла

``` bash
if [ "$2" = "h" ]; then
  head -n "$3" "$1" 2>/dev/null

elif [ "$2" = "t" ]; then
  tail -n "$3" "$1" 2>/dev/null
fi
```

Скрипт использует первый аргумент как имя файла, второй - как режим
вывода: `h` для начала файла и `t` для конца. Третий аргумент задаёт
количество строк. Ошибки стандартного потока перенаправляются в
`/dev/null`.

## Часть 3. Измерение производительности

``` bash
calculate() {
    local num1=$1
    local num2=$2
    result=$(echo "scale=10; $num1*$num2" | bc)
}

if [ "$#" -ne 2 ]; then
  echo "Неверное количество аргументов"
  exit 1
fi


seconds1="$(date +%s%N)"

for ((i = 1; i<=1000; i++)); do
    calculate "$1" "$2"
done

seconds2="$(date +%s%N)"

time_ns=$((seconds2-seconds1))

time_sec=$(echo "scale=10; $time_ns / 1000000000" | bc)

flops=$(echo "scale=10; 1000/$time_sec" | bc)
echo "$flops"
```

Функция `calculate` перемножает два переданных значения с помощью `bc`.
Скрипт выполняет функцию 1000 раз, измеряет прошедшее время и выводит
отношение количества вызовов ко времени выполнения.

## Часть 4. Инвентаризация системы

Скрипт создаёт каталоги для временных файлов и журнала, собирает
информацию о системе, формирует итоговый файл `PASSPORT/passport.txt`,
записывает время запуска в журнал и удаляет временные файлы.

### Код скрипта

``` bash
mkdir -p PASSPORT/log PASSPORT/tmp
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

touch PASSPORT/passport.tmp
echo '===ИНФОРМАЦИЯ О ДАТЕ===' > PASSPORT/passport.txt
cat PASSPORT/tmp/info.tmp >> PASSPORT/passport.txt
echo '===ИНФОРМАЦИЯ О ХОСТЕ===' >> PASSPORT/passport.txt
cat PASSPORT/tmp/host.tmp >> PASSPORT/passport.txt
echo '===ИНФОРМАЦИЯ О ПОЛЬЗОВАТЕЛЯХ, ВОШЕДШИХ В СИСТЕМУ===' >> PASSPORT/passport.txt
cat PASSPORT/tmp/users.tmp >> PASSPORT/passport.txt
echo '===ИНФОРМАЦИЯ О ПОЛЬЗОВАТЕЛЕ===' >> PASSPORT/passport.txt
cat PASSPORT/tmp/user.tmp >> PASSPORT/passport.txt
echo '===ИНФОРМАЦИЯ О КАТАЛОГЕ===' >> PASSPORT/passport.txt
cat PASSPORT/tmp/catalog.tmp >> PASSPORT/passport.txt
echo '===ИНФОРМАЦИЯ О ФАЙЛАХ===' >> PASSPORT/passport.txt
cat PASSPORT/tmp/files.tmp >> PASSPORT/passport.txt
echo '===ИНФОРМАЦИЯ О ЯДРЕ===' >> PASSPORT/passport.txt
cat PASSPORT/tmp/yadro.tmp >> PASSPORT/passport.txt
echo '===ИНФОРМАЦИЯ ОБ ОПЕРАЦИОННОЙ СИСТЕМЕ===' >> PASSPORT/passport.txt
cat PASSPORT/tmp/os.tmp >> PASSPORT/passport.txt
echo '===ИНФОРМАЦИЯ О ПРОЦЕССОРЕ===' >> PASSPORT/passport.txt
cat PASSPORT/tmp/cpu.tmp >> PASSPORT/passport.txt
echo '===КОЛИЧЕСТВО ЛОГИЧЕСКИХ ЯДЕР ПРОЦЕССОРА===' >> PASSPORT/passport.txt
cat PASSPORT/tmp/logicalnum.tmp >> PASSPORT/passport.txt
echo '===РАЗМЕРЫ КЭША ПРОЦЕССОРА ВСЕХ УРОВНЕЙ===' >> PASSPORT/passport.txt
cat PASSPORT/tmp/cache.tmp >> PASSPORT/passport.txt
echo '===ОБЪЁМ ФИЗИЧЕСКОЙ ПАМЯТИ===' >> PASSPORT/passport.txt
cat PASSPORT/tmp/memory.tmp >> PASSPORT/passport.txt
echo '===ИНФОРМАЦИЯ О МАТЕРИНСКОЙ ПЛАТЕ===' >> PASSPORT/passport.txt
cat PASSPORT/tmp/motherplate.tmp >> PASSPORT/passport.txt
echo '===ИНФОРМАЦИЯ О BIOS===' >> PASSPORT/passport.txt
cat PASSPORT/tmp/bios.tmp >> PASSPORT/passport.txt
echo '===ИНФОРМАЦИЯ ОБ УСТРОЙСТВАХ, ПОДКЛЮЧЕННЫХ К PCI===' >> PASSPORT/passport.txt
cat PASSPORT/tmp/pci.tmp >> PASSPORT/passport.txt

echo "Скрипт был запущен: $(date)" >> PASSPORT/log/report.log
find PASSPORT -name '*.tmp' -delete
```

### Полученный отчёт

``` text
===ИНФОРМАЦИЯ О ДАТЕ===
Вт 13 окт 2026 21:47:31 MSK
===ИНФОРМАЦИЯ О ХОСТЕ===
debian
===ИНФОРМАЦИЯ О ПОЛЬЗОВАТЕЛЯХ, ВОШЕДШИХ В СИСТЕМУ===
vanya    sshd pts/0   2026-10-13 20:15 (10.0.2.2)
Debian-gdm seat0        2026-10-13 20:14
Debian-gdm tty1         2026-10-13 20:14
===ИНФОРМАЦИЯ О ПОЛЬЗОВАТЕЛЕ===
root
===ИНФОРМАЦИЯ О КАТАЛОГЕ===
/home/vanya
===ИНФОРМАЦИЯ О ФАЙЛАХ===
iii
ivan
PASSPORT
script221
script222
script223
script224
script225
script226
script23
script_passport.sh
script_passport_v2.sh
Документы
Загрузки
Изображения
Музыка
Общедоступные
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
L1d       48K      96K   12 Data            1    64        1             64
L1i       32K      64K    8 Instruction     1    64        1             64
L2         2M       4M   16 Unified         2  2048        1             64
L3        24M      48M   12 Unified         3 32768        1             64
===ОБЪЁМ ФИЗИЧЕСКОЙ ПАМЯТИ===
               total        used        free      shared  buff/cache   available
Mem:           1,9Gi       657Mi       1,0Gi       5,2Mi       451Mi       1,3Gi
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
00:0d.0 SATA controller: Intel Corporation 82801HM/HEM (ICH8M/ICH8M-E) SATA controller [AHCI mode] (rev 02)
```

## Часть 5. Блокировка автозагрузки модулей

Для блокировки автозагрузки модулей создан отдельный конфигурационный
файл `/etc/modprobe.d/disable-sound.conf`.

Содержимое файла:

``` text
blacklist snd_hrtimer
blacklist snd_seq
blacklist snd_seq_device
blacklist snd_intel8x0
blacklist snd_ac97_codec
blacklist ac97_bus
blacklist snd_pcm
blacklist snd_timer
blacklist snd
blacklist soundcore
```

Директива `blacklist` используется для блокировки стандартной
автоматической загрузки модуля по имени. Она не выгружает модуль,
который уже загружен.


