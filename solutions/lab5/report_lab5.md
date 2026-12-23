# Практическая работа №5
## Основы контейнеризации в Linux: Docker

**Выполнил** Иван Паршаков  
**Стенд** виртуальная машина с Debian GNU/Linux 13 (trixie)

**Цель работы** — освоить запуск контейнеров и управление ими, сравнить способы получения образов, подключить хранилище и сеть, развернуть WordPress с MySQL и добавить сведения о Docker в скрипт инвентаризации.

## Часть 1. Установка и проверка Docker

На Debian настроен Docker Engine Community. Для проверки запущен тестовый контейнер `hello-world`. Клиент связался с демоном, демон скачал образ для `amd64`, создал контейнер и передал его вывод обратно клиенту. Затем проверены версии клиента и сервера и параметры Docker.

### Запуск `hello-world`

```text
debian# sudo docker run hello-world
Unable to find image 'hello-world:latest' locally
latest: Pulling from library/hello-world
4f55086f7dd0: Pull complete
d5e71e642bf5: Download complete
Digest: sha256:8c1bdbe92e92a6c632bd8ece95b3547a40c7607df1e44fd91f649a030a4abdd1
Status: Downloaded newer image for hello-world:latest

Hello from Docker!
This message shows that your installation appears to be working correctly.

To generate this message, Docker took the following steps:
 1. The Docker client contacted the Docker daemon.
 2. The Docker daemon pulled the "hello-world" image from the Docker Hub.
    (amd64)
 3. The Docker daemon created a new container from that image which runs the
    executable that produces the output you are currently reading.
 4. The Docker daemon streamed that output to the Docker client, which sent it
    to your terminal.
       
```

### Вывод `docker version`

```text
Client: Docker Engine - Community
 Version:           29.10.2
 API version:       1.57
 Go version:        go1.27.5
 Git commit:        57d3ebd
 Built:             Thu Dec 10 20:26:19 2026
 OS/Arch:           linux/amd64
 Context:           default

Server: Docker Engine - Community
 Engine:
  Version:          29.10.2
  API version:      1.57 (minimum version 1.40)
  Go version:       go1.27.5
  Git commit:       d47b472
  Built:            Thu Dec 10 20:26:11 2026
  OS/Arch:          linux/amd64
  Experimental:     false
 containerd:
  Version:          v2.4.3
  GitCommit:        4c315d1b6e22360ebab31214e9e4302f503988df
 runc:
  Version:          1.5.3
  GitCommit:        v1.5.3-0-g46365c62
 docker-init:
  Version:          0.19.0
  GitCommit:        de40ad0
       
```

### Фрагмент `docker system info`

```text
Client: Docker Engine - Community
 Version:    29.10.2
 Context:    default
 Debug Mode: false
 Plugins:
  buildx: Docker Buildx (Docker Inc.)
    Version:  v0.39.1
    Path:     /usr/libexec/docker/cli-plugins/docker-buildx
  compose: Docker Compose (Docker Inc.)
    Version:  v5.8.1
    Path:     /usr/libexec/docker/cli-plugins/docker-compose

Server:
 Containers: 2
  Running: 0
  Paused: 0
  Stopped: 2
 Images: 1
 Server Version: 29.10.2
 Storage Driver: overlayfs
  driver-type: io.containerd.snapshotter.v1
 Logging Driver: json-file
 Cgroup Driver: systemd
 Cgroup Version: 2
```

На момент проверки Docker Engine имел версию 29.10.2. Использовался драйвер хранения `overlayfs`. В Docker числились один образ и два остановленных контейнера.

## Часть 2. Первые контейнеры

Для проверки жизненного цикла из образа `nginx` создан контейнер `web1`. После создания он находился в состоянии `Created`, после запуска и остановки — в `Exited (0)`. Контейнер `web2` запущен в фоне, а `u1` — интерактивно из образа Ubuntu. Одноразовый запуск `ubuntu echo` выполнен с `--rm`, поэтому временный контейнер удалился после завершения команды.

### Состояния контейнеров

```text
debian# docker ps
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES
       
debian# docker ps -a
CONTAINER ID   IMAGE         COMMAND                  CREATED          STATUS                      PORTS     NAMES
3cfd9e1ab459   nginx         "/docker-entrypoint.…"   9 seconds ago    Created                               web1
582c0d8b2d5a   hello-world   "/hello"                 35 minutes ago   Exited (0) 35 minutes ago             fervent_williamson
d75931b21cd3   hello-world   "/hello"                 39 minutes ago   Exited (0) 39 minutes ago             great_ritchie
       
```

```text
debian# docker run --rm ubuntu echo 'Hello, Docker!'
Hello, Docker!
debian# docker ps -a
CONTAINER ID   IMAGE         COMMAND                  CREATED              STATUS                               PORTS    NAMES
1cd3d0ddc3ea   ubuntu        "bash"                   About a minute ago   Exited (127) About a minute ago              u1
c37909f94cab   nginx         "/docker-entrypoint.…"   2 minutes ago        Up 2 minutes                         80/tcp   web2
3cfd9e1ab459   nginx         "/docker-entrypoint.…"   3 minutes ago        Exited (0) 2 minutes ago                     web1
582c0d8b2d5a   hello-world   "/hello"                 39 minutes ago       Exited (0) 39 minutes ago                    fervent_williamson
d75931b21cd3   hello-world   "/hello"                 43 minutes ago       Exited (0) 43 minutes ago                    great_ritchie
```

`docker create` подготавливает контейнер к запуску, а `docker run` создаёт и сразу запускает его. Первый вывод `docker ps` содержит только заголовок. В последующем выводе `docker ps -a` у `web2` указан статус `Up`, а у `web1` и `u1` — `Exited`.

### Процессы `web2`

```text
debian# docker top web2
UID    PID     PPID    C  STIME  TTY  TIME      CMD
root   10024   10002   0  21:13  ?    00:00:00  nginx: master process nginx -g daemon off;
tss    10073   10024   0  21:13  ?    00:00:00  nginx: worker process
tss    10074   10024   0  21:13  ?    00:00:00  nginx: worker process
```

Главный процесс nginx имеет PID `10024` в пространстве имён хоста. В стандартном пространстве имён контейнера главный процесс получает PID 1. Хост видит процессы контейнера, поскольку они выполняются на том же ядре Linux. Для сопоставления PID используются `ps -ef` на хосте и поле `NSpid` в `/proc/10024/status`.

### Потребление ресурсов и ограничения `web3`

Для `web3` предусмотрены ограничения `--memory=256m` и `--cpus=0.5`. Снимок статистики получен через `docker stats --no-stream`, а лимит памяти взят из `docker inspect web3`.

```text
debian# docker stats --no-stream
CONTAINER ID   NAME   CPU %   MEM USAGE / LIMIT     MEM %   NET I/O          BLOCK I/O     PIDS
55166784eac0   web3   0.00%   3.371MiB / 256MiB      1.32%   3.33kB / 126B    0B / 12.3kB   3
c37909f94cab   web2   0.00%   3.379MiB / 1.927GiB    0.17%   4.11kB / 126B    0B / 12.3kB   3
```

```text
"Memory": 268435456,
```

Из вывода `docker inspect` также сохранено поле сетевого адреса.

```text
"IPAddress": "172.17.0.3",
```

### Однострочник с подтверждением удаления

```bash
IFS= read -r name; if [ "$name" = "I AM SURE" ]; then docker ps -aq | xargs -r docker rm -f; else echo 'CANCELED'; fi
```

`read` считывает строку целиком. При точном совпадении с `I AM SURE` команда `docker ps -aq` передаёт идентификаторы всех контейнеров в `docker rm -f`. Ключ `-r` у `xargs` пропускает удаление при пустом списке.

Проверки в порядке запуска. В первом случае выведены ID удалённых контейнеров, во втором вывод пуст, в третьем показано сообщение об отмене.

```text
debian# IFS= read -r name; if [ "$name" = "I AM SURE" ]; then docker ps -aq | xargs -r docker rm -f; else echo 'CANCELED'; fi
I AM SURE
b6f68af483ba
725f8a92f773
bbc60d922626
debian# IFS= read -r name; if [ "$name" = "I AM SURE" ]; then docker ps -aq | xargs -r docker rm -f; else echo 'CANCELED'; fi
I AM SURE
debian# IFS= read -r name; if [ "$name" = "I AM SURE" ]; then docker ps -aq | xargs -r docker rm -f; else echo 'CANCELED'; fi
kdcsdkdfs
CANCELED
```

## Часть 3. Образ и контейнер: commit и Dockerfile

В контейнере `base` из образа Ubuntu установлен редактор `nano`. Изменения файловой системы просмотрены командой `docker diff`. Затем изменяемый слой контейнера сохранён в образ `my_ubuntu_nano` с помощью `docker commit base my_ubuntu_nano`. Отдельно из Dockerfile собран образ `my-ubuntu:1.0` с `nano` и `ping`.

### Изменения в `base`

Первые 20 строк `docker diff base`.

```text
C /root
A /root/.bash_history
C /etc
A /etc/nanorc
C /etc/alternatives
A /etc/alternatives/pico
A /etc/alternatives/editor
C /usr
C /usr/share
C /usr/share/info
A /usr/share/info/nano.info.gz
C /usr/share/lintian
C /usr/share/lintian/overrides
A /usr/share/lintian/overrides/nano
A /usr/share/nano
A /usr/share/nano/groff.nanorc
A /usr/share/nano/po.nanorc
A /usr/share/nano/python.nanorc
A /usr/share/nano/asm.nanorc
A /usr/share/nano/debian.nanorc
       
```

`A` обозначает добавление файла или каталога, `C` — изменение, `D` — удаление.

### Проверка `nano` в исходном образе `ubuntu`

```text
debian# docker run --rm ubuntu which nano
debian#
```

В новом контейнере на исходном образе `ubuntu` команда `which nano` не вывела путь. Установка в `base` затронула его изменяемый слой. Образ `my_ubuntu_nano` хранит зафиксированный слой самостоятельно, поэтому удаление `base` не удаляет установленный в этом образе редактор.

### Dockerfile и проверка сборки

```dockerfile
FROM ubuntu:24.04

RUN apt-get update && apt-get install -y nano iputils-ping

CMD ["/bin/bash"]
       
```

Для сборки использована команда `docker build -t my-ubuntu:1.0 .`. Проверка образа из Dockerfile показала пути к `nano` и `ping`.

```text
debian# docker run --rm my-ubuntu:1.0 which nano ping
/usr/bin/nano
/usr/bin/ping
```

### Образы и история слоёв

```text
debian# docker images
IMAGE                  ID             DISK USAGE   CONTENT SIZE   EXTRA
hello-world:latest     8c1bdbe92e92       25.9kB         9.49kB
my-ubuntu:1.0          60148c39eeba        217MB         70.3MB
my_ubuntu_nano:latest   88d929d57ddf        242MB         76.2MB
nginx:latest           d7651a0bea49        244MB         66.9MB
ubuntu:latest          a8417def3fc3        163MB         45.9MB    U
```

```text
debian# docker image history my_ubuntu_nano
IMAGE          CREATED          CREATED BY                                         SIZE     COMMENT
88d929d57ddf   15 minutes ago   /bin/bash                                          48.5MB
a8417def3fc3   3 weeks ago      umoci raw add-layer --image /home/buildd/roc…       12.3kB   Add rock control metadata
<missing>      3 weeks ago      umoci config --image /home/buildd/rockcraft-…      0B       Set annotations
<missing>      3 weeks ago      umoci config --image /home/buildd/rockcraft-…      0B       Set labels
<missing>      3 weeks ago      umoci config --image /home/buildd/rockcraft-…      0B       Set default PATH for bare-based rock
<missing>      3 weeks ago      umoci config --image /home/buildd/rockcraft-…      0B       Set default commands
<missing>      3 weeks ago      umoci config --image /home/buildd/rockcraft-…      0B       Set entrypoint
<missing>      3 weeks ago      umoci raw add-layer --image /home/buildd/roc…       117MB
```

```text
debian# docker image history my-ubuntu:1.0
IMAGE          CREATED         CREATED BY                                         SIZE     COMMENT
60148c39eeba   7 minutes ago   CMD ["/bin/bash"]                                  0B       buildkit.dockerfile.v0
<missing>      7 minutes ago   RUN /bin/sh -c apt-get update && apt-get ins…       59.3MB   buildkit.dockerfile.v0
<missing>      5 days ago      /bin/sh -c #(nop)  CMD ["/bin/bash"]                 0B
<missing>      5 days ago      /bin/sh -c #(nop) ADD file:386e8095830c34a79…       87.7MB
<missing>      5 days ago      /bin/sh -c #(nop) LABEL org.opencontainers.…       0B
<missing>      5 days ago      /bin/sh -c #(nop)  ARG LAUNCHPAD_BUILD_ARCH         0B
<missing>      5 days ago      /bin/sh -c #(nop)  ARG RELEASE                      0B
```

Размер на диске для `my_ubuntu_nano` составил 242 МБ, а для `my-ubuntu:1.0` — 217 МБ. У образа из `commit` появился слой 48,5 МБ с командой `/bin/bash`. История образа, собранного из Dockerfile, показывает инструкции `RUN` и `CMD` и пометку BuildKit. У образов также различаются базовые слои, поэтому разница в размерах относится к образам целиком.

## Часть 4. Данные и сеть

### Монтирование каталога хоста и копирование файлов

Каталог `/tmp/realdir` подключён к `/app` контейнера `d1`. Команда `ls` в контейнере показала файл из каталога хоста. Затем выполнено копирование файла с хоста в контейнер и обратно.

```text
debian# cd /tmp
debian# cd realdir
debian# docker run -d --name d1 -v /tmp/realdir:/app ubuntu sleep infinity
ee1e955e8e4c3ac5fb345d06f586277b55d75bb7ba30f94be4fff396157b73fe
debian# docker exec d1 ls /app
test_file
debian# touch test_file_2
debian# ls
test_file  test_file_2
```

Позднее из каталога хоста `/tmp/realdir` выполнены `ls` и копирование через `docker cp`.

```text
debian# ls
test_file  test_file_2  testtest
debian# touch test3
debian# docker cp test3 d1:/app/test.txt
Successfully copied 0B (transferred 1.54kB) to d1:/app/test.txt
debian# docker cp d1:/app/test.txt test4
Successfully copied 0B (transferred 1.54kB) to /tmp/realdir/test4
```

### Именованный том

Том `my_data` смонтирован в `/data` контейнера `d2`. После удаления `d2` тот же том подключён к `d3`. Каталог тома на хосте определён через `docker volume inspect`.

```text
debian# docker volume create my_data
my_data
debian# docker run -d --name d2 -v my_data:/data ubuntu sleep infinity
a31d4684f278a93e751580fb402fa1dd077263e8770d7ee8bb24bc03202cae2e
debian# docker rm -f d2
d2
debian# docker run -d --name d3 -v my_data:/data ubuntu sleep infinity
db5f0af633a50ac3020b87e27d96cb3a2c0d2e7626fd62df0821f1352d1309d2
debian# docker volume ls
DRIVER    VOLUME NAME
local     my_data
debian# docker volume inspect my_data
[
    {
        "CreatedAt": "2026-12-21T00:00:41+03:00",
        "Driver": "local",
        "Labels": null,
        "Mountpoint": "/var/lib/docker/volumes/my_data/_data",
        "Name": "my_data",
        "Options": null,
        "Scope": "local"
    }
]
```

При bind mount путь на хосте выбирается при запуске контейнера. Именованный том создаётся и обслуживается Docker, а контейнер указывает его имя и точку монтирования.

### Публикация порта nginx

Порт 80 контейнера `web` опубликован на порту 8080 виртуальной машины. Запрос `curl` вернул стандартную страницу nginx. В выводе `ss` порт 8080 обслуживает `docker-proxy` на IPv4 и IPv6.

```text
debian# docker run -d --name web -p 8080:80 nginx
3bc457fe6aad5c6dcc44c08d7d36c56b8ff807d32236568674a26bfd21f6b38f
debian# curl http://localhost:8080
<!DOCTYPE html>
<html>
<head>
<title>Welcome to nginx!</title>
<style>
html { color-scheme: light dark; }
body { width: 35em; margin: 0 auto;
font-family: Tahoma, Verdana, Arial, sans-serif; }
</style>
</head>
<body>
<h1>Welcome to nginx!</h1>
<p>If you see this page, nginx is successfully installed and working.
Further configuration is required for the web server, reverse proxy,
API gateway, load balancer, content cache, or other features.</p>

<p>For online documentation and support please refer to
<a href="https://nginx.org/">nginx.org</a>.<br/>
To engage with the community please visit
<a href="https://community.nginx.org/">community.nginx.org</a>.<br/>
For enterprise grade support, professional services or additional
security features and capabilities please refer to
<a href="https://f5.com/nginx">f5.com/nginx</a>.</p>

<p><em>Thank you for using nginx.</em></p>
</body>
</html>
```

Строки для порта 8080 из `ss`.

```text
debian# sudo ss -ltnp
State    Recv-Q  Send-Q  Local Address:Port   Peer Address:Port  Process
LISTEN   0       4096    0.0.0.0:8080          0.0.0.0:*          users:(("docker-proxy",pid=15106,fd=8))
LISTEN   0       4096    [::]:8080             [::]:*             users:(("docker-proxy",pid=15112,fd=8))
```

### Пользовательская сеть

Создана сеть `my_network` с драйвером `bridge`. К ней подключены контейнеры `u1` и `u2`. Встроенный DNS Docker позволяет обращаться к соседнему контейнеру по имени. В выводе `docker network inspect` видны адреса обоих контейнеров в подсети `172.18.0.0/16`.

```bash
docker network create my_network
docker run -dit --name u1 --network my_network my-ubuntu:1.0
docker run -dit --name u2 --network my_network my-ubuntu:1.0
```

```text
debian# docker network ls
NETWORK ID     NAME         DRIVER    SCOPE
473200b35588   bridge       bridge    local
050c7419b584   host         host      local
c38934b3386e   my_network   bridge    local
2f0433043349   none         null      local
debian# docker network inspect my_network
[
    {
        "Name": "my_network",
        "Id": "c38934b3386e92d131cb6c6aff1df5b2d25e496881c8d09e60e902c96cc809e3",
        "Created": "2026-12-21T00:09:48.145665159+03:00",
        "Scope": "local",
        "Driver": "bridge",
        "EnableIPv4": true,
        "EnableIPv6": false,
        "IPAM": {
            "Driver": "default",
            "Options": {},
            "Config": [
                {
                    "Subnet": "172.18.0.0/16",
                    "Gateway": "172.18.0.1"
                }
            ]
        },
        "Internal": false,
        "Attachable": false,
        "Ingress": false,
        "ConfigFrom": {
            "Network": ""
        },
        "ConfigOnly": false,
        "Options": {},
        "Labels": {},
        "Containers": {
            "2a6781295deb44115d388f4972d180fe13783e27b348ab06a40ed4dd5b7d7b0d": {
                "Name": "u1",
                "EndpointID": "624b9f65cb55b051c849fc9d428925ed415a87bc757a08a49c9334ed7d6947ad",
                "MacAddress": "ea:ee:73:16:d5:a9",
                "IPv4Address": "172.18.0.2/16",
                "IPv6Address": ""
            },
            "e4ca7acbc8d91bfe9231756e01ff882705da3f250686202f0097e030c8ee4439": {
                "Name": "u2",
                "EndpointID": "0e73181633d27885208d49dd8c527f14cb33af521e920496aa2832fa7e737844",
                "MacAddress": "4a:f7:9c:5b:7b:3d",
                "IPv4Address": "172.18.0.3/16",
                "IPv6Address": ""
            }
        },
        "Status": {
            "IPAM": {
                "Subnets": {
                    "172.18.0.0/16": {
                        "IPsInUse": 5,
                        "DynamicIPsAvailable": 65531
                    }
                }
            }
        }
    }
]
       
```

## Часть 5. Практика: WordPress и MySQL

### Блок А. Запуск с параметрами в командной строке

MySQL и WordPress запущены в общей сети `wp_net`. WordPress использует имя `wp_db` как адрес сервера базы данных. Данные MySQL и каталог `wp-content` вынесены в каталоги хоста. К сайту обращались через порт 8080 виртуальной машины.

Команды запуска приведены с учебными паролями.

```bash
docker run -dit --name wp_db \
  -v /wp/db_data:/var/lib/mysql \
  -e MYSQL_ROOT_PASSWORD=lab_root_password \
  -e MYSQL_DATABASE=wordpress \
  -e MYSQL_USER=vanya \
  -e MYSQL_PASSWORD=lab_wordpress_password \
  --network wp_net mysql:8.0

docker run -dit --name wp_web \
  -v /wp/wp_data:/var/www/html/wp-content \
  -p 8080:80 \
  -e WORDPRESS_DB_HOST=wp_db \
  -e WORDPRESS_DB_NAME=wordpress \
  -e WORDPRESS_DB_USER=vanya \
  -e WORDPRESS_DB_PASSWORD=lab_wordpress_password \
  --network wp_net wordpress:6.8-php8.3-apache
```

### Блок Б. Запуск с env-файлами и ограничениями

При пересоздании контейнеров используются те же каталоги данных и та же сеть. Параметры MySQL и WordPress вынесены в `db.env` и `wp.env`. Команды запуска задают каждому контейнеру 512 МиБ памяти и лимит CPU 0,5.

```bash
docker run -d \
  --name wp_db \
  --network wp_net \
  -v /wp/db_data:/var/lib/mysql \
  --env-file db.env \
  --memory=512m \
  --cpus=0.5 \
  mysql:8.0

docker run -d \
  --name wp_app \
  --network wp_net \
  -v /wp/wp_data:/var/www/html/wp-content \
  -p 8080:80 \
  --env-file wp.env \
  --memory=512m \
  --cpus=0.5 \
  wordpress:6.8-php8.3-apache
       
```

| Ключ | Назначение |
|---|---|
| `-d` | Запускает контейнер в фоне. |
| `-i` | Оставляет стандартный ввод открытым. |
| `-t` | Выделяет псевдотерминал. В блоке А три коротких ключа объединены в `-dit`. |
| `--name` | Задаёт имя контейнера. Имя `wp_db` также используется как адрес базы внутри сети. |
| `--network wp_net` | Подключает контейнер к сети приложения. |
| `-v` | Монтирует указанный слева каталог хоста в путь справа внутри контейнера. |
| `-p 8080:80` | Публикует порт 80 WordPress на порту 8080 виртуальной машины. |
| `-e ИМЯ=значение` | Передаёт отдельную переменную окружения. |
| `--env-file` | Загружает переменные окружения из файла. Относительные пути вычисляются от текущего каталога. |
| `--memory=512m` | Ограничивает память контейнера 512 МиБ. |
| `--cpus=0.5` | Ограничивает процессорное время контейнера эквивалентом половины одного CPU. |

`MYSQL_ROOT_PASSWORD` задаёт пароль администратора MySQL, а `MYSQL_DATABASE`, `MYSQL_USER` и `MYSQL_PASSWORD` задают имя БД и учётные данные приложения. Переменные `WORDPRESS_DB_NAME`, `WORDPRESS_DB_USER` и `WORDPRESS_DB_PASSWORD` передают WordPress те же значения. `WORDPRESS_DB_HOST` определяет адрес базы.

#### `db.env`

```dotenv
# Учебная конфигурация MySQL
MYSQL_ROOT_PASSWORD=lab_root_password
MYSQL_DATABASE=wordpress
MYSQL_USER=vanya
MYSQL_PASSWORD=lab_wordpress_password
```

#### `wp.env`

```dotenv
# Учебная конфигурация WordPress
WORDPRESS_DB_HOST=wp_db
WORDPRESS_DB_NAME=wordpress
WORDPRESS_DB_USER=vanya
WORDPRESS_DB_PASSWORD=lab_wordpress_password
```

Права `600` позволяют читать и изменять файлы их владельцу, `root`. Вывод снят для файлов на стенде.

```text
debian# ls -l wp.env
-rw------- 1 root root 112 дек 21 02:43 wp.env
debian# cd ..
debian# cd db_data
debian# ls -l db.env
-rw------- 1 root root 100 дек 21 02:40 db.env
```

### Проверка сайта

```text
debian# docker ps
CONTAINER ID   IMAGE                            COMMAND                  CREATED              STATUS               PORTS                                     NAMES
e7ab355d01de   wordpress:6.8-php8.3-apache       "docker-entrypoint.s…"   About a minute ago   Up About a minute    0.0.0.0:8080->80/tcp, [::]:8080->80/tcp    wp_app
8280fcbfd7be   mysql:8.0                         "docker-entrypoint.s…"   8 minutes ago        Up 8 minutes         3306/tcp, 33060/tcp                       wp_db
```

```text
debian# curl -I http://localhost:8080
curl: (56) Recv failure: Соединение разорвано другой стороной
debian# curl -I http://localhost:8080
HTTP/1.1 200 OK
Date: Sun, 20 Dec 2026 23:53:16 GMT
Server: Apache/2.4.65 (Debian)
X-Powered-By: PHP/8.3.28
Link: <http://127.0.0.1:8080/index.php?rest_route=/>; rel="https://api.w.org/"
Content-Type: text/html; charset=UTF-8
```

В браузере показана опубликованная запись WordPress «Линукс» в рубрике «Без рубрики».

> Два часа ночи. Пишу последнюю лабу по Линуксу. Устал.  
> Пока жив.

## Часть 6. Раздел «Docker» в скрипте инвентаризации

В `script_passport_v5.sh` добавлен сбор сведений о Docker. Сначала скрипт проверяет наличие команды `docker` и состояние службы. При работающей службе он получает версии клиента и сервера, список образов и список запущенных контейнеров. Результат записывается во временный файл и переносится в раздел `===Docker===` общего отчёта.

### `script_passport_v5.sh`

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
```

### Примеры вывода для трёх состояний Docker

#### 1. Docker не установлен

```text
===ИНФОРМАЦИЯ О ДАТЕ===
Ср 23 дек 2026 00:02:37 MSK

===ИНФОРМАЦИЯ О ХОСТЕ===
debian

===ИНФОРМАЦИЯ О ПОЛЬЗОВАТЕЛЯХ, ВОШЕДШИХ В СИСТЕМУ===
vanya    sshd pts/0   2026-12-23 00:01 (10.0.2.2)
Debian-gdm seat0        2026-12-22 23:53
Debian-gdm tty1         2026-12-22 23:53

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
script_passport_v5.sh
scrrr.sh
ubuntu_project
wp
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
Mem:           1,9Gi       731Mi       814Mi       5,5Mi       585Mi       1,2Gi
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
root             pts/0                                               Wed Dec 23 00:02:32 +0300 2026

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
vanya            ssh      10.0.2.2                                   Wed Dec 23 00:01:37 +0300 2026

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
   1057    1027 Debian-+ 12.5 /usr/bin/gnome-shell
   1677    1057 Debian-+  6.2 /usr/libexec/mutter-x11-frames
   1687       1 Debian-+  3.2 /usr/libexec/ibus-x11 --kill-daemon
   1253    1057 Debian-+  3.1 /usr/bin/Xwayland :1024 -rootless -noreset -accessx -core -auth /run/user/110/.mutter-Xwaylandauth.XE5U03 -listenfd 4 -listenfd 5 -displayfd 6 -initfd 7 -byteswappedclients
    933       1 root      0.4 sshd: /usr/sbin/sshd -D [listener] 0 of 10-100 startups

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
dm-4
dm-5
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
PARTUUID: 6bce6862-01

Имя: /dev/sdh1
Родительский диск: sdh
sdh1
sdh1
dm-2
dm-3
Размер:    2G
   4M
   1G
   1G
   1G
Тип таблицы разделов: -
PARTUUID: 37bf781b-01

Имя: /dev/sdi1
Родительский диск: sdi
sdi1
Размер:    2G
   4G
Тип таблицы разделов: -
PARTUUID: aa850a85-01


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
Занято: 11G
Использование: 61%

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

Устройство: /dev/sdh
Тип:
LVM2_member


ext4
ext4
UUID: -
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/sdh1
Тип: LVM2_member


ext4
ext4
UUID: mAVn3m-6ZcI-Cn3n-UPyl-py0D-iU9j-6d3fq1
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/mapper/gr03-lv_mirror_rmeta_0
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

Устройство: /dev/mapper/gr03-lv_mirror_rimage_0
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

Устройство: /dev/sdi
Тип:
LVM2_member
ext4
UUID: -
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/sdi1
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


===ТОЧКИ МОНТИРОВАНИЯ===
Смонтированные файловые системы:
Источник: /dev/sda1
Точка монтирования: /
Тип: ext4
Опции: rw,relatime,errors=remount-ro

Источник: /dev/mapper/gr03-lv_mirror
Точка монтирования: /mnt/vol3
Тип: ext4
Опции: rw,relatime

Источник: /dev/mapper/gr01-lv_linear
Точка монтирования: /mnt/vol1
Тип: ext4
Опции: rw,relatime

Источник: /dev/mapper/gr02-lv_stripe
Точка монтирования: /mnt/vol2
Тип: ext4
Опции: rw,relatime,stripe=32

Несмонтированные записи из fstab:
UUID=7d74bc72-71dc-4601-9d9e-a17b0d850696 -> none (не смонтирована)
/dev/sr0 -> /media/cdrom0 (не смонтирована)

===LVM===
Физические тома:
  /dev/sdc1|<2,00g|0 |gr01
  /dev/sdd1|<2,00g|1016,00m|gr03
  /dev/sde1|<2,00g|0 |gr01
  /dev/sdf1|<2,00g|0 |gr02
  /dev/sdg1|<2,00g|0 |gr02
  /dev/sdh1|<2,00g|1016,00m|gr03
  /dev/sdi1|<2,00g|<1,99g|gr01

Группы томов:
  gr01|<5,99g|<1,99g
  gr02|3,99g|0
  gr03|3,99g|1,98g

Логические тома:
  lv_linear|gr01|4,00g|linear|/dev/sdc1(0)
  lv_linear|gr01|4,00g|linear|/dev/sde1(0)
  lv_linear|gr01|4,00g|linear|/dev/sdi1(0)
  lv_stripe|gr02|3,99g|striped|/dev/sdf1(0),/dev/sdg1(0)
  lv_mirror|gr03|1,00g|raid1|lv_mirror_rimage_0(0),lv_mirror_rimage_1(0)
  [lv_mirror_rimage_0]|gr03|1,00g|linear|/dev/sdh1(1)
  [lv_mirror_rimage_1]|gr03|1,00g|linear|/dev/sdd1(1)
  [lv_mirror_rmeta_0]|gr03|4,00m|linear|/dev/sdh1(0)
  [lv_mirror_rmeta_1]|gr03|4,00m|linear|/dev/sdd1(0)

===Docker===
Docker не установлен

```

#### 2. Docker работает с контейнерами

```text
===ИНФОРМАЦИЯ О ДАТЕ===
Ср 23 дек 2026 00:02:37 MSK

===ИНФОРМАЦИЯ О ХОСТЕ===
debian

===ИНФОРМАЦИЯ О ПОЛЬЗОВАТЕЛЯХ, ВОШЕДШИХ В СИСТЕМУ===
vanya    sshd pts/0   2026-12-23 00:01 (10.0.2.2)
Debian-gdm seat0        2026-12-22 23:53
Debian-gdm tty1         2026-12-22 23:53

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
script_passport_v5.sh
scrrr.sh
ubuntu_project
wp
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
Mem:           1,9Gi       731Mi       814Mi       5,5Mi       585Mi       1,2Gi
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
root             pts/0                                               Wed Dec 23 00:02:32 +0300 2026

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
vanya            ssh      10.0.2.2                                   Wed Dec 23 00:01:37 +0300 2026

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
   1057    1027 Debian-+ 12.5 /usr/bin/gnome-shell
   1677    1057 Debian-+  6.2 /usr/libexec/mutter-x11-frames
   1015       1 root      5.0 /usr/bin/dockerd -H fd:// --containerd=/run/containerd/containerd.sock
   1687       1 Debian-+  3.2 /usr/libexec/ibus-x11 --kill-daemon
   1253    1057 Debian-+  3.1 /usr/bin/Xwayland :1024 -rootless -noreset -accessx -core -auth /run/user/110/.mutter-Xwaylandauth.XE5U03 -listenfd 4 -listenfd 5 -displayfd 6 -initfd 7 -byteswappedclients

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
dm-4
dm-5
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
PARTUUID: 6bce6862-01

Имя: /dev/sdh1
Родительский диск: sdh
sdh1
sdh1
dm-2
dm-3
Размер:    2G
   4M
   1G
   1G
   1G
Тип таблицы разделов: -
PARTUUID: 37bf781b-01

Имя: /dev/sdi1
Родительский диск: sdi
sdi1
Размер:    2G
   4G
Тип таблицы разделов: -
PARTUUID: aa850a85-01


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
Занято: 11G
Использование: 61%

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

Устройство: /dev/sdh
Тип:
LVM2_member


ext4
ext4
UUID: -
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/sdh1
Тип: LVM2_member


ext4
ext4
UUID: mAVn3m-6ZcI-Cn3n-UPyl-py0D-iU9j-6d3fq1
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/mapper/gr03-lv_mirror_rmeta_0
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

Устройство: /dev/mapper/gr03-lv_mirror_rimage_0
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

Устройство: /dev/sdi
Тип:
LVM2_member
ext4
UUID: -
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/sdi1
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


===ТОЧКИ МОНТИРОВАНИЯ===
Смонтированные файловые системы:
Источник: /dev/sda1
Точка монтирования: /
Тип: ext4
Опции: rw,relatime,errors=remount-ro

Источник: /dev/mapper/gr03-lv_mirror
Точка монтирования: /mnt/vol3
Тип: ext4
Опции: rw,relatime

Источник: /dev/mapper/gr01-lv_linear
Точка монтирования: /mnt/vol1
Тип: ext4
Опции: rw,relatime

Источник: /dev/mapper/gr02-lv_stripe
Точка монтирования: /mnt/vol2
Тип: ext4
Опции: rw,relatime,stripe=32

Несмонтированные записи из fstab:
UUID=7d74bc72-71dc-4601-9d9e-a17b0d850696 -> none (не смонтирована)
/dev/sr0 -> /media/cdrom0 (не смонтирована)

===LVM===
Физические тома:
  /dev/sdc1|<2,00g|0 |gr01
  /dev/sdd1|<2,00g|1016,00m|gr03
  /dev/sde1|<2,00g|0 |gr01
  /dev/sdf1|<2,00g|0 |gr02
  /dev/sdg1|<2,00g|0 |gr02
  /dev/sdh1|<2,00g|1016,00m|gr03
  /dev/sdi1|<2,00g|<1,99g|gr01

Группы томов:
  gr01|<5,99g|<1,99g
  gr02|3,99g|0
  gr03|3,99g|1,98g

Логические тома:
  lv_linear|gr01|4,00g|linear|/dev/sdc1(0)
  lv_linear|gr01|4,00g|linear|/dev/sde1(0)
  lv_linear|gr01|4,00g|linear|/dev/sdi1(0)
  lv_stripe|gr02|3,99g|striped|/dev/sdf1(0),/dev/sdg1(0)
  lv_mirror|gr03|1,00g|raid1|lv_mirror_rimage_0(0),lv_mirror_rimage_1(0)
  [lv_mirror_rimage_0]|gr03|1,00g|linear|/dev/sdh1(1)
  [lv_mirror_rimage_1]|gr03|1,00g|linear|/dev/sdd1(1)
  [lv_mirror_rmeta_0]|gr03|4,00m|linear|/dev/sdh1(0)
  [lv_mirror_rmeta_1]|gr03|4,00m|linear|/dev/sdd1(0)

===Docker===
Версия клиента: 29.10.2
Версия сервера: 29.10.2

Образы Docker:
Репозиторий     Тег     ID      Размер
my-ubuntu       1.0     60148c39eeba    217MB
nginx   latest  d7651a0bea49    244MB
mysql   8.0     7dcddc01f13b    1.1GB
hello-world     latest  8c1bdbe92e92    25.9kB
wordpress       6.8-php8.3-apache       30bff39330d1    1.06GB
ubuntu  latest  a8417def3fc3    163MB

Запущенные контейнеры Docker:
ID	Имя	Образ	Статус	Порты
e7ab355d01de	wp_app	wordpress:6.8-php8.3-apache	Up About a minute	0.0.0.0:8080->80/tcp, [::]:8080->80/tcp
8280fcbfd7be	wp_db	mysql:8.0	Up 8 minutes	3306/tcp, 33060/tcp

```

#### 3. Docker установлен, служба остановлена

```text
===ИНФОРМАЦИЯ О ДАТЕ===
Ср 23 дек 2026 00:02:37 MSK

===ИНФОРМАЦИЯ О ХОСТЕ===
debian

===ИНФОРМАЦИЯ О ПОЛЬЗОВАТЕЛЯХ, ВОШЕДШИХ В СИСТЕМУ===
vanya    sshd pts/0   2026-12-23 00:01 (10.0.2.2)
Debian-gdm seat0        2026-12-22 23:53
Debian-gdm tty1         2026-12-22 23:53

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
script_passport_v5.sh
scrrr.sh
ubuntu_project
wp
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
Mem:           1,9Gi       731Mi       814Mi       5,5Mi       585Mi       1,2Gi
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
root             pts/0                                               Wed Dec 23 00:02:32 +0300 2026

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
vanya            ssh      10.0.2.2                                   Wed Dec 23 00:01:37 +0300 2026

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
   1057    1027 Debian-+ 12.5 /usr/bin/gnome-shell
   1677    1057 Debian-+  6.2 /usr/libexec/mutter-x11-frames
   1687       1 Debian-+  3.2 /usr/libexec/ibus-x11 --kill-daemon
   1253    1057 Debian-+  3.1 /usr/bin/Xwayland :1024 -rootless -noreset -accessx -core -auth /run/user/110/.mutter-Xwaylandauth.XE5U03 -listenfd 4 -listenfd 5 -displayfd 6 -initfd 7 -byteswappedclients
    933       1 root      0.4 sshd: /usr/sbin/sshd -D [listener] 0 of 10-100 startups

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
dm-4
dm-5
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
PARTUUID: 6bce6862-01

Имя: /dev/sdh1
Родительский диск: sdh
sdh1
sdh1
dm-2
dm-3
Размер:    2G
   4M
   1G
   1G
   1G
Тип таблицы разделов: -
PARTUUID: 37bf781b-01

Имя: /dev/sdi1
Родительский диск: sdi
sdi1
Размер:    2G
   4G
Тип таблицы разделов: -
PARTUUID: aa850a85-01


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
Занято: 11G
Использование: 61%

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

Устройство: /dev/sdh
Тип:
LVM2_member


ext4
ext4
UUID: -
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/sdh1
Тип: LVM2_member


ext4
ext4
UUID: mAVn3m-6ZcI-Cn3n-UPyl-py0D-iU9j-6d3fq1
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/mapper/gr03-lv_mirror_rmeta_0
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

Устройство: /dev/mapper/gr03-lv_mirror_rimage_0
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

Устройство: /dev/sdi
Тип:
LVM2_member
ext4
UUID: -
Метка: -
Размер: 949M
Занято: 0
Использование: 0%

Устройство: /dev/sdi1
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


===ТОЧКИ МОНТИРОВАНИЯ===
Смонтированные файловые системы:
Источник: /dev/sda1
Точка монтирования: /
Тип: ext4
Опции: rw,relatime,errors=remount-ro

Источник: /dev/mapper/gr03-lv_mirror
Точка монтирования: /mnt/vol3
Тип: ext4
Опции: rw,relatime

Источник: /dev/mapper/gr01-lv_linear
Точка монтирования: /mnt/vol1
Тип: ext4
Опции: rw,relatime

Источник: /dev/mapper/gr02-lv_stripe
Точка монтирования: /mnt/vol2
Тип: ext4
Опции: rw,relatime,stripe=32

Несмонтированные записи из fstab:
UUID=7d74bc72-71dc-4601-9d9e-a17b0d850696 -> none (не смонтирована)
/dev/sr0 -> /media/cdrom0 (не смонтирована)

===LVM===
Физические тома:
  /dev/sdc1|<2,00g|0 |gr01
  /dev/sdd1|<2,00g|1016,00m|gr03
  /dev/sde1|<2,00g|0 |gr01
  /dev/sdf1|<2,00g|0 |gr02
  /dev/sdg1|<2,00g|0 |gr02
  /dev/sdh1|<2,00g|1016,00m|gr03
  /dev/sdi1|<2,00g|<1,99g|gr01

Группы томов:
  gr01|<5,99g|<1,99g
  gr02|3,99g|0
  gr03|3,99g|1,98g

Логические тома:
  lv_linear|gr01|4,00g|linear|/dev/sdc1(0)
  lv_linear|gr01|4,00g|linear|/dev/sde1(0)
  lv_linear|gr01|4,00g|linear|/dev/sdi1(0)
  lv_stripe|gr02|3,99g|striped|/dev/sdf1(0),/dev/sdg1(0)
  lv_mirror|gr03|1,00g|raid1|lv_mirror_rimage_0(0),lv_mirror_rimage_1(0)
  [lv_mirror_rimage_0]|gr03|1,00g|linear|/dev/sdh1(1)
  [lv_mirror_rimage_1]|gr03|1,00g|linear|/dev/sdd1(1)
  [lv_mirror_rmeta_0]|gr03|4,00m|linear|/dev/sdh1(0)
  [lv_mirror_rmeta_1]|gr03|4,00m|linear|/dev/sdd1(0)

===Docker===
Docker установлен, служба не запущена

```

### Вывод логов

Содержимое файла `PASSPORT/log/report.log`.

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
Скрипт был запущен: Ср 09 дек 2026 00:01:51 MSK. Версия файла репорта - v4.
Скрипт был запущен: Ср 09 дек 2026 00:03:51 MSK. Версия файла репорта - v4.
Скрипт был запущен: Ср 23 дек 2026 00:02:49 MSK. Версия файла репорта - v5.
```

## Ответы на контрольные вопросы

1. **Контейнер и виртуальная машина.** Виртуальная машина запускает гостевую ОС со своим ядром. Контейнер использует ядро хоста. Пространства имён Linux изолируют видимые процессы, сеть и точки монтирования, а cgroups учитывают и ограничивают ресурсы.
2. **Образ и контейнер.** Образ состоит из слоёв только для чтения. У контейнера поверх них есть собственный слой записи. При удалении контейнера этот слой удаляется, а данные в подключённых томах и каталогах хоста сохраняются. Установка `nano` в `base` изменила только слой записи `base`.
3. **`docker commit` и `docker diff`.** `docker diff` показывает добавленные, изменённые и удалённые пути. `docker commit` превращает изменения слоя записи в новый слой образа. Данные из подключённых томов и каталогов хоста в него не входят.
4. **Сравнение `commit` и Dockerfile.** В истории `commit` теряется последовательность команд, сборку трудно повторить и проверить, а итоговый слой может содержать кэш, историю оболочки или случайные файлы. `commit` подходит для временного снимка при эксперименте или отладке.
5. **Доступность MySQL.** Порты `3306/tcp` и `33060/tcp` видны в списке контейнеров, но при запуске MySQL они не опубликованы на хосте. WordPress подключается к MySQL внутри `wp_net`.
6. **Сохранение сайта после пересоздания.** База данных WordPress хранится в `/wp/db_data`, а файлы `wp-content` — в `/wp/wp_data`. При пересоздании контейнеры подключают те же каталоги, поэтому WordPress снова получает доступ к записям и файлам.
7. **Автоматический запуск.** При создании контейнера можно указать `--restart unless-stopped` или установить политику командой `docker update --restart unless-stopped ИМЯ`. При запуске Docker ранее работавший контейнер возобновит работу. Вручную остановленный контейнер останется остановленным.
8. **Версия образа.** Тег указывается после двоеточия, например `mysql:8.0`. Тег `latest` со временем может указывать на другой образ. Для точного воспроизведения можно зафиксировать digest образа.
9. **Строка запуска процесса.** Команды `ps -ww -p PID -o args=` и `tr '\0' ' ' < /proc/PID/cmdline` показывают аргументы процесса. Для контейнера PID со стороны хоста можно узнать через `docker top` или `docker inspect -f '{{.State.Pid}}' ИМЯ`.
10. **Преимущество `--env-file`.** Значения отделены от команды запуска, поэтому их проще переиспользовать, а пароли не попадают в историю оболочки вместе с командой. Права `600` ограничивают чтение файла. Пользователи с доступом к Docker всё равно могут прочитать окружение контейнера через `docker inspect`.
11. **Массовое удаление.** `docker rm -f $(docker ps -aq)` принудительно удаляет все контейнеры, включая работающие. Проверка строки подтверждения защищает от случайного запуска. Данные bind mount физически находятся в каталоге хоста и сохраняются.
12. **Проверка Docker скриптом.** Наличие команды проверяется через `command -v docker`, а состояние службы — через `systemctl is-active --quiet docker`. При остановленной службе раздел содержит строку «Docker установлен, служба не запущена». Сбор версий, образов и контейнеров в этом случае пропускается.
