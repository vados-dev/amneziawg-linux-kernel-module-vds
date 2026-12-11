# Модуль ядра AmneziaWG VDS
[![GitHub forks](https://img.shields.io/github/forks/amnezia-vpn/amneziawg-linux-kernel-module?style=for-the-badge&logo=github&label=Fork%3A%20amnezia-vpn&labelColor=rgb(0%200%200%20%2F%200%25)&color=151b23)](https://github.com/amnezia-vpn/amneziawg-linux-kernel-module)

<div align="center">

<p align="center">
  <a href="README.md"><img src="https://img.shields.io/badge/Русский-151b23?style=flat-square&logo=readme&logoColor=white&labelColor=0000FF" alt="Русский README" /></a>
  <a href="README_en.md"><img src="https://img.shields.io/badge/English-151b23?style=flat-square&logo=readme&logoColor=gray&labelColor=151b23" alt="English README" /></a>
</p>

<br>

[![License: MIT](https://img.shields.io/badge/License-MIT-brightgreen?style=flat-square&labelColor=151b23&logo=mit)](https://opensource.org/licenses/MIT)
[![Platform](https://img.shields.io/badge/CentOS%209%2B-8A2BE2?style=flat-square&logo=centos&logoColor=white&labelColor=rgb(0%200%200%20%2F%200%25))](https://www.centos.org/)
[![Platform](https://img.shields.io/badge/Ubuntu%2024%20%2F%20Debian%2012%2B-E95420?style=flat-square&logo=ubuntu&logoColor=white&labelColor=rgb(0%200%200%20%2F%200%25))](https://ubuntu.com/)
[![AmneziaWG](https://img.shields.io/badge/AmneziaWG%203.1-red?style=flat-square&logo=wireguard&logoColor=red&labelColor=black)](#)
[![Release](https://img.shields.io/github/v/release/vados-dev/amneziawg-linux-kernel-module-vds?style=flat-square&logo=github&labelColor=rgb(0%200%200%20%2F%200%25))](https://github.com/vados-dev/amneziawg-linux-kernel-module-vds/releases)

[![Release](https://img.shields.io/github/v/tag/vados-dev/amneziawg-linux-kernel-module-vds?style=flat-square&label=%20&logo=github&labelColor=rgb(0%200%200%20%2F%200%25)&color=rgb(0%200%200%20%2F%200%25))](https://github.com/vados-dev/amneziawg-linux-kernel-module-vds/releases)

</div>

---

## Содержание

- [Установка](#установка)
  - [CentOS быстрый старт](#CentOS)
  - [Ubuntu](#ubuntu)
  - [Debian](#debian)
  - [Linux Mint](#linux-mint)
  - [RHEL/CentOS/SUSE/Fedora Core](#rhelcentossusefedora-core)
- [Ручная сборка](#ручная-сборка)
- [Настройка](#настройка)
- [Диагностика](#диагностика)
- [Лицензия](#лицензия)

## Установка

### CentOS быстрый старт
### Способ 1: стабильная версия по тегу (рекомендуется)
Установка без клонирования репозитория: скрипт скачивается во временную папку,
ставит исходники модуля в DKMS-дерево и собирает их там. После установки
временную папку можно удалить — всё нужное уже в `/usr/src/`.
Скрипт сам проверяет права: запускать только под рутом (в CentOS Stream sudo не требуется).

    tmpdir="$(mktemp -d -t setup-amneziawg-mod-XXXXXX)
    cd "$tmpdir"

    # скачать установщик (со стабильного тега):
    tmpdir="$(mktemp -d -t setup-amneziawg-mod-XXXXXX)" && cd "$tmpdir" && \
    curl -fsSLo setup.sh https://raw.githubusercontent.com/vados-dev/amneziawg-linux-kernel-module-vds/testing-3.1.20261113-02-vds/scripts/setup.sh && \
    chmod +x setup.sh && ./setup.sh [flags]
    
    AmneziaWG (VDS) — установка зависимостей и модуля ядра.
    Работает автономно на чистой машине:
    curl -fsSL https://github.com/vados-dev/amneziawg-linux-kernel-module-vds/raw/refs/heads/master/scripts/setup.sh -o setup.sh && bash setup.sh -y [-t v<версия>-vds]
  
    Режимы:
      (без флагов)   зависимости + модуль из готового пакета (копр/репозиторий)
      -l             сборка из локального дерева (src/ рядом с этим скриптом)
      -d             только зависимости
      -k <ver>       целевое ядро, напр. 6.12.0-281.el10.x86_64
                     (пустое значение или без флага = самое свежее из /lib/modules,
                      в CI это обязательно: uname -r показывает ядро хоста, не контейнера)
      -y             не спрашивать подтверждений
      -s             тихая установка: не трогать сеть и сервисы (безопасно для CI)
      -t <ref>       ref для standalone: тег v*-vds или ветка
                     (master/stable/testing-*; по умолчанию master)
      --prebuilt     принудительно готовый пакет (апстрим из copr, БЕЗ правок VDS)
      --remove       удалить модуль (DKMS) и запись автозагрузки

    # зависимости (если ещё не установлены):
    bash setup.sh -d -y

    # сборка и установка модуля (по умолчанию — под текущее ядро):
    bash setup.sh -l -y

    # при необходимости — явно указать ядро:
    bash setup.sh -l -y -k 6.12.0-284.el10.x86_64 -s

    # чистим за собой:
    cd /
    rm -rf "$tmpdir"

    modinfo amneziawg | grep ^version

Для master вместо тега в URL подставь `master`:

    https://raw.githubusercontent.com/vados-dev/amneziawg-linux-kernel-module-vds/master/scripts/setup.sh

### Способ 2: клонирование репозитория (для разработки и стендов)

    git clone https://github.com/vados-dev/amneziawg-linux-kernel-module-vds.git
    cd amneziawg-linux-kernel-module-vds

    # список стабильных версий (новейшая внизу):
    git tag -l 'v*-vds'

    git checkout v3.1.20261113-02-vds
    bash scripts/setup.sh -d -y
    bash scripts/setup.sh -l -y -k 6.12.0-284.el10.x86_64 -s

### Ubuntu

Откройте `Терминал` и выполните следующие шаги:

1. (Необязательно) Обновите систему до последних пакетов, включая доступную версию ядра: `apt-get full-upgrade`.
   После обновления ядра требуется перезагрузка.
2. Убедитесь, что для APT настроены репозитории с исходными кодами: откройте `vi /etc/apt/sources.list` и проверьте,
   что есть хотя бы одна раскомментированная строка, начинающаяся с `deb-src`.
3. Установите зависимости: `sudo apt install -y software-properties-common python3-launchpadlib gnupg2 linux-headers-$(uname -r)`.
4. Выполните `sudo add-apt-repository ppa:amnezia/ppa`.
5. Установите пакет: `sudo apt-get install -y amneziawg`.

### Debian

Откройте `Терминал` и выполните следующие шаги:

1. (Необязательно) Обновите систему до последних пакетов, включая доступную версию ядра: `apt-get full-upgrade`.
   После обновления ядра требуется перезагрузка.
2. Убедитесь, что для APT настроены репозитории с исходными кодами: откройте `vi /etc/apt/sources.list` и проверьте,
   что есть хотя бы одна раскомментированная строка, начинающаяся с `deb-src`.
3. Выполните команды:
```shell
sudo apt install -y software-properties-common python3-launchpadlib gnupg2 linux-headers-$(uname -r)
sudo apt-key adv --keyserver keyserver.ubuntu.com --recv-keys 57290828
echo "deb https://ppa.launchpadcontent.net/amnezia/ppa/ubuntu focal main" | sudo tee -a /etc/apt/sources.list
echo "deb-src https://ppa.launchpadcontent.net/amnezia/ppa/ubuntu focal main" | sudo tee -a /etc/apt/sources.list
sudo apt-get update
sudo apt-get install -y amneziawg
```

### Linux Mint

Откройте `Источники приложений` и убедитесь, что включён пункт `Репозитории исходного кода`
(в разделе `Дополнительные источники`).

Перейдите в раздел `PPA`, добавьте репозиторий `ppa:amnezia/ppa`, сохраните настройки и обновите кэш `apt`.

После этого откройте `Терминал` и выполните:

```shell
sudo apt-get install -y amneziawg
```

### RHEL/CentOS/SUSE/Fedora Core

*Если в вашем дистрибутиве нет поддержки DKMS «из коробки», сначала может потребоваться установить
[EPEL](https://docs.fedoraproject.org/en-US/epel/#_quickstart).*

Откройте `Терминал` и выполните:

```shell
sudo dnf copr enable tigro/amneziawg
sudo dnf install amneziawg-dkms amneziawg-tools
```

Перед установкой настоятельно рекомендуется обновить ядро системы до последней доступной версии и перезагрузиться.

## Ручная сборка

Перед выполнением шагов может потребоваться установить заголовки ядра и пакеты для сборки.

1. В терминале:
    ```shell
    git clone https://github.com/vados-dev/amneziawg-linux-kernel-module-vds.git
    cd amneziawg-linux-kernel-module-vds/src
    ```

2. Если используется современное ядро Linux 5.6+, нужно скачать исходные коды ядра и связать полученное дерево
   с символической ссылкой `kernel`:

    ```shell
    ln -s /path/to/kernel/source kernel
    ```

   Нужно предоставить полное дерево исходных кодов ядра, а не только заголовки.
   **Для старого ядра (<5.6) этот шаг не нужен.**

3. Выполните сборку и установку:
    ```shell
    make
    sudo make install
    ```

   Либо, если система это позволяет, используйте DKMS:
    ```shell
    sudo make dkms-install
    ```

   и
    ```shell
    sudo dkms add -m amneziawg -v $(make print-version)
    sudo dkms build -m amneziawg -v $(make print-version)
    sudo dkms install -m amneziawg -v $(make print-version)
    ```
   или
    ```shell
    sudo dkms install "amneziawg/$(make print-version)"
    ```
   проверка:
    ```shell
    sudo modprobe amneziawg
    ```

## Настройка

> [!IMPORTANT]
> Все параметры должны совпадать на клиенте и сервере, кроме Jc, Jmin и Jmax — они могут различаться.

- Jc — 1 ≤ Jc ≤ 128; рекомендуемый диапазон — от 4 до 12 включительно
- Jmin — Jmax > Jmin < 1280*; рекомендуемое значение — 8
- Jmax — Jmin < Jmax ≤ 1280*; рекомендуемое значение — 80
- S1 — S1 ≤ 1132* (1280* - 148 = 1132); S1 + 56 ≠ S2; рекомендуемый диапазон — от 15 до 150 включительно
- S2 — S2 ≤ 1188* (1280* - 92 = 1188); рекомендуемый диапазон — от 15 до 150 включительно
- H1/H2/H3/H4 — должны быть уникальны между собой; рекомендуемый диапазон — от 5 до 2147483647 включительно

`* В предположении, что базовое интернет-соединение имеет MTU 1280.`

## Диагностика

> [!TIP]
> Дополнительные шаги диагностики см. в [документации Ubuntu Server](https://documentation.ubuntu.com/server/how-to/wireguard-vpn/troubleshooting).

### Включение отладочного логирования

Чтобы получить больше информации, включите динамическую отладку модуля:

```shell
echo "module amneziawg +p" | sudo tee /sys/kernel/debug/dynamic_debug/control
```

Сообщения будут попадать в dmesg; их можно смотреть в реальном времени:
```shell
dmesg -wT
```

### Мало места в `/tmp`

Большинство инструкций выше предполагают, что в разделе `/tmp` достаточно места: скрипт установки работает
с деревом исходных кодов ядра, которое занимает много места.

Если места в `/tmp` недостаточно, переопределите временный каталог переменной `AWG_TEMP_DIR` перед установкой:

```shell
export AWG_TEMP_DIR="/home/ubuntu/tmp"
```

Настройка сохранится для будущих запусков и не потребует повторения.

### Дерево исходных кодов ядра не найдено автоматически

В редких случаях скрипт установки не может автоматически найти дерево исходных кодов ядра. Найдите исходники
самостоятельно и свяжите их с исходниками DKMS-модуля, например:

```shell
ln -s /path/to/your/kernel/sources /usr/src/amneziawg-3.1.20260812-vds/kernel
```

После этого переустановите пакет — всё должно заработать.

При обновлении ядра в будущем может потребоваться обновить дерево исходных кодов и символические ссылки.

## Лицензия

Проект распространяется по лицензии [GPLv2](COPYING).

---

<div align="center">

**сделано ❤️ для себя**

[![Link](https://img.shields.io/badge/%E2%AC%86-Вверх-151b23?style=for-the-badge&logoColor=white&labelColor=0000FF)](#модуль-ядра-amneziawg-vds)

</div>
