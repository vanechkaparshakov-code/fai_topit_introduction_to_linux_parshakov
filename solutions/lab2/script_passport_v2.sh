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
