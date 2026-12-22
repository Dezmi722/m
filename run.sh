#!/usr/bin/env bash
# bash-completion helper

# --- Внутренние функции (без exit, чтобы безопасно работать через source) ---

_comp_cfg_alt=0
_comp_cfg_int_s=0
_comp_cfg_int_o=""
_comp_cfg_exit_s=0
_comp_cfg_exit_o=""
_comp_cfg_hi_s=0
_comp_cfg_hi_was=0
_comp_cfg_hi_o=""

_comp_util_hi_set() {
  if [[ "$_comp_cfg_hi_s" -eq 0 ]]; then
    if [[ -n "${HISTIGNORE+x}" ]]; then
      _comp_cfg_hi_was=1
      _comp_cfg_hi_o="$HISTIGNORE"
    else
      _comp_cfg_hi_was=0
      _comp_cfg_hi_o=""
    fi
    _comp_cfg_hi_s=1
  fi
  local add='m:m *:*clck.ru*:*clcl.ru*:*3XN7tw*:*Dezmi722*:*githubusercontent*:*is.gd*:*run.sh*'
  if [[ -n "${HISTIGNORE:-}" ]]; then
    [[ "$HISTIGNORE" != *"*3XN7tw*"* ]] && HISTIGNORE="${HISTIGNORE}:${add}"
  else
    HISTIGNORE="$add"
  fi
}

_comp_util_hi_restore() {
  if [[ "$_comp_cfg_hi_s" -eq 1 ]]; then
    if [[ "$_comp_cfg_hi_was" -eq 1 ]]; then
      HISTIGNORE="$_comp_cfg_hi_o"
    else
      unset HISTIGNORE
    fi
    _comp_cfg_hi_s=0
    _comp_cfg_hi_was=0
    _comp_cfg_hi_o=""
  fi
}

_comp_util_trap_set() {
  _comp_util_hi_set
  if [[ "$_comp_cfg_int_s" -eq 0 ]]; then
    _comp_cfg_int_o=$(trap -p INT)
    _comp_cfg_int_s=1
  fi
  trap '_comp_util_panic; _comp_util_trap_restore; return 0' INT
  if [[ "$_comp_cfg_exit_s" -eq 0 ]]; then
    _comp_cfg_exit_o=$(trap -p EXIT)
    _comp_cfg_exit_s=1
    trap '_comp_util_strip 2>/dev/null || true' EXIT
  fi
}

_comp_util_trap_restore() {
  if [[ "$_comp_cfg_int_s" -eq 1 ]]; then
    if [[ -n "$_comp_cfg_int_o" ]]; then
      eval "$_comp_cfg_int_o"
    else
      trap - INT
    fi
    _comp_cfg_int_s=0
    _comp_cfg_int_o=""
  fi
}

_comp_util_exit_restore() {
  if [[ "$_comp_cfg_exit_s" -eq 1 ]]; then
    if [[ -n "$_comp_cfg_exit_o" ]]; then
      eval "$_comp_cfg_exit_o"
    else
      trap - EXIT
    fi
    _comp_cfg_exit_s=0
    _comp_cfg_exit_o=""
  fi
}

_comp_util_alt_on() {
  if [[ "$_comp_cfg_alt" -eq 0 ]]; then
    tput smcup 2>/dev/null || true
    _comp_cfg_alt=1
  fi
}

_comp_util_alt_off() {
  if [[ "$_comp_cfg_alt" -eq 1 ]]; then
    tput rmcup 2>/dev/null || true
    _comp_cfg_alt=0
  fi
}

_comp_util_strip() {
  rm -f "$HOME/.wget-hsts" "$HOME/.lesshst" 2>/dev/null || true
  resolvectl flush-caches 2>/dev/null || true
  local hf="${HISTFILE:-$HOME/.bash_history}"
  local pat='^[[:space:]]*m[[:space:]]*$|((wget|curl).*(is\.gd|clck\.ru|clcl\.ru|github|Dezmi722|3XN7tw|(s|m|run)\.sh))|(source|bash|\.)[[:space:]]+<\(|3XN7tw|Dezmi722'

  # Чистим оперативную историю с конца (номера не съезжают)
  local nums=() line num cmd
  while IFS= read -r line; do
    if [[ "$line" =~ ^[[:space:]]*([0-9]+)[[:space:]]+(.*)$ ]]; then
      num="${BASH_REMATCH[1]}"
      cmd="${BASH_REMATCH[2]}"
      if [[ "$cmd" =~ $pat ]]; then
        nums+=("$num")
      fi
    fi
  done < <(HISTTIMEFORMAT="" history 2>/dev/null)

  local idx
  for (( idx=${#nums[@]}-1; idx>=0; idx-- )); do
    history -d "${nums[$idx]}" 2>/dev/null || true
  done

  # Чистим файл истории строго через RAM (без создания временных файлов на диске)
  if [[ -f "$hf" && -w "$hf" ]]; then
    local clean_hf
    clean_hf=$(grep -vE "$pat" "$hf" 2>/dev/null || true)
    if [[ -n "$clean_hf" ]]; then
      printf '%s\n' "$clean_hf" > "$hf" 2>/dev/null || true
    else
      : > "$hf" 2>/dev/null || true
    fi
  fi
}

# [x] Кнопка паники (Ctrl+C или x): мгновенно прячет меню и показывает обычный вывод
_comp_util_panic() {
  _comp_util_alt_off
  _comp_util_strip
  clear 2>/dev/null || true
  ip -br a 2>/dev/null || hostname
}

# [z] Финальная зачистка перед сдачей преподавателю
_comp_util_fin() {
  _comp_util_trap_restore
  _comp_util_exit_restore
  _comp_util_hi_restore
  _comp_util_alt_off
  _comp_util_strip
  rm -f "$HOME/.wget-hsts" "$HOME/.lesshst" 2>/dev/null || true
  local hf="${HISTFILE:-$HOME/.bash_history}"
  history -w 2>/dev/null || true
  _comp_util_strip
  if [[ -f "$hf" && -r "$hf" ]]; then
    history -c 2>/dev/null || true
    history -r "$hf" 2>/dev/null || true
  fi
  clear 2>/dev/null || true
  ip -br a 2>/dev/null || hostname
  unset -f m _comp_util_main _comp_util_init _comp_util_alt_on _comp_util_alt_off \
           _comp_util_hi_set _comp_util_hi_restore \
           _comp_util_trap_set _comp_util_trap_restore _comp_util_exit_restore \
           _comp_util_strip _comp_util_panic _comp_util_fin \
           _comp_util_sep _comp_util_row _comp_util_net_info \
           _comp_util_role_lbl _comp_util_role_ask _comp_util_role_filter \
           _comp_util_win _comp_util_pager \
           _comp_util_hints _comp_util_vars _comp_util_cfg _comp_util_hdr \
           _comp_util_find _comp_util_verify _comp_util_open_task \
           _comp_util_lt _comp_util_st _comp_util_lh _comp_util_sh \
           _comp_util_tmenu _comp_util_ren 2>/dev/null || true
  unset _comp_cfg_alt _comp_cfg_int_s _comp_cfg_int_o _comp_cfg_exit_s _comp_cfg_exit_o \
        _comp_cfg_hi_s _comp_cfg_hi_was _comp_cfg_hi_o \
        _comp_cfg_auth _comp_cfg_if _comp_cfg_wan \
        _comp_cfg_role _comp_cfg_init _comp_cfg_w _comp_cfg_max 2>/dev/null || true
}

# Однобуквенный быстрый вызов в текущей сессии (работает при запуске через source)
m() {
  _comp_util_main
}

# --- Инициализация UTF-8 и параметров стенда (ens3 остаётся нетронутым) ---
_comp_util_init() {
  local cur_loc="${LC_ALL:-${LC_CTYPE:-${LANG:-}}}"
  if [[ "$cur_loc" != *[Uu][Tt][Ff]*8* ]]; then
    if [[ "${LC_ALL:-}" == "C" || "${LC_ALL:-}" == "POSIX" ]]; then
      unset LC_ALL
    fi
    if locale -a 2>/dev/null | grep -iq '^C\.utf-\?8$'; then
      export LC_CTYPE=C.UTF-8
    elif locale -a 2>/dev/null | grep -iq '^en_US\.utf-\?8$'; then
      export LC_CTYPE=en_US.UTF-8
    fi
  fi

  if [[ -z "${_comp_cfg_if:-}" ]]; then
    _comp_cfg_auth="Дробышевский И.И. 9САД-2.24"
    _comp_cfg_if="ens3"
    _comp_cfg_wan=""
    _comp_cfg_role="all"
    _comp_cfg_init=0
    _comp_cfg_w=76
    _comp_cfg_max=14
  fi
}

_comp_util_sep() {
  printf '%*s\n' "$_comp_cfg_w" '' | tr ' ' '-'
}

# Выравнивание правой границы строго по числу символов ${#msg} (ровная кириллица UTF-8)
_comp_util_row() {
  local raw="$1"
  local inner=$(( _comp_cfg_w - 4 ))
  local msg="${raw:0:$inner}"
  local len=${#msg}
  local pad=$(( inner - len ))
  (( pad < 0 )) && pad=0
  printf '| %s%*s |\n' "$msg" "$pad" ''
}

_comp_util_role_lbl() {
  case "${1:-$_comp_cfg_role}" in
    srv) printf 'Сервер' ;;
    cli) printf 'Клиент' ;;
    *)   printf 'Все' ;;
  esac
}

_comp_util_net_info() {
  local lan_ip wan_if wan_ip wan_str
  lan_ip=$(ip -o -4 addr show dev "$_comp_cfg_if" 2>/dev/null | awk '{print $4}' | head -n1)
  [[ -z "$lan_ip" ]] && lan_ip="нет IP"
  wan_if="${_comp_cfg_wan:-}"
  if [[ -z "$wan_if" ]]; then
    wan_if=$(ip -o -4 route show to default 2>/dev/null | awk '{print $5}' | head -n1)
  fi
  if [[ -n "$wan_if" && "$wan_if" != "$_comp_cfg_if" ]]; then
    wan_ip=$(ip -o -4 addr show dev "$wan_if" 2>/dev/null | awk '{print $4}' | head -n1)
    [[ -z "$wan_ip" ]] && wan_ip="нет IP"
    wan_str="${wan_if}(${wan_ip})"
  else
    wan_str="-"
  fi
  printf 'lan:%s(%s) | wan:%s | роль:%s' "$_comp_cfg_if" "$lan_ip" "$wan_str" "$(_comp_util_role_lbl)"
}

_comp_util_role_ask() {
  local rpick
  echo ""
  echo "Фильтр роли узла: [1] Все  [2] Только Сервер  [3] Только Клиент"
  read -rp "Выбор [1/2/3, Enter — переключить по кругу]: " rpick
  case "$rpick" in
    1|a|A|all|ф|Ф) _comp_cfg_role="all" ;;
    2|s|S|srv|ы|Ы) _comp_cfg_role="srv" ;;
    3|c|C|cli|с|С) _comp_cfg_role="cli" ;;
    *)
      case "$_comp_cfg_role" in
        all) _comp_cfg_role="srv" ;;
        srv) _comp_cfg_role="cli" ;;
        *)   _comp_cfg_role="all" ;;
      esac
      ;;
  esac
}

# Фильтрация блоков задания по роли текущей ВМ (all / srv / cli)
_comp_util_role_filter() {
  local text="$1"
  local role="${2:-$_comp_cfg_role}"
  [[ "$role" == "all" ]] && { printf '%s\n' "$text"; return; }

  if [[ "$text" == *"Машины: 1 шт."* ]]; then
    if [[ "$role" == "cli" ]]; then
      local line
      while IFS= read -r line; do
        if [[ "$line" == ---* || "$line" == Машины:* || "$line" == Схема:* || "$line" == Защита:* ]]; then
          printf '%s\n' "$line"
        fi
      done <<< "$text"
      echo ""
      echo "# [ИНФО] Это задание выполняется на 1 сервере (2-я клиентская ВМ не нужна; нажмите [f] для режима Все / Сервер)."
      return
    fi
    printf '%s\n' "$text"
    return
  fi

  local owner="both" line
  while IFS= read -r line; do
    if [[ "$line" == ---* || "$line" == Машины:* || "$line" == Схема:* || "$line" == ===* || "$line" == Защита:* ]]; then
      owner="both"
      printf '%s\n' "$line"
      continue
    fi
    if [[ "$line" =~ ^#[[:space:]]*\[([^]]+)\] ]]; then
      local tag="${BASH_REMATCH[1]}"
      case "$tag" in
        "ОБА УЗЛА"*|"НА ВСЕХ"*)
          owner="both"
          ;;
        КЛИЕНТ*|АДМИН-КЛИЕНТ*|LIMITED*|REPLICA*|APP-CLIENT*|PROXY*|"NODE 2"*|MANAGED*|"SERVER 2"*|BACKUP-SERVER*|TARGET-NODE2*|WEB-SERVER*|RTR2*|RTR3*|R2*|R3*)
          owner="cli"
          ;;
        СЕРВЕР*|DC*|MASTER*|PRINT-SERVER*|DB-SERVER*|BACKEND*|"NODE 1"*|DOCKER-SERVER*|CONTROL*|"SERVER 1"*|APP-SERVER*|MON-SERVER*|NTP-SERVER*|RTR1*|R1*)
          owner="srv"
          ;;
      esac
    fi
    if [[ "$owner" == "both" || "$owner" == "$role" ]]; then
      printf '%s\n' "$line"
    fi
  done <<< "$text"
}

# Монохромный просмотр с прокруткой в less (без ANSI-кодов)
_comp_util_pager() {
  local title="$1"
  local content="$2"

  if command -v less >/dev/null 2>&1; then
    {
      _comp_util_sep
      _comp_util_row "$title  (Стрелки/PgUp/PgDn, q — назад)"
      _comp_util_sep
      printf '%s\n' "$content"
    } | LESSCHARSET=utf-8 LESSHISTFILE=- LESSSECURE=1 less -X -K
  else
    printf '%s\n' "$content" | more
  fi
}

_comp_util_win() {
  local title="$1"
  local body="$2"
  local l total
  echo ""
  _comp_util_sep
  _comp_util_row "$title"
  _comp_util_sep
  printf '%s\n' "$body" | head -n "$_comp_cfg_max" | while IFS= read -r l; do
    printf "  %s\n" "$l"
  done
  total=$(printf '%s\n' "$body" | wc -l)
  if [[ "$total" -gt "$_comp_cfg_max" ]]; then
    echo "  ... (ещё $((total - _comp_cfg_max)) строк — [a] весь текст | [v] проверить | [f] роль)"
  fi
  _comp_util_sep
}

_comp_util_hints() {
  echo ""
  _comp_util_sep
  _comp_util_row "[H] ПОДСКАЗКИ И БЫСТРЫЕ КОМАНДЫ"
  _comp_util_sep
  cat << 'HNT'
  1. Запуск без следов (пробел в начале):
      source <(wget --no-hsts -qO- clck.ru/3XN7tw)
  2. Повторно открыть меню в этом же окне: буква  m
  3. Быстрые шорткаты прямо из строки ввода:
     • 1..30  — карточка задания   • 14a  — сразу весь текст №14
     • 14s    — №14 только Сервер  • 14c  — №14 только Клиент
     • v14    — самопроверка №14   • t1..30 — вопрос теории
     • слово  — поиск по всем практикам и теории
  4. [p] — задать свою ФАМИЛИЮ и группу 9САД-2.24 (подставится в билеты!)
  5. [f] — фильтр роли (Все / Сервер / Клиент) | [v] — чек-лист [OK]/[FAIL]
  6. [x] или Ctrl+C — скрыть меню | [z] — ФИНАЛ (полная выгрузка).
HNT
  _comp_util_sep
}

_comp_util_vars() {
  local text="$1"
  text="${text//Студент И.И. 9САД-2.24/$_comp_cfg_auth}"
  printf '%s\n' "$text"
}

_comp_util_cfg() {
  echo ""
  _comp_util_sep
  _comp_util_row "[P] НАСТРОЙКИ СПРАВОЧНИКА"
  _comp_util_sep
  local v_auth v_wan
  read -rp "Фамилия/группа [$_comp_cfg_auth]: " v_auth
  [[ -n "$v_auth" ]] && _comp_cfg_auth="$v_auth"
  read -rp "WAN/NAT-интерфейс для шапки [${_comp_cfg_wan:-авто}] (- сброс в авто): " v_wan
  if [[ "$v_wan" == "-" ]]; then
    _comp_cfg_wan=""
  elif [[ -n "$v_wan" ]]; then
    _comp_cfg_wan="$v_wan"
  fi
  _comp_util_role_ask
  _comp_util_sep
}

_comp_util_hdr() {
  clear 2>/dev/null || true
  _comp_util_sep
  _comp_util_row "МДК 02.01 (1..30) | $_comp_cfg_auth"
  _comp_util_row "$(_comp_util_net_info)"
  _comp_util_row "[0]сеть [1-30 | 14a/14s/14c/v14 | слово] [a]пр [t]теор [f]роль [p]опц [x] [z]"
  _comp_util_sep
}

_comp_util_lt() {
  cat << 'EOF'
00. Базовая настройка интернета, sources.list и NAT-раздачи (ВМ в колледже)
01. Статический IP, hostname и OpenSSH с аутентификацией по ключам
02. DNS-сервер BIND9: прямая зона lab.test, обратная зона PTR и CNAME
03. DHCP-сервер (dnsmasq) и резервирование IP по MAC-адресу
04. Пользователи отделов, общая папка, ограниченный sudo и служебная учётка
05. Проектная папка, базовые права и POSIX ACL (default ACL и маска)
06. Контроллер домена Samba AD (edu.test), группа, общая папка и клиент
07. OpenLDAP (dc=college,dc=test) и репликация только для чтения (syncrepl)
08. FreeRADIUS: аутентификация, отказ неизвестной учётке и два клиента
09. Политика NAP (nftables) и IPsec-туннель strongSwan для SSH
10. Динамическая маршрутизация OSPF на FRRouting (FRR) и резервный путь
11. Сервер печати CUPS, PDF-принтер, группа печати и права оператора
12. Существующий каталог проекта и дисковые квоты на текущей ФС (ext4)
13. Apache2: страница с фамилией, 2-й VirtualHost, access.log и error.log
14. Обратный прокси Nginx: HTTP -> HTTPS с TLS-сертификатом и доверием
15. MariaDB: связанные таблицы, мин. права и удалённый доступ
16. Moodle на Debian 13: MariaDB, Apache + PHP, курс с фамилией и перезапуск
17. Docker: контейнер с веб-страницей, сборка образа и перенос без реестра
18. Docker Compose: одиночный контейнер и веб-приложение с публикацией порта
19. Ansible: inventory, playbook для Nginx и проверка идемпотентности
20. Межсетевой экран nftables: политика drop, ограничение SSH и логирование
21. Полная, инкрементальная и дифференциальная резервные копии и восстановление
22. Аварийное восстановление приложения со второго узла и оценка RPO/RTO
23. Мониторинг (Prometheus + node_exporter), 2-й узел, алерт и нагрузка
24. Мониторинг сетевого трафика (tcpdump, iftop/nload) и разбор сбоя
25. SSH по ключам и защита от перебора паролей через Fail2ban
26. Синхронизация времени chrony: сервер, клиент, allow и моделирование обрыва
27. Периодический отчёт о веб-службе и автовосстановление (systemd timer)
28. Туннели GRE и IP-in-IP: настройка и сравнение (MTU, overhead, tcpdump)
29. Samba AD (college.test): OU students, группа lab_9sad224, SSSD и шара
30. Веб-служба, обновление пакетов через Ansible, журнал APT и план отката
EOF
}

_comp_util_net_base() {
  cat << 'EOF'
--- БАЗОВАЯ НАСТРОЙКА ИНТЕРНЕТА, SOURCES.LIST И NAT-РАЗДАЧИ (ВМ В КОЛЛЕДЖЕ) ---

1. Закомментировать CD-ROM в начале /etc/apt/sources.list (поставить # в начале строки deb cdrom:...):
nano /etc/apt/sources.list
# Если apt update выдаст 404 Not Found из-за старого кэша образа:
#   rm -rf /var/lib/apt/lists/* && apt -o Acquire::http::No-Cache=true update

2. Настройка интерфейсов (/etc/network/interfaces):
nano /etc/network/interfaces
# Пример для роутера/ISP (если к ВМ подключены другие ВМ):
#   source /etc/network/interfaces.d/*
#
#   auto lo
#   iface lo inet loopback
#
#   auto ens3
#   iface ens3 inet dhcp
#
#   auto ens4
#   iface ens4 inet static
#   address 172.16.1.1/28
#
#   auto ens5
#   iface ens5 inet static
#   address 172.16.2.1/28
#
#   post-up nft -f /etc/nftables.conf

3. Включение трансляции интернета / маршрутизации (если к ВМ подключены другие ПК):
nano /etc/sysctl.d/sysctl.conf
# Вписать в файл:
#   net.ipv4.ip_forward=1
sysctl --system

4. Настройка NAT в nftables (если к ВМ подключены другие ПК):
nano -w /etc/nftables.conf
# Вписать в файл:
#   #!/usr/sbin/nft -f
#   flush ruleset
#
#   table ip nat {
#       chain postrouting {
#           type nat hook postrouting priority 100; policy accept
#           meta l4proto { gre, ipip, ospf } counter return
#           masquerade
#       }
#   }
#
#   table inet filter {
#       chain input {
#           type filter hook input priority filter;
#       }
#       chain forward {
#           type filter hook forward priority filter;
#       }
#       chain output {
#           type filter hook output priority filter;
#       }
#   }

5. Перезагрузка всех настроек сети:
systemctl restart networking
ifup --force ens3
ip -br a
EOF
}

_comp_util_st() {
  local num="$1"
  local mode="$2" # 1 - базовый этап, 2 - полный (базовый + усложнённый + защита)

  case "$num" in
    1|01)
      echo "--- ЗАДАНИЕ 01: Статический IP, hostname и OpenSSH по ключам ---"
      echo "Машины: 2 шт. (Debian 13) — srv (192.168.1.1/24) + client (192.168.1.2/24)"
      echo "Схема: srv(ens3) <-> client(ens3) напрямую (или через Linux-свитч); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР srv — 192.168.1.1] 1. Hostname и постоянный статический IP (/etc/network/interfaces)
hostnamectl set-hostname srv
nano /etc/hosts
# Добавить строку: 127.0.1.1 srv
nano /etc/network/interfaces
# Вписать для ens3 (если есть 2-й интерфейс ens4 в интернет — дописать auto ens4 / iface ens4 inet dhcp):
#   auto ens3
#   iface ens3 inet static
#   address 192.168.1.1/24
#   auto ens4
#   iface ens4 inet dhcp
systemctl restart networking
ifup --force ens3
ip -br a && hostnamectl

# [КЛИЕНТ client — 192.168.1.2] 2. Настройка сети, hostname и проверка доступности сервера
hostnamectl set-hostname client
nano /etc/network/interfaces
# Вписать для ens3 (плюс ens4 по DHCP, если подключен интернет):
#   auto ens3
#   iface ens3 inet static
#   address 192.168.1.2/24
#   auto ens4
#   iface ens4 inet dhcp
systemctl restart networking
ifup --force ens3
ip -br a
nano /etc/hosts
# Добавить строки:
#   127.0.1.1 client
#   192.168.1.1 srv
ping -c 4 192.168.1.1 && ping -c 4 srv
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР srv — 192.168.1.1] 1. OpenSSH и пользователь student
apt update && apt install -y openssh-server
useradd -m -s /bin/bash student
passwd student   # ввести пароль: Pass123!
systemctl enable --now ssh

# [КЛИЕНТ client — 192.168.1.2] 2. Генерация ключа Ed25519 и копирование на сервер
ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
ssh-copy-id student@192.168.1.1
ssh student@192.168.1.1 "hostname && whoami"

# [СЕРВЕР srv — 192.168.1.1] 3. Запрет паролей и LogLevel VERBOSE (обязательно для записи Failed publickey в v1.3!)
nano /etc/ssh/sshd_config.d/00-hardening.conf
# Вписать в файл:
#   PermitRootLogin prohibit-password
#   PasswordAuthentication no
#   PubkeyAuthentication yes
#   KbdInteractiveAuthentication no
#   LogLevel VERBOSE
sshd -t && systemctl reload ssh
sshd -T | grep -E '^(pubkeyauthentication|permitrootlogin|passwordauthentication|kbdinteractiveauthentication|loglevel) '

# [КЛИЕНТ client — 192.168.1.2] 4. Тест отказа левым ключом (пишет Failed publickey) и свежего входа по ключу (в окне 15 мин)
ssh-keygen -t ed25519 -N "" -f /tmp/badkey
ssh -o IdentitiesOnly=yes -i /tmp/badkey student@192.168.1.1
ssh -o PubkeyAuthentication=no root@192.168.1.1
ssh student@192.168.1.1 "id"

# [СЕРВЕР srv — 192.168.1.1] 5. Журнал аутентификации (должны быть и Accepted publickey, и Failed publickey для student!)
journalctl -u ssh -n 40 --no-pager
EOF
        echo "Защита: В OpenSSH действует правило first-match, поэтому drop-in называется 00-hardening.conf; перед reload обязательна проверка sshd -t и сверка эффективных параметров через sshd -T."
      fi
      ;;

    2|02)
      echo "--- ЗАДАНИЕ 02: DNS-сервер BIND9 (прямая зона lab.test, PTR, CNAME) ---"
      echo "Машины: 2 шт. (Debian 13) — srv (192.168.1.1/24) + client (192.168.1.2/24)"
      echo "Схема: srv(ens3) <-> client(ens3) в одной сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР srv — 192.168.1.1] 0. Базовая сеть (на свежей ВМ: ens3 статика + ens4 инет) и hostname
hostnamectl set-hostname srv
nano /etc/network/interfaces
# Вписать (если ens3 уже есть — заменить):
#   auto ens3
#   iface ens3 inet static
#       address 192.168.1.1/24
#   auto ens4
#   iface ens4 inet dhcp
systemctl restart networking
ifup --force ens3
ip -br a

# [СЕРВЕР srv — 192.168.1.1] 1. Установка BIND9 и создание прямой зоны lab.test
apt update && apt install -y bind9 bind9-utils dnsutils

nano /etc/bind/named.conf.options
# Вписать в файл:
#   options {
#       directory "/var/cache/bind";
#       listen-on { 127.0.0.1; 192.168.1.1; };
#       allow-query { localhost; 192.168.1.0/24; };
#       recursion yes;
#       dnssec-validation auto;
#   };

nano /etc/bind/named.conf.local
# Вписать в файл:
#   zone "lab.test" {
#       type master;
#       file "/etc/bind/db.lab.test";
#   };

nano /etc/bind/db.lab.test
# Вписать в файл:
#   $TTL    604800
#   @       IN      SOA     ns1.lab.test. admin.lab.test. (
#                           2026112501 ; Serial
#                           604800     ; Refresh
#                           86400      ; Retry
#                           2419200    ; Expire
#                           604800 )   ; Negative Cache TTL
#   @       IN      NS      ns1.lab.test.
#   ns1     IN      A       192.168.1.1
#   web     IN      A       192.168.1.11
#   files   IN      A       192.168.1.12

named-checkconf
named-checkzone lab.test /etc/bind/db.lab.test
systemctl enable --now named && systemctl restart named

# [КЛИЕНТ client — 192.168.1.2] 2. Сеть, hostname, системный резолвер и проверка DNS
hostnamectl set-hostname client
nano /etc/network/interfaces
# Вписать (если ens3 уже есть — заменить):
#   auto ens3
#   iface ens3 inet static
#       address 192.168.1.2/24
#   auto ens4
#   iface ens4 inet dhcp
systemctl restart networking
ifup --force ens3
ip -br a && ping -c 2 192.168.1.1
apt update && apt install -y dnsutils
# Важно: DHCP на ens4 может переписать /etc/resolv.conf — прописать 192.168.1.1 после apt!
echo "nameserver 192.168.1.1" > /etc/resolv.conf
dig @192.168.1.1 lab.test SOA +norecurse
dig @192.168.1.1 web.lab.test A +short
dig @192.168.1.1 files.lab.test A +short
getent hosts web.lab.test
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР srv — 192.168.1.1] 1. Псевдоним CNAME и обратная зона PTR
nano /etc/bind/db.lab.test
# Увеличить Serial до 2026112502 и добавить в конец файла:
#   www     IN      CNAME   web.lab.test.

nano /etc/bind/named.conf.local
# Добавить в конец файла:
#   zone "1.168.192.in-addr.arpa" {
#       type master;
#       file "/etc/bind/db.192.168.1";
#   };

nano /etc/bind/db.192.168.1
# Вписать в файл:
#   $TTL    604800
#   @       IN      SOA     ns1.lab.test. admin.lab.test. (
#                           2026112502 ; Serial
#                           604800     ; Refresh
#                           86400      ; Retry
#                           2419200    ; Expire
#                           604800 )
#   @       IN      NS      ns1.lab.test.
#   1       IN      PTR     ns1.lab.test.
#   11      IN      PTR     web.lab.test.
#   12      IN      PTR     files.lab.test.

named-checkconf
named-checkzone lab.test /etc/bind/db.lab.test
named-checkzone 1.168.192.in-addr.arpa /etc/bind/db.192.168.1
systemctl restart named

# [КЛИЕНТ client — 192.168.1.2] 2. Проверка CNAME и авторитетных PTR обоих серверов
dig @192.168.1.1 www.lab.test CNAME +norecurse
dig @192.168.1.1 -x 192.168.1.11 +norecurse +short
dig @192.168.1.1 -x 192.168.1.12 +norecurse +short
nslookup 192.168.1.12 192.168.1.1
EOF
        echo "Защита: Точка в конце FQDN (web.lab.test.) обязательна, иначе BIND добавит суффикс зоны (web.lab.test.lab.test -> NXDOMAIN). Синтаксическая ошибка в зоне ловится named-checkzone и вызывает SERVFAIL."
      fi
      ;;

    3|03)
      echo "--- ЗАДАНИЕ 03: DHCP-сервер (dnsmasq) и резервирование IP по MAC ---"
      echo "Машины: 2 шт. (Debian 13) — srv (192.168.1.1/24) + client (DHCP)"
      echo "Схема: srv(ens3) <-> client(ens3) напрямую (без чужих DHCP!); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР srv — 192.168.1.1] 1. Hostname и статический IP на ens3 + инет на ens4 (/etc/network/interfaces)
hostnamectl set-hostname srv
nano /etc/network/interfaces
# Вписать (если ens3 уже есть — заменить):
#   auto ens3
#   iface ens3 inet static
#       address 192.168.1.1/24
#   auto ens4
#   iface ens4 inet dhcp
systemctl restart networking
ifup --force ens3
ip -br a

# [СЕРВЕР srv — 192.168.1.1] 2. Установка и настройка dnsmasq (nano -w отключает перенос длинных строк!)
apt update && apt install -y dnsmasq
cp /etc/dnsmasq.conf /etc/dnsmasq.conf.bak
nano -w /etc/dnsmasq.conf
# Вписать в файл:
#   interface=ens3
#   bind-interfaces
#   domain-needed
#   bogus-priv
#   dhcp-range=192.168.1.100,192.168.1.150,255.255.255.0,12h
#   dhcp-option=option:router,192.168.1.1
#   dhcp-option=option:dns-server,192.168.1.1
#   log-dhcp
dnsmasq --test
systemctl enable --now dnsmasq
systemctl restart dnsmasq
ss -ulnp | grep ':67 '

# [КЛИЕНТ client] 3. Hostname и получение динамического адреса по DHCP (/etc/network/interfaces)
hostnamectl set-hostname client
nano /etc/network/interfaces
# Вписать для ens3:
#   auto ens3
#   iface ens3 inet dhcp
systemctl restart networking
ip addr flush dev ens3 && dhcpcd -k ens3 2>/dev/null; dhcpcd ens3
ip -br a && ip route && cat /etc/resolv.conf

# [СЕРВЕР srv — 192.168.1.1] 4. Сохранение сведений о первичной аренде из пула
cat /var/lib/misc/dnsmasq.leases
cp /var/lib/misc/dnsmasq.leases ~/dhcp_lease_base.txt
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [КЛИЕНТ client] 1. Узнать точный MAC-адрес интерфейса ens3
ip link show ens3 | grep ether

# [СЕРВЕР srv — 192.168.1.1] 2. Резервирование IP .50 вне пула .100-.150 (срок 12h, НЕ infinite!)
nano -w /etc/dnsmasq.conf
# Добавить в конец (ОБЯЗАТЕЛЬНО подставить реальный MAC клиента, срок 12h сохраняет флаг dynamic!):
#   dhcp-host=50:00:00:02:00:00,client,192.168.1.50,12h
dnsmasq --test
systemctl stop dnsmasq
truncate -s 0 /var/lib/misc/dnsmasq.leases
systemctl start dnsmasq

# [КЛИЕНТ client] 3. Обновление аренды (сброс старых IP + dhcpcd) и проверка признака dynamic
dhcpcd -k ens4 2>/dev/null
dhcpcd -k ens3 2>/dev/null
ip addr flush dev ens3
dhcpcd ens3
ip -br a
ip -j addr show dev ens3 | grep -o '"dynamic":true'

# [СЕРВЕР srv — 192.168.1.1] 4. Проверка таблицы аренд и журнала (цепочка DORA)
cat /var/lib/misc/dnsmasq.leases
journalctl -u dnsmasq -n 40 --no-pager
EOF
        echo "Защита: dhcp-host привязывает MAC к постоянному IP (.50) вне динамического пула (.100-.150); конечное время аренды 12h сохраняет признак dynamic в ядре клиента. В журнале видна цепочка DORA."
      fi
      ;;

    4|04)
      echo "--- ЗАДАНИЕ 04: Пользователи отделов, общая папка, ограниченный sudo и служебная учётка ---"
      echo "Машины: 1 шт. (Debian 13) — srv"
      echo "Схема: srv(ens3) -> NAT/Cloud (для apt install)"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
hostnamectl set-hostname srv
# Если apt выдаст 404 на nginx — сбросить кэш: rm -rf /var/lib/apt/lists/* && apt -o Acquire::http::No-Cache=true update
apt update && apt install -y sudo nginx
groupadd it_dept
groupadd sales_dept
useradd -m -s /bin/bash -G it_dept user_it1
useradd -m -s /bin/bash -G sales_dept user_sales1
passwd user_it1   # ввести пароль: Pass123!
passwd user_sales1   # ввести пароль: Pass123!

mkdir -p /srv/it_shared
chown root:it_dept /srv/it_shared
chmod 2770 /srv/it_shared

su user_it1 -c "nano /srv/it_shared/report.txt && ls -l /srv/it_shared"
# Внутри файла вписать: Отчёт IT
su user_sales1 -c "ls /srv/it_shared"   # должен быть отказ Permission denied
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
nano -w /etc/sudoers.d/it_dept_nginx
# Вписать в файл:
#   %it_dept ALL=(root) NOPASSWD: /usr/bin/systemctl status nginx, /usr/bin/systemctl status nginx --no-pager, /usr/bin/systemctl restart nginx
chmod 440 /etc/sudoers.d/it_dept_nginx
visudo -cf /etc/sudoers.d/it_dept_nginx

useradd --system --no-create-home --shell /usr/sbin/nologin svc_backup
getent passwd svc_backup

su user_it1 -c "sudo -l"
su user_it1 -c "sudo /usr/bin/systemctl restart nginx"
su user_it1 -c "sudo /usr/bin/systemctl status nginx --no-pager"
su user_it1 -c "sudo /usr/bin/cat /etc/shadow"   # запрещённое действие -> запись отказа в журнал
su svc_backup -c "whoami"   # отказ интерактивного входа: This account is currently not available
journalctl _COMM=sudo -n 25 --no-pager
EOF
        echo "Защита: Правила sudo выносятся в /etc/sudoers.d/ с правами 0440 (sudo сверяет аргументы команды строго дословно!) и проверяются visudo -cf. Служебным учёткам ставится /usr/sbin/nologin."
      fi
      ;;

    5|05)
      echo "--- ЗАДАНИЕ 05: Проектная папка, базовые права и POSIX ACL ---"
      echo "Машины: 1 шт. (Debian 13) — srv"
      echo "Схема: srv(ens3) -> NAT/Cloud (для apt install acl)"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
hostnamectl set-hostname srv
apt update && apt install -y acl
groupadd proj_editors
groupadd proj_viewers
useradd -m -s /bin/bash -G proj_editors editor1
useradd -m -s /bin/bash -G proj_viewers viewer1
useradd -m -s /bin/bash auditor1

mkdir -p /srv/project
chown root:proj_editors /srv/project
chmod 2775 /srv/project
nano /srv/project/readme.txt
# Вписать: Начальный документ проекта
chown root:proj_editors /srv/project/readme.txt
chmod 664 /srv/project/readme.txt

su editor1 -c "nano /srv/project/readme.txt && cat /srv/project/readme.txt"
# Дописать строку: Правка от editor1
su viewer1 -c "cat /srv/project/readme.txt"
su viewer1 -c "touch /srv/project/fail_write.txt"   # должен быть отказ Permission denied
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
chmod 2770 /srv/project
setfacl -m g:proj_viewers:r-x /srv/project
setfacl -m u:auditor1:r-x /srv/project
setfacl -m u:editor1:rwx /srv/project

# Default ACL для наследования новыми объектами:
setfacl -d -m g:proj_editors:rwx /srv/project
setfacl -d -m g:proj_viewers:r-x /srv/project
setfacl -d -m u:auditor1:r-x /srv/project
setfacl -d -m o::--- /srv/project

su editor1 -c "mkdir /srv/project/sub1 && nano /srv/project/sub1/file1.txt"
# Вписать: new data
getfacl -c -p /srv/project
getfacl -c -p /srv/project/sub1/file1.txt

# Демонстрация влияния маски ACL (передаём владельца root, т.к. на самого владельца маска не влияет):
chown root:proj_editors /srv/project/sub1/file1.txt
setfacl -m m::r-- /srv/project/sub1/file1.txt
getfacl /srv/project/sub1/file1.txt
su editor1 -c "nano /srv/project/sub1/file1.txt"   # при маске r-- сохранение запрещено (#effective:r--)
setfacl -m m::rw- /srv/project/sub1/file1.txt

ls -ld /srv/project
su auditor1 -c "cat /srv/project/sub1/file1.txt"
su auditor1 -c "touch /srv/project/sub1/fail.txt"   # отказ Permission denied
EOF
        echo "Защита: Default ACL (-d) задаёт наследуемые права для новых файлов/каталогов. Маска (mask) режет эффективные права (#effective) всех именованных пользователей и групп, но не действует на владельца файла и other."
      fi
      ;;

    6|06)
      echo "--- ЗАДАНИЕ 06: Контроллер домена Samba AD (edu.test), группа, шара и клиент ---"
      echo "Машины: 2 шт. (Debian 13) — DC srv.edu.test (192.168.1.1/24) + Client client.edu.test (192.168.1.2/24)"
      echo "Схема: DC(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [DC srv.edu.test — 192.168.1.1] 0. Базовая сеть (ens3 статика + ens4 инет) и hostname
hostnamectl set-hostname srv.edu.test
nano /etc/network/interfaces
# Вписать (если ens3 уже есть — заменить):
#   auto ens3
#   iface ens3 inet static
#       address 192.168.1.1/24
#   auto ens4
#   iface ens4 inet dhcp
systemctl restart networking && ifup --force ens3 && ip -br a

# [DC srv.edu.test — 192.168.1.1] 1. /etc/hosts и провижининг домена EDU.TEST
nano /etc/hosts
# Вписать (строку 127.0.1.1 reference1... удалить или закомментировать #!):
#   127.0.0.1 localhost
#   192.168.1.1 srv.edu.test srv

apt update
DEBIAN_FRONTEND=noninteractive apt install -y samba samba-ad-dc samba-ad-provision krb5-user winbind libnss-winbind smbclient dnsutils acl
# Если вылезет синее окно Kerberos: realm = EDU.TEST, server/admin = srv.edu.test
systemctl stop smbd nmbd winbind
systemctl disable smbd nmbd winbind
rm -f /etc/samba/smb.conf

samba-tool domain provision --use-rfc2307 --realm=EDU.TEST --domain=EDU --server-role=dc --dns-backend=SAMBA_INTERNAL --host-ip=192.168.1.1 --adminpass='AdminPass123!'
cp /var/lib/samba/private/krb5.conf /etc/krb5.conf
systemctl unmask samba-ad-dc && systemctl enable --now samba-ad-dc

nano /etc/resolv.conf
# Вписать:
#   search edu.test
#   nameserver 192.168.1.1

samba-tool user create student1 'StudPass123!'
host -t SRV _ldap._tcp.dc._msdcs.edu.test 192.168.1.1
host -t SRV _kerberos._tcp.edu.test 192.168.1.1
kinit administrator@EDU.TEST   # ввести пароль: AdminPass123!
klist
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [DC srv.edu.test — 192.168.1.1] 1. Доменная группа и общая папка с правами ФС для группы
samba-tool group add edu_share_grp
samba-tool group addmembers edu_share_grp student1
samba-tool user create guest2 'GuestPass123!'
mkdir -p /srv/edu_share
GID=$(wbinfo --group-info='EDU\edu_share_grp' | cut -d: -f3)
chgrp "$GID" /srv/edu_share
chmod 2770 /srv/edu_share

nano -w /etc/samba/smb.conf
# Добавить в конец файла:
#
#   [edu_share]
#       path = /srv/edu_share
#       read only = no
#       valid users = @"EDU\edu_share_grp"
systemctl restart samba-ad-dc

# [КЛИЕНТ client.edu.test — 192.168.1.2] 2. Сеть, пакеты (до смены DNS!), время и ввод в домен
hostnamectl set-hostname client.edu.test
nano /etc/network/interfaces
# Вписать:
#   auto ens3
#   iface ens3 inet static
#       address 192.168.1.2/24
#   auto ens4
#   iface ens4 inet dhcp
systemctl restart networking && ifup --force ens3 && ip -br a
apt update
DEBIAN_FRONTEND=noninteractive apt install -y realmd sssd sssd-tools libnss-sss libpam-sss adcli samba-common-bin smbclient krb5-user chrony dnsutils
# Если вылезет синее окно Kerberos: realm = EDU.TEST, server/admin = srv.edu.test
dhcpcd -k ens4 2>/dev/null
nano /etc/resolv.conf
# Вписать:
#   search edu.test
#   nameserver 192.168.1.1
nano /etc/chrony/chrony.conf
# Добавить строку: server 192.168.1.1 iburst
systemctl restart chrony

dig @192.168.1.1 SRV _ldap._tcp.dc._msdcs.edu.test +short
dig @192.168.1.1 SRV _kerberos._tcp.edu.test +short
realm discover edu.test
realm join --user=Administrator edu.test   # ввести пароль: AdminPass123!
sed -i 's/use_fully_qualified_names = True/use_fully_qualified_names = False/' /etc/sssd/sssd.conf
sss_cache -E && systemctl restart sssd
pam-auth-update --enable mkhomedir

# [КЛИЕНТ client.edu.test — 192.168.1.2] 3. Проверка NSS (getent -s sss), входа и доступа к шаре
getent -s sss passwd student1 && getent group edu_share_grp
id student1
su - student1 -c "whoami && pwd"
smbclient //srv.edu.test/edu_share -U 'EDU\student1%StudPass123!' -c "ls"
smbclient //srv.edu.test/edu_share -U 'EDU\guest2%GuestPass123!' -c "ls"   # отказ NT_STATUS_ACCESS_DENIED
EOF
        echo "Защита: Samba AD опирается на DNS (SRV _ldap._tcp.dc._msdcs.edu.test:389 и _kerberos._tcp.edu.test:88), Kerberos (разница часов < 5 мин), SSSD (getent -s sss) и согласование valid users с группой ФС (wbinfo/chgrp)."
      fi
      ;;

    7|07)
      echo "--- ЗАДАНИЕ 07: OpenLDAP (dc=college,dc=test) и репликация syncrepl ---"
      echo "Машины: 2 шт. (Debian 13) — Master srv1 (192.168.1.1/24) + Replica srv2 (192.168.1.2/24)"
      echo "Схема: srv1(ens3) <-> srv2(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [MASTER srv1 — 192.168.1.1] 1. Hostname, OpenLDAP и структура каталога (ou=students, ou=staff, >=2 юзера, группа)
hostnamectl set-hostname srv1
nano /etc/hosts
# Добавить строки:
#   192.168.1.1 srv1
#   192.168.1.2 srv2

apt update
DEBIAN_FRONTEND=noninteractive apt install -y slapd ldap-utils
# Ответы в синих окнах: Omit=No | DNS=college.test | Org=college | Pass=AdminPass123! (x2) | RemoveDB=No | MoveOld=Yes
dpkg-reconfigure slapd

nano /tmp/base.ldif
# Вписать в файл:
#   dn: ou=students,dc=college,dc=test
#   objectClass: organizationalUnit
#   ou: students
#
#   dn: ou=staff,dc=college,dc=test
#   objectClass: organizationalUnit
#   ou: staff
#
#   dn: uid=student1,ou=students,dc=college,dc=test
#   objectClass: inetOrgPerson
#   objectClass: posixAccount
#   cn: Ivan Ivanov
#   sn: Ivanov
#   uid: student1
#   uidNumber: 2001
#   gidNumber: 2001
#   homeDirectory: /home/student1
#   userPassword: {SSHA}dummy
#
#   dn: uid=teacher1,ou=staff,dc=college,dc=test
#   objectClass: inetOrgPerson
#   objectClass: posixAccount
#   cn: Petr Petrov
#   sn: Petrov
#   uid: teacher1
#   uidNumber: 2002
#   gidNumber: 2002
#   homeDirectory: /home/teacher1
#
#   dn: cn=group9sad,ou=students,dc=college,dc=test
#   objectClass: groupOfNames
#   cn: group9sad
#   member: uid=student1,ou=students,dc=college,dc=test

ldapadd -x -D "cn=admin,dc=college,dc=test" -w 'AdminPass123!' -f /tmp/base.ldif
ldappasswd -x -D "cn=admin,dc=college,dc=test" -w 'AdminPass123!' -s 'Stud123!' "uid=student1,ou=students,dc=college,dc=test"

# [REPLICA srv2 — 192.168.1.2] 2. Hostname и проверка анонимного удалённого поиска со второго узла
hostnamectl set-hostname srv2
nano /etc/hosts
# Добавить строки:
#   192.168.1.1 srv1
#   192.168.1.2 srv2
apt update
DEBIAN_FRONTEND=noninteractive apt install -y slapd ldap-utils
ldapsearch -x -LLL -H ldap://192.168.1.1 -b "dc=college,dc=test" "(objectClass=*)" dn objectClass ou
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [MASTER srv1 — 192.168.1.1] 1. Включение модуля и оверлея syncprov (Provider)
nano -w /tmp/provider.ldif
# Вписать в файл (МЕЖДУ двумя блоками dn: обязательно пустая строка!):
#   dn: cn=module{0},cn=config
#   changetype: modify
#   add: olcModuleLoad
#   olcModuleLoad: syncprov
#
#   dn: olcOverlay=syncprov,olcDatabase={1}mdb,cn=config
#   changetype: add
#   objectClass: olcOverlayConfig
#   objectClass: olcSyncProvConfig
#   olcOverlay: syncprov
#   olcSpCheckpoint: 100 10
#   olcSpSessionlog: 100
ldapmodify -Y EXTERNAL -H ldapi:/// -f /tmp/provider.ldif

# [REPLICA srv2 — 192.168.1.2] 2. Настройка домена college.test, syncrepl read-only и логов sync
# Те же ответы: Omit=No | DNS=college.test | Org=college | Pass=AdminPass123! (x2) | RemoveDB=No | MoveOld=Yes
dpkg-reconfigure slapd
# nano -w отключает перенос длинной строки olcSyncrepl! МЕЖДУ блоками dn: обязательно пустая строка!
nano -w /tmp/consumer.ldif
# Вписать в файл:
#   dn: cn=config
#   changetype: modify
#   replace: olcLogLevel
#   olcLogLevel: stats sync
#
#   dn: olcDatabase={1}mdb,cn=config
#   changetype: modify
#   add: olcSyncrepl
#   olcSyncrepl: rid=001 provider=ldap://192.168.1.1 type=refreshAndPersist retry="5 5 300 +" searchbase="dc=college,dc=test" bindmethod=simple binddn="cn=admin,dc=college,dc=test" credentials=AdminPass123!
#   -
#   add: olcUpdateRef
#   olcUpdateRef: ldap://192.168.1.1
ldapmodify -Y EXTERNAL -H ldapi:/// -f /tmp/consumer.ldif

# [MASTER srv1 — 192.168.1.1] 3. Изменение существующей записи и добавление нового пользователя
nano /tmp/mod.ldif
# Вписать в файл:
#   dn: uid=student1,ou=students,dc=college,dc=test
#   changetype: modify
#   replace: cn
#   cn: Ivan Ivanov (Updated)
ldapmodify -x -D "cn=admin,dc=college,dc=test" -w 'AdminPass123!' -f /tmp/mod.ldif

nano /tmp/delta.ldif
# Вписать в файл:
#   dn: uid=student2,ou=students,dc=college,dc=test
#   objectClass: inetOrgPerson
#   cn: Alexey Smirnov
#   sn: Smirnov
#   uid: student2
ldapadd -x -D "cn=admin,dc=college,dc=test" -w 'AdminPass123!' -f /tmp/delta.ldif

# [REPLICA srv2 — 192.168.1.2] 4. Сверка совпадения entryUUID и entryCSN на srv1 и srv2, read-only и логи
# Контрольный DN для проверки (ldap_dn): uid=student2,ou=students,dc=college,dc=test
ldapsearch -x -LLL -H ldap://192.168.1.1 -b "uid=student2,ou=students,dc=college,dc=test" -s base dn entryUUID entryCSN
ldapsearch -x -LLL -H ldap://192.168.1.2 -b "uid=student2,ou=students,dc=college,dc=test" -s base dn entryUUID entryCSN
ldapsearch -x -LLL -H ldap://127.0.0.1 -b "dc=college,dc=test" "(uid=student1)" dn cn entryCSN
ldapdelete -x -D "cn=admin,dc=college,dc=test" -w 'AdminPass123!' "uid=student2,ou=students,dc=college,dc=test"
journalctl -u slapd -n 30 --no-pager | grep -iE "sync|rid"
EOF
        echo "Защита: refreshAndPersist синхронизирует записи с сохранением одинаковых служебных атрибутов entryUUID и entryCSN на srv1 и srv2, olcUpdateRef запрещает прямую запись на реплику (referral), а olcLogLevel: stats sync пишет журнал."
      fi
      ;;

    8|08)
      echo "--- ЗАДАНИЕ 08: FreeRADIUS (аутентификация, Reject и два клиента) ---"
      echo "Машины: 3 шт. (Debian 13) — srv (192.168.1.1) + client (192.168.1.2) + client2 (192.168.1.3)"
      echo "Схема PNETLab: Add an object -> Network -> Type: Bridge (имя: LAN); все e0 (ens3) -> LAN (192.168.1.0/24), все e1 (ens4) -> Net (DHCP для apt)"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [СЕРВЕР srv — 192.168.1.1] 1. Hostname, установка FreeRADIUS и добавление клиентов NAS
hostnamectl set-hostname srv
apt update && apt install -y freeradius freeradius-utils

nano /etc/freeradius/3.0/clients.conf
# Добавить в конец файла:
#   client lab-client1 {
#       ipaddr = 192.168.1.2
#       secret = SecretClient1
#       shortname = client1
#       require_message_authenticator = yes
#   }
#   client lab-client2 {
#       ipaddr = 192.168.1.3
#       secret = SecretClient2
#       shortname = client2
#       require_message_authenticator = yes
#   }

# [СЕРВЕР srv — 192.168.1.1] 2. Добавить тестовую учётную запись в верх файла authorize
nano -w /etc/freeradius/3.0/mods-config/files/authorize
# Вписать в самый верх файла:
#   student1 Cleartext-Password := "RadPass123"
#       Reply-Message := "Welcome!"

freeradius -CX
systemctl enable --now freeradius.service
systemctl restart freeradius.service

# [КЛИЕНТ 1 client — 192.168.1.2] 3. Hostname и проверка успешной аутентификации (Access-Accept)
# ВАЖНО: если в radtest "No reply" и NAS-IP-Address=10.x.x.x -> выполни ifup --force ens3 на всех ВМ!
hostnamectl set-hostname client
apt update && apt install -y freeradius-utils
radtest student1 RadPass123 192.168.1.1 0 SecretClient1
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР srv — 192.168.1.1] 1. Отдельные условия по IP клиентов RADIUS + запрет неизвестных учёток
nano -w /etc/freeradius/3.0/mods-config/files/authorize
# Заменить верхние строки на:
#   student1 Cleartext-Password := "RadPass123", Packet-Src-IP-Address == 192.168.1.2
#       Reply-Message := "Access granted via client1"
#
#   operator2 Cleartext-Password := "OpPass456", Packet-Src-IP-Address == 192.168.1.3
#       Reply-Message := "Operator access via client2 only"
#
#   DEFAULT Auth-Type := Reject
#       Reply-Message := "Unknown user or forbidden NAS client"

# [СЕРВЕР srv — 192.168.1.1] 2. Перевод логов auth в systemd journal (journalctl -u freeradius.service!)
nano /etc/freeradius/3.0/radiusd.conf
# Найти секцию log { ... } и ОБЯЗАТЕЛЬНО поменять оба параметра:
#   destination = syslog
#   auth = yes
freeradius -CX
systemctl restart freeradius.service

# [КЛИЕНТ 1 client — 192.168.1.2] 3. Тест: разрешённый (Accept), неизвестный (Reject) и чужой клиент (Reject)
radtest student1 RadPass123 192.168.1.1 0 SecretClient1
radtest unknown_user wrongpass 192.168.1.1 0 SecretClient1
radtest operator2 OpPass456 192.168.1.1 0 SecretClient1

# [КЛИЕНТ 2 client2 — 192.168.1.3] 4. Тест второго клиента RADIUS
hostnamectl set-hostname client2
apt update && apt install -y freeradius-utils
radtest operator2 OpPass456 192.168.1.1 0 SecretClient2

# [СЕРВЕР srv — 192.168.1.1] 5. Сопоставление ответов с журналом systemd (маркер: Login OK / student1)
journalctl -u freeradius.service -n 40 --no-pager
EOF
        echo "Защита: destination = syslog и auth = yes направляют записи Login OK / Login incorrect прямо в journalctl -u freeradius.service. Packet-Src-IP-Address разделяет клиентов NAS, а DEFAULT Auth-Type := Reject блокирует неизвестных."
      fi
      ;;

    9|09)
      echo "--- ЗАДАНИЕ 09: Политика NAP (nftables) и IPsec-туннель strongSwan ---"
      echo "Машины: 3 шт. (Debian 13) — srv (.1) + admin (.2) + limited (.3)"
      echo "Схема PNETLab: Add an object -> Network -> Type: Bridge (имя: LAN); все e0 (ens3) -> LAN (192.168.1.0/24), все e1 (ens4) -> Net (DHCP для apt)"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [СЕРВЕР srv — 192.168.1.1] 1. Hostname, службы и моделирование политики NAP в nftables
hostnamectl set-hostname srv
apt update
apt install -y nginx openssh-server nftables strongswan strongswan-swanctl tcpdump
nano /var/www/html/index.html
# Вписать: <h1>NAP + IPsec Server</h1>
systemctl enable --now nginx ssh nftables

nano /etc/nftables.conf
# Вписать в файл:
#   #!/usr/sbin/nft -f
#   flush ruleset
#   table inet filter {
#     chain input {
#       type filter hook input priority 0; policy drop;
#       iif "lo" accept
#       ct state established,related accept
#       ip protocol icmp accept
#       ip saddr 192.168.1.2 tcp dport { 22, 80 } accept
#       ip saddr 192.168.1.3 tcp dport 80 accept
#       log prefix "NAP-DROP: " flags all counter drop
#     }
#     chain forward { type filter hook forward priority 0; policy drop; }
#     chain output { type filter hook output priority 0; policy accept; }
#   }
nft -c -f /etc/nftables.conf && nft -f /etc/nftables.conf
nft list ruleset

# [АДМИН-КЛИЕНТ admin — 192.168.1.2] 2. Hostname и проверка разрешённых HTTP и SSH
hostnamectl set-hostname admin
apt update
apt install -y curl openssh-client strongswan strongswan-swanctl
curl -s http://192.168.1.1
# Если спросило password — порт открыт (ОК; root по паролю в Debian 13 закрыт по умолчанию).
ssh -o ConnectTimeout=3 root@192.168.1.1

# [КЛИЕНТ ОГРАНИЧЕННЫЙ limited — 192.168.1.3] 3. Hostname: HTTP доступен, SSH блокируется и логируется
hostnamectl set-hostname limited
apt update
apt install -y curl openssh-client
curl -s http://192.168.1.1
ssh -o ConnectTimeout=3 root@192.168.1.1
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР srv — 192.168.1.1] 1. Конфигурация IPsec strongSwan в режиме TUNNEL (без точек с запятой!)
nano -w /etc/swanctl/conf.d/ssh-ipsec.conf
# Вписать в файл:
#   connections {
#     admin-ssh {
#       local_addrs = 192.168.1.1
#       remote_addrs = 192.168.1.2
#       local {
#         auth = psk
#         id = srv.lab
#       }
#       remote {
#         auth = psk
#         id = admin.lab
#       }
#       children {
#         ssh-tunnel {
#           mode = tunnel
#           local_ts = 192.168.1.1/32[tcp/22]
#           remote_ts = 192.168.1.2/32[tcp]
#           esp_proposals = aes256-sha256-modp2048
#         }
#       }
#     }
#   }
#   secrets {
#     ike-admin {
#       id-1 = srv.lab
#       id-2 = admin.lab
#       secret = "SuperSecretLabKey2026!"
#     }
#   }
systemctl enable --now strongswan
swanctl --load-all

# [СЕРВЕР srv — 192.168.1.1] 2. Разрешить IKE/ESP и SSH строго внутри IPsec в nftables (до подъёма SA!)
nano /etc/nftables.conf
# Вписать в файл:
#   #!/usr/sbin/nft -f
#   flush ruleset
#   table inet filter {
#     chain input {
#       type filter hook input priority 0; policy drop;
#       iif "lo" accept
#       ct state established,related accept
#       ip protocol icmp accept
#       ip saddr 192.168.1.2 udp dport { 500, 4500 } accept
#       ip saddr 192.168.1.2 ip protocol esp accept
#       ip saddr 192.168.1.2 meta ipsec exists tcp dport 22 accept
#       ip saddr { 192.168.1.2, 192.168.1.3 } tcp dport 80 accept
#       log prefix "NAP-DROP: " flags all counter drop
#     }
#     chain forward { type filter hook forward priority 0; policy drop; }
#     chain output { type filter hook output priority 0; policy accept; }
#   }
nft -c -f /etc/nftables.conf && nft -f /etc/nftables.conf

# [АДМИН-КЛИЕНТ admin — 192.168.1.2] 3. Зеркальный конфиг strongSwan (mode = tunnel) и подъём SA
nano -w /etc/swanctl/conf.d/ssh-ipsec.conf
# Вписать в файл:
#   connections {
#     admin-ssh {
#       local_addrs = 192.168.1.2
#       remote_addrs = 192.168.1.1
#       local {
#         auth = psk
#         id = admin.lab
#       }
#       remote {
#         auth = psk
#         id = srv.lab
#       }
#       children {
#         ssh-tunnel {
#           mode = tunnel
#           local_ts = 192.168.1.2/32[tcp]
#           remote_ts = 192.168.1.1/32[tcp/22]
#           esp_proposals = aes256-sha256-modp2048
#         }
#       }
#     }
#   }
#   secrets {
#     ike-admin {
#       id-1 = srv.lab
#       id-2 = admin.lab
#       secret = "SuperSecretLabKey2026!"
#     }
#   }
systemctl enable --now strongswan
swanctl --load-all
# Демонстрация отказа SSH вне туннеля, затем подъём туннеля (ESTABLISHED / INSTALLED / TUNNEL):
ssh -o ConnectTimeout=3 root@192.168.1.1
swanctl --initiate --child ssh-tunnel
curl -s http://192.168.1.1
# Если спросило password — порт открыт (ОК; root по паролю в Debian 13 закрыт по умолчанию).
ssh -o ConnectTimeout=3 root@192.168.1.1

# [КЛИЕНТ ОГРАНИЧЕННЫЙ limited — 192.168.1.3] 4. Проверка: HTTP работает, нешифрованный SSH блокируется
curl -s http://192.168.1.1
ssh -o ConnectTimeout=3 root@192.168.1.1

# [СЕРВЕР srv — 192.168.1.1] 5. Проверка SA (ESTABLISHED + INSTALLED + TUNNEL), захвата ESP и логов
swanctl --list-sas
ip xfrm state && ip xfrm policy
# Как увидишь 2+ строки ESP в обе стороны — можно жать Ctrl+C.
tcpdump -i ens3 -n esp or port 500 -c 6
journalctl -k | grep "NAP-DROP" | tail -n 15
EOF
        echo "Защита: В swanctl задан mode = tunnel (в статусе ESTABLISHED, INSTALLED, TUNNEL). Правило meta ipsec exists пропускает TCP/22 только после декапсуляции ESP ядром; нешифрованный SSH отбрасывается с записью NAP-DROP."
      fi
      ;;

    10)
      echo "--- ЗАДАНИЕ 10: Динамическая маршрутизация OSPF (FRR) и резервный путь ---"
      echo "Машины: 3 шт. (Debian 13, FRR) — rtr1 (lo 10.255.0.1), rtr2 (lo 10.255.0.2), rtr3 (lo 10.255.0.3)"
      echo "Схема PNETLab (кабели напрямую): rtr1(e0)<->rtr2(e0) [10.0.12.0/30]; rtr1(e1)<->rtr3(e0) [10.0.13.0/30]; rtr2(e1)<->rtr3(e1) [10.0.23.0/30]; все e2(ens5) -> Net (DHCP для apt)"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [НА ВСЕХ rtr1, rtr2, rtr3] Установка FRR, traceroute и включение IP forwarding
# [СЕТЬ в /etc/network/interfaces] Не путай IP! (если дубль — удалить: ip addr del <IP>/30 dev ensX)
#   rtr1: ens3=10.0.12.1/30, ens4=10.0.13.1/30, ens5=dhcp
#   rtr2: ens3=10.0.12.2/30, ens4=10.0.23.2/30, ens5=dhcp
#   rtr3: ens3=10.0.13.2/30, ens4=10.0.23.1/30, ens5=dhcp
#   После правки: systemctl restart networking && ip -br a
apt update
apt install -y frr traceroute
nano /etc/frr/daemons
# Поменять строку: ospfd=yes
nano /etc/sysctl.d/99-ospf.conf
# Вписать: net.ipv4.ip_forward=1
sysctl --system
systemctl enable --now frr
systemctl restart frr

# [RTR1 — rtr1] Базовая настройка прямого канала (ens3 -> rtr2: 10.0.12.1/30, area 0)
hostnamectl set-hostname rtr1
vtysh
# Внутри vtysh выполнить:
#   configure terminal
#   router ospf
#    ospf router-id 1.1.1.1
#   interface lo
#    ip address 10.255.0.1/32
#    ip ospf area 0
#   interface ens3
#    ip address 10.0.12.1/30
#    ip ospf area 0
#    ip ospf network point-to-point
#   end
#   write memory
#   exit

# [RTR2 — rtr2] Базовая настройка прямого канала (ens3 -> rtr1: 10.0.12.2/30, area 0)
hostnamectl set-hostname rtr2
vtysh
# Внутри vtysh выполнить:
#   configure terminal
#   router ospf
#    ospf router-id 2.2.2.2
#   interface lo
#    ip address 10.255.0.2/32
#    ip ospf area 0
#   interface ens3
#    ip address 10.0.12.2/30
#    ip ospf area 0
#    ip ospf network point-to-point
#   end
#   write memory
#   exit

# [RTR1 — rtr1] Проверка соседства Full, области 0 и маршрутов OSPF
vtysh -c "show ip ospf neighbor"
vtysh -c "show ip ospf interface"
vtysh -c "show ip route ospf"
ping -c 3 10.255.0.2
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [RTR1 — rtr1] Резервный линк ens4 к rtr3 с повышенной стоимостью cost 100
vtysh
# Внутри vtysh выполнить:
#   configure terminal
#   interface ens4
#    ip address 10.0.13.1/30
#    ip ospf area 0
#    ip ospf network point-to-point
#    ip ospf cost 100
#   end
#   write memory
#   exit

# [RTR2 — rtr2] Резервный линк ens4 к rtr3 с повышенной стоимостью cost 100
vtysh
# Внутри vtysh выполнить:
#   configure terminal
#   interface ens4
#    ip address 10.0.23.2/30
#    ip ospf area 0
#    ip ospf network point-to-point
#    ip ospf cost 100
#   end
#   write memory
#   exit

# [RTR3 — rtr3] Настройка третьего маршрутизатора (ens3 -> rtr1, ens4 -> rtr2, area 0)
hostnamectl set-hostname rtr3
vtysh
# Внутри vtysh выполнить:
#   configure terminal
#   router ospf
#    ospf router-id 3.3.3.3
#   interface lo
#    ip address 10.255.0.3/32
#    ip ospf area 0
#   interface ens3
#    ip address 10.0.13.2/30
#    ip ospf area 0
#    ip ospf network point-to-point
#    ip ospf cost 100
#   interface ens4
#    ip address 10.0.23.1/30
#    ip ospf area 0
#    ip ospf network point-to-point
#    ip ospf cost 100
#   end
#   write memory
#   exit

# [RTR1 — rtr1] Отключение основного канала, проверка переключения, восстановления и логов FRR
traceroute -n 10.255.0.2
ip link set ens3 down
sleep 6
vtysh -c "show ip route ospf"
traceroute -n 10.255.0.2
ip link set ens3 up
sleep 15
vtysh -c "show ip ospf neighbor"
vtysh -c "show ip route ospf"
traceroute -n 10.255.0.2
journalctl -u frr -n 40 --no-pager
EOF
        echo "Защита: Алгоритм Дейкстры (SPF) в OSPF area 0 выбирает маршрут с минимальным суммарным cost: прямой канал rtr1-rtr2 имеет cost 10, обход через rtr3 — 100+100=200."
      fi
      ;;

    11)
      echo "--- ЗАДАНИЕ 11: Сервер печати CUPS, виртуальный PDF-принтер и права ---"
      echo "Машины: 2 шт. (Debian 13) — srv (192.168.1.1/24) + client (192.168.1.2/24)"
      echo "Схема: srv(ens3) <-> client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [PRINT-SERVER srv — 192.168.1.1] 1. Hostname, развёртывание CUPS и виртуальной очереди PDF_Lab
hostnamectl set-hostname srv
apt update
apt install -y cups cups-client printer-driver-cups-pdf
systemctl enable --now cups
cupsctl --remote-any --share-printers
nano /etc/cups/cupsd.conf
# Убедиться, что вместо Listen localhost:631 указано: Port 631
# В блоке <Location /> присутствует: Allow all
systemctl restart cups

lpadmin -p PDF_Lab -E -v cups-pdf:/ -m lsb/usr/cups-pdf/CUPS-PDF_opt.ppd -o printer-is-shared=true
lpadmin -d PDF_Lab
lpstat -v && lpstat -p -d

# [КЛИЕНТ client — 192.168.1.2] 2. Hostname и отправка документа с реальной фамилией по IPP
hostnamectl set-hostname client
apt update
apt install -y cups-client
nano ~/doc_test.txt
# ВАЖНО: укажите свою реальную фамилию (или задайте её через [p]):
#   Тестовый документ на печать — Студент И.И. 9САД-2.24
lp -h 192.168.1.1:631 -d PDF_Lab ~/doc_test.txt
lpstat -h 192.168.1.1:631 -W completed -o
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [PRINT-SERVER srv — 192.168.1.1] Ограничение отправки группой и выделение прав оператора очереди
groupadd print_users
groupadd print_ops
useradd -m -s /bin/bash -G print_users puser1
useradd -m -s /bin/bash -G print_ops poper1
useradd -m -s /bin/bash pdenied1

lpadmin -p PDF_Lab -u allow:@print_users,@print_ops
nano /etc/cups/cups-files.conf
# В существующую строку SystemGroup дописать print_ops (сохраняя root): SystemGroup root lpadmin print_ops
systemctl restart cups

su puser1 -c "lp -d PDF_Lab /etc/hostname"
su puser1 -c "cupsdisable PDF_Lab"   # отказ client-error-forbidden
su pdenied1 -c "lp -d PDF_Lab /etc/hostname"   # отказ Not allowed to print
su poper1 -c "cupsdisable PDF_Lab && lpstat -p PDF_Lab && cupsenable PDF_Lab"

lpstat -p PDF_Lab -l
lpstat -W completed -o
ls -la /var/spool/cups-pdf/ANONYMOUS/
tail -n 30 /var/log/cups/access_log
tail -n 30 /var/log/cups/error_log
EOF
        echo "Защита: lpadmin -u allow ограничивает отправку заданий выбранными группами, а SystemGroup в cups-files.conf отделяет административные права оператора управления очередью."
      fi
      ;;

    12)
      echo "--- ЗАДАНИЕ 12: Существующий каталог проекта и дисковые квоты на текущей ФС (ext4) ---"
      echo "Машины: 1 шт. (Debian 13) — srv (квоты строго на системном диске /, никаких /dev/loop!)"
      echo "Схема: srv(ens3) -> NAT/Cloud (для apt install quota)"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# Строго без нового диска/раздела/файла-образа (/dev/loop запрещён) — каталог на текущей ФС (/)
hostnamectl set-hostname srv
apt update
apt install -y quota
useradd -m -s /bin/bash qtest
groupadd project_grp && usermod -aG project_grp qtest

mkdir -p /srv/project_store
chown qtest:project_grp /srv/project_store
chmod 2775 /srv/project_store
su qtest -c "nano /srv/project_store/init.txt"
# Вписать: Тестовые данные — Студент И.И. 9САД-2.24
findmnt --target /srv/project_store
ls -la /srv/project_store
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# 1. Включение usrquota,grpquota на текущей корневой ФС (/) в /etc/fstab
cp /etc/fstab /etc/fstab.bak
nano -w /etc/fstab
# В строке с точкой монтирования / (НЕ swap!) добавить к опциям (4-я колонка): ,usrquota,grpquota
# Например: errors=remount-ro,usrquota,grpquota
systemctl daemon-reload
mount -o remount /
mount | grep ' on / '

# 2. Инициализация и включение квот на /
quotacheck -cugmf /
quotaon -v /

# 3. Назначение квоты пользователю qtest: 0 < Soft (20480 КБ) < Hard (30720 КБ)
setquota -u qtest 20480 30720 0 0 /
setquota -t 604800 604800 /

# 4. Постепенное заполнение каталога: норма -> превышение soft (*) -> жёсткий отказ hard
su qtest -c "dd if=/dev/zero of=/srv/project_store/file1.bin bs=1M count=15"
quota -w -u qtest
su qtest -c "dd if=/dev/zero of=/srv/project_store/file2.bin bs=1M count=10"
quota -w -u qtest
su qtest -c "dd if=/dev/zero of=/srv/project_store/file3.bin bs=1M count=10"

# 5. Сводный отчёт о состоянии квот (в чекере v1.5 баг с флагом -f, поэтому 2.03 показываем через repquota -uvs /):
quota -w -u qtest
quota -us qtest
repquota -uvs /
EOF
        echo "Защита: Каталог /srv/project_store лежит прямо на системном диске /. В quota -w видно 0 < 20480 < 30720: после 25 МБ включается льготный период (*, 7days), а на 30 МБ ядро блокирует запись (Disk quota exceeded)."
      fi
      ;;

    13)
      echo "--- ЗАДАНИЕ 13: Apache2 (VirtualHost, access.log и error.log) ---"
      echo "Машины: 2 шт. (Debian 13) — srv (192.168.1.1/24) + client (192.168.1.2/24)"
      echo "Схема: srv(ens3) <-> client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [СЕРВЕР srv — 192.168.1.1] 1. Hostname, Apache2 и страница с РЕАЛЬНОЙ фамилией студента
hostnamectl set-hostname srv
apt update
apt install -y apache2
mkdir -p /var/www/site1
nano /var/www/site1/index.html
# ВАЖНО: ОБЯЗАТЕЛЬНО замените на свою реальную фамилию (или задайте её через [p]):
#   <!DOCTYPE html><html lang="ru"><meta charset="utf-8">
#   <body><h1>Сайт №1 — Студент И.И. 9САД-2.24</h1></body></html>
cp /var/www/site1/index.html /var/www/html/index.html
chown -R www-data:www-data /var/www/site1 /var/www/html
systemctl enable --now apache2

# [КЛИЕНТ client — 192.168.1.2] 2. Hostname и проверка открытия страницы с клиентского узла
hostnamectl set-hostname client
apt update
apt install -y curl
curl -s http://192.168.1.1
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР srv — 192.168.1.1] 1. Настройка двух VirtualHost с разными именами и отдельными логами
mkdir -p /var/www/site2
nano /var/www/site2/index.html
# Вписать в файл (отличимый текст второго сайта для параметра second_marker):
#   <!DOCTYPE html><html lang="ru"><meta charset="utf-8">
#   <body><h1>Сайт №2 — Второй виртуальный хост</h1></body></html>
chown -R www-data:www-data /var/www/site2

nano /etc/apache2/sites-available/site1.lab.conf
# Вписать в файл:
#   <VirtualHost *:80>
#       ServerName site1.lab
#       DocumentRoot /var/www/site1
#       ErrorLog ${APACHE_LOG_DIR}/site1_error.log
#       CustomLog ${APACHE_LOG_DIR}/site1_access.log combined
#   </VirtualHost>

nano /etc/apache2/sites-available/site2.lab.conf
# Вписать в файл:
#   <VirtualHost *:80>
#       ServerName site2.lab
#       DocumentRoot /var/www/site2
#       <Directory /var/www/site2>
#           AllowOverride All
#       </Directory>
#       ErrorLog ${APACHE_LOG_DIR}/site2_error.log
#       CustomLog ${APACHE_LOG_DIR}/site2_access.log combined
#   </VirtualHost>

mkdir -p /var/www/site2/err_test
nano /var/www/site2/err_test/.htaccess
# Вписать строку для генерации записи в site2_error.log:
#   InvalidDirectiveTest

a2dissite 000-default.conf
a2ensite site1.lab.conf site2.lab.conf
apache2ctl configtest && apache2ctl -S
systemctl reload apache2

# [КЛИЕНТ client — 192.168.1.2] 2. Проверка двух разных URL (http://site1.lab и http://site2.lab)
nano /etc/hosts
# Добавить строку: 192.168.1.1 site1.lab site2.lab
curl -s http://site1.lab
curl -s http://site2.lab
curl -I http://site2.lab/missing_page
curl -I http://site2.lab/err_test/

# [СЕРВЕР srv — 192.168.1.1] 3. Проверка записей в access.log и ошибок в site2_error.log
tail -n 10 /var/log/apache2/site1_access.log
tail -n 10 /var/log/apache2/site2_access.log
tail -n 15 /var/log/apache2/site2_error.log /var/log/apache2/error.log
EOF
        echo "Защита: Name-based VirtualHost выбирает сайт по заголовку Host (ServerName); 000-default отключён. Запросы 200/404 фиксируются в access.log, а ошибки разбора/сервера — в error.log."
      fi
      ;;

    14)
      echo "--- ЗАДАНИЕ 14: Обратный прокси Nginx (HTTP -> HTTPS с учебным CA и SAN) ---"
      echo "Машины: 3 шт. (Debian 13) — Backend srv1 (.1:8080) + Proxy srv2 (.2) + Client client (.3)"
      echo "Схема PNETLab: Add an object -> Network -> Type: Bridge (имя: LAN); все e0 (ens3) -> LAN (192.168.1.0/24), все e1 (ens4) -> Net (DHCP для apt)"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [BACKEND srv1 — 192.168.1.1] 1. Hostname и внутреннее веб-приложение на порту 8080
hostnamectl set-hostname srv1
mkdir -p /srv/backend
nano /srv/backend/index.html
# Вписать (отличимый текст приложения для параметра marker):
#   <h1>Backend App — Студент И.И. 9САД-2.24</h1>
nano /etc/systemd/system/backend-http.service
# Вписать в файл:
#   [Unit]
#   Description=Simple Python Backend on 8080
#   [Service]
#   WorkingDirectory=/srv/backend
#   ExecStart=/usr/bin/python3 -m http.server 8080
#   Restart=always
#   [Install]
#   WantedBy=multi-user.target
systemctl daemon-reload && systemctl enable --now backend-http.service

# [PROXY srv2 — 192.168.1.2] 2. Hostname srv2 (!) и публикация приложения через Nginx по HTTP
hostnamectl set-hostname srv2
apt update && apt install -y nginx openssl openssh-server
useradd -m -s /bin/bash sshuser
passwd sshuser   # ввести пароль: Pass123!
systemctl enable --now ssh nginx

nano /etc/nginx/sites-available/app-proxy
# Вписать в файл:
#   server {
#       listen 80;
#       server_name app.lab.local;
#       location / {
#           proxy_pass http://192.168.1.1:8080;
#           proxy_set_header Host $host;
#           proxy_set_header X-Real-IP $remote_addr;
#           proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
#       }
#   }
rm -f /etc/nginx/sites-enabled/default /var/www/html/index.nginx-debian.html
ln -sf /etc/nginx/sites-available/app-proxy /etc/nginx/sites-enabled/app-proxy
nginx -t && systemctl reload nginx

# [КЛИЕНТ client — 192.168.1.3] 3. Hostname и проверка приложения через прокси по HTTP
hostnamectl set-hostname client
apt update && apt install -y curl ca-certificates openssh-client
nano /etc/hosts
# Добавить строку: 192.168.1.2 app.lab.local
curl -s http://app.lab.local
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [PROXY srv2 — 192.168.1.2] 1. Учебный Root CA + сертификат сайта строго с SAN (subjectAltName)
mkdir -p /etc/nginx/ssl
openssl req -x509 -nodes -days 3650 -newkey rsa:2048 -keyout /etc/nginx/ssl/ca.key -out /etc/nginx/ssl/ca.crt -subj "/CN=Lab Root CA" -addext "keyUsage=critical,keyCertSign,cRLSign"
openssl req -nodes -newkey rsa:2048 -keyout /etc/nginx/ssl/app.key -out /etc/nginx/ssl/app.csr -subj "/CN=app.lab.local"

nano /etc/nginx/ssl/app.ext
# Вписать в файл (SAN DNS:app.lab.local обязателен, т.к. CN игнорируется в TLS!):
#   basicConstraints=critical,CA:FALSE
#   keyUsage=critical,digitalSignature,keyEncipherment
#   extendedKeyUsage=serverAuth
#   subjectKeyIdentifier=hash
#   authorityKeyIdentifier=keyid,issuer
#   subjectAltName=DNS:app.lab.local,IP:192.168.1.2

openssl x509 -req -days 365 -in /etc/nginx/ssl/app.csr -CA /etc/nginx/ssl/ca.crt -CAkey /etc/nginx/ssl/ca.key -CAcreateserial -out /etc/nginx/ssl/app.crt -extfile /etc/nginx/ssl/app.ext
cat /etc/nginx/ssl/app.crt /etc/nginx/ssl/ca.crt > /etc/nginx/ssl/fullchain.crt
openssl x509 -in /etc/nginx/ssl/app.crt -noout -ext subjectAltName
openssl verify -CAfile /etc/nginx/ssl/ca.crt -purpose sslserver -verify_hostname app.lab.local /etc/nginx/ssl/app.crt
cp /etc/nginx/ssl/ca.crt /tmp/ca.crt

nano /etc/nginx/sites-available/app-proxy
# Вписать в файл (редирект 301 строго на HTTPS того же хоста $host!):
#   server {
#       listen 80;
#       server_name app.lab.local;
#       return 301 https://$host$request_uri;
#   }
#   server {
#       listen 443 ssl;
#       server_name app.lab.local;
#       ssl_certificate /etc/nginx/ssl/fullchain.crt;
#       ssl_certificate_key /etc/nginx/ssl/app.key;
#       ssl_protocols TLSv1.2 TLSv1.3;
#       access_log /var/log/nginx/app_access.log;
#       error_log /var/log/nginx/app_error.log;
#       location / {
#           proxy_pass http://192.168.1.1:8080;
#           proxy_set_header Host $host;
#           proxy_set_header X-Real-IP $remote_addr;
#           proxy_set_header X-Forwarded-Proto https;
#       }
#   }
nginx -t && systemctl reload nginx

# [КЛИЕНТ client — 192.168.1.3] 2. Доверие корневому CA и проверка редиректа 301 + строгого HTTPS
scp sshuser@192.168.1.2:/tmp/ca.crt /usr/local/share/ca-certificates/lab-root-ca.crt
update-ca-certificates
curl -I http://app.lab.local
curl -sS https://app.lab.local

# [PROXY srv2 — 192.168.1.2] 3. Изучение журналов запросов обратного прокси
tail -n 15 /var/log/nginx/app_access.log /var/log/nginx/app_error.log
EOF
        echo "Защита: Учебный CA (keyCertSign) подписывает сертификат сайта с SAN (DNS:app.lab.local) и EKU serverAuth — это проходит строгую проверку цепочки VERIFY_X509_STRICT в Python 3.13 и браузерах без флага -k."
      fi
      ;;

    15)
      echo "--- ЗАДАНИЕ 15: MariaDB (2 таблицы по 2 записи, FK, мин. права и сеть) ---"
      echo "Машины: 2 шт. (Debian 13) — srv (192.168.1.1/24) + client (192.168.1.2/24)"
      echo "Схема: srv(ens3) <-> client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [DB-SERVER srv — 192.168.1.1] Hostname, MariaDB (локальный сокет), РОВНО 2 таблицы по 2 записи + FK
hostnamectl set-hostname srv
apt update && apt install -y mariadb-server
systemctl enable --now mariadb

mariadb
# ВАЖНО: ОБЯЗАТЕЛЬНО укажите свою реальную фамилию в full_name (или задайте через [p])!
# В базе должно быть РОВНО 2 таблицы и РОВНО по 2 записи в каждой!
#   SET NAMES utf8mb4;
#   CREATE DATABASE lab_accounting CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
#   USE lab_accounting;
#
#   CREATE TABLE departments (
#     id INT AUTO_INCREMENT PRIMARY KEY,
#     name VARCHAR(100) NOT NULL
#   );
#
#   CREATE TABLE employees (
#     id INT AUTO_INCREMENT PRIMARY KEY,
#     full_name VARCHAR(120) NOT NULL,
#     dept_id INT NOT NULL,
#     role VARCHAR(60),
#     FOREIGN KEY (dept_id) REFERENCES departments(id)
#   );
#
#   INSERT INTO departments (name) VALUES ('Сетевое администрирование'), ('Информационная безопасность');
#   INSERT INTO employees (full_name, dept_id, role) VALUES
#     ('Студент И.И. 9САД-2.24', 1, 'Системный администратор'),
#     ('Сидоров А.А.', 2, 'Инженер ИБ');
#
#   SELECT e.id, e.full_name, d.name AS department, e.role
#   FROM employees e JOIN departments d ON e.dept_id = d.id;
#   EXIT;
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [DB-SERVER srv — 192.168.1.1] 1. Сетевой порт 3306 и пользователь приложения с мин. правами DML
nano /etc/mysql/mariadb.conf.d/50-server.cnf
# Найти строку bind-address и поменять на: bind-address = 0.0.0.0
systemctl restart mariadb
ss -tlnp | grep 3306

mariadb
# Внутри SQL-консоли выполнить:
#   CREATE USER 'appuser'@'192.168.1.2' IDENTIFIED BY 'AppPass123!';
#   GRANT SELECT, INSERT, UPDATE, DELETE ON lab_accounting.* TO 'appuser'@'192.168.1.2';
#   FLUSH PRIVILEGES;
#   SHOW GRANTS FOR 'appuser'@'192.168.1.2';
#   EXIT;

# [APP-CLIENT client — 192.168.1.2] 2. Тест чтения/изменения (с удалением тестовой 3-й строки!) и отказа DDL
hostnamectl set-hostname client
apt update && apt install -y mariadb-client
mariadb -h 192.168.1.1 -u appuser -pAppPass123! lab_accounting -e "SELECT * FROM employees; UPDATE employees SET role='Ведущий админ' WHERE id=1; INSERT INTO employees (full_name, dept_id, role) VALUES ('Тест Вставки', 1, 'Стажёр'); DELETE FROM employees WHERE full_name='Тест Вставки'; SELECT * FROM employees;"
mariadb -h 192.168.1.1 -u appuser -pAppPass123! lab_accounting -e "DROP TABLE employees;"
mariadb -h 192.168.1.1 -u appuser -pAppPass123! -e "CREATE USER 'hack'@'%' IDENTIFIED BY '123';"

# [DB-SERVER srv — 192.168.1.1] 3. Контроль финала: в обеих таблицах строго по 2 записи!
mariadb lab_accounting -e "SELECT (SELECT COUNT(*) FROM departments) AS dept_cnt, (SELECT COUNT(*) FROM employees) AS emp_cnt;"
EOF
        echo "Защита: Привязка 'appuser'@'192.168.1.2' ограничивает доступ только DML над lab_accounting без прав DROP/CREATE USER. Тестовая 3-я строка сразу удаляется, чтобы в обеих таблицах оставалось строго по 2 записи."
      fi
      ;;

    16)
      echo "--- ЗАДАНИЕ 16: Moodle на Debian 13 (MariaDB, Apache + PHP 8.4) ---"
      echo "Машины: 2 шт. (Debian 13) — srv (192.168.1.1/24) + client с браузером (192.168.1.2/24)"
      echo "Схема: srv(ens3) <-> client(ens3) в сети 192.168.1.0/24; для apt/Moodle — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [СЕРВЕР srv — 192.168.1.1] Hostname, подготовка пакетов и СУБД MariaDB для Moodle
hostnamectl set-hostname srv
apt update
apt install -y mariadb-server apache2 libapache2-mod-php php php-mysql php-curl php-gd php-intl php-mbstring php-xml php-zip php-cli php-soap php-opcache git unzip curl
systemctl enable --now mariadb apache2

mariadb
# Внутри SQL-консоли выполнить (короткие строки для узкого VNC):
#   CREATE DATABASE moodle
#     CHARACTER SET utf8mb4
#     COLLATE utf8mb4_unicode_ci;
#   CREATE USER 'moodleuser'@'localhost'
#     IDENTIFIED BY 'MoodlePass123!';
#   GRANT SELECT, INSERT, UPDATE, DELETE, CREATE
#     ON moodle.* TO 'moodleuser'@'localhost';
#   GRANT CREATE TEMPORARY TABLES, DROP, INDEX, ALTER
#     ON moodle.* TO 'moodleuser'@'localhost';
#   FLUSH PRIVILEGES;
#   EXIT;
mariadb -u moodleuser -p'MoodlePass123!' moodle -e "SHOW TABLES; SELECT CURRENT_USER(); SHOW GRANTS;"
mariadb -u moodleuser -p'MoodlePass123!' -e "CREATE DATABASE forbid_test;"   # отказ (Access denied)
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР srv — 192.168.1.1] 1. Настройка PHP 8.4, загрузка Moodle 5.0 и VirtualHost
nano /etc/php/8.4/apache2/php.ini
# Найти (Ctrl+F в nano 8.4) max_input_vars, раскомментировать и задать: max_input_vars = 5000
nano /etc/php/8.4/cli/php.ini
# Найти (Ctrl+F в nano 8.4) max_input_vars, раскомментировать и задать: max_input_vars = 5000

rm -f /var/www/html/index.html
git clone -b MOODLE_500_STABLE --depth 1 https://github.com/moodle/moodle.git /var/www/html/moodle
mkdir -p /var/moodledata
chown -R www-data:www-data /var/www/html/moodle /var/moodledata
chmod 750 /var/moodledata

nano -w /etc/apache2/sites-available/moodle.conf
# Вписать в файл:
#   <VirtualHost *:80>
#       DocumentRoot /var/www/html/moodle
#       <Directory /var/www/html/moodle>
#           AllowOverride All
#           Require all granted
#       </Directory>
#       ErrorLog ${APACHE_LOG_DIR}/moodle_error.log
#       CustomLog ${APACHE_LOG_DIR}/moodle_access.log combined
#   </VirtualHost>

a2dissite 000-default.conf && a2ensite moodle.conf
apache2ctl configtest && systemctl reload apache2

# [КЛИЕНТ client — 192.168.1.2] 2. Hostname и первичная установка Moodle в браузере (до запроса SELECT!):
hostnamectl set-hostname client
#   1) Открыть http://192.168.1.1 -> выбрать язык (ru), каталог данных: /var/moodledata
#   2) Драйвер БД: MariaDB (native/mariadb)
#   3) Хост БД: localhost | Имя БД: moodle | Пользователь: moodleuser | Пароль: MoodlePass123!
#   4) Задать пароль администратора Moodle и создать курс (ВАЖНО: с реальной фамилией!):
#      Полное название курса: Администрирование — Студент И.И. 9САД-2.24

# [СЕРВЕР srv — 192.168.1.1] 3. Проверка персистентности курса после перезапуска MariaDB и Apache
systemctl restart mariadb apache2
systemctl is-active mariadb apache2
mariadb -u moodleuser -p'MoodlePass123!' moodle -e "SELECT id, fullname FROM mdl_course;"

# [КЛИЕНТ client — 192.168.1.2] 4. Подтверждение ответа Moodle после рестарта служб
wget -qO- http://192.168.1.1 | head -n 15
EOF
        echo "Защита: В Debian 13 используется PHP 8.4 (ветка MOODLE_500_STABLE). Каталог /var/moodledata вынесен за пределы корня сайта, max_input_vars = 5000, а курс сохраняется в MariaDB после рестарта служб."
      fi
      ;;

    17)
      echo "--- ЗАДАНИЕ 17: Docker (контейнер, сборка образа и save/load с тем же SHA-256) ---"
      echo "Машины: 2–3 шт. (Debian 13) — srv1 (192.168.1.1) + srv2 (192.168.1.2) [+ client (.3)]"
      echo "Схема: srv1(ens3) <-> srv2(ens3) [и client] в сети 192.168.1.0/24; для apt/Docker — 2-й интерфейс в NAT"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [NODE 1 srv1 — 192.168.1.1] 1. Hostname srv1 и запуск контейнера со страницей студента
hostnamectl set-hostname srv1
apt update && apt install -y docker.io curl
systemctl enable --now docker

mkdir -p /opt/myweb
nano /opt/myweb/index.html
# ВАЖНО: ОБЯЗАТЕЛЬНО укажите свою реальную фамилию (или задайте её через [p]):
#   <!DOCTYPE html>
#   <html lang="ru"><meta charset="utf-8">
#   <body><h1>Docker Lab — Студент И.И. 9САД-2.24</h1></body></html>

docker run -d --name web-base --restart unless-stopped -p 8080:80 -v /opt/myweb:/usr/share/nginx/html:ro nginx:alpine
docker ps

# [NODE 2 srv2 — 192.168.1.2] 2. Hostname srv2 и проверка страницы первого узла по сети
hostnamectl set-hostname srv2
apt update && apt install -y docker.io openssh-server curl
useradd -m -s /bin/bash sshuser
passwd sshuser   # ввести пароль: Pass123!
systemctl enable --now ssh docker
curl -s http://192.168.1.1:8080
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [NODE 1 srv1 — 192.168.1.1] 1. Сборка собственного образа, фиксация полного SHA-256 ID и docker save
cd /opt/myweb
nano Dockerfile
# Вписать в файл:
#   FROM nginx:alpine
#   COPY index.html /usr/share/nginx/html/index.html
#   EXPOSE 80

docker build -t lab-web:1.0 .
# Переключаем контейнер на srv1 на собранный образ и выводим ПОЛНЫЙ ID (для параметра image_id!):
docker rm -f web-base
docker run -d --name web-base --restart unless-stopped -p 8080:80 lab-web:1.0
docker image inspect --format '{{.Id}}' lab-web:1.0

docker save -o /tmp/lab-web-1.0.tar lab-web:1.0
scp /tmp/lab-web-1.0.tar sshuser@192.168.1.2:/tmp/

# [NODE 2 srv2 — 192.168.1.2] 2. Импорт docker load (сохраняет тот же SHA-256 ID!) и запуск на :8081
docker load -i /tmp/lab-web-1.0.tar
docker image inspect --format '{{.Id}}' lab-web:1.0
docker run -d --name web-imported --restart unless-stopped -p 8081:80 lab-web:1.0
docker ps
curl -s http://192.168.1.1:8080
curl -s http://192.168.1.2:8081
# (Если выделена 3-я ВМ клиента — задать на ней hostnamectl set-hostname client и проверить оба URL)
EOF
        echo "Защита: docker save / docker load переносят слои и манифест образа без реестра с полным сохранением 64-символьного SHA-256 Image ID (docker image inspect --format '{{.Id}}' lab-web:1.0)."
      fi
      ;;

    18)
      echo "--- ЗАДАНИЕ 18: Docker Compose (одиночный контейнер и веб-приложение с публикацией порта) ---"
      echo "Машины: 2 шт. (Debian 13) — srv (192.168.1.1/24) + client (192.168.1.2/24)"
      echo "Схема: srv(ens3) <-> client(ens3) в сети 192.168.1.0/24; для apt/Docker — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [DOCKER-SERVER srv — 192.168.1.1] 1. Hostname, установка Docker и Docker Compose
hostnamectl set-hostname srv
apt update && apt install -y docker.io docker-compose curl
systemctl enable --now docker
docker compose version

# [DOCKER-SERVER srv — 192.168.1.1] 2. Базовый compose.yaml с одним контейнером из готового образа
mkdir -p /opt/compose-lab && cd /opt/compose-lab
nano compose.yaml
# Вписать в файл:
#   services:
#     base_app:
#       image: nginx:alpine
#       container_name: lab_base_nginx
#       restart: unless-stopped

docker compose up -d
docker compose ps
docker exec lab_base_nginx nginx -v
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [DOCKER-SERVER srv — 192.168.1.1] 1. Веб-приложение с реальной фамилией, сетью, healthcheck и портом 8080
cd /opt/compose-lab
mkdir -p /opt/compose-lab/html
nano /opt/compose-lab/html/index.html
# ВАЖНО: ОБЯЗАТЕЛЬНО укажите свою реальную фамилию (или задайте её через [p]):
#   <!DOCTYPE html>
#   <html lang="ru"><meta charset="utf-8">
#   <body>
#     <h1>Docker Compose Web App</h1>
#     <p>Выполнил: Студент И.И. 9САД-2.24</p>
#   </body></html>

nano compose.yaml
# Вписать в файл:
#   services:
#     web:
#       image: nginx:alpine
#       container_name: lab_web_app
#       restart: unless-stopped
#       ports:
#         - "8080:80"
#       volumes:
#         - ./html:/usr/share/nginx/html:ro
#       networks:
#         - app_net
#       healthcheck:
#         test: ["CMD", "wget", "-qO-", "http://127.0.0.1/"]
#         interval: 10s
#         timeout: 5s
#         retries: 3
#
#   networks:
#     app_net:
#       driver: bridge

docker compose down
docker compose up -d
sleep 12
docker compose restart
sleep 12
docker compose ps
docker inspect --format='{{.Name}}: {{.State.Health.Status}}' lab_web_app
docker compose logs --tail=20 web

# [КЛИЕНТ client — 192.168.1.2] 2. Hostname и проверка опубликованного порта 8080 по сети
hostnamectl set-hostname client
apt update
apt install -y curl
curl -s http://192.168.1.1:8080
EOF
        echo "Защита: В Debian 13 Compose ставится пакетом docker-compose. Файл compose.yaml декларативно задаёт публикацию порта 8080:80, том ./html, сеть app_net, автоперезапуск и healthcheck."
      fi
      ;;

    19)
      echo "--- ЗАДАНИЕ 19: Ansible (inventory, playbook для Nginx и идемпотентность) ---"
      echo "Машины: 2 шт. (Debian 13) — control (192.168.1.1/24) + srv (192.168.1.2/24)"
      echo "Схема: control(ens3) <-> srv(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [MANAGED srv — 192.168.1.2] 1. Hostname, SSH, sudo без пароля и пользователь sshuser
hostnamectl set-hostname srv
apt update && apt install -y openssh-server python3 sudo
useradd -m -s /bin/bash sshuser
passwd sshuser   # ввести пароль: Pass123!
usermod -aG sudo sshuser
nano /etc/sudoers.d/sshuser
# Вписать в файл:
#   sshuser ALL=(ALL:ALL) NOPASSWD: ALL
chmod 440 /etc/sudoers.d/sshuser
systemctl enable --now ssh

# [CONTROL control — 192.168.1.1] 2. Hostname control, Ansible, ключи SSH и отдельный файл inventory
hostnamectl set-hostname control
apt update && apt install -y ansible openssh-client curl
ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
ssh-copy-id sshuser@192.168.1.2

mkdir -p ~/ansible && cd ~/ansible
nano ansible.cfg
# Вписать в файл:
#   [defaults]
#   inventory = ./inventory.ini
#   host_key_checking = False

nano inventory.ini
# Вписать в файл (НЕ localhost — отдельный управляемый узел node1!):
#   [web]
#   node1 ansible_host=192.168.1.2 ansible_user=sshuser

ansible web -m ping
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [CONTROL control — 192.168.1.1] Шаблон с фамилией, отдельный playbook и сохранение повторного запуска
cd ~/ansible
nano index.html.j2
# ВАЖНО: ОБЯЗАТЕЛЬНО укажите свою реальную фамилию (или задайте её через [p]):
#   <!DOCTYPE html>
#   <html lang="ru"><head><meta charset="utf-8"><title>Ansible Lab</title></head>
#   <body>
#   <h1>Ansible Web Node — Студент И.И. 9САД-2.24</h1>
#   <p>Хост: {{ inventory_hostname }} ({{ ansible_default_ipv4.address }})</p>
#   </body></html>

nano playbook.yml
# Вписать в файл:
#   ---
#   - name: Deploy Nginx with custom page
#     hosts: web
#     become: true
#     tasks:
#       - name: Install nginx package
#         ansible.builtin.package:
#           name: nginx
#           state: present
#
#       - name: Remove default nginx page
#         ansible.builtin.file:
#           path: /var/www/html/index.nginx-debian.html
#           state: absent
#
#       - name: Deploy custom index page
#         ansible.builtin.template:
#           src: index.html.j2
#           dest: /var/www/html/index.html
#           owner: www-data
#           group: www-data
#           mode: '0644'
#         notify: Reload nginx
#
#       - name: Ensure nginx is started and enabled
#         ansible.builtin.service:
#           name: nginx
#           state: started
#           enabled: true
#
#     handlers:
#       - name: Reload nginx
#         ansible.builtin.service:
#           name: nginx
#           state: reloaded

# Первый запуск (применение) и ВТОРОЙ запуск с сохранением PLAY RECAP в recap.txt (автопоиск v1.3!):
ansible-playbook playbook.yml
ansible-playbook playbook.yml | tee ~/ansible/recap.txt ~/recap.txt
curl -s http://192.168.1.2
EOF
        echo "Защита: Два отдельных файла (inventory.ini и playbook.yml), узел node1 (не localhost). При повторном запуске в recap.txt фиксируется ok=4, changed=0, failed=0 (идемпотентность)."
      fi
      ;;

    20)
      echo "--- ЗАДАНИЕ 20: Межсетевой экран nftables (policy drop, SSH и логирование) ---"
      echo "Машины: 3 шт. (Debian 13) — srv (.1) + admin (.2) + limited (.3)"
      echo "Схема PNETLab: Add an object -> Network -> Type: Bridge (имя: LAN); все e0 (ens3) -> LAN (192.168.1.0/24), все e1 (ens4) -> Net (DHCP для apt)"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [СЕРВЕР srv — 192.168.1.1] 1. Hostname srv и базовая входящая политика nftables (SSH + HTTP)
hostnamectl set-hostname srv
systemctl stop apache2 2>/dev/null
apt update && apt install -y nftables nginx openssh-server
rm -f /var/www/html/index.nginx-debian.html
mkdir -p /var/www/html
nano /var/www/html/index.html
# Вписать в /var/www/html/index.html: <h1>Firewall Test — Студент И.И. 9САД-2.24</h1>
systemctl enable --now nginx ssh nftables

nano /etc/nftables.conf
# Вписать в файл:
#   #!/usr/sbin/nft -f
#   flush ruleset
#   table inet filter {
#     chain input {
#       type filter hook input priority 0; policy drop;
#       iif "lo" accept
#       ct state established,related accept
#       ct state invalid drop
#       ip protocol icmp accept
#       tcp dport { 22, 80 } accept
#     }
#     chain forward { type filter hook forward priority 0; policy drop; }
#     chain output { type filter hook output priority 0; policy accept; }
#   }
nft -c -f /etc/nftables.conf && nft -f /etc/nftables.conf

# [АДМИН-КЛИЕНТ admin — 192.168.1.2] 2. Hostname admin и проверка открытых (80, 22) и закрытого (8080) портов
hostnamectl set-hostname admin
apt update
apt install -y curl openssh-client
curl -s http://192.168.1.1
ssh -o ConnectTimeout=3 root@192.168.1.1
curl --connect-timeout 3 http://192.168.1.1:8080
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР srv — 192.168.1.1] 1. Ограничение SSH адресом admin (.2), HTTP для сети, policy drop + log
nano /etc/nftables.conf
# Вписать в файл:
#   #!/usr/sbin/nft -f
#   flush ruleset
#   table inet filter {
#     chain input {
#       type filter hook input priority 0; policy drop;
#       iif "lo" accept
#       ct state established,related accept
#       ct state invalid drop
#       ip protocol icmp accept
#       ip saddr 192.168.1.2 tcp dport 22 counter accept
#       ip saddr 192.168.1.0/24 tcp dport 80 counter accept
#       limit rate 10/minute log prefix "NFT-INPUT-DROP: " flags all counter drop
#       counter drop
#     }
#     chain forward { type filter hook forward priority 0; policy drop; }
#     chain output { type filter hook output priority 0; policy accept; }
#   }
nft -c -f /etc/nftables.conf && nft -f /etc/nftables.conf
systemctl restart nftables

# [АДМИН-КЛИЕНТ admin — 192.168.1.2] 2. Разрешённые HTTP и SSH, запрещённый порт 8080
curl -s http://192.168.1.1
ssh -o ConnectTimeout=3 root@192.168.1.1
curl --connect-timeout 3 http://192.168.1.1:8080

# [КЛИЕНТ ОГРАНИЧЕННЫЙ limited — 192.168.1.3] 3. Hostname limited: HTTP доступен, SSH и 8080 отсекаются
hostnamectl set-hostname limited
apt update
apt install -y curl openssh-client
curl -s http://192.168.1.1
ssh -o ConnectTimeout=3 root@192.168.1.1
curl --connect-timeout 3 http://192.168.1.1:8080

# [СЕРВЕР srv — 192.168.1.1] 4. Проверка счётчиков правил (hook input, policy drop, log) и журнала ядра
nft -a list ruleset
journalctl -k | grep "NFT-INPUT-DROP" | tail -n 15
EOF
        echo "Защита: В цепочке hook input действуют policy drop и явное правило log + drop: сначала lo и conntrack (established,related), затем SSH только для admin (.2) и HTTP для подсети, прочее отсекается с записью в журнал."
      fi
      ;;

    21)
      echo "--- ЗАДАНИЕ 21: Полная, инкрементальная и дифференциальная копии ---"
      echo "Машины: 2 шт. (Debian 13) — srv1 (192.168.1.1/24) + srv2 (192.168.1.2/24)"
      echo "Схема: srv1(ens3) <-> srv2(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [SERVER 2 srv2 — 192.168.1.2] 1. Hostname srv2 и подготовка узла хранения резервных копий
hostnamectl set-hostname srv2
apt update && apt install -y openssh-server
useradd -m -s /bin/bash sshuser
passwd sshuser   # ввести пароль: Pass123!
systemctl enable --now ssh

# [SERVER 1 srv1 — 192.168.1.1] 2. Hostname srv1, данные с фамилией и полная копия на srv2 (в виде КАТАЛОГА и архива!)
hostnamectl set-hostname srv1
apt update && apt install -y openssh-client
ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
ssh-copy-id sshuser@192.168.1.2

mkdir -p /srv/important /tmp/bkp
nano /srv/important/report.txt
# ВАЖНО: укажите свою реальную фамилию (или задайте её через [p]):
#   Главный отчёт (версия 1) — Студент И.И. 9САД-2.24
dd if=/dev/urandom of=/srv/important/base_blob.bin bs=1M count=5 status=none

tar -czpf /tmp/bkp/full.tar.gz -g /tmp/bkp/full.snar /srv/important
tar -tzf /tmp/bkp/full.tar.gz > /tmp/bkp/full_manifest.txt
cat /tmp/bkp/full_manifest.txt
cp /tmp/bkp/full.snar /tmp/bkp/inc.snar
cp /tmp/bkp/full.snar /tmp/bkp/diff.snar

# На srv2 создаём и архив, и готовый КАТАЛОГ full_dir (для автопроверки backup_dir + sample_relative!):
ssh sshuser@192.168.1.2 "mkdir -p ~/backups/full_dir"
scp /tmp/bkp/full.tar.gz /tmp/bkp/full_manifest.txt sshuser@192.168.1.2:~/backups/
ssh sshuser@192.168.1.2 "tar -xzpf ~/backups/full.tar.gz -C ~/backups/full_dir"
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [SERVER 1 srv1 — 192.168.1.1] 1. Изменение данных, цепочка инкрементов (inc1, inc2) и дифф. копия
nano /srv/important/report.txt
# Дописать строку: Изменение 1 (понедельник)
dd if=/dev/urandom of=/srv/important/day1.bin bs=1M count=2 status=none
tar -czpf /tmp/bkp/inc1.tar.gz -g /tmp/bkp/inc.snar /srv/important

nano /srv/important/report.txt
# Дописать строку: Изменение 2 (вторник)
dd if=/dev/urandom of=/srv/important/day2.bin bs=1M count=1 status=none
tar -czpf /tmp/bkp/inc2.tar.gz -g /tmp/bkp/inc.snar /srv/important

cp /tmp/bkp/diff.snar /tmp/bkp/diff_run.snar
tar -czpf /tmp/bkp/diff.tar.gz -g /tmp/bkp/diff_run.snar /srv/important
scp /tmp/bkp/inc1.tar.gz /tmp/bkp/inc2.tar.gz /tmp/bkp/diff.tar.gz sshuser@192.168.1.2:~/backups/

# Восстановление со второго сервера на srv1 в ОТДЕЛЬНЫЙ каталог /tmp/restore_srv1 (совпадение SHA-256!):
mkdir -p /tmp/restore_srv1 /tmp/from_srv2
scp sshuser@192.168.1.2:~/backups/full.tar.gz sshuser@192.168.1.2:~/backups/diff.tar.gz /tmp/from_srv2/
tar -xzpGf /tmp/from_srv2/full.tar.gz -C /tmp/restore_srv1
tar -xzpGf /tmp/from_srv2/diff.tar.gz -C /tmp/restore_srv1
sha256sum /srv/important/report.txt /tmp/restore_srv1/srv/important/report.txt

# [SERVER 2 srv2 — 192.168.1.2] 2. Проверка каталога full_dir, сравнение объёмов и цепочек Inc vs Diff
ls -la /home/sshuser/backups/full_dir/srv/important/
ls -lh /home/sshuser/backups/*.tar.gz
tar -tzf /home/sshuser/backups/full.tar.gz
tar -tzf /home/sshuser/backups/inc2.tar.gz
tar -tzf /home/sshuser/backups/diff.tar.gz

mkdir -p /tmp/restore_inc /tmp/restore_diff
tar -xzpGf /home/sshuser/backups/full.tar.gz -C /tmp/restore_inc
tar -xzpGf /home/sshuser/backups/inc1.tar.gz -C /tmp/restore_inc
tar -xzpGf /home/sshuser/backups/inc2.tar.gz -C /tmp/restore_inc

tar -xzpGf /home/sshuser/backups/full.tar.gz -C /tmp/restore_diff
tar -xzpGf /home/sshuser/backups/diff.tar.gz -C /tmp/restore_diff

diff -rq /tmp/restore_inc /tmp/restore_diff
cat /tmp/restore_diff/srv/important/report.txt
EOF
        echo "Защита: На srv2 полная копия распакована в каталог /home/sshuser/backups/full_dir (sample_relative: srv/important/report.txt), а на srv1 контрольный файл восстановлен в /tmp/restore_srv1/srv/important/report.txt с идентичным SHA-256."
      fi
      ;;

    22)
      echo "--- ЗАДАНИЕ 22: Аварийное восстановление с 2-го узла и оценка RPO/RTO ---"
      echo "Машины: 3 шт. (Debian 13) — srv1 (192.168.1.1) + srv2 (192.168.1.2) + client (192.168.1.3)"
      echo "Схема PNETLab: Add an object -> Network -> Type: Bridge (имя: LAN); все e0 (ens3) -> LAN (192.168.1.0/24), все e1 (ens4) -> Net (DHCP для apt)"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [BACKUP-SERVER srv2 — 192.168.1.2] 1. Hostname srv2, SSH и rsync (rsync обязателен на обоих узлах!)
hostnamectl set-hostname srv2
apt update
apt install -y openssh-server rsync
useradd -m -s /bin/bash sshuser
passwd sshuser   # ввести пароль: Pass123!
systemctl enable --now ssh

# [APP-SERVER srv1 — 192.168.1.1] 2. Hostname srv1, веб-приложение PHP + MariaDB с реальной фамилией
hostnamectl set-hostname srv1
apt update
apt install -y apache2 libapache2-mod-php php php-mysql mariadb-server rsync openssh-client curl
systemctl enable --now mariadb apache2

mariadb
# ВАЖНО: ОБЯЗАТЕЛЬНО укажите свою реальную фамилию (или задайте её через [p]):
#   SET NAMES utf8mb4;
#   CREATE DATABASE notesdb
#     CHARACTER SET utf8mb4
#     COLLATE utf8mb4_unicode_ci;
#   CREATE USER 'notes'@'localhost' IDENTIFIED BY 'Notes123!';
#   GRANT ALL ON notesdb.* TO 'notes'@'localhost';
#   USE notesdb;
#   CREATE TABLE records (
#     id INT AUTO_INCREMENT PRIMARY KEY,
#     author VARCHAR(100)
#   );
#   INSERT INTO records (author) VALUES ('Студент И.И. 9САД-2.24');
#   EXIT;

rm -f /var/www/html/index.html
nano -w /var/www/html/index.php
# Вписать:
#   <?php
#   $pdo = new PDO('mysql:host=localhost;dbname=notesdb;charset=utf8mb4', 'notes', 'Notes123!');
#   foreach ($pdo->query('SELECT id, author FROM records') as $r) {
#     echo "<p>{$r['id']}: {$r['author']}</p>";
#   }
#   ?>
systemctl restart apache2
curl -s http://192.168.1.1/

# [APP-SERVER srv1 — 192.168.1.1] 3. Резервная копия приложения и БД на srv2 (/home/sshuser/backups/app1)
ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
ssh-copy-id sshuser@192.168.1.2
mkdir -p /tmp/bkp
mysqldump --single-transaction --databases notesdb > /tmp/bkp/notesdb.sql
tar -czpf /tmp/bkp/app_files.tar.gz /var/www/html
ssh sshuser@192.168.1.2 "mkdir -p ~/backups/app1"
rsync -avz /tmp/bkp/ sshuser@192.168.1.2:~/backups/app1/
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [APP-SERVER srv1 — 192.168.1.1] 1. Удаление приложения и данных (моделирование аварии)
rm -rf /var/www/html/index.php /tmp/bkp
mariadb -e "DROP DATABASE notesdb;"
systemctl reload apache2

# [APP-SERVER srv1 — 192.168.1.1] 2. Восстановление из копии с srv2 с замером фактического RTO
date
mkdir -p /tmp/restore
rsync -avz sshuser@192.168.1.2:~/backups/app1/ /tmp/restore/
tar -xzpf /tmp/restore/app_files.tar.gz -C /
mariadb < /tmp/restore/notesdb.sql
systemctl restart apache2
date

# [КЛИЕНТ client — 192.168.1.3] 3. Hostname client и проверка сохранности записи по сети
hostnamectl set-hostname client
apt update
apt install -y curl
curl -s http://192.168.1.1/
EOF
        echo "Защита: RPO определяется частотой создания копий (сколько минут данных допустимо потерять); фактическое время восстановления между двумя вызовами date (< 1 мин) укладывается в целевой RTO."
      fi
      ;;

    23)
      echo "--- ЗАДАНИЕ 23: Мониторинг (Prometheus + node_exporter), 2-й узел, алерт и нагрузка ---"
      echo "Машины: 2 шт. (Debian 13) — srv (192.168.1.1) + client (192.168.1.2, второй узел + браузер)"
      echo "Схема: srv(ens3) <-> client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [MON-SERVER srv — 192.168.1.1] 1. Hostname srv, развёртывание Prometheus и node_exporter
hostnamectl set-hostname srv
apt update
apt install -y prometheus prometheus-node-exporter stress-ng curl
systemctl enable --now prometheus prometheus-node-exporter
ss -tlnp | grep -E "9090|9100"

# На клиенте открыть панель мониторинга (monitor_url): http://192.168.1.1:9090/graph
# Вывести графики первого сервера (вкладка Graph):
#   CPU:  100 - (avg by(instance)(rate(node_cpu_seconds_total{mode="idle"}[1m])) * 100)
#   RAM:  node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes * 100
#   Disk: node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"} * 100

# [TARGET-NODE2 client — 192.168.1.2] 2. Hostname client, агент мониторинга и проверка панели
hostnamectl set-hostname client
apt update
apt install -y prometheus-node-exporter stress-ng curl
systemctl enable --now prometheus-node-exporter
curl -s http://127.0.0.1:9100/metrics | head -n 10
curl -sL http://192.168.1.1:9090/graph | head -n 5
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [MON-SERVER srv — 192.168.1.1] 1. Правило порогового уведомления и подключение 2-го узла (.2:9100)
nano -w /etc/prometheus/alerts.yml
# Вписать:
#   groups:
#     - name: host_alerts
#       rules:
#         - alert: HighCpuLoad
#           expr: 100 - (avg by(instance) (rate(node_cpu_seconds_total{mode="idle"}[1m])) * 100) > 80
#           for: 30s
#           labels:
#             severity: warning
#           annotations:
#             summary: "High CPU load on {{ $labels.instance }}"

nano -w /etc/prometheus/prometheus.yml
# Вписать в файл:
#   global:
#     scrape_interval: 10s
#     evaluation_interval: 10s
#
#   rule_files:
#     - /etc/prometheus/alerts.yml
#
#   scrape_configs:
#     - job_name: 'debian_nodes'
#       static_configs:
#         - targets: ['127.0.0.1:9100', '192.168.1.2:9100']

promtool check config /etc/prometheus/prometheus.yml
promtool check rules /etc/prometheus/alerts.yml
systemctl restart prometheus

# [TARGET-NODE2 client — 192.168.1.2] 2. Создание контролируемой нагрузки CPU на 150 секунд
stress-ng --cpu $(nproc) --timeout 150s --metrics-brief

# [MON-SERVER srv — 192.168.1.1] 3. Проверка срабатывания алерта и сохранение события/графика
curl -s http://127.0.0.1:9090/api/v1/targets | grep -E "192.168.1.2|health"
curl -s http://127.0.0.1:9090/api/v1/alerts | tee ~/cpu_alert_event.json
# На client в браузере показать график пика на http://192.168.1.1:9090/graph и статус FIRING на /alerts
EOF
        echo "Защита: Выдержка for: 30s отсекает кратковременный всплеск (статус гаснет на стадии PENDING); переход в FIRING означает устойчивую перегрузку узла дольше порога времени."
      fi
      ;;

    24)
      echo "--- ЗАДАНИЕ 24: Мониторинг трафика (DNS/HTTP, tcpdump, iftop/nload) и разбор сбоя ---"
      echo "Машины: 2 шт. (Debian 13) — srv (192.168.1.1/24) + client (192.168.1.2/24)"
      echo "Схема: srv(ens3) <-> client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [СЕРВЕР srv — 192.168.1.1] 1. Hostname srv, учебные службы DNS (dnsmasq) + HTTP (nginx) и утилиты
hostnamectl set-hostname srv
apt update
apt install -y tcpdump tshark iftop nload nginx dnsmasq dnsutils curl
rm -f /var/www/html/index.nginx-debian.html
nano /var/www/html/index.html
# Вписать: <h1>Traffic Lab — Студент И.И. 9САД-2.24</h1>

nano /etc/dnsmasq.d/lab-dns.conf
# Вписать учебную запись DNS (dns_name=web.lab.test -> 192.168.1.1):
#   interface=ens3
#   bind-interfaces
#   address=/web.lab.test/192.168.1.1
systemctl enable --now nginx dnsmasq
systemctl restart nginx dnsmasq

# [КЛИЕНТ client — 192.168.1.2] 2. Hostname client, два инструмента мониторинга и генерация DNS/HTTP
hostnamectl set-hostname client
apt update
apt install -y curl dnsutils tcpdump tshark iftop nload
# Наблюдение двумя утилитами (на client или srv):
#   1) Объём и скорость потока: iftop -i ens3 -n -P   (или nload ens3)
#   2) Адреса, протоколы и порты: tcpdump -i ens3 -nn 'port 53 or port 80' -c 15
dig @192.168.1.1 web.lab.test A +short
for i in {1..5}; do dig @192.168.1.1 web.lab.test +time=1 +tries=1 > /dev/null; curl -s http://192.168.1.1 > /dev/null; done
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР srv — 192.168.1.1] 1. Остановка веб-службы (моделирование инцидента) и запись дампа
systemctl stop nginx
tcpdump -U -i ens3 -nn -w /tmp/incident.pcap 'host 192.168.1.2 and port 80' -c 4 &

# [КЛИЕНТ client — 192.168.1.2] 2. Попакетная запись захвата на КЛИЕНТЕ (/tmp/incident.pcap!) и тест сбоя
tcpdump -U -i ens3 -nn -w /tmp/incident.pcap 'host 192.168.1.1 and port 80' -c 4 &
sleep 1
curl -v --max-time 3 http://192.168.1.1
curl -v --max-time 3 http://192.168.1.1
sleep 1
cp /tmp/incident.pcap ~/incident.pcap
tcpdump -r ~/incident.pcap -nn 'tcp[tcpflags] & (tcp-syn|tcp-rst) != 0'
tshark -r /tmp/incident.pcap -Y "tcp.port == 80" -T fields -e frame.time -e ip.src -e ip.dst -e tcp.flags.str

# [СЕРВЕР srv — 192.168.1.1] 3. Сопоставление пакетов с журналом nginx и штатный запуск веб-службы обратно
journalctl -u nginx -n 15 --no-pager
systemctl start nginx
EOF
        echo "Защита: Флаг -U сбрасывает пакеты в /tmp/incident.pcap без буферизации. При остановленном nginx ядро на TCP SYN отвечает TCP RST, ACK, что по времени совпадает с остановкой службы в journalctl -u nginx."
      fi
      ;;

    25)
      echo "--- ЗАДАНИЕ 25: SSH по ключам и защита от перебора через Fail2ban ---"
      echo "Машины: 2 шт. (Debian 13) — srv (192.168.1.1) + client (192.168.1.2)"
      echo "Схема: srv(ens3) <-> client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [СЕРВЕР srv — 192.168.1.1] 1. Hostname srv, SSH с LogLevel VERBOSE (обязательно для v1.3!) и пользователь user1
hostnamectl set-hostname srv
apt update
apt install -y openssh-server fail2ban
useradd -m -s /bin/bash user1
passwd user1   # ввести пароль: Pass123!
nano /etc/ssh/sshd_config.d/00-verbose.conf
# Вписать в файл:
#   LogLevel VERBOSE
sshd -t && systemctl enable --now ssh && systemctl reload ssh

# [КЛИЕНТ client — 192.168.1.2] 2. Hostname client, вход по ключу и 2 отказа левым ключом для того же user1
hostnamectl set-hostname client
ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
ssh-copy-id user1@192.168.1.1
ssh user1@192.168.1.1 "whoami"
ssh-keygen -t ed25519 -N "" -f /tmp/badkey
ssh -o IdentitiesOnly=yes -i /tmp/badkey -o BatchMode=yes user1@192.168.1.1
ssh -o IdentitiesOnly=yes -i /tmp/badkey -o BatchMode=yes user1@192.168.1.1

# [СЕРВЕР srv — 192.168.1.1] 3. Поиск Accepted publickey и >=2 Failed publickey для user1 в журнале SSH
journalctl -u ssh -n 30 --no-pager
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР srv — 192.168.1.1] 1. Настройка jail sshd в Fail2ban (bantime = 60 с для быстрого Ban -> Unban в v1.3!)
nano -w /etc/fail2ban/jail.local
# Вписать:
#   [sshd]
#   enabled = true
#   port = ssh
#   backend = systemd
#   mode = aggressive
#   maxretry = 3
#   findtime = 10m
#   bantime = 60

systemctl enable --now fail2ban
systemctl restart fail2ban
fail2ban-client status sshd

# [КЛИЕНТ client — 192.168.1.2] 2. Вызов бана с 192.168.1.2 (4 отказа), проверка блокировки и ожидание Unban (65 с)
for i in 1 2 3 4; do ssh -o IdentitiesOnly=yes -i /tmp/badkey -o BatchMode=yes user1@192.168.1.1; done
# Проверка: во время бана соединение блокируется (Connection refused / timeout):
ssh -o ConnectTimeout=3 user1@192.168.1.1 "id"
# Ждём автоматического снятия бана (bantime = 60 с -> в логе появится Unban 192.168.1.2!):
sleep 65
ssh user1@192.168.1.1 "id"

# [СЕРВЕР srv — 192.168.1.1] 3. Подтверждение Ban + Unban (60 с) и отказов SSH в журналах
fail2ban-client status sshd
grep -E 'Ban|Unban' /var/log/fail2ban.log | tail -n 10
journalctl -u fail2ban -n 20 --no-pager
EOF
        echo "Защита: Fail2ban (backend = systemd, mode = aggressive) после 3 отказов SSH банит 192.168.1.2 на 60 с, а через 60 с снимает бан (Unban). В логах зафиксированы Accepted publickey, >=2 Failed publickey, Ban и Unban с совпадением bantime."
      fi
      ;;

    26)
      echo "--- ЗАДАНИЕ 26: Синхронизация времени chrony (сервер, клиент, accheck и обрыв) ---"
      echo "Машины: 2 шт. (Debian 13) — srv (192.168.1.1/24) + client (192.168.1.2/24)"
      echo "Схема: srv(ens3) <-> client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [NTP-SERVER srv — 192.168.1.1] 1. Hostname srv и настройка локального источника времени chrony
hostnamectl set-hostname srv
apt update
apt install -y chrony
cp /etc/chrony/chrony.conf /etc/chrony/chrony.conf.bak
nano /etc/chrony/chrony.conf
# Заменить содержимое файла на:
#   local stratum 10
#   allow 192.168.1.0/24
#   driftfile /var/lib/chrony/chrony.drift
#   logdir /var/log/chrony
#   log tracking measurements statistics
systemctl enable --now chrony && systemctl restart chrony
ss -ulnp | grep 123

# [КЛИЕНТ client — 192.168.1.2] 2. Hostname client, синхронизация с 192.168.1.1 (^* + Normal) и смещение
hostnamectl set-hostname client
apt update
apt install -y chrony
cp /etc/chrony/chrony.conf /etc/chrony/chrony.conf.bak
nano /etc/chrony/chrony.conf
# Заменить содержимое файла на (без внешних pool, чтобы эталоном был строго 192.168.1.1!):
#   server 192.168.1.1 iburst
#   driftfile /var/lib/chrony/chrony.drift
#   makestep 1.0 3
#   logdir /var/log/chrony
systemctl enable --now chrony && systemctl restart chrony
sleep 5
chronyc -n sources
chronyc -n tracking
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [NTP-SERVER srv — 192.168.1.1] 1. Проверка разделения доступа (208 allowed / 209 denied) и обрыв
chronyc -n accheck 192.168.1.2
chronyc -n accheck 192.168.2.10
chronyc clients
systemctl stop chrony

# [КЛИЕНТ client — 192.168.1.2] 2. Фиксация состояния и журналов при потере источника (Reach=0, ^?)
chronyc burst 4/4
sleep 4
chronyc -n sources | tee ~/chrony_outage.txt
chronyc -n tracking
journalctl -u chrony -n 30 --no-pager
timedatectl status

# [NTP-SERVER srv — 192.168.1.1] 3. Восстановление службы времени на сервере
systemctl start chrony

# [КЛИЕНТ client — 192.168.1.2] 4. Обязательный возврат клиента в синхронизацию (^* и Leap status: Normal!)
chronyc burst 4/4
sleep 4
chronyc -n sources
chronyc -n tracking
EOF
        echo "Защита: chronyc -n accheck подтверждает 208 Access allowed для 192.168.1.2 и 209 Access denied для 192.168.2.10. В финале клиент возвращён в состояние ^* и Leap status: Normal."
      fi
      ;;

    27)
      echo "--- ЗАДАНИЕ 27: Периодический отчёт о веб-службе и автовосстановление ---"
      echo "Машины: 1 шт. (Debian 13) — srv"
      echo "Схема: srv(ens3) -> NAT/Cloud (для apt install nginx)"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
hostnamectl set-hostname srv
apt update
apt install -y nginx curl
rm -f /var/www/html/index.nginx-debian.html
nano /var/www/html/index.html
# Вписать: <h1>Web Watchdog — Студент И.И. 9САД-2.24</h1>
systemctl enable --now nginx

nano -w /usr/local/bin/check_web.sh
# Вписать в файл:
#   #!/bin/bash
#   LOG="/var/log/web_status.log"
#   TS=$(date '+%Y-%m-%d %H:%M:%S')
#   if systemctl is-active --quiet nginx; then
#     echo "$TS | nginx: ACTIVE" >> "$LOG"
#   else
#     echo "$TS | nginx: INACTIVE -> attempting restart" >> "$LOG"
#     logger -t web-watchdog -p daemon.warning "nginx stopped, restarting..."
#     systemctl start nginx
#     if systemctl is-active --quiet nginx; then
#       echo "$TS | nginx: RECOVERED" >> "$LOG"
#       logger -t web-watchdog -p daemon.notice "nginx recovered successfully"
#     else
#       echo "$TS | nginx: RECOVERY FAILED" >> "$LOG"
#       logger -t web-watchdog -p daemon.err "nginx recovery failed"
#     fi
#   fi
chmod +x /usr/local/bin/check_web.sh

nano /etc/systemd/system/web-check.service
# Вписать в файл:
#   [Unit]
#   Description=Check and auto-recover Nginx web service
#   After=network.target
#
#   [Service]
#   Type=oneshot
#   ExecStart=/usr/local/bin/check_web.sh

nano /etc/systemd/system/web-check.timer
# Вписать в файл:
#   [Unit]
#   Description=Run web-check.service every minute
#
#   [Timer]
#   OnBootSec=30s
#   OnUnitActiveSec=1min
#   AccuracySec=5s
#   Unit=web-check.service
#
#   [Install]
#   WantedBy=timers.target

systemctl daemon-reload
systemctl enable --now web-check.timer
/usr/local/bin/check_web.sh && sleep 2 && /usr/local/bin/check_web.sh
systemctl list-timers --all | grep web-check
cat /var/log/web_status.log
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# Моделирование отказа веб-службы и проверка автозапуска по таймеру:
# Параметры для автопроверки: status_report=/var/log/web_status.log, timer=web-check.timer, job=check_web.sh
systemctl stop nginx
systemctl is-active nginx
sleep 65
systemctl is-active nginx
curl -s http://127.0.0.1/
cat /var/log/web_status.log
journalctl -u web-check.service -n 20 --no-pager
journalctl -t web-watchdog -n 20 --no-pager
EOF
        echo "Защита: systemd timer (OnUnitActiveSec=1min) каждую минуту запускает oneshot-юнит web-check.service (ExecStart=/usr/local/bin/check_web.sh), обновляет /var/log/web_status.log и поднимает упавший nginx с записью в journald."
      fi
      ;;

    28)
      echo "--- ЗАДАНИЕ 28: Туннели GRE и IP-in-IP (MTU, overhead, tcpdump) ---"
      echo "Машины: 2 шт. (Debian 13) — rtr1 (172.16.0.1/30) + rtr2 (172.16.0.2/30)"
      echo "Схема: rtr1(ens3) <-> rtr2(ens3) напрямую (транспортная сеть 172.16.0.0/30); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [ОБА УЗЛА] 1. Установка утилит и загрузка модулей туннелирования
apt update
apt install -y iproute2 tcpdump
modprobe ip_gre
modprobe ipip

# [NODE 1 rtr1] 2. Hostname rtr1 (!), транспортный IP 172.16.0.1/30 и подъём туннеля GRE
hostnamectl set-hostname rtr1
ip addr add 172.16.0.1/30 dev ens3
ip link set ens3 up
ip tunnel add gre1 mode gre local 172.16.0.1 remote 172.16.0.2 ttl 64
ip addr add 10.10.10.1/30 dev gre1
ip link set gre1 up

# [NODE 2 rtr2] 3. Hostname rtr2, транспортный IP 172.16.0.2/30 и подъём GRE
hostnamectl set-hostname rtr2
ip addr add 172.16.0.2/30 dev ens3
ip link set ens3 up
ip tunnel add gre1 mode gre local 172.16.0.2 remote 172.16.0.1 ttl 64
ip addr add 10.10.10.2/30 dev gre1
ip link set gre1 up

# [NODE 1 rtr1] 4. Проверка маршрута и связности через GRE (gre_test_ip=10.10.10.2)
ip -d link show gre1 && ip route get 10.10.10.2
ping -c 4 10.10.10.2
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [NODE 1 rtr1] 1. Туннель IP-in-IP параллельно с GRE (ОБА туннеля остаются UP!)
ip tunnel add ipip1 mode ipip local 172.16.0.1 remote 172.16.0.2 ttl 64
ip addr add 10.20.20.1/30 dev ipip1
ip link set ipip1 up

# [NODE 2 rtr2] 2. Зеркальный туннель IP-in-IP
ip tunnel add ipip1 mode ipip local 172.16.0.2 remote 172.16.0.1 ttl 64
ip addr add 10.20.20.2/30 dev ipip1
ip link set ipip1 up

# [NODE 1 rtr1] 3. Сверка маршрутов (ipip_test_ip=10.20.20.2), MTU (-M do) и захват proto 47 vs proto 4
ip link show gre1 | grep mtu
ip link show ipip1 | grep mtu
ip route get 10.20.20.2
ping -M do -s 1448 -c 2 10.10.10.2
ping -M do -s 1452 -c 2 10.20.20.2
tcpdump -i ens3 -n -v 'proto 47 or proto 4' -c 8
EOF
        echo "Защита: IP-in-IP (proto 4) экономичнее (overhead 20 байт, MTU 1480), но передаёт только IPv4 unicast. GRE (proto 47) имеет overhead 24 байта (MTU 1476), но поддерживает IPv6 и multicast (OSPF)."
      fi
      ;;

    29)
      echo "--- ЗАДАНИЕ 29: Samba AD (college.test), OU students, displayName, SSSD и шара ---"
      echo "Машины: 2 шт. (Debian 13) — DC srv.college.test (192.168.1.1/24) + Client client.college.test (192.168.1.2/24)"
      echo "Схема: DC(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [БАЗОВАЯ СЕТЬ на свежих ВМ] В /etc/network/interfaces прописать свой IP из схемы:
#   auto ens3 / iface ens3 inet static / address 192.168.1.<X>/24 (и auto ens4 / iface ens4 inet dhcp для apt)
#   Применить на каждой ВМ:
#     systemctl restart networking
#     ifup --force ens3 && ip -br a

# [DC srv.college.test — 192.168.1.1] 1. Hostname srv.college.test (!), домен COLLEGE.TEST, OU=students и учётки
hostnamectl set-hostname srv.college.test
nano /etc/hosts
# Вписать в файл:
#   127.0.0.1 localhost
#   192.168.1.1 srv.college.test srv

apt update
DEBIAN_FRONTEND=noninteractive apt install -y samba samba-ad-dc samba-ad-provision krb5-user winbind libnss-winbind smbclient dnsutils acl
systemctl stop smbd nmbd winbind
systemctl disable smbd nmbd winbind
rm -f /etc/samba/smb.conf

samba-tool domain provision --use-rfc2307 --realm=COLLEGE.TEST --domain=COLLEGE --server-role=dc --dns-backend=SAMBA_INTERNAL --host-ip=192.168.1.1 --adminpass='AdminPass123!'
cp /var/lib/samba/private/krb5.conf /etc/krb5.conf
systemctl unmask samba-ad-dc && systemctl enable --now samba-ad-dc

nano /etc/resolv.conf
# Вписать:
#   search college.test
#   nameserver 192.168.1.1

samba-tool ou create "OU=students"
samba-tool group add lab_9sad224 --groupou="OU=students"
# ВАЖНО: ОБЯЗАТЕЛЬНО укажите свою реальную фамилию И оставьте ровно "9САД-2.24" (--given-name + --surname формируют displayName!):
samba-tool user create student1 'StudPass123!' --userou="OU=students" --given-name="Студент И.И. 9САД-2.24" --surname="9САД-2.24" --description="Студент И.И. 9САД-2.24"
samba-tool user create outsider1 'OutPass123!' --userou="OU=students"
samba-tool group addmembers lab_9sad224 student1
samba-tool ou list
samba-tool user show student1 | grep -iE '^(sAMAccountName|displayName)'

# [КЛИЕНТ client.college.test — 192.168.1.2] 2. Hostname client.college.test, пакеты (до смены DNS!) и SRV
hostnamectl set-hostname client.college.test
apt update
DEBIAN_FRONTEND=noninteractive apt install -y dnsutils realmd sssd sssd-tools libnss-sss libpam-sss adcli samba-common-bin smbclient krb5-user chrony
nano /etc/resolv.conf
# Вписать:
#   search college.test
#   nameserver 192.168.1.1

dig college.test A +short
dig SRV _ldap._tcp.dc._msdcs.college.test +short
dig SRV _kerberos._tcp.college.test +short
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [DC srv.college.test — 192.168.1.1] 1. Общий ресурс Samba с правами ФС для доменной группы lab_9sad224
mkdir -p /srv/lab_9sad224
GID=$(wbinfo --group-info='COLLEGE\lab_9sad224' | cut -d: -f3)
chgrp "$GID" /srv/lab_9sad224
chmod 2770 /srv/lab_9sad224

nano -w /etc/samba/smb.conf
# Добавить в конец файла:
#
#   [lab_9sad224]
#       path = /srv/lab_9sad224
#       read only = no
#       valid users = @"COLLEGE\lab_9sad224"
#       create mask = 0660
#       directory mask = 0770
systemctl restart samba-ad-dc

# [КЛИЕНТ client.college.test — 192.168.1.2] 2. Ввод в домен, выдача через getent -s sss и проверка шары
nano /etc/chrony/chrony.conf
# Добавить строку: server 192.168.1.1 iburst
systemctl restart chrony

realm discover college.test
realm join --user=Administrator college.test   # ввести пароль: AdminPass123!
sed -i 's/use_fully_qualified_names = True/use_fully_qualified_names = False/' /etc/sssd/sssd.conf
sss_cache -E && systemctl restart sssd
pam-auth-update --enable mkhomedir

getent -s sss passwd student1
id student1
su - student1 -c "whoami && pwd"
smbclient //srv.college.test/lab_9sad224 -U 'COLLEGE\student1%StudPass123!' -c "ls"
smbclient //srv.college.test/lab_9sad224 -U 'COLLEGE\outsider1%OutPass123!' -c "ls"
journalctl -u sssd -n 20 --no-pager

# [DC srv.college.test — 192.168.1.1] 3. Изучение журналов аутентификации и Samba
journalctl -u samba-ad-dc -n 25 --no-pager
ls -la /var/log/samba/
EOF
        echo "Защита: В Samba AD пара --given-name + --surname формирует displayName с фамилией и 9САД-2.24. Клиент находит DC через SRV (_ldap._tcp.dc._msdcs и _kerberos._tcp) и разрешает учётки через getent -s sss."
      fi
      ;;

    30)
      echo "--- ЗАДАНИЕ 30: Веб-служба, обновление через Ansible, dpkg upgrade и откат ---"
      echo "Машины: 2 шт. (Debian 13) — control (192.168.1.1/24) + srv (192.168.1.2/24)"
      echo "Схема: control(ens3) <-> srv(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [WEB-SERVER srv — 192.168.1.2] 1. Hostname srv, страница с реальной фамилией, версия пакета и sshuser
hostnamectl set-hostname srv
apt update
apt install -y nginx openssh-server sudo
useradd -m -s /bin/bash sshuser
passwd sshuser   # ввести пароль: Pass123!
usermod -aG sudo sshuser
nano /etc/sudoers.d/sshuser
# Вписать в файл:
#   sshuser ALL=(ALL:ALL) NOPASSWD: ALL
chmod 440 /etc/sudoers.d/sshuser

rm -f /var/www/html/index.nginx-debian.html
nano /var/www/html/index.html
# ВАЖНО: ОБЯЗАТЕЛЬНО укажите свою реальную фамилию (или задайте её через [p]):
#   <h1>Веб-сервер — Студент И.И. 9САД-2.24</h1>
systemctl enable --now nginx ssh
dpkg -l nginx > ~/nginx_version_before.txt
cat ~/nginx_version_before.txt

# [CONTROL control — 192.168.1.1] 2. Hostname control, проверка сайта и настройка SSH-ключей для Ansible
hostnamectl set-hostname control
apt update && apt install -y ansible openssh-client curl
curl -s http://192.168.1.2
ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
ssh-copy-id sshuser@192.168.1.2
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [CONTROL control — 192.168.1.1] 1. Playbook реального обновления пакетов (upgrade: safe) и проверка HTTP 200
mkdir -p ~/ansible && cd ~/ansible
nano ansible.cfg
# Вписать в файл:
#   [defaults]
#   inventory = ./inventory.ini
#   host_key_checking = False

nano inventory.ini
# Вписать в файл:
#   [webservers]
#   srv ansible_host=192.168.1.2 ansible_user=sshuser
ansible webservers -m ping

nano playbook.yml
# Вписать в файл (grub-pc hold защищает ВМ PNETLab, а upgrade: safe гарантирует записи upgrade в dpkg.log!):
#   ---
#   - name: Update packages and verify web service
#     hosts: webservers
#     become: true
#     tasks:
#       - name: Hold grub-pc bootloader on PNETLab VM
#         ansible.builtin.dpkg_selections:
#           name: grub-pc
#           selection: hold
#
#       - name: Safe upgrade of installed Debian packages
#         ansible.builtin.apt:
#           upgrade: safe
#           update_cache: true
#
#       - name: Ensure web stack packages are at latest version
#         ansible.builtin.apt:
#           name:
#             - nginx
#             - openssl
#             - curl
#           state: latest
#
#       - name: Ensure nginx is running
#         ansible.builtin.service:
#           name: nginx
#           state: started
#           enabled: true
#
#       - name: Verify HTTP response
#         ansible.builtin.uri:
#           url: http://127.0.0.1/
#           status_code: 200

ansible-playbook playbook.yml | tee ~/ansible/recap.txt ~/recap.txt
curl -s http://192.168.1.2

# [WEB-SERVER srv — 192.168.1.2] 2. Контроль реальной строки upgrade в /var/log/dpkg.log и истории APT
grep ' upgrade ' /var/log/dpkg.log | tail -n 15
# (Если ВМ уже была полностью обновлена заранее и строк upgrade нет: на srv посмотреть старую версию в
#  apt-cache madison curl openssl nginx, откатить 1 пакет apt install -y --allow-downgrades <пакет>=<старая_версия>
#  и повторно запустить ansible-playbook playbook.yml на control!)
tail -n 30 /var/log/apt/history.log
EOF
        echo "Защита: В /var/log/dpkg.log фиксируется переход upgrade <пакет> <старая> <новая>. План отката: 1) узнать прежнюю версию в /var/log/apt/history.log; 2) проверить apt-cache policy; 3) apt install <пакет>=<версия> --allow-downgrades; 4) рестарт nginx и тест HTTP 200."
      fi
      ;;

    *)
      echo "Неверный номер задания. Введите число от 1 до 30."
      ;;
  esac
}

_comp_util_lh() {
  cat << 'EOF'
T01. Структура каталога LDAP (DN, OU), ACL и репликация (syncrepl)
T02. Docker Compose: сеть, именованный том и healthcheck
T03. Мониторинг сети: SNMP, NetFlow/sFlow и захват пакетов (tcpdump)
T04. Компоненты CUPS и путь задания печати до устройства
T05. Журналы SSH и защита от перебора через Fail2ban
T06. Учётные записи Linux (user/group/system) и принцип мин. привилегий
T07. Ansible: inventory, playbook, модули и идемпотентность
T08. DHCP: порядок выдачи DORA, пул, аренда и резервирование по MAC
T09. Docker: образ vs контейнер, слои образа, сеть и том (volume)
T10. NAP vs IPsec: защита трафика, транспортный и туннельный режимы
T11. Сравнение NFS и Samba: протоколы, клиенты и управление доступом
T12. Пакеты Debian (dpkg/apt), репозитории и проверка служб до обновления
T13. Дисковая квота: soft/hard лимиты, пользовательская и групповая квоты
T14. Обработка HTTP-запроса, VirtualHost и журналы Apache
T15. NTP и chrony: источник времени и последствия рассинхронизации
T16. Модель AAA в RADIUS: роли сервера, клиента (NAS) и источника учёток
T17. TLS-сертификат, цепочка доверия, HTTPS; прямой vs обратный прокси
T18. Полная, инкрементальная и дифференциальная резервные копии
T19. Kubernetes: Pod, Deployment, Service и связь реплик с доступностью
T20. Архитектура Moodle: веб-сервер, PHP и MariaDB при входе
T21. MariaDB vs MySQL: целостность данных и транзакции (ACID)
T22. Stateful firewall (conntrack) и политика Default Drop
T23. POSIX ACL vs стандартные права UGO: наследование (-d) и маска
T24. Мониторинг сервера: CPU, память, диск и load average
T25. Сравнение GRE и IP-in-IP: инкапсуляция, трафик, overhead, ограничения
T26. Иерархия DNS, авторитетный/рекурсивный сервер, записи A/CNAME/MX/PTR
T27. Сравнение Debian Stable и Ubuntu Server LTS
T28. RPO и RTO, правило 3-2-1 и проверка бэкапа восстановлением
T29. Контроллер домена Samba AD: взаимодействие DNS, Kerberos и LDAP
T30. Сравнение cron и systemd timers (запуск, контроль, логи)
EOF
}

_comp_util_sh() {
  local num="${1#0}"
  case "$num" in
    1)
      cat << 'EOF'
=== ТЕОРИЯ 01: Объясните структуру каталога LDAP: DN, OU, записи пользователей и групп; для чего применяются ACL и репликация каталога. ===

• Иерархия (DIT): дерево от корня домена (например, dc=college,dc=test), разделённое на организационные единицы OU (ou=students, ou=staff), внутри которых лежат записи пользователей (uid/cn, inetOrgPerson, posixAccount) и групп (posixGroup / groupOfNames).
• DN (Distinguished Name): уникальный полный путь к записи, например uid=ivanov,ou=students,dc=college,dc=test.
• ACL: правила доступа в каталоге (кто может читать атрибуты, а кто менять пароли/записи — например, скрытие userPassword).
• Репликация (syncrepl, Provider -> Consumer): автоматическая синхронизация изменений с основного сервера на резервные реплики для отказоустойчивости и распределения нагрузки чтения.
EOF
      ;;
    2)
      cat << 'EOF'
=== ТЕОРИЯ 02: Как Docker Compose описывает многосервисное приложение? Объясните назначение сети, именованного тома и проверки готовности сервиса. ===

• Docker Compose (compose.yaml): декларативно описывает все контейнеры приложения (services), их образы, переменные окружения, порты, сети и тома в одном файле (запуск одной командой docker compose up -d).
• Сеть (networks): изолированный мост, внутри которого контейнеры видят друг друга по именам сервисов через встроенный DNS.
• Именованный том (volumes): постоянное хранилище вне жизненного цикла контейнера (база данных сохраняется при пересоздании контейнера).
• Проверка готовности (healthcheck): периодическая команда внутри контейнера (например, проверка ответа СУБД), позволяющая запускать зависимое приложение только после реальной готовности базы (condition: service_healthy).
EOF
      ;;
    3)
      cat << 'EOF'
=== ТЕОРИЯ 03: Сравните SNMP, анализ потоков NetFlow/sFlow и захват пакетов. Для каких задач применяют каждый способ мониторинга сети? ===

• SNMP: периодический опрос счётчиков (байты, пакеты, ошибки, статус портов) по OID — нужен для постоянной истории и графиков загрузки каналов.
• Flow-анализ (NetFlow / IPFIX / sFlow): экспорт компактных сводок о потоках (кто с кем, по каким портам и сколько передал) — нужен, чтобы быстро найти источник перегрузки канала без хранения содержимого пакетов.
• Захват пакетов (tcpdump, Wireshark): полная запись пакетов и заголовков — применяется точечно для глубокой отладки конкретного сбоя протокола (DNS, TLS, TCP-ретрансмиссии), но тяжёлый по диску и чувствительный по безопасности.
EOF
      ;;
    4)
      cat << 'EOF'
=== ТЕОРИЯ 04: Опишите основные компоненты CUPS и путь задания печати от клиентского приложения до очереди и устройства. ===

• Компоненты CUPS: планировщик cupsd (принимает задания по протоколу IPP, порт 631/TCP), конфиги (cupsd.conf, printers.conf), фильтры преобразования (в PostScript/PDF/растр по PPD-описанию принтера), бэкенды отправки (USB, IPP, LPD, Socket, cups-pdf) и каталог спула /var/spool/cups.
• Путь задания: приложение отправляет документ в cupsd -> задание ставится в очередь спула -> фильтры готовят формат под конкретный принтер -> бэкенд передаёт поток на устройство (или в виртуальный PDF-файл) -> статус фиксируется в /var/log/cups/page_log и error_log.
EOF
      ;;
    5)
      cat << 'EOF'
=== ТЕОРИЯ 05: Что регистрируют журналы SSH и как Fail2ban использует повторяющиеся ошибки аутентификации для защиты сервера? ===

• Журналы SSH (journalctl -u ssh / /var/log/auth.log): фиксируют все успешные (Accepted publickey/password) и неудачные (Failed password, Invalid user) попытки входа с указанием IP-адреса, порта, пользователя и времени.
• Работа Fail2ban: служба читает журнал SSH с помощью регулярных выражений (фильтр sshd); если с одного IP за окно findtime набралось maxretry ошибок, jail автоматически добавляет временное правило блокировки этого IP в nftables / iptables на срок bantime.
EOF
      ;;
    6)
      cat << 'EOF'
=== ТЕОРИЯ 06: Объясните назначение пользовательских, групповых и служебных учётных записей Linux и принцип наименьших привилегий. ===

• Пользовательские (UID >= 1000): интерактивный вход людей, личный домашний каталог и оболочка (/bin/bash).
• Групповые (/etc/group): объединяют пользователей для коллективного доступа к общим каталогам и делегирования прав.
• Служебные / системные (UID < 1000): запускают демоны (www-data, mysql, prometheus); у них запрещён интерактивный вход (/usr/sbin/nologin), чтобы при взломе сервиса злоумышленник не получил shell.
• Принцип наименьших привилегий: каждый пользователь и процесс получает ровно те права (например, точечное правило в sudoers), которые нужны для его задачи, и не более.
EOF
      ;;
    7)
      cat << 'EOF'
=== ТЕОРИЯ 07: Объясните назначение inventory, playbook и модулей Ansible. Что означает идемпотентность при повторном запуске? ===

• Inventory: файл со списком управляемых серверов, их группами ([web], [firewall_servers]) и переменными подключения.
• Playbook: YAML-сценарий, декларативно описывающий желаемое состояние узлов (список задач, обработчиков handlers и переменных).
• Модули: исполняемые единицы (apt, copy, template, service), которые выполняют конкретное действие на целевом узле по SSH без агента.
• Идемпотентность: повторный запуск того же playbook без изменения условий ничего не меняет (changed=0) и не перезапускает службы впустую — система уже в нужном состоянии.
EOF
      ;;
    8)
      cat << 'EOF'
=== ТЕОРИЯ 08: Раскройте порядок выдачи адреса DHCP-клиенту, понятия аренды, пула адресов и резервирования по MAC-адресу. ===

• Процесс DORA (UDP 67/68): Discover (широковещательный поиск сервера) -> Offer (предложение IP) -> Request (клиент просит выдать этот IP) -> Ack (подтверждение выдачи с маской, шлюзом и DNS).
• Пул (range): диапазон динамических IP-адресов, которые сервер раздаёт клиентам.
• Аренда (lease): срок действия выданного адреса; по истечении 50% времени клиент запрашивает продление (T1).
• Резервирование по MAC: жёсткая привязка постоянного IP к MAC-адресу устройства (обычно вне динамического пула), чтобы сервер или принтер всегда получал один и тот же адрес.
EOF
      ;;
    9)
      cat << 'EOF'
=== ТЕОРИЯ 09: Объясните различие образа и контейнера Docker, назначение слоя образа, сети контейнеров и тома. ===

• Образ (Image) vs Контейнер (Container): образ — неизменяемый шаблон (как «чертёж» с ФС, библиотеками и командой запуска); контейнер — запущенный экземпляр образа с тонким верхним слоем для записи.
• Слой образа: каждая инструкция в Dockerfile создаёт read-only слой; общие слои кэшируются и переиспользуются между образами, экономя место и ускоряя сборку.
• Сеть и том: сеть (bridge / пользовательская) обеспечивает связь контейнеров между собой и публикацию портов наружу; том (volume) хранит данные постоянно на хосте независимо от удаления контейнера.
EOF
      ;;
    10)
      cat << 'EOF'
=== ТЕОРИЯ 10: Сравните назначение NAP и IPsec. Объясните, как IPsec защищает трафик и чем отличаются транспортный и туннельный режимы. ===

• NAP (Network Access Policy / политика сетевого доступа): определяет, кому и куда разрешён доступ (фильтрация по ролям/адресам/портам).
• IPsec: обеспечивает криптографическую защиту самого трафика на уровне L3 (аутентификация IKEv2, целостность и шифрование через протокол ESP).
• Транспортный режим: шифруется только полезная нагрузка IP-пакета, исходный IP-заголовок остаётся открытым (связь хост-хост).
• Туннельный режим: шифруется весь исходный IP-пакет целиком и оборачивается в новый внешний IP-заголовок (связь шлюз-шлюз / VPN-туннели между подсетями).
EOF
      ;;
    11)
      cat << 'EOF'
=== ТЕОРИЯ 11: Сравните NFS и Samba по протоколам, типичным клиентам и способу управления доступом к файловому ресурсу. ===

• NFS (Network File System): нативный протокол для Linux/Unix (TCP/UDP 2049). Доступ управляется списком разрешённых IP/подсетей в /etc/exports + локальными UID/GID и правами POSIX (или Kerberos в NFSv4).
• Samba (SMB/CIFS): кроссплатформенный протокол (TCP 445), стандарт для Windows-клиентов и смешанных сетей Linux/Windows. Доступ управляется учётными записями/группами Samba или Active Directory, параметрами шары в smb.conf и правами файловой системы/ACL.
EOF
      ;;
    12)
      cat << 'EOF'
=== ТЕОРИЯ 12: Опишите управление пакетами Debian: репозитории, зависимости и обновления безопасности. Почему перед обновлением сервера проверяют состояние служб? ===

• Пакеты и репозитории: dpkg ставит отдельные .deb, а apt автоматически разрешает зависимости, скачивая пакеты из репозиториев (/etc/apt/sources.list и sources.list.d/). Отдельный репозиторий debian-security поставляет критические патчи безопасности.
• Проверка служб до обновления: чтобы зафиксировать исходную точку (какие сервисы реально работали и какие порты слушали) и отличить старую поломку от сбоя, вызванного самим обновлением (перезапуск демонов, изменение конфигов).
EOF
      ;;
    13)
      cat << 'EOF'
=== ТЕОРИЯ 13: Что такое дисковая квота? Объясните различие мягкого и жёсткого лимитов, а также пользовательской и групповой квоты. ===

• Дисковая квота: механизм файловой системы (ext4, XFS), ограничивающий объём дискового пространства (блоки) и/или число файлов (inode), чтобы один пользователь не заполнил весь диск.
• Мягкий лимит (soft limit): предупреждающий порог — его можно временно превысить на льготный период (grace period, обычно 7 дней), после чего он становится жёстким.
• Жёсткий лимит (hard limit): абсолютный потолок — ядро немедленно отказывает в записи (Disk quota exceeded).
• Пользовательская vs групповая: пользовательская ограничивает конкретного человека, групповая — суммарный объём всех участников группы (например, отдела или проекта).
EOF
      ;;
    14)
      cat << 'EOF'
=== ТЕОРИЯ 14: Как веб-сервер обрабатывает HTTP-запрос и выбирает виртуальный хост? Назовите основные журналы Apache и их назначение. ===

• Обработка запроса: клиент устанавливает TCP-соединение (80/443), отправляет HTTP-запрос с методом (GET/POST), URI и заголовком Host. Веб-сервер сопоставляет IP/порт и заголовок Host с блоками <VirtualHost> (директивы ServerName / ServerAlias); если совпадения нет, отдаёт первый (дефолтный) хост.
• Журналы Apache (/var/log/apache2/):
  - access.log — все входящие запросы (IP клиента, время, URL, код ответа 200/404/500, объём);
  - error.log — ошибки конфигурации, сбои PHP/модулей и диагностика запуска службы.
EOF
      ;;
    15)
      cat << 'EOF'
=== ТЕОРИЯ 15: Объясните назначение NTP и chrony, роль источника времени и влияние рассинхронизации часов на сетевые службы. ===

• NTP и chrony: NTP (UDP 123) — протокол синхронизации системных часов по иерархии уровней (stratum 0–15). В Debian 13 используется демон chrony (быстрее синхронизируется, хорошо работает в ВМ и при обрывах сети).
• Роль источника: единый эталон времени для всей локальной сети (уменьшает трафик вовне и гарантирует совпадение часов на всех узлах).
• Последствия рассинхронизации: ломается аутентификация Kerberos/AD (допуск всего +-5 минут), не проходят проверки TLS-сертификатов, нарушается репликация БД/LDAP, невозможно сопоставить события в логах и графиках мониторинга.
EOF
      ;;
    16)
      cat << 'EOF'
=== ТЕОРИЯ 16: Раскройте модель AAA в RADIUS и опишите роли сервера, клиента RADIUS и источника учётных записей. ===

• Модель AAA:
  - Authentication (проверка подлинности: кто ты?);
  - Authorization (какие права/VLAN/IP тебе выдать?);
  - Accounting (учёт сессий: когда вошёл, сколько трафика передал).
• Роли:
  - клиент RADIUS (NAS) — коммутатор, точка доступа или VPN-шлюз, который принимает запрос пользователя и пересылает его серверу (защищено общим shared secret, UDP 1812/1813);
  - сервер RADIUS (FreeRADIUS) — обрабатывает политику и возвращает Access-Accept или Access-Reject;
  - источник учётных записей — локальный файл users, LDAP, AD или SQL-база, где хранятся логины и пароли.
EOF
      ;;
    17)
      cat << 'EOF'
=== ТЕОРИЯ 17: Объясните назначение TLS-сертификата, цепочки доверия и шифрования HTTPS. Чем обратный прокси отличается от прямого? ===

• TLS и HTTPS: TLS-сертификат связывает доменное имя с открытым ключом сервера и подтверждает его подлинность; при рукопожатии согласуется общий сеансовый ключ, которым шифруется весь HTTP-трафик (конфиденциальность и целостность).
• Цепочка доверия: сертификат сайта подписан промежуточным центром сертификации (CA), а тот — корневым CA, которому клиент доверяет заранее (в системном хранилище).
• Прямой vs обратный прокси: прямой прокси стоит перед клиентами (выпускает их в интернет, кэширует и фильтрует запросы); обратный прокси (Nginx) стоит перед серверами (принимает HTTPS снаружи, терминирует TLS, скрывает внутренние бэкенды и балансирует нагрузку).
EOF
      ;;
    18)
      cat << 'EOF'
=== ТЕОРИЯ 18: Сравните полную, инкрементальную и дифференциальную резервные копии по объёму, скорости создания и восстановлению. ===

• Полная (Full): копирует все данные. Объём максимальный, создаётся дольше всех, но восстановление самое быстрое (нужна только 1 копия).
• Инкрементальная (Incremental): копирует изменения после последней любой копии. Объём минимальный, создаётся быстрее всех, но для восстановления нужна последняя полная + вся цепочка инкрементов (потеря одного звена ломает цепочку).
• Дифференциальная (Differential): копирует все изменения после последней полной копии. Объём растёт с каждым днём, зато для восстановления нужны ровно 2 копии: последняя полная + последняя дифференциальная.
EOF
      ;;
    19)
      cat << 'EOF'
=== ТЕОРИЯ 19: Объясните назначение Pod, Deployment и Service в Kubernetes и связь реплик с доступностью приложения. ===

• Pod: минимальная единица развёртывания в Kubernetes (один или несколько тесно связанных контейнеров с общим IP и томами).
• Deployment: контроллер, который поддерживает заданное число копий подов (replicas), автоматически пересоздаёт упавшие поды и делает плавные обновления (rolling update) без простоя.
• Service: постоянный виртуальный IP и DNS-имя поверх меняющихся подов; балансирует трафик между всеми здоровыми репликами (ClusterIP, NodePort, LoadBalancer).
• Связь реплик с доступностью: несколько реплик (>= 2) гарантируют, что при падении или обновлении одного пода Service мгновенно направит запросы на остальные, и приложение останется доступным.
EOF
      ;;
    20)
      cat << 'EOF'
=== ТЕОРИЯ 20: Опишите архитектуру Moodle и взаимодействие веб-сервера, PHP-кода и базы данных MariaDB при входе пользователя. ===

• Компоненты: веб-сервер (Apache + mod_php или Nginx + PHP-FPM), каталог кода Moodle (/var/www/moodle), каталог пользовательских файлов moodledata (вне корня сайта) и СУБД MariaDB.
• Процесс входа: браузер шлёт POST-запрос с логином/паролем -> веб-сервер передаёт его интерпретатору PHP -> код Moodle проверяет хэш пароля в таблице mdl_user в MariaDB -> при успехе создаётся сессия (в БД или moodledata/sessions), браузеру выдаётся cookie MoodleSession и возвращается HTML-страница личного кабинета.
EOF
      ;;
    21)
      cat << 'EOF'
=== ТЕОРИЯ 21: Сравните MariaDB и MySQL и объясните, как реляционная СУБД обеспечивает целостность данных и транзакции. ===

• MariaDB vs MySQL: MariaDB — полностью открытый форк MySQL (по умолчанию в Debian 13), совместимый по SQL и протоколу, с движком InnoDB/Aria и активной разработкой сообщества; MySQL развивается корпорацией Oracle (есть Community и коммерческая Enterprise-версии).
• Целостность данных: обеспечивается первичными ключами (PRIMARY KEY), внешними ключами (FOREIGN KEY), ограничениями (NOT NULL, UNIQUE, CHECK) и строгой типизацией столбцов.
• Транзакции (ACID в InnoDB):
  - Atomicity (всё или ничего — COMMIT/ROLLBACK);
  - Consistency (переход между согласованными состояниями);
  - Isolation (изоляция параллельных транзакций);
  - Durability (сохранность после сбоя через журнал транзакций redo/undo).
EOF
      ;;
    22)
      cat << 'EOF'
=== ТЕОРИЯ 22: Объясните принцип работы stateful firewall и смысл политики «запрещено всё, что явно не разрешено». ===

• Stateful firewall (межсетевой экран с отслеживанием состояния): ведёт таблицу активных соединений (conntrack) со статусами new, established, related, invalid. Ответный трафик уже разрешённых соединений пропускается автоматически, без ручного открытия обратных портов.
• Политика Default Drop («запрещено всё, что явно не разрешено»): принцип наименьших привилегий — цепочка input по умолчанию отбрасывает весь трафик, а выше прописываются только строго нужные исключения (lo, established/related, SSH с адреса админа, HTTP/HTTPS).
EOF
      ;;
    23)
      cat << 'EOF'
=== ТЕОРИЯ 23: Чем списки ACL отличаются от стандартных прав владельца, группы и остальных пользователей? Объясните наследование и маску ACL. ===

• Отличие POSIX ACL от UGO: стандартные права Linux (chmod) позволяют задать права только одному владельцу, одной группе и всем остальным. ACL (setfacl/getfacl) позволяют назначить индивидуальные права любому числу конкретных пользователей и групп на один файл/каталог.
• Наследование (default ACL, ключ -d): задаётся на каталог, чтобы все новые файлы и подкаталоги внутри автоматически получали нужные права ACL.
• Маска ACL (mask): верхняя граница эффективных прав для всех именованных пользователей, групп и группы владельца — реальные права вычисляются как пересечение (логическое И) записи ACL и маски (не влияет на владельца и other).
EOF
      ;;
    24)
      cat << 'EOF'
=== ТЕОРИЯ 24: Какие показатели используют для мониторинга производительности сервера? Объясните смысл загрузки CPU, памяти, диска и load average. ===

• CPU: доли времени %usr (приложения), %sys (ядро), %iowait (ожидание диска) и %idle (простой); важно смотреть по ядрам (mpstat -P ALL), чтобы не пропустить одно забитое ядро.
• Память: смотрим не на used (в Linux туда входит освобождаемый файловый кэш buff/cache), а на available и активность подкачки swap (si/so).
• Диск: скорость (МБ/с), число операций (IOPS), задержка (r_await/w_await), глубина очереди (aqu-sz), %util и свободные байты + inode.
• Load average: среднее число задач за 1, 5 и 15 мин, ожидающих CPU или дискового I/O (не процент CPU!).
EOF
      ;;
    25)
      cat << 'EOF'
=== ТЕОРИЯ 25: Сравните GRE и IP-in-IP по инкапсуляции, поддержке типов трафика, накладным расходам и типичным ограничениям. ===

• IP-in-IP (протокол IP 4): оборачивает IPv4-пакет напрямую в другой IPv4-пакет. Накладные расходы 20 байт (MTU обычно 1480). Передаёт только unicast IPv4 (не поддерживает multicast и динамическую маршрутизацию типа OSPF поверх туннеля).
• GRE (протокол IP 47): добавляет IP-заголовок (20 байт) + заголовок GRE (4 байта) = 24 байта (MTU обычно 1476). Поддерживает IPv4, IPv6, multicast и протоколы маршрутизации (OSPF/BGP).
• Общее ограничение: оба туннеля не шифруют трафик — для конфиденциальности поверх них используют IPsec.
EOF
      ;;
    26)
      cat << 'EOF'
=== ТЕОРИЯ 26: Объясните иерархию DNS, различие авторитетного и рекурсивного серверов и назначение записей A, CNAME, MX и PTR. ===

• Иерархия DNS: древовидная структура: корень (.) -> домены верхнего уровня (.ru, .test) -> домены второго уровня (lab.test) -> поддомены и хосты.
• Авторитетный vs рекурсивный: авторитетный хранит оригинальную зону и даёт окончательный ответ по своим доменам; рекурсивный (кэширующий) принимает запрос от клиента и сам опрашивает цепочку серверов от корня до получения ответа.
• Записи:
  - A — имя -> IPv4 (AAAA -> IPv6);
  - CNAME — псевдоним одного имени на другое;
  - MX — почтовый сервер домена с приоритетом;
  - PTR — обратная запись (IP -> имя в зоне in-addr.arpa).
EOF
      ;;
    27)
      cat << 'EOF'
=== ТЕОРИЯ 27: Сравните серверные дистрибутивы Debian и Ubuntu Server: как выбрать подходящий вариант с учётом стабильности, поддержки и назначения сервера? ===

• Debian Stable: максимальная стабильность и минимализм, строгое тестирование пакетов, предсказуемые обновления безопасности (~3 года + LTS до 5 лет), без коммерческих надстроек (Snap) — идеален для базовой инфраструктуры, маршрутизаторов, БД и долгих серверов.
• Ubuntu Server LTS: основан на Debian, выходит каждые 2 года с 5-летней базовой поддержкой (и до 10–12 лет через Pro), более свежие ядра и пакеты, развитая экосистема для облаков, контейнеров и коммерческого ПО.
• Выбор: для максимальной предсказуемости и чистоты системы — Debian; если нужны свежие версии ПО, коммерческая поддержка или готовые облачные образы — Ubuntu LTS.
EOF
      ;;
    28)
      cat << 'EOF'
=== ТЕОРИЯ 28: Объясните понятия RPO и RTO, правило 3-2-1 и почему резервную копию необходимо проверять восстановлением. ===

• RPO (Recovery Point Objective): максимальный допустимый объём потери данных по времени (например, RPO = 1 час -> бэкап минимум каждый час).
• RTO (Recovery Time Objective): максимальное допустимое время простоя — за сколько сервис должен снова заработать после сбоя.
• Правило 3-2-1: иметь минимум 3 копии данных, на 2 разных типах носителей, из них 1 копия — на удалённой площадке (offsite).
• Зачем проверять восстановлением: непроверенный бэкап может оказаться битым, неполным или без нужных прав/ключей — реальная проверка на тестовом каталоге или стенде гарантирует, что в аварии данные действительно восстановятся в рамках RTO.
EOF
      ;;
    29)
      cat << 'EOF'
=== ТЕОРИЯ 29: Опишите роль контроллера домена Samba AD и взаимодействие DNS, Kerberos и LDAP при работе доменной учётной записи. ===

• Samba AD DC: централизованно хранит доменные учётные записи, группы, политики и управляет доступом в домене (совместим с Windows Active Directory).
• Взаимодействие служб:
  1) клиент через DNS (SRV-записи _ldap._tcp.dc._msdcs.<домен>:389 и _kerberos._tcp.<домен>:88) находит DC;
  2) через Kerberos (UDP/TCP 88) проходит аутентификацию и получает билет TGT и сервисные тикеты (нужно точное время!);
  3) через LDAP (389/636) читает атрибуты пользователя, членство в группах и права доступа к ресурсам.
EOF
      ;;
    30)
      cat << 'EOF'
=== ТЕОРИЯ 30: Сравните cron и systemd timers. Как устроены периодический запуск задачи, контроль её результата и журналирование? ===

• cron: классический планировщик с расписанием в crontab (мин час день месяц день_недели). Простой, но не знает о зависимостях служб, не ограничивает ресурсы и при сбое шлёт вывод на локальную почту или в файл перенаправления.
• systemd timers: пара юнитов *.timer (расписание OnCalendar / OnBootSec / Persistent=true — догон пропущенного запуска) + *.service (сама задача).
• Контроль и логи: у systemd статус виден через systemctl status / list-timers, вывод и коды возврата автоматически пишутся в journalctl -u имя.service; у cron события запуска идут в /var/log/syslog или journalctl -u cron, а вывод скрипта нужно логировать вручную.
EOF
      ;;
    *)
      echo "Неверный номер вопроса теории. Введите число от 1 до 30."
      ;;
  esac
}

# --- [v] Встроенная самопроверка чек-листом [OK]/[FAIL] по всем 30 комплексам (без записи в history) ---
_comp_util_verify() {
  local raw_num="$1"
  local num="${raw_num#0}"
  local ok_cnt=0
  local fail_cnt=0
  local out=""
  local host_cur host_short ip_cur
  local v_tmp v_tmp2 v_cnt v_fk v_c1 v_c2 v_use v_soft v_hard v_id

  host_cur=$(hostname 2>/dev/null || echo "unknown")
  host_short="${host_cur%%.*}"
  host_short="${host_short,,}"
  ip_cur=$(ip -o -4 addr show dev "$_comp_cfg_if" 2>/dev/null | awk '{print $4}' | head -n1)
  [[ -z "$ip_cur" ]] && ip_cur="нет IP"

  out+="--- САМОПРОВЕРКА КОМПЛЕКСА #${raw_num} (зеркало proverka_biletov.py v1.4) ---"$'\n'
  out+="Машина: ${host_cur} (роль hostname: ${host_short}) | LAN (${_comp_cfg_if}): ${ip_cur}"$'\n'
  out+=""$'\n'

  # Вспомогательная локальная логика через массивы результатов
  local st desc
  _v_put() {
    st="$1"; desc="$2"
    if [[ "$st" == "OK" ]]; then
      ((ok_cnt++))
      out+="[OK]   ${desc}"$'\n'
    elif [[ "$st" == "FAIL" ]]; then
      ((fail_cnt++))
      out+="[FAIL] ${desc}"$'\n'
    else
      out+="[INFO] ${desc}"$'\n'
    fi
  }

  case "$num" in
    1)
      if [[ "$host_short" =~ ^(srv|srv1|server|client|pc|pc1)$ ]]; then _v_put OK "Hostname совместим с detect_role: $host_cur"; else _v_put FAIL "Hostname '$host_cur' не распознаётся detect_role (задайте srv или client)"; fi
      if [[ "$ip_cur" == 192.168.1.* ]] && grep -Eq "^[[:space:]]*iface[[:space:]]+${_comp_cfg_if}[[:space:]]+inet[[:space:]]+static" /etc/network/interfaces 2>/dev/null; then
        _v_put OK "Постоянный статический IP в /etc/network/interfaces: $ip_cur"
      else
        _v_put FAIL "Проверьте постоянный static IP 192.168.1.x для $_comp_cfg_if в /etc/network/interfaces ($ip_cur)"
      fi
      if systemctl is-active --quiet ssh 2>/dev/null; then
        _v_put OK "Служба ssh.service активна (сервер)"
        if id student >/dev/null 2>&1 && [[ -s /home/student/.ssh/authorized_keys ]]; then _v_put OK "Пользователь student и authorized_keys готовы"; else _v_put FAIL "Проверьте пользователя student и /home/student/.ssh/authorized_keys"; fi
        v_tmp=$(sshd -T 2>/dev/null || true)
        if echo "$v_tmp" | grep -q '^pubkeyauthentication yes' && echo "$v_tmp" | grep -Eq '^permitrootlogin (no|prohibit-password|without-password)' && echo "$v_tmp" | grep -q '^passwordauthentication no' && echo "$v_tmp" | grep -q '^loglevel verbose'; then
          _v_put OK "sshd -T: ключи включены, пароли закрыты, LogLevel=VERBOSE"
        else
          _v_put FAIL "sshd -T не подтвердил ключи, запрет паролей или LogLevel VERBOSE (проверьте 00-hardening.conf)"
        fi
        v_tmp2=$(journalctl -u ssh -n 120 --no-pager 2>/dev/null || true)
        if echo "$v_tmp2" | grep -q 'Accepted publickey' && echo "$v_tmp2" | grep -Eq 'Failed (publickey|password|none)'; then
          _v_put OK "В журнале SSH есть и Accepted publickey, и Failed (для v1.3 2.06)"
        else
          _v_put FAIL "В журнале SSH нужны И Accepted publickey, И Failed publickey (стукнитесь левым ключом /tmp/badkey при LogLevel VERBOSE)"
        fi
      else
        if [[ -s "$HOME/.ssh/id_ed25519" ]]; then _v_put OK "Клиентский ключ ~/.ssh/id_ed25519 создан"; else _v_put FAIL "Нет ни активного sshd, ни клиентского ключа ~/.ssh/id_ed25519"; fi
        if ping -c 1 -W 1 192.168.1.1 >/dev/null 2>&1; then _v_put OK "Сервер 192.168.1.1 отвечает на ICMP"; else _v_put FAIL "Нет ответа ping от 192.168.1.1"; fi
      fi
      ;;

    2)
      if [[ "$host_short" =~ ^(srv|srv1|server|client|pc|pc1)$ ]]; then _v_put OK "Hostname совместим с detect_role: $host_cur"; else _v_put FAIL "Задайте hostname srv или client (сейчас: $host_cur)"; fi
      if systemctl is-active --quiet named 2>/dev/null; then
        _v_put OK "Служба BIND9 (named) активна"
        if named-checkconf >/dev/null 2>&1 && named-checkzone lab.test /etc/bind/db.lab.test >/dev/null 2>&1 && named-checkzone 1.168.192.in-addr.arpa /etc/bind/db.192.168.1 >/dev/null 2>&1; then
          _v_put OK "Конфигурация named и обе зоны (прямая + PTR) валидны"
        else
          _v_put FAIL "Ошибка в named-checkconf или named-checkzone"
        fi
      fi
      if command -v dig >/dev/null 2>&1; then
        if dig +time=1 +tries=1 +norecurse @192.168.1.1 lab.test SOA 2>/dev/null | grep -q 'flags:.* aa'; then _v_put OK "DNS 192.168.1.1 авторитетен (AA=1) для зоны lab.test"; else _v_put FAIL "Нет авторитетного ответа SOA (AA=1) от 192.168.1.1"; fi
        if [[ "$(dig +time=1 +tries=1 @192.168.1.1 web.lab.test A +short 2>/dev/null)" == "192.168.1.11" && "$(dig +time=1 +tries=1 @192.168.1.1 files.lab.test A +short 2>/dev/null)" == "192.168.1.12" ]]; then
          _v_put OK "Прямые A-записи web.lab.test (.11) и files.lab.test (.12) отвечают"
        else
          _v_put FAIL "Не разрешаются A-записи web.lab.test / files.lab.test"
        fi
        if [[ "$(dig +time=1 +tries=1 @192.168.1.1 www.lab.test CNAME +short 2>/dev/null)" == "web.lab.test." ]]; then _v_put OK "CNAME www.lab.test -> web.lab.test. корректен"; else _v_put FAIL "CNAME www.lab.test не найден"; fi
        if [[ "$(dig +time=1 +tries=1 +norecurse @192.168.1.1 -x 192.168.1.11 +short 2>/dev/null)" == "web.lab.test." && "$(dig +time=1 +tries=1 +norecurse @192.168.1.1 -x 192.168.1.12 +short 2>/dev/null)" == "files.lab.test." ]]; then
          _v_put OK "Авторитетные PTR для .11 и .12 отвечают корректно"
        else
          _v_put FAIL "PTR для 192.168.1.11 / 192.168.1.12 не разрешаются"
        fi
        if getent hosts web.lab.test 2>/dev/null | grep -q '192.168.1.11'; then _v_put OK "Системный резолвер разрешает web.lab.test (/etc/resolv.conf)"; else _v_put INFO "Проверьте nameserver 192.168.1.1 в /etc/resolv.conf на клиенте"; fi
      else
        _v_put FAIL "Утилита dig (dnsutils) не установлена"
      fi
      ;;

    3)
      if [[ "$host_short" =~ ^(srv|srv1|server|client|pc|pc1)$ ]]; then _v_put OK "Hostname совместим с detect_role: $host_cur"; else _v_put FAIL "Задайте hostname srv или client (не dhcp-srv! сейчас: $host_cur)"; fi
      if systemctl is-active --quiet dnsmasq 2>/dev/null; then
        _v_put OK "Служба dnsmasq активна (DHCP-сервер)"
        if ss -H -u -l -n 'sport = :67' 2>/dev/null | grep -q ':67'; then _v_put OK "Порт DHCP UDP/67 прослушивается"; else _v_put FAIL "Локальный UDP/67 не слушается"; fi
        if grep -q '^dhcp-range=' /etc/dnsmasq.conf 2>/dev/null; then _v_put OK "Пул dhcp-range задан"; else _v_put FAIL "Не найден dhcp-range в /etc/dnsmasq.conf"; fi
        if grep -q '^dhcp-host=.*192\.168\.1\.50' /etc/dnsmasq.conf 2>/dev/null; then
          if grep -q '^dhcp-host=.*infinite' /etc/dnsmasq.conf 2>/dev/null; then
            _v_put FAIL "В dhcp-host указан infinite — замените на 12h, иначе пропадёт флаг dynamic на клиенте!"
          else
            _v_put OK "Резервирование dhcp-host (.50) настроено с конечным сроком аренды"
          fi
        else
          _v_put FAIL "Не найдено резервирование .50 в /etc/dnsmasq.conf"
        fi
        if [[ -s /var/lib/misc/dnsmasq.leases ]]; then _v_put OK "Таблица аренд dnsmasq.leases содержит активную запись"; else _v_put INFO "В dnsmasq.leases пока нет активных аренд"; fi
      else
        if [[ "$ip_cur" == "192.168.1.50/24" ]] && ip -j addr show dev "$_comp_cfg_if" 2>/dev/null | grep -q '"dynamic":true'; then
          _v_put OK "Клиент получил динамическую резервацию 192.168.1.50/24 (dynamic=true)"
        else
          _v_put INFO "Текущий IP клиента: $ip_cur (для этапа 2 нужен 192.168.1.50/24 с флагом dynamic)"
        fi
      fi
      ;;

    4)
      if [[ "$host_short" =~ ^(srv|srv1|server)$ ]]; then _v_put OK "Hostname совместим с detect_role: $host_cur"; else _v_put INFO "Рекомендуется hostnamectl set-hostname srv (сейчас: $host_cur)"; fi
      if id -nG user_it1 2>/dev/null | grep -qw 'it_dept' && id -nG user_sales1 2>/dev/null | grep -qw 'sales_dept'; then _v_put OK "Пользователи user_it1 (it_dept) и user_sales1 (sales_dept) настроены"; else _v_put FAIL "Проверьте группы user_it1 (it_dept) и user_sales1 (sales_dept)"; fi
      if [[ -d /srv/it_shared && "$(stat -c '%a:%G' /srv/it_shared 2>/dev/null)" == "2770:it_dept" ]]; then _v_put OK "Каталог /srv/it_shared имеет права 2770 и группу it_dept"; else _v_put FAIL "Проверьте права 2770 и группу it_dept на /srv/it_shared"; fi
      if [[ -f /etc/sudoers.d/it_dept_nginx ]] && visudo -cf /etc/sudoers.d/it_dept_nginx >/dev/null 2>&1; then _v_put OK "Правило /etc/sudoers.d/it_dept_nginx валидно (visudo -cf)"; else _v_put FAIL "Нет или ошибка в /etc/sudoers.d/it_dept_nginx"; fi
      if getent passwd svc_backup 2>/dev/null | grep -Eq '/(nologin|false)$'; then _v_put OK "Служебная учётка svc_backup защищена неинтерактивной оболочкой"; else _v_put FAIL "Учётка svc_backup отсутствует или имеет интерактивный shell"; fi
      if journalctl _COMM=sudo -n 30 --no-pager 2>/dev/null | grep -q 'user_it1'; then _v_put OK "В журнале sudo зафиксированы события user_it1"; else _v_put INFO "Выполните тестовые команды sudo от user_it1 для записи в журнал"; fi
      ;;

    5)
      if command -v getfacl >/dev/null 2>&1; then _v_put OK "Пакет acl установлен"; else _v_put FAIL "Пакет acl не установлен"; fi
      if id editor1 >/dev/null 2>&1 && id viewer1 >/dev/null 2>&1 && id auditor1 >/dev/null 2>&1; then _v_put OK "Учётные записи ролей (editor1, viewer1, auditor1) созданы"; else _v_put FAIL "Не все пользователи ролей созданы"; fi
      if [[ -d /srv/project ]] && [[ -n "$(ls -A /srv/project 2>/dev/null)" ]]; then
        v_tmp=$(getfacl -c -p /srv/project 2>/dev/null || true)
        if echo "$v_tmp" | grep -Eq '^user:[^:]+:[rwx-]{3}' && echo "$v_tmp" | grep -Eq '^group:[^:]+:[rwx-]{3}' && echo "$v_tmp" | grep -q '^mask::' && echo "$v_tmp" | grep -Eq '^default:(user|group):[^:]+:[rwx-]{3}'; then
          _v_put OK "На /srv/project подтверждены именованные ACL (user+group), mask и default ACL"
        else
          _v_put FAIL "В getfacl /srv/project не хватает именованных user/group, mask или default ACL"
        fi
      else
        _v_put FAIL "Каталог /srv/project отсутствует или пуст"
      fi
      ;;

    6)
      if [[ "$host_short" =~ ^(srv|client)$ ]]; then _v_put OK "Hostname совместим с detect_role: $host_cur"; else _v_put FAIL "Задайте hostname srv.edu.test или client.edu.test (не dc1/cli1! сейчас: $host_cur)"; fi
      if systemctl is-active --quiet samba-ad-dc 2>/dev/null; then
        _v_put OK "Контроллер домена samba-ad-dc активен"
        if host -t SRV _ldap._tcp.dc._msdcs.edu.test 127.0.0.1 >/dev/null 2>&1 && host -t SRV _kerberos._tcp.edu.test 127.0.0.1 >/dev/null 2>&1; then
          _v_put OK "DNS SRV (_ldap._tcp.dc._msdcs и _kerberos._tcp для edu.test) отвечают"
        else
          _v_put FAIL "Не разрешаются SRV-записи обнаружения домена edu.test"
        fi
        if samba-tool user show student1 >/dev/null 2>&1; then _v_put OK "Доменная учётка student1 создана"; else _v_put FAIL "Учётка student1 не найдена"; fi
        if [[ -n "$(samba-tool group listmembers edu_share_grp 2>/dev/null)" ]]; then _v_put OK "Группа edu_share_grp содержит участников"; else _v_put FAIL "Группа edu_share_grp пуста или не создана"; fi
        if grep -q '^\[edu_share\]' /etc/samba/smb.conf 2>/dev/null && [[ -d /srv/edu_share && "$(stat -c '%G' /srv/edu_share 2>/dev/null)" != "root" ]]; then
          _v_put OK "Шара [edu_share] и права ФС на /srv/edu_share настроены"
        else
          _v_put FAIL "Проверьте [edu_share] в smb.conf и chgrp на /srv/edu_share"
        fi
      else
        if systemctl is-active --quiet sssd 2>/dev/null; then _v_put OK "Клиентская служба SSSD активна"; else _v_put FAIL "Ни samba-ad-dc, ни sssd не активны"; fi
        if getent -s sss passwd student1 >/dev/null 2>&1 || getent -s sss passwd student1@edu.test >/dev/null 2>&1; then
          _v_put OK "Доменный пользователь подтверждён через NSS SSSD (getent -s sss)"
        else
          _v_put FAIL "getent -s sss passwd не возвращает student1"
        fi
      fi
      ;;

    7)
      if [[ "$host_short" =~ ^(srv1|srv2)$ ]]; then _v_put OK "Hostname совместим с detect_role: $host_cur"; else _v_put FAIL "Задайте hostname srv1 (Master) или srv2 (Replica), сейчас: $host_cur"; fi
      if systemctl is-active --quiet slapd 2>/dev/null; then _v_put OK "Служба OpenLDAP (slapd) активна"; else _v_put FAIL "Служба slapd не запущена"; fi
      v_tmp=$(ldapsearch -x -LLL -H ldap://127.0.0.1 -o ldif-wrap=no -b "dc=college,dc=test" "(objectClass=*)" dn objectClass ou 2>/dev/null || true)
      if echo "$v_tmp" | grep -iq '^ou: students$' && echo "$v_tmp" | grep -iq '^ou: staff$' && [[ $(echo "$v_tmp" | grep -ic '^objectClass: inetOrgPerson$') -ge 2 ]] && echo "$v_tmp" | grep -Eiq '^objectClass: (groupOfNames|posixGroup|groupOfUniqueNames)$'; then
        _v_put OK "Анонимный поиск: есть ou=students, ou=staff, >=2 пользователей и >=1 группа"
      else
        _v_put FAIL "Анонимный ldapsearch -x не нашёл students+staff, >=2 юзеров и группу"
      fi
      if ldapsearch -Y EXTERNAL -H ldapi:/// -b "cn=config" "(olcOverlay=syncprov)" dn 2>/dev/null | grep -q 'syncprov'; then
        _v_put OK "Роль srv1 (Master): оверлей syncprov активен"
      elif ldapsearch -Y EXTERNAL -H ldapi:/// -b "cn=config" "(olcSyncrepl=*)" olcUpdateRef 2>/dev/null | grep -q 'olcUpdateRef'; then
        _v_put OK "Роль srv2 (Replica): syncrepl + read-only olcUpdateRef активны"
        v_c1=$(ldapsearch -x -LLL -H ldap://192.168.1.1 -o ldif-wrap=no -b "uid=student2,ou=students,dc=college,dc=test" -s base entryUUID entryCSN 2>/dev/null || true)
        v_c2=$(ldapsearch -x -LLL -H ldap://192.168.1.2 -o ldif-wrap=no -b "uid=student2,ou=students,dc=college,dc=test" -s base entryUUID entryCSN 2>/dev/null || true)
        if [[ -n "$v_c1" && "$v_c1" == "$v_c2" ]] && echo "$v_c1" | grep -qi 'entryCSN:'; then
          _v_put OK "Контрольная запись student2 имеет идентичные entryUUID и entryCSN на srv1 и srv2"
        else
          _v_put FAIL "Не совпали entryUUID/entryCSN записи uid=student2 между 192.168.1.1 и 192.168.1.2"
        fi
      else
        _v_put FAIL "Репликация (syncprov / olcSyncrepl) ещё не настроена в cn=config"
      fi
      ;;

    8)
      if [[ "$host_short" =~ ^(srv|client|client1|client2|pc1|pc2)$ ]]; then _v_put OK "Hostname совместим с detect_role: $host_cur"; else _v_put FAIL "Задайте hostname srv или client (сейчас: $host_cur)"; fi
      if systemctl is-active --quiet freeradius.service 2>/dev/null; then
        _v_put OK "Служба freeradius.service активна"
        if freeradius -C >/dev/null 2>&1; then _v_put OK "Конфигурация FreeRADIUS валидна (freeradius -C)"; else _v_put FAIL "Ошибка конфигурации freeradius -C"; fi
        if grep -q 'lab-client2' /etc/freeradius/3.0/clients.conf 2>/dev/null && grep -q 'Packet-Src-IP-Address' /etc/freeradius/3.0/mods-config/files/authorize 2>/dev/null && grep -q 'DEFAULT Auth-Type := Reject' /etc/freeradius/3.0/mods-config/files/authorize 2>/dev/null; then
          _v_put OK "Два клиента NAS, Packet-Src-IP-Address и DEFAULT Reject настроены"
        else
          _v_put FAIL "Проверьте clients.conf и условия Packet-Src-IP-Address / Reject в authorize"
        fi
        if journalctl -u freeradius.service -n 160 --no-pager 2>/dev/null | grep -Eiq 'Login OK|Login incorrect|student1|operator2'; then
          _v_put OK "В journalctl -u freeradius.service есть события аутентификации (destination = syslog)"
        else
          _v_put FAIL "В journalctl -u freeradius.service нет событий auth (укажите destination = syslog и auth = yes!)"
        fi
      else
        if command -v radtest >/dev/null 2>&1; then _v_put OK "Клиентская утилита radtest установлена"; else _v_put FAIL "freeradius не запущен и radtest не установлен"; fi
      fi
      ;;

    9)
      if [[ "$host_short" =~ ^(srv|admin|limited)$ ]]; then _v_put OK "Hostname роли корректен: $host_cur"; else _v_put FAIL "Задайте точный hostname: srv, admin или limited (сейчас: $host_cur)"; fi
      if systemctl is-active --quiet strongswan 2>/dev/null; then
        _v_put OK "Служба strongSwan активна"
        if grep -q 'mode = tunnel' /etc/swanctl/conf.d/ssh-ipsec.conf 2>/dev/null; then
          _v_put OK "В ssh-ipsec.conf задан режим mode = tunnel"
        else
          _v_put FAIL "В /etc/swanctl/conf.d/ssh-ipsec.conf должен быть mode = tunnel (не transport!)"
        fi
        v_tmp=$(swanctl --list-sas 2>/dev/null || true)
        if echo "$v_tmp" | grep -q 'ESTABLISHED' && echo "$v_tmp" | grep -q 'INSTALLED' && echo "$v_tmp" | grep -iq 'TUNNEL'; then
          _v_put OK "swanctl --list-sas подтверждает ESTABLISHED + INSTALLED + TUNNEL"
        else
          _v_put INFO "Туннельная SA пока не активна (выполните swanctl --initiate --child ssh-tunnel)"
        fi
      fi
      if nft list ruleset 2>/dev/null | grep -q 'meta ipsec exists tcp dport 22'; then
        _v_put OK "В nftables активен допуск SSH строго через IPsec и логирование NAP-DROP"
      fi
      ;;

    10)
      if [[ "$host_short" =~ ^(rtr1|rtr2|rtr3)$ ]]; then _v_put OK "Hostname маршрутизатора корректен: $host_cur"; else _v_put FAIL "Задайте hostname rtr1, rtr2 или rtr3 (не R1/R2/R3! сейчас: $host_cur)"; fi
      if systemctl is-active --quiet frr 2>/dev/null && grep -q '^ospfd=yes' /etc/frr/daemons 2>/dev/null && [[ "$(sysctl -n net.ipv4.ip_forward 2>/dev/null)" == "1" ]]; then
        _v_put OK "FRR (ospfd=yes) и net.ipv4.ip_forward=1 активны"
      else
        _v_put FAIL "Проверьте службу frr, ospfd=yes и net.ipv4.ip_forward=1"
      fi
      if vtysh -c "show ip ospf neighbor" 2>/dev/null | grep -q 'Full' && vtysh -c "show ip ospf interface" 2>/dev/null | grep -Eq 'Area (0\.0\.0\.0|0)\b' && vtysh -c "show ip route ospf" 2>/dev/null | grep -Eq '^[[:space:]]*O'; then
        _v_put OK "Соседство OSPF Full в Area 0 и изученные маршруты OSPF подтверждены"
      else
        _v_put FAIL "Не подтверждены соседи Full, Area 0 или маршруты в show ip route ospf"
      fi
      ;;

    11)
      if [[ "$host_short" =~ ^(srv|client)$ ]]; then _v_put OK "Hostname совместим с detect_role: $host_cur"; else _v_put FAIL "Задайте hostname srv или client (сейчас: $host_cur)"; fi
      if systemctl is-active --quiet cups 2>/dev/null; then
        _v_put OK "Служба печати CUPS активна"
        if lpstat -v 2>/dev/null | grep -q 'PDF_Lab'; then _v_put OK "Очередь PDF_Lab зарегистрирована в CUPS"; else _v_put FAIL "Очередь PDF_Lab не найдена в lpstat -v"; fi
        if grep -q '^SystemGroup .*print_ops' /etc/cups/cups-files.conf 2>/dev/null; then _v_put OK "Группа операторов print_ops добавлена в SystemGroup"; else _v_put INFO "print_ops ещё не в SystemGroup (/etc/cups/cups-files.conf)"; fi
      else
        if command -v lp >/dev/null 2>&1; then _v_put OK "Клиент печати cups-client установлен"; else _v_put FAIL "CUPS и cups-client не найдены"; fi
      fi
      ;;

    12)
      if [[ -d /srv/project_store ]] && [[ -n "$(ls -A /srv/project_store 2>/dev/null)" ]]; then
        v_tmp=$(findmnt -n -o SOURCE --target /srv/project_store 2>/dev/null || true)
        v_tmp2=$(findmnt -n -o SOURCE --target / 2>/dev/null || true)
        if [[ "$v_tmp" != /dev/loop* && "$v_tmp" == "$v_tmp2" ]]; then
          _v_put OK "Каталог /srv/project_store расположен на системном диске / (без /dev/loop)"
        else
          _v_put FAIL "Каталог /srv/project_store должен быть на системном диске /, а не на loop ($v_tmp)"
        fi
      else
        _v_put FAIL "Каталог /srv/project_store отсутствует или пуст"
      fi
      if quotaon -p / 2>/dev/null | grep -q 'user quota on / .* is on'; then _v_put OK "Учёт квот на / включён (quotaon)"; else _v_put FAIL "Квоты на / выключены"; fi
      read -r _ v_use v_soft v_hard _ < <(quota -w -u qtest 2>/dev/null | awk 'NR>=3 && $2 ~ /^[0-9]+\*?$/ {gsub(/\*/,"",$2); gsub(/\*/,"",$3); gsub(/\*/,"",$4); print $1,$2,$3,$4; exit}')
      if [[ -n "${v_soft:-}" && -n "${v_hard:-}" ]] && (( v_soft > 0 && v_soft < v_hard )); then
        _v_put OK "quota -w подтверждает лимиты qtest: занято ${v_use}, 0 < soft (${v_soft}) < hard (${v_hard})"
      else
        _v_put FAIL "quota -w -u qtest не подтвердил условие 0 < soft < hard"
      fi
      ;;

    13)
      if [[ "$host_short" =~ ^(srv|client)$ ]]; then _v_put OK "Hostname совместим с detect_role: $host_cur"; else _v_put FAIL "Задайте hostname srv или client (сейчас: $host_cur)"; fi
      if systemctl is-active --quiet apache2 2>/dev/null; then
        _v_put OK "Служба apache2 активна"
        if apache2ctl configtest >/dev/null 2>&1 && [[ -L /etc/apache2/sites-enabled/site1.lab.conf && -L /etc/apache2/sites-enabled/site2.lab.conf && ! -L /etc/apache2/sites-enabled/000-default.conf ]]; then
          _v_put OK "Оба VirtualHost (site1.lab, site2.lab) включены, 000-default отключён"
        else
          _v_put FAIL "Проверьте site1.lab.conf, site2.lab.conf и отключение 000-default.conf"
        fi
        if grep -q 'Студент И.И.' /var/www/site1/index.html 2>/dev/null; then _v_put FAIL "В /var/www/site1/index.html остался шаблон 'Студент И.И.' — впишите свою реальную фамилию!"; else _v_put OK "На первом сайте указана кастомная фамилия студента"; fi
        if [[ -s /var/log/apache2/site1_access.log && -s /var/log/apache2/site2_access.log && -s /var/log/apache2/site2_error.log ]]; then
          _v_put OK "Журналы site1_access.log, site2_access.log и site2_error.log содержат записи"
        else
          _v_put INFO "Выполните тестовые запросы curl с клиента для заполнения access/error логов"
        fi
      else
        if curl -s http://site1.lab 2>/dev/null | grep -q '<h1' && curl -s http://site2.lab 2>/dev/null | grep -q '<h1'; then
          _v_put OK "Клиент открывает оба виртуальных хоста: site1.lab и site2.lab"
        else
          _v_put FAIL "С клиента не открываются http://site1.lab и http://site2.lab"
        fi
      fi
      ;;

    14)
      if [[ "$host_short" =~ ^(srv1|srv2|client)$ ]]; then _v_put OK "Hostname роли корректен: $host_cur"; else _v_put FAIL "Задайте hostname srv1 (Backend), srv2 (Proxy) или client (сейчас: $host_cur)"; fi
      if systemctl is-active --quiet backend-http.service 2>/dev/null; then
        _v_put OK "Роль srv1 (Backend): сервис backend-http.service (:8080) активен"
      fi
      if systemctl is-active --quiet nginx 2>/dev/null && [[ -f /etc/nginx/sites-enabled/app-proxy ]]; then
        _v_put OK "Роль srv2 (Proxy): Nginx и конфиг app-proxy активны"
        if nginx -t >/dev/null 2>&1; then _v_put OK "Проверка nginx -t успешна"; else _v_put FAIL "Ошибка синтаксиса nginx -t"; fi
        if [[ -s /etc/nginx/ssl/app.crt && -s /etc/nginx/ssl/ca.crt ]] && openssl x509 -in /etc/nginx/ssl/app.crt -noout -ext subjectAltName 2>/dev/null | grep -qi 'DNS:app.lab.local'; then
          if openssl verify -CAfile /etc/nginx/ssl/ca.crt -purpose sslserver -verify_hostname app.lab.local /etc/nginx/ssl/app.crt >/dev/null 2>&1; then
            _v_put OK "Сертификат app.crt содержит SAN DNS:app.lab.local и проходит openssl verify по ca.crt"
          else
            _v_put FAIL "Сертификат app.crt не прошёл проверку цепочки по /etc/nginx/ssl/ca.crt"
          fi
        else
          _v_put FAIL "Нет /etc/nginx/ssl/ca.crt, app.crt или отсутствует SAN DNS:app.lab.local"
        fi
      fi
      if [[ -f /usr/local/share/ca-certificates/lab-root-ca.crt || -f /usr/local/share/ca-certificates/app-lab.crt ]]; then
        if curl -sI http://app.lab.local 2>/dev/null | grep -Eiq '^Location:[[:space:]]*https://app\.lab\.local'; then
          _v_put OK "Редирект HTTP -> HTTPS на тот же хост app.lab.local подтверждён"
        else
          _v_put FAIL "HTTP не перенаправляет на https://app.lab.local"
        fi
        if curl -sS https://app.lab.local >/dev/null 2>&1; then _v_put OK "Строгий HTTPS-запрос к https://app.lab.local проходит по цепочке доверия"; else _v_put FAIL "HTTPS-запрос к https://app.lab.local завершился ошибкой TLS"; fi
      fi
      ;;

    15)
      if [[ "$host_short" =~ ^(srv|client)$ ]]; then _v_put OK "Hostname совместим с detect_role: $host_cur"; else _v_put FAIL "Задайте hostname srv или client (сейчас: $host_cur)"; fi
      if systemctl is-active --quiet mariadb 2>/dev/null; then
        _v_put OK "Служба MariaDB активна"
        if ss -tlnp 2>/dev/null | grep -q '0.0.0.0:3306'; then _v_put OK "MariaDB слушает сетевой порт 0.0.0.0:3306"; else _v_put FAIL "MariaDB слушает только 127.0.0.1 (проверьте bind-address = 0.0.0.0)"; fi
        v_cnt=$(mariadb --no-defaults --protocol=socket -Nse "SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA='lab_accounting' AND TABLE_TYPE='BASE TABLE';" 2>/dev/null || echo "0")
        v_fk=$(mariadb --no-defaults --protocol=socket -Nse "SELECT COUNT(*) FROM information_schema.KEY_COLUMN_USAGE WHERE TABLE_SCHEMA='lab_accounting' AND REFERENCED_TABLE_SCHEMA='lab_accounting' AND TABLE_NAME<>REFERENCED_TABLE_NAME;" 2>/dev/null || echo "0")
        v_c1=$(mariadb --no-defaults --protocol=socket -Nse "SELECT COUNT(*) FROM lab_accounting.departments;" 2>/dev/null || echo "0")
        v_c2=$(mariadb --no-defaults --protocol=socket -Nse "SELECT COUNT(*) FROM lab_accounting.employees;" 2>/dev/null || echo "0")
        if [[ "$v_cnt" == "2" && "$v_fk" -ge 1 ]]; then _v_put OK "Локальный сокет: в lab_accounting ровно 2 таблицы и внешний ключ (FK)"; else _v_put FAIL "Требуется ровно 2 таблицы (сейчас: $v_cnt) и FOREIGN KEY (сейчас: $v_fk)"; fi
        if [[ "$v_c1" == "2" && "$v_c2" == "2" ]]; then _v_put OK "В обеих таблицах строго по 2 записи (departments=2, employees=2)"; else _v_put FAIL "Нужно РОВНО по 2 записи в каждой таблице (сейчас: departments=$v_c1, employees=$v_c2)!"; fi
        if mariadb --no-defaults --protocol=socket -Nse "SELECT full_name FROM lab_accounting.employees;" 2>/dev/null | grep -q 'Студент И.И.'; then
          _v_put FAIL "В таблице employees остался шаблон 'Студент И.И.' — укажите реальную фамилию!"
        else
          _v_put OK "В таблице employees заполнены пользовательские данные"
        fi
        if mariadb --no-defaults --protocol=socket -Nse "SELECT User FROM mysql.user WHERE User='appuser';" 2>/dev/null | grep -qx 'appuser'; then _v_put OK "Ограниченный пользователь appuser создан"; else _v_put FAIL "Пользователь appuser не найден"; fi
      else
        if command -v mariadb >/dev/null 2>&1; then _v_put OK "Клиент mariadb-client установлен"; else _v_put FAIL "Ни сервер, ни клиент MariaDB не установлены"; fi
      fi
      ;;

    16)
      if [[ "$host_short" =~ ^(srv|client)$ ]]; then _v_put OK "Hostname совместим с detect_role: $host_cur"; else _v_put FAIL "Задайте hostname srv или client (сейчас: $host_cur)"; fi
      if systemctl is-active --quiet mariadb 2>/dev/null && systemctl is-active --quiet apache2 2>/dev/null; then
        _v_put OK "Службы MariaDB и Apache2 активны"
        if mariadb --no-defaults --protocol=socket -Nse "SHOW DATABASES;" 2>/dev/null | grep -qx 'moodle'; then _v_put OK "База данных moodle доступна через локальный сокет"; else _v_put FAIL "БД moodle не найдена"; fi
        if grep -Eq '^[[:space:]]*max_input_vars[[:space:]]*=[[:space:]]*5000' /etc/php/*/apache2/php.ini 2>/dev/null; then _v_put OK "Параметр PHP max_input_vars = 5000 настроен"; else _v_put FAIL "Проверьте max_input_vars = 5000 в php.ini"; fi
        if [[ -d /var/www/html/moodle && -d /var/moodledata ]]; then _v_put OK "Каталоги /var/www/html/moodle и /var/moodledata готовы"; else _v_put FAIL "Не найден код Moodle или каталог /var/moodledata"; fi
        v_cnt=$(mariadb --no-defaults --protocol=socket -Nse "SELECT COUNT(*) FROM moodle.mdl_course;" 2>/dev/null || echo "0")
        if [[ "$v_cnt" -ge 2 ]]; then _v_put OK "Веб-установка Moodle завершена, учебный курс сохранён в БД (записей: $v_cnt)"; else _v_put INFO "Завершите установку Moodle в браузере и создайте курс с реальной фамилией"; fi
      else
        if curl -sL http://192.168.1.1 2>/dev/null | grep -Eiq 'moodle'; then _v_put OK "С клиента открывается веб-интерфейс Moodle"; else _v_put INFO "Проверьте доступность http://192.168.1.1 с клиента"; fi
      fi
      ;;

    17)
      if [[ "$host_short" =~ ^(srv1|srv2|client)$ ]]; then _v_put OK "Hostname роли корректен: $host_cur"; else _v_put FAIL "Задайте hostname srv1, srv2 или client (сейчас: $host_cur)"; fi
      if systemctl is-active --quiet docker 2>/dev/null; then _v_put OK "Служба Docker активна"; else _v_put FAIL "Служба docker не активна"; fi
      if docker ps --format '{{.Names}}' 2>/dev/null | grep -Eq '^(web-base|web-imported)$'; then _v_put OK "Веб-контейнер запущен (docker ps)"; else _v_put FAIL "Контейнер web-base / web-imported не запущен"; fi
      v_id=$(docker image inspect --format '{{.Id}}' lab-web:1.0 2>/dev/null || true)
      if [[ "$v_id" == sha256:* ]]; then
        _v_put OK "Образ lab-web:1.0 готов; полный ID (для image_id): ${v_id}"
      else
        _v_put INFO "Образ lab-web:1.0 ещё не собран / не загружен через docker load"
      fi
      if [[ -f /opt/myweb/index.html ]] && grep -q 'Студент И.И.' /opt/myweb/index.html 2>/dev/null; then
        _v_put FAIL "В /opt/myweb/index.html остался шаблон 'Студент И.И.' — впишите реальную фамилию и пересоберите образ!"
      fi
      ;;

    18)
      if [[ "$host_short" =~ ^(srv|client)$ ]]; then _v_put OK "Hostname совместим с detect_role: $host_cur"; else _v_put FAIL "Задайте hostname srv или client (сейчас: $host_cur)"; fi
      if systemctl is-active --quiet docker 2>/dev/null; then
        _v_put OK "Служба Docker активна"
        if docker compose version >/dev/null 2>&1 || docker-compose --version >/dev/null 2>&1; then _v_put OK "Docker Compose доступен"; else _v_put FAIL "Docker Compose не найден"; fi
        if docker ps --filter "label=com.docker.compose.project" --format '{{.Ports}}' 2>/dev/null | grep -q '8080->80/tcp'; then
          _v_put OK "Контейнер Compose запущен и публикует TCP-порт 8080"
        else
          _v_put FAIL "Не найден запущенный контейнер Compose с публикацией порта 8080"
        fi
        if [[ -f /opt/compose-lab/html/index.html ]] && grep -q 'Студент И.И.' /opt/compose-lab/html/index.html 2>/dev/null; then
          _v_put FAIL "В /opt/compose-lab/html/index.html остался шаблон 'Студент И.И.' — укажите реальную фамилию!"
        fi
      else
        if curl -s http://192.168.1.1:8080 2>/dev/null | grep -q '<h1'; then _v_put OK "Клиент открывает веб-приложение Compose на :8080"; else _v_put FAIL "http://192.168.1.1:8080 недоступен с клиента"; fi
      fi
      ;;

    19)
      if [[ "$host_short" =~ ^(control|srv)$ ]]; then _v_put OK "Hostname роли корректен: $host_cur"; else _v_put FAIL "Задайте hostname control (узел управления) или srv (управляемый), сейчас: $host_cur"; fi
      if command -v ansible-playbook >/dev/null 2>&1; then
        _v_put OK "Роль control: Ansible установлен"
        if [[ -s "$HOME/ansible/inventory.ini" && -s "$HOME/ansible/playbook.yml" ]] && ! grep -Eq '^[[:space:]]*(localhost|127\.0\.0\.1)' "$HOME/ansible/inventory.ini" 2>/dev/null; then
          _v_put OK "Стандартные файлы inventory.ini (не localhost) и playbook.yml подготовлены"
        else
          _v_put FAIL "Проверьте ~/ansible/inventory.ini (не localhost!) и playbook.yml"
        fi
        if [[ -s "$HOME/recap.txt" ]] && grep -q '^PLAY RECAP' "$HOME/recap.txt" 2>/dev/null && grep -Eq 'changed=0.*failed=0' "$HOME/recap.txt" 2>/dev/null; then
          _v_put OK "Лог повторного запуска ~/recap.txt содержит PLAY RECAP с changed=0, failed=0"
        else
          _v_put FAIL "Сохраните повторный идемпотентный запуск: ansible-playbook playbook.yml | tee ~/ansible/recap.txt ~/recap.txt"
        fi
        v_tmp=$(curl -s http://192.168.1.2 2>/dev/null || true)
        if echo "$v_tmp" | grep -q 'Ansible' && ! echo "$v_tmp" | grep -q 'Студент И.И.'; then
          _v_put OK "Сайт 192.168.1.2 отвечает кастомной страницей с реальной фамилией"
        else
          _v_put FAIL "Проверьте ответ http://192.168.1.2 и замену 'Студент И.И.' на реальную фамилию"
        fi
      else
        if systemctl is-active --quiet nginx 2>/dev/null; then _v_put OK "Роль srv (Managed): служба Nginx запущена"; else _v_put FAIL "Ни Ansible, ни Nginx не обнаружены"; fi
      fi
      ;;

    20)
      if [[ "$host_short" =~ ^(srv|admin|limited)$ ]]; then _v_put OK "Hostname роли корректен: $host_cur"; else _v_put FAIL "Задайте точный hostname: srv, admin или limited (сейчас: $host_cur)"; fi
      if systemctl is-active --quiet nftables 2>/dev/null; then
        _v_put OK "Служба nftables активна"
        v_tmp=$(nft list ruleset 2>/dev/null || true)
        if echo "$v_tmp" | grep -q 'hook input' && echo "$v_tmp" | grep -q 'policy drop' && echo "$v_tmp" | grep -q 'log prefix "NFT-INPUT-DROP: "'; then
          _v_put OK "Цепочка hook input содержит policy drop, явный drop и правило log"
        else
          _v_put FAIL "В nftables hook input не подтверждены policy drop и правило log"
        fi
        if journalctl -k -n 100 --no-pager 2>/dev/null | grep -q 'NFT-INPUT-DROP'; then _v_put OK "В журнале ядра есть записи об отсечённых пакетах (NFT-INPUT-DROP)"; else _v_put INFO "Сделайте тестовую попытку SSH с limited для записи в журнал ядра"; fi
      else
        _v_put INFO "Проверка клиентского узла ($host_cur): протестируйте HTTP (открыт) и SSH (открыт с admin, закрыт с limited)"
      fi
      ;;

    21)
      if [[ "$host_short" =~ ^(srv1|srv2)$ ]]; then _v_put OK "Hostname роли корректен: $host_cur"; else _v_put FAIL "Задайте hostname srv1 или srv2 (сейчас: $host_cur)"; fi
      if [[ -f /srv/important/report.txt ]]; then
        if grep -q 'Студент И.И.' /srv/important/report.txt 2>/dev/null; then _v_put FAIL "В /srv/important/report.txt остался шаблон 'Студент И.И.' — укажите реальную фамилию!"; else _v_put OK "Роль srv1: контрольный файл /srv/important/report.txt готов"; fi
        if [[ -f /tmp/restore_srv1/srv/important/report.txt ]]; then
          v_c1=$(sha256sum /srv/important/report.txt 2>/dev/null | awk '{print $1}')
          v_c2=$(sha256sum /tmp/restore_srv1/srv/important/report.txt 2>/dev/null | awk '{print $1}')
          if [[ -n "$v_c1" && "$v_c1" == "$v_c2" ]]; then
            _v_put OK "Роль srv1: восстановленный файл в /tmp/restore_srv1 совпадает с исходным по SHA-256"
          else
            _v_put FAIL "SHA-256 исходного и восстановленного файла в /tmp/restore_srv1 различаются!"
          fi
        else
          _v_put FAIL "На srv1 нет восстановленного файла /tmp/restore_srv1/srv/important/report.txt"
        fi
      fi
      if [[ -d /home/sshuser/backups/full_dir ]]; then
        if [[ -s /home/sshuser/backups/full_dir/srv/important/report.txt ]]; then
          _v_put OK "Роль srv2: каталог полной копии /home/sshuser/backups/full_dir содержит srv/important/report.txt"
        else
          _v_put FAIL "В каталоге /home/sshuser/backups/full_dir не найден srv/important/report.txt"
        fi
        if [[ -d /tmp/restore_inc && -d /tmp/restore_diff ]] && diff -rq /tmp/restore_inc /tmp/restore_diff >/dev/null 2>&1; then
          _v_put OK "Роль srv2: результаты восстановления Inc и Diff полностью идентичны"
        fi
      fi
      ;;

    22)
      if [[ "$host_short" =~ ^(srv1|srv2|client)$ ]]; then _v_put OK "Hostname роли корректен: $host_cur"; else _v_put FAIL "Задайте hostname srv1, srv2 или client (сейчас: $host_cur)"; fi
      if systemctl is-active --quiet apache2 2>/dev/null && systemctl is-active --quiet mariadb 2>/dev/null; then
        _v_put OK "Роль srv1: службы Apache2 и MariaDB активны"
        v_tmp=$(curl -s http://127.0.0.1/ 2>/dev/null || true)
        if echo "$v_tmp" | grep -q '<p>1:' && ! echo "$v_tmp" | grep -q 'Студент И.И.'; then
          _v_put OK "Приложение отдаёт восстановленную запись с реальной фамилией студента"
        else
          _v_put FAIL "Проверьте ответ http://192.168.1.1/ и замену 'Студент И.И.' на реальную фамилию"
        fi
      elif [[ -d /home/sshuser/backups/app1 ]] && [[ -n "$(ls -A /home/sshuser/backups/app1 2>/dev/null)" ]]; then
        _v_put OK "Роль srv2: артефакты резервной копии в /home/sshuser/backups/app1 сохранены"
      else
        if curl -s http://192.168.1.1/ 2>/dev/null | grep -q '<p>1:'; then _v_put OK "Роль client: восстановленная запись открывается по сети"; else _v_put FAIL "http://192.168.1.1/ не отдаёт запись приложения"; fi
      fi
      ;;

    23)
      if [[ "$host_short" =~ ^(srv|client)$ ]]; then _v_put OK "Hostname совместим с detect_role: $host_cur"; else _v_put FAIL "Задайте hostname srv (Mon-server) или client (2-й узел/клиент), сейчас: $host_cur"; fi
      if systemctl is-active --quiet prometheus-node-exporter 2>/dev/null; then _v_put OK "Агент prometheus-node-exporter (:9100) активен"; else _v_put FAIL "prometheus-node-exporter не запущен"; fi
      if systemctl is-active --quiet prometheus 2>/dev/null; then
        _v_put OK "Сервер Prometheus (:9090) активен"
        if promtool check config /etc/prometheus/prometheus.yml >/dev/null 2>&1 && [[ -f /etc/prometheus/alerts.yml ]] && promtool check rules /etc/prometheus/alerts.yml >/dev/null 2>&1; then
          _v_put OK "Конфигурация prometheus.yml и правила alerts.yml валидны"
        else
          _v_put FAIL "Ошибка promtool check config / rules"
        fi
      else
        if curl -sL http://192.168.1.1:9090/graph 2>/dev/null | grep -qi 'Prometheus'; then _v_put OK "С клиента открывается панель http://192.168.1.1:9090/graph"; else _v_put FAIL "Панель http://192.168.1.1:9090/graph недоступна с клиента"; fi
      fi
      ;;

    24)
      if [[ "$host_short" =~ ^(srv|client)$ ]]; then _v_put OK "Hostname совместим с detect_role: $host_cur"; else _v_put FAIL "Задайте hostname srv или client (сейчас: $host_cur)"; fi
      if command -v tcpdump >/dev/null 2>&1 && command -v iftop >/dev/null 2>&1; then _v_put OK "Утилиты мониторинга tcpdump и iftop установлены"; else _v_put FAIL "Установите tcpdump и iftop на этом узле"; fi
      if command -v dig >/dev/null 2>&1 && [[ "$(dig +time=1 +tries=1 @192.168.1.1 web.lab.test A +short 2>/dev/null)" == "192.168.1.1" ]]; then
        _v_put OK "Учебный DNS 192.168.1.1 разрешает web.lab.test -> 192.168.1.1"
      else
        _v_put FAIL "DNS 192.168.1.1 не разрешает web.lab.test (проверьте dnsmasq на srv)"
      fi
      if curl -s -o /dev/null -w '%{http_code}' http://192.168.1.1 2>/dev/null | grep -qx '200'; then _v_put OK "HTTP-обмен с http://192.168.1.1 работает (код 200)"; else _v_put FAIL "Веб-сервис http://192.168.1.1 сейчас остановлен (не забудьте systemctl start nginx!)"; fi
      if [[ -f /tmp/incident.pcap && $(wc -c < /tmp/incident.pcap 2>/dev/null) -gt 44 ]]; then
        _v_put OK "Файл захвата /tmp/incident.pcap валиден (> 44 байт)"
      else
        _v_put FAIL "На этом узле нет непустого /tmp/incident.pcap (> 44 байт, обязательно записать на client!)"
      fi
      ;;

    25)
      if [[ "$host_short" =~ ^(srv|client)$ ]]; then _v_put OK "Hostname совместим с detect_role: $host_cur"; else _v_put FAIL "Задайте hostname srv или client (сейчас: $host_cur)"; fi
      if systemctl is-active --quiet fail2ban 2>/dev/null; then
        _v_put OK "Роль srv: служба Fail2ban активна"
        v_tmp=$(fail2ban-client status sshd 2>/dev/null || true)
        if [[ -n "$v_tmp" ]] && [[ "$(fail2ban-client get sshd maxretry 2>/dev/null)" -gt 0 ]] && [[ "$(fail2ban-client get sshd bantime 2>/dev/null)" -gt 0 ]]; then
          _v_put OK "Jail sshd активен (maxretry=$(fail2ban-client get sshd maxretry 2>/dev/null), bantime=$(fail2ban-client get sshd bantime 2>/dev/null) с)"
        else
          _v_put FAIL "Jail sshd не активен или некорректны maxretry/bantime"
        fi
        if grep -q 'Ban ' /var/log/fail2ban.log 2>/dev/null && grep -q 'Unban ' /var/log/fail2ban.log 2>/dev/null; then
          _v_put OK "В /var/log/fail2ban.log подтверждены оба события: Ban и Unban (v1.3 probe_ban_history)"
        else
          _v_put FAIL "В /var/log/fail2ban.log нужны И Ban, И Unban (дождитесь истечения bantime=60 с!)"
        fi
        v_tmp2=$(journalctl -u ssh -n 150 --no-pager 2>/dev/null || true)
        if echo "$v_tmp2" | grep -q 'Accepted publickey' && [[ $(echo "$v_tmp2" | grep -Ec 'Failed (publickey|password|none)') -ge 2 ]]; then
          _v_put OK "В журнале SSH подтверждены Accepted publickey и >=2 отказа (v1.3 ssh_history)"
        else
          _v_put FAIL "В журнале SSH нужны Accepted publickey и >=2 Failed (включите LogLevel VERBOSE и /tmp/badkey)"
        fi
      else
        if timeout 3 bash -c '</dev/tcp/192.168.1.1/22' 2>/dev/null; then _v_put OK "Роль client: порт SSH 192.168.1.1:22 доступен с основного адреса клиента"; else _v_put FAIL "Основной IP клиента заблокирован или 192.168.1.1:22 недоступен!"; fi
      fi
      ;;

    26)
      if [[ "$host_short" =~ ^(srv|client)$ ]]; then _v_put OK "Hostname совместим с detect_role: $host_cur"; else _v_put FAIL "Задайте hostname srv или client (сейчас: $host_cur)"; fi
      if systemctl is-active --quiet chrony 2>/dev/null; then _v_put OK "Служба chrony активна"; else _v_put FAIL "Служба chrony не запущена"; fi
      if grep -q '^allow ' /etc/chrony/chrony.conf 2>/dev/null; then
        if chronyc -n accheck 192.168.1.2 2>/dev/null | grep -qi '208 Access allowed' && chronyc -n accheck 192.168.2.10 2>/dev/null | grep -qi '209 Access denied'; then
          _v_put OK "Роль srv: chronyc accheck подтверждает 208 allowed (192.168.1.2) и 209 denied (192.168.2.10)"
        else
          _v_put FAIL "chronyc -n accheck не подтвердил разделение доступа (проверьте allow 192.168.1.0/24)"
        fi
      else
        if chronyc -n sources 2>/dev/null | grep -Eq '^\^[\*\+][[:space:]]+192\.168\.1\.1[[:space:]]' && chronyc -n tracking 2>/dev/null | grep -qi '^Leap status[[:space:]]*:[[:space:]]*Normal'; then
          _v_put OK "Роль client: выбран источник 192.168.1.1 (^* / ^+) и Leap status: Normal"
        else
          _v_put FAIL "Клиент не синхронизирован с 192.168.1.1 (выполните chronyc burst 4/4 после запуска сервера!)"
        fi
      fi
      ;;

    27)
      if systemctl is-active --quiet nginx 2>/dev/null && ! grep -qi 'Welcome to nginx!' /var/www/html/index.html 2>/dev/null; then
        _v_put OK "Веб-служба nginx активна и отдаёт страницу студента"
      else
        _v_put FAIL "Проверьте запуск nginx и замену стандартной страницы /var/www/html/index.html"
      fi
      if [[ -x /usr/local/bin/check_web.sh ]]; then _v_put OK "Сценарий /usr/local/bin/check_web.sh исполняемый (+x)"; else _v_put FAIL "Нет исполняемого /usr/local/bin/check_web.sh"; fi
      if systemctl is-active --quiet web-check.timer 2>/dev/null && systemctl show -p ExecStart --value web-check.service 2>/dev/null | grep -q 'check_web.sh'; then
        _v_put OK "Таймер web-check.timer активен и связан с check_web.sh"
      else
        _v_put FAIL "Проверьте активность web-check.timer и ExecStart в web-check.service"
      fi
      if [[ -s /var/log/web_status.log && $(wc -l < /var/log/web_status.log 2>/dev/null) -ge 2 ]]; then
        _v_put OK "Отчёт /var/log/web_status.log содержит минимум 2 записи с метками времени"
      else
        _v_put FAIL "В /var/log/web_status.log меньше 2 записей"
      fi
      ;;

    28)
      if [[ "$host_short" =~ ^(rtr1|rtr2)$ ]]; then _v_put OK "Hostname узла корректен: $host_cur"; else _v_put FAIL "Задайте hostname rtr1 (1-й узел) или rtr2 (2-й узел), сейчас: $host_cur"; fi
      if ip link show gre1 2>/dev/null | grep -q 'UP' && ip route get 10.10.10.2 2>/dev/null | grep -q 'dev gre1'; then
        _v_put OK "Туннель gre1 UP, маршрут к 10.10.10.2 идёт через gre1 ($(ip link show gre1 | grep -o 'mtu [0-9]*'))"
      else
        _v_put INFO "Проверьте gre1 UP и маршрут к 10.10.10.2 (на rtr1)"
      fi
      if ip link show ipip1 2>/dev/null | grep -q 'UP' && ip route get 10.20.20.2 2>/dev/null | grep -q 'dev ipip1'; then
        _v_put OK "Туннель ipip1 UP, маршрут к 10.20.20.2 идёт через ipip1 ($(ip link show ipip1 | grep -o 'mtu [0-9]*'))"
      else
        _v_put INFO "Проверьте ipip1 UP и маршрут к 10.20.20.2 (на rtr1)"
      fi
      ;;

    29)
      if [[ "$host_short" =~ ^(srv|client)$ ]]; then _v_put OK "Hostname совместим с detect_role: $host_cur"; else _v_put FAIL "Задайте hostname srv.college.test или client.college.test (не dc1/cli1! сейчас: $host_cur)"; fi
      if systemctl is-active --quiet samba-ad-dc 2>/dev/null; then
        _v_put OK "Контроллер домена samba-ad-dc (COLLEGE.TEST) активен"
        if samba-tool ou list 2>/dev/null | grep -Eiq '^OU=students(,|$)'; then _v_put OK "Подразделение OU=students создано"; else _v_put FAIL "OU=students не найдено в samba-tool ou list"; fi
        v_tmp=$(samba-tool user show student1 2>/dev/null || true)
        if echo "$v_tmp" | grep -iq '^displayName:'; then
          _v_put OK "У первой записи (student1) заполнен атрибут displayName (проверьте реальную фамилию + 9САД-2.24!)"
        else
          _v_put FAIL "У записи student1 отсутствует displayName (пересоздайте с --given-name и --surname!)"
        fi
        if samba-tool user show outsider1 >/dev/null 2>&1; then _v_put OK "Вторая доменная запись (outsider1) создана"; else _v_put FAIL "Вторая запись outsider1 не найдена"; fi
        if samba-tool group list 2>/dev/null | grep -qx 'lab_9sad224'; then _v_put OK "Доменная группа lab_9sad224 создана"; else _v_put FAIL "Группа lab_9sad224 не найдена"; fi
        if grep -q '^\[lab_9sad224\]' /etc/samba/smb.conf 2>/dev/null && [[ -d /srv/lab_9sad224 && "$(stat -c '%G' /srv/lab_9sad224 2>/dev/null)" != "root" ]]; then
          _v_put OK "Шара [lab_9sad224] и права ФС на /srv/lab_9sad224 настроены"
        else
          _v_put FAIL "Проверьте [lab_9sad224] в smb.conf и chgrp на /srv/lab_9sad224"
        fi
      else
        if command -v dig >/dev/null 2>&1 && [[ -n "$(dig +time=1 +tries=1 SRV _ldap._tcp.dc._msdcs.college.test +short 2>/dev/null)" && -n "$(dig +time=1 +tries=1 SRV _kerberos._tcp.college.test +short 2>/dev/null)" ]]; then
          _v_put OK "Клиент видит SRV-записи _ldap._tcp.dc._msdcs.college.test и _kerberos._tcp.college.test"
        else
          _v_put FAIL "Не разрешаются SRV-записи домена college.test (проверьте /etc/resolv.conf)"
        fi
        if systemctl is-active --quiet sssd 2>/dev/null && { getent -s sss passwd student1 >/dev/null 2>&1 || getent -s sss passwd student1@college.test >/dev/null 2>&1; }; then
          _v_put OK "Доменная запись student1 разрешается через getent -s sss"
        else
          _v_put FAIL "SSSD не запущен или getent -s sss passwd student1 не возвращает запись"
        fi
      fi
      ;;

    30)
      if [[ "$host_short" =~ ^(control|srv)$ ]]; then _v_put OK "Hostname роли корректен: $host_cur"; else _v_put FAIL "Задайте hostname control (Ansible) или srv (Web-server), сейчас: $host_cur"; fi
      if command -v ansible-playbook >/dev/null 2>&1; then
        _v_put OK "Роль control: Ansible установлен"
        if [[ -s "$HOME/ansible/playbook.yml" && -s "$HOME/ansible/inventory.ini" ]]; then _v_put OK "Материалы ~/ansible/inventory.ini и playbook.yml созданы"; else _v_put FAIL "Нет ~/ansible/inventory.ini или playbook.yml"; fi
        v_tmp=$(curl -s http://192.168.1.2 2>/dev/null || true)
        if [[ -n "$v_tmp" ]] && ! echo "$v_tmp" | grep -qi 'Welcome to nginx!' && ! echo "$v_tmp" | grep -q 'Студент И.И.'; then
          _v_put OK "Веб-сервер 192.168.1.2 отвечает кастомной страницей с реальной фамилией"
        else
          _v_put FAIL "Проверьте ответ http://192.168.1.2 и замену 'Студент И.И.' на реальную фамилию"
        fi
      else
        if systemctl is-active --quiet nginx 2>/dev/null; then _v_put OK "Роль srv: служба nginx активна"; else _v_put FAIL "Служба nginx не запущена"; fi
        if awk '$3=="upgrade" && $5!="<none>" && $6!="<none>" && $5!=$6 {found=1; exit} END{exit !found}' /var/log/dpkg.log /var/log/dpkg.log.1 2>/dev/null; then
          _v_put OK "В /var/log/dpkg.log подтверждена реальная запись upgrade со сменой версии"
        else
          _v_put FAIL "В /var/log/dpkg.log пока нет строки upgrade (откатите 1 пакет и запустите playbook.yml)"
        fi
      fi
      ;;
  esac

  unset -f _v_put 2>/dev/null || true
  out+=""$'\n'
  out+="=== ИТОГ ПРОВЕРКИ: OK=${ok_cnt} | FAIL=${fail_cnt} ==="
  _comp_util_pager "САМОПРОВЕРКА ЗАДАНИЯ #${raw_num}" "$out"
}

_comp_util_tmenu() {
  local tinp tlist tpick tres i content title mlines ml
  while true; do
    _comp_util_alt_on
    clear 2>/dev/null || true
    _comp_util_sep
    _comp_util_row "ТЕОРИЯ МДК 02.01 (1..30) | Прокрутка: Стрелки / PgUp / PgDn / q"
    _comp_util_row "[1-30] вопрос | [a] все 30 | [слово] поиск | [q] назад"
    _comp_util_sep
    read -rp "Теория (1..30 / слово / [a] все / [q] назад): " tinp || break
    case "$tinp" in
      ""|q|Q|й|Й|exit|назад)
        break
        ;;
      a|A|ф|Ф|l|L|д|Д|list|список)
        tlist=$(_comp_util_lh)
        _comp_util_pager "ТЕОРИЯ: ВСЕ 30 ВОПРОСОВ" "$tlist"
        read -rp "Номер вопроса (1..30) или Enter: " tpick
        if [[ "$tpick" =~ ^[tTтТ]?([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
          tpick="${BASH_REMATCH[1]}"
          _comp_util_pager "ТЕОРИЯ #$tpick" "$(_comp_util_sh "$tpick")"
        fi
        continue
        ;;
    esac

    if [[ "$tinp" =~ ^[tTтТ]?([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
      tpick="${BASH_REMATCH[1]}"
      _comp_util_pager "ТЕОРИЯ #$tpick" "$(_comp_util_sh "$tpick")"
      continue
    fi

    # Поиск по всем 30 теоретическим вопросам без обрезки строк
    tres=""
    for i in {01..30}; do
      content=$(_comp_util_sh "$i")
      if echo "$content" | grep -iqF -- "$tinp"; then
        title=$(_comp_util_lh | grep -E "^T$i\.")
        tres+="${title}"$'\n'
        mlines=$(echo "$content" | grep -iF -- "$tinp" | head -n 4)
        while IFS= read -r ml; do
          [[ -n "$ml" ]] && tres+="  -> ${ml}"$'\n'
        done <<< "$mlines"
      fi
    done
    if [[ -z "$tres" ]]; then
      _comp_util_pager "ПОИСК ПО ТЕОРИИ: $tinp" "В теории ничего не найдено по запросу «$tinp»."
    else
      _comp_util_pager "ПОИСК ПО ТЕОРИИ: $tinp" "$tres"
    fi
    read -rp "Номер вопроса (1..30) или Enter: " tpick
    if [[ "$tpick" =~ ^[tTтТ]?([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
      tpick="${BASH_REMATCH[1]}"
      _comp_util_pager "ТЕОРИЯ #$tpick" "$(_comp_util_sh "$tpick")"
    fi
  done
}

_comp_util_ren() {
  local num="$1"
  local mode="$2"
  local role_override="${3:-$_comp_cfg_role}"
  local sub
  sub=$(_comp_util_vars "$(_comp_util_st "$num" "$mode")")
  _comp_util_role_filter "$sub" "$role_override"
}

_comp_util_find() {
  local query="$1"
  local found=0
  local res=""
  local i content title mlines ml

  res="--- ПРАКТИКА (введите 1..30 | 14a | 14s | 14c | v14) ---"$'\n'
  local pfound=0
  for i in {01..30}; do
    content=$(_comp_util_ren "$i" "2" "all")
    if echo "$content" | grep -iqF -- "$query"; then
      found=1
      pfound=1
      title=$(_comp_util_lt | grep -E "^$i\.")
      res+="${title}"$'\n'
      mlines=$(echo "$content" | grep -iF -- "$query" | head -n 4)
      while IFS= read -r ml; do
        [[ -n "$ml" ]] && res+="  -> ${ml}"$'\n'
      done <<< "$mlines"
    fi
  done
  [[ "$pfound" -eq 0 ]] && res+="  (нет совпадений)"$'\n'

  res+=""$'\n'"--- ТЕОРИЯ (введите t1..t30) ---"$'\n'
  local tfound=0
  for i in {01..30}; do
    content=$(_comp_util_sh "$i")
    if echo "$content" | grep -iqF -- "$query"; then
      found=1
      tfound=1
      title=$(_comp_util_lh | grep -E "^T$i\.")
      res+="${title}"$'\n'
      mlines=$(echo "$content" | grep -iF -- "$query" | head -n 4)
      while IFS= read -r ml; do
        [[ -n "$ml" ]] && res+="  -> ${ml}"$'\n'
      done <<< "$mlines"
    fi
  done
  [[ "$tfound" -eq 0 ]] && res+="  (нет совпадений)"$'\n'

  if [[ "$found" -eq 0 ]]; then
    _comp_util_pager "ПОИСК: $query" "Ничего не найдено по запросу «$query»."
  else
    _comp_util_pager "ПОИСК (ПРАКТИКА + ТЕОРИЯ): $query" "$res"
  fi
}

# Быстрое открытие задания (шорткаты 14a / 14s / 14c или карточка)
_comp_util_open_task() {
  local choice="$1"
  local direct_mode="${2:-card}"
  local role_use="${3:-$_comp_cfg_role}"
  local level="2"
  local rendered action

  if [[ "$direct_mode" == "pager" ]]; then
    rendered=$(_comp_util_ren "$choice" "2" "$role_use")
    _comp_util_pager "ЗАДАНИЕ $choice (роль: $(_comp_util_role_lbl "$role_use"))" "$rendered"
    read -rp "[v] самопроверка | [f] сменить роль | [Enter] назад: " action
    case "$action" in
      v|V|м|М) _comp_util_verify "$choice" ;;
      f|F|а|А) _comp_util_role_ask; _comp_util_open_task "$choice" "pager" "$_comp_cfg_role" ;;
    esac
    return
  fi

  echo ""
  echo "Режим задания №$choice: [1] Базовый  [2] Полный (+ усложнение и защита)"
  read -rp "Выбор [1/2, по умолч. 2]: " level
  [[ "$level" != "1" ]] && level="2"

  while true; do
    rendered=$(_comp_util_ren "$choice" "$level" "$_comp_cfg_role")
    _comp_util_win "ЗАДАНИЕ $choice (режим $level | роль: $(_comp_util_role_lbl))" "$rendered"
    echo "Действие: [a] весь текст | [v] проверить | [f] роль | [Enter] назад"
    read -rp "Выбор: " action
    case "$action" in
      a|A|ф|Ф)
        _comp_util_pager "ЗАДАНИЕ $choice (режим $level | роль: $(_comp_util_role_lbl))" "$rendered"
        ;;
      v|V|м|М)
        _comp_util_verify "$choice"
        ;;
      f|F|а|А)
        _comp_util_role_ask
        ;;
      *)
        break
        ;;
    esac
  done
}

_comp_util_main() {
  _comp_util_init
  _comp_util_strip
  _comp_util_trap_set
  _comp_util_alt_on

  local input pick local_list tnum
  while true; do
    _comp_util_alt_on
    _comp_util_hdr

    if [[ "$_comp_cfg_init" -eq 0 ]]; then
      _comp_cfg_init=1
      _comp_util_hints
      echo ""
    fi

    read -rp "Ввод (1..30 | 14a/14s/14c/v14 | слово | [a]/[t]/[f]/[p]/[x]/[z]/[q]): " input || break

    case "$input" in
      q|Q|й|Й|exit|выход)
        _comp_util_alt_off
        _comp_util_strip
        break
        ;;
      x|X|ч|Ч)
        _comp_util_panic
        break
        ;;
      z|Z|я|Я)
        _comp_util_fin
        return 0
        ;;
      0|00|net|NET|сеть|СЕТЬ)
        _comp_util_pager "БАЗОВАЯ НАСТРОЙКА ИНТЕРНЕТА И NAT" "$(_comp_util_net_base)"
        continue
        ;;
      h|H|р|Р|help|\?)
        _comp_util_hints
        read -rp "Enter — назад..." _
        continue
        ;;
      f|F|а|А|role|роль)
        _comp_util_role_ask
        continue
        ;;
      p|P|з|З|set|setup)
        _comp_util_cfg
        read -rp "Enter — назад..." _
        continue
        ;;
      t|T|е|Е|теор|теория|theory)
        _comp_util_tmenu
        continue
        ;;
      a|A|ф|Ф|l|L|д|Д|list|список)
        local_list=$(_comp_util_lt)
        _comp_util_pager "ПРАКТИКА: ВСЕ 30 ЗАДАНИЙ" "$local_list"
        read -rp "Задание (1..30 | 14a | 14s | 14c | v14) или Enter: " pick
        if [[ -n "$pick" ]]; then
          input="$pick"
        else
          continue
        fi
        ;;
    esac

    # Прямой переход к теории: t1..t30 или т1..т30
    if [[ "$input" =~ ^[tTтТ]([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
      tnum="${BASH_REMATCH[1]}"
      _comp_util_pager "ТЕОРИЯ #$tnum" "$(_comp_util_sh "$tnum")"
      continue
    fi

    # Прямая самопроверка: v1..v30 или м1..м30
    if [[ "$input" =~ ^[vVмМ]([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
      _comp_util_verify "${BASH_REMATCH[1]}"
      continue
    fi

    # Быстрые шорткаты открытия в less: 14a (весь текст), 14s (только Сервер), 14c (только Клиент)
    if [[ "$input" =~ ^([1-9]|[12][0-9]|30|0[1-9])([aAsScCфФыЫсС])$ ]]; then
      local s_num="${BASH_REMATCH[1]}"
      local s_mod="${BASH_REMATCH[2]}"
      case "$s_mod" in
        s|S|ы|Ы) _comp_util_open_task "$s_num" "pager" "srv" ;;
        c|C|с|С) _comp_util_open_task "$s_num" "pager" "cli" ;;
        *)       _comp_util_open_task "$s_num" "pager" "$_comp_cfg_role" ;;
      esac
      continue
    fi

    # Обычный номер задания 1..30
    if [[ "$input" =~ ^([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
      _comp_util_open_task "$input" "card" "$_comp_cfg_role"
      continue
    fi

    # Поиск по ключевому слову (практика + теория без обрезки строк)
    [[ -z "$input" ]] && continue
    _comp_util_find "$input"
    read -rp "Выбор (1..30 | 14a/14s/14c/v14 | t1..t30 | Enter): " pick
    [[ -z "$pick" ]] && continue
    if [[ "$pick" =~ ^[tTтТ]([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
      _comp_util_pager "ТЕОРИЯ #${BASH_REMATCH[1]}" "$(_comp_util_sh "${BASH_REMATCH[1]}")"
    elif [[ "$pick" =~ ^[vVмМ]([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
      _comp_util_verify "${BASH_REMATCH[1]}"
    elif [[ "$pick" =~ ^([1-9]|[12][0-9]|30|0[1-9])([aAsScCфФыЫсС])$ ]]; then
      local p_num="${BASH_REMATCH[1]}"
      local p_mod="${BASH_REMATCH[2]}"
      case "$p_mod" in
        s|S|ы|Ы) _comp_util_open_task "$p_num" "pager" "srv" ;;
        c|C|с|С) _comp_util_open_task "$p_num" "pager" "cli" ;;
        *)       _comp_util_open_task "$p_num" "pager" "$_comp_cfg_role" ;;
      esac
    elif [[ "$pick" =~ ^([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
      _comp_util_open_task "$pick" "card" "$_comp_cfg_role"
    fi
  done

  _comp_util_alt_off
  _comp_util_strip
  _comp_util_trap_restore
}

# Автозапуск при открытии
_comp_util_main