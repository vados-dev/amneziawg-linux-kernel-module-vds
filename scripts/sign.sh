#!/usr/bin/env bash

#set -uo pipefail
set -e -o pipefail
shopt -s extglob
export LC_ALL=C

# Common vars
SELF="$(readlink -f "${BASH_SOURCE[0]}")"
SELF_DIR="$(dirname "${SELF}")"
export PATH="${SELF_DIR}:$PATH"
ME_SELF="${SELF##*/}"
ME_CLEAN="${ME_SELF%.*}"
PROGRAM="${0##*/:-$ME_CLEAN}"
ARGS=( "$@" )
PARENT_DIR="$(dirname "${SELF_DIR}")"
repo_root="$(cd "${PARENT_DIR}" && pwd)"

amf="/etc/modules-load.d/amneziawg.conf"
wmf="/etc/modules-load.d/wireguard.conf"
DTSTAMP="$(date +'%Y%m%d%H%M')"
mod_tmp_ver="3.1-${DTSTAMP}"
mod_repo_owner="vados-dev"
#mod_repo_owner="amnezia-vpn"
mod_repo="amneziawg-linux-kernel-module-vds"
#mod_repo="amneziawg-linux-kernel-module"
mod_branch="master"

# State
ACTION=""
KERNEL="$(uname -r)"
KERNEL_VERSION="$(uname -r)"
MOD_BRANCH="${mod_branch}"
LOCAL_BUILD=0
NONINTERACTIVE=0

# Common functions
if [ -t 0 ]; then
  cmd()  { printf '  [\033[1;33m✨\033[0m]\033[1m %s \033[0m\n' "$*" >&2; "$@"; }
  log()  { printf ' \033[1;34m 📋 INFO:\033[0;8m [%s] - %s.\033[0m\n' "$PROGRAM" "$*"; }
  warn() { printf ' \033[1;33m ⚡ WARN:\033[0;1m [%s] - %s.\033[0m\n' "$PROGRAM" "$*" >&2; }
  err()  { printf ' \033[0;31m ⚫ ERROR:\033[0;1m [%s] - %s!\033[0m\n' "$PROGRAM" "$*" >&2; }
  die()  { printf ' \033[1;31m ❌ CRITICAL:\033[0;1m [%s] - %s!\033[0m\n' "$PROGRAM" "$*" >&2; exit 1; }
else
  cmd()  { printf '  [*] %s\n' "$*" >&2; "$@"; }
  log()  { printf ' [INFO] [%s] - %s.\n' "$PROGRAM" "$*"; }
  warn() { printf ' [WARN] [%s] - %s.\n' "$PROGRAM" "$*" >&2; }
  err()  { printf ' [ERROR] [%s] - %s!\n' "$PROGRAM" "$*" >&2; }
  die()  { printf ' [CRITICAL] [%s] - %s!\n' "$PROGRAM" "$*" >&2; exit 1; }
fi

check_root() { [ "$(id -u)" -eq 0 ] || die "Запускайте от root."; }

_awg_serial_norm() { tr -d ':[:space:]' | tr 'a-f' 'A-F' | sed 's/^0*//'; }

_awg_cert_serial() {
    local s
    command -v openssl >/dev/null 2>&1 || return 1
    s=$(openssl x509 -inform DER -in "$1" -noout -serial 2>/dev/null) \
        || s=$(openssl x509 -inform PEM -in "$1" -noout -serial 2>/dev/null) || return 1
    s=$(printf '%s' "${s#serial=}" | _awg_serial_norm)
    [[ -n "$s" ]] || return 1
    printf '%s' "$s"
}

_awg_modprobe_hint() {
    local out="${1:-}" root="${AWG_SB_ROOT:-}" key="" signer="" sb=""
    local tail=" Затем запустите установщик ещё раз той же командой: он продолжит с шага 3."
    case "$out" in
        *"Key was rejected"*|*"Required key not available"*) ;;
        *"Operation not permitted"*)
            sb=$(mokutil --sb-state 2>/dev/null) || return 0
            [[ "$sb" == *"SecureBoot enabled"* ]] || return 0
            ;;
        *) return 0 ;;
    esac
    local sigid=""
    if ! sigid=$(modinfo -F sig_id amneziawg 2>/dev/null); then
        printf '%s' " Ядро не пропустило модуль: так бывает при включённом Secure Boot (проверка: mokutil --sb-state). Выключите Secure Boot в настройках UEFI либо зарегистрируйте в MOK ключ, которым подписан модуль (подписан ли он: modinfo -F signer amneziawg).$tail"
        return 0
    fi
    if [[ -z "$sigid" ]]; then
        printf '%s' " Модуль не подписан (modinfo -F signer amneziawg ничего не выводит), а при включённом Secure Boot ядро пропускает только подписанные (проверка: mokutil --sb-state). Регистрация ключа тут не поможет: выключите Secure Boot в настройках UEFI либо настройте подпись модулей в DKMS и пересоберите модуль.$tail"
        return 0
    fi
    signer=$(modinfo -F signer amneziawg 2>/dev/null) || signer=""
    signer="${signer:+ «${signer}»}"
    local cand want serial unread="" readable=""
    want=$(modinfo -F sig_key amneziawg 2>/dev/null | _awg_serial_norm) || want=""
    for cand in /var/lib/dkms/mok.pub /var/lib/shim-signed/mok/MOK.der; do
        [[ -e "$root$cand" ]] || continue
        if serial=$(_awg_cert_serial "$root$cand"); then
            [[ -n "$readable" ]] || readable="$cand"
            if [[ -n "$want" && "$serial" == "$want" ]]; then key="$cand"; break; fi
        else
            [[ -n "$unread" ]] || unread="$cand"
        fi
    done
    local how=" (попросит придумать пароль), перезагрузка, на синем экране MOK Manager выберите Enroll MOK и введите этот пароль. Экран виден только на мониторе машины или в консоли хостера, по ssh этот шаг не пройти."
    local head=" Модуль подписан ключом${signer}, но ядро этому ключу не доверяет: он не зарегистрирован в MOK, а Secure Boot включён (проверка: mokutil --sb-state)."
    local check="${unread:-$readable}"
    [[ -n "$want" ]] || check="${readable:-$unread}"
    if [[ -n "$key" ]]; then
        local imp="$key" conv=""
        if ! openssl x509 -inform DER -in "$root$key" -noout >/dev/null 2>&1; then
            imp=/root/dkms-mok.der
            conv="sudo openssl x509 -in $key -outform DER -out $imp && "
        fi
        printf '%s' "$head Выключите Secure Boot в настройках UEFI либо зарегистрируйте ключ DKMS: ${conv}sudo mokutil --import $imp${how}$tail"
    elif [[ -n "$want" && -n "$readable" && -z "$unread" ]]; then
        printf '%s' "$head Ключ DKMS на диске - другой, не тот, которым подписан модуль, поэтому его регистрация не поможет. Выключите Secure Boot в настройках UEFI либо зарегистрируйте в MOK сертификат того ключа, которым подписан модуль (его серийный номер: modinfo -F sig_key amneziawg).$tail"
    elif [[ -n "$check" ]]; then
        # Формат файла известен, только если он прочитался (без sig_key сверять
        # не с чем): PEM переводится в DER так же, как в ветке совпадения.
        local imp="$check" conv="" inform="-inform DER " pemhint=" (для файла в PEM - без -inform DER)"
        if [[ -n "$readable" && "$check" == "$readable" ]] && ! openssl x509 -inform DER -in "$root$check" -noout >/dev/null 2>&1; then
            imp=/root/dkms-mok.der
            conv="sudo openssl x509 -in $check -outform DER -out $imp && "
            inform="" pemhint=""
        fi
        printf '%s' "$head Выключите Secure Boot в настройках UEFI либо зарегистрируйте ключ DKMS: ${conv}sudo mokutil --import $imp${how} Сверить этот файл с подписью модуля не удалось, поэтому до регистрации проверьте, что номер из openssl x509 ${inform}-in $check -noout -serial совпадает с modinfo -F sig_key amneziawg${pemhint}: чужой ключ расширит доверие ядра, а модуль так и не загрузится.$tail"
    else
        printf '%s' "$head Выключите Secure Boot в настройках UEFI либо зарегистрируйте этот ключ в MOK (mokutil --import).$tail"
    fi

    sudo mokutil --import /var/lib/dkms/mok.pub
}

check_module() {
    if ! lsmod | grep -q -w amneziawg; then
        warn  "Модуль не загружен. Загрузка..."
        local mout=""
        if ! mout=$(LC_ALL=C modprobe amneziawg 2>&1); then
            die "Ошибка modprobe amneziawg${mout:+: ${mout//$'\n'/ }}.$(_awg_modprobe_hint "$mout")"
        fi
        [[ -n "$mout" ]] && echo -en "modprobe: ${mout//$'\n'/ }"
        log "Модуль загружен."
        local mf="/etc/modules-load.d/amneziawg.conf"
        mkdir -p "$(dirname "$mf")"
        if ! grep -qxF 'amneziawg' "$mf" 2>/dev/null; then
            err "amneziawg" > "$mf" || echo -en "Ошибка записи $mf"
            log "Добавлено в $mf."
        fi
    else
        log "Модуль amneziawg загружен."
    fi

    log "Информация о модуле:"
    modinfo amneziawg | grep -E "filename|version|vermagic|srcversion" | while IFS= read -r line; do
        log "  $line"
    done

    local cv kr
    cv=$(modinfo amneziawg 2>/dev/null | awk '/^vermagic:/{print $2}')
    if [[ -z "$cv" ]]; then
        die "Не удалось прочитать vermagic модуля amneziawg. Проверьте: modprobe amneziawg && modinfo amneziawg"
    fi
    kr=$(uname -r)
    if [[ "$cv" != "$kr" ]]; then
        err "VerMagic НЕ совпадает: Модуль($cv) != Ядро($kr)!"
    else
        log "VerMagic совпадает."
    fi
}

check_module
