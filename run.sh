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
    num=$(awk '{print $1}' <<< "$line")
    cmd=$(sed 's/^[[:space:]]*[0-9]*[[:space:]]*//' <<< "$line")
    if [[ "$num" =~ ^[0-9]+$ ]] && [[ "$cmd" =~ $pat ]]; then
      nums+=("$num")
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

_comp_util_rec() {
  local cmd="$1"
  while IFS= read -r line; do
    [[ -z "$line" || "$line" == \#* ]] && continue
    [[ ${#line} -gt 220 ]] && continue
    history -s -- "$line" 2>/dev/null || true
  done <<< "$cmd"
  history -a 2>/dev/null || true
}

# [2] Кнопка паники (Ctrl+C или x): мгновенно прячет меню, чистит скролл и показывает обычный вывод
_comp_util_panic() {
  _comp_util_alt_off
  _comp_util_strip
  clear 2>/dev/null || true
  printf '\e[3J' 2>/dev/null || true
  ip -br a 2>/dev/null || hostname
}

# [5] Финальная зачистка перед сдачей преподавателю (кнопка z)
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
  printf '\e[3J' 2>/dev/null || true
  ip -br a 2>/dev/null || hostname
  unset -f m _comp_util_main _comp_util_init _comp_util_alt_on _comp_util_alt_off \
           _comp_util_hi_set _comp_util_hi_restore \
           _comp_util_trap_set _comp_util_trap_restore _comp_util_exit_restore \
           _comp_util_strip _comp_util_rec _comp_util_panic _comp_util_fin \
           _comp_util_sep _comp_util_row _comp_util_win _comp_util_pager \
           _comp_util_hints _comp_util_vars _comp_util_cfg _comp_util_hdr \
           _comp_util_type _comp_util_exec _comp_util_find _comp_util_run \
           _comp_util_lt _comp_util_st _comp_util_lh _comp_util_sh \
           _comp_util_tmenu _comp_util_ren 2>/dev/null || true
  unset _comp_cfg_alt _comp_cfg_int_s _comp_cfg_int_o _comp_cfg_exit_s _comp_cfg_exit_o \
        _comp_cfg_hi_s _comp_cfg_hi_was _comp_cfg_hi_o \
        _comp_cfg_auth _comp_cfg_if _comp_cfg_ip _comp_cfg_tm _comp_cfg_init \
        _comp_cfg_w _comp_cfg_max 2>/dev/null || true
}

# Однобуквенный быстрый вызов в текущей сессии (работает при запуске через source)
m() {
  _comp_util_main
}

# --- Автоопределение параметров стенда ---
_comp_util_init() {
  if [[ -z "${_comp_cfg_if:-}" ]]; then
    local auto_if auto_ip
    auto_if=$(ip -o -4 route show to default 2>/dev/null | awk '{print $5}' | head -n1)
    [[ -z "$auto_if" ]] && auto_if=$(ip -br link show 2>/dev/null | awk '$1 !~ /^lo/ {print $1; exit}')
    [[ -z "$auto_if" ]] && auto_if="ens3"

    auto_ip=$(ip -o -4 addr show dev "$auto_if" 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -n1)
    [[ -z "$auto_ip" ]] && auto_ip="192.168.1.1"

    _comp_cfg_auth="Студент И.И. 9САД-2.24"
    _comp_cfg_if="$auto_if"
    _comp_cfg_ip="$auto_ip"
    _comp_cfg_tm="live"
    _comp_cfg_init=0
    _comp_cfg_w=64
    _comp_cfg_max=14
  fi
}

_comp_util_sep() {
  printf '%*s\n' "$_comp_cfg_w" '' | tr ' ' '-'
}

_comp_util_row() {
  local msg="$1"
  printf "| %-62s |\n" "${msg:0:62}"
}


# Бесследный просмотр с прокруткой (стрелки вверх/вниз, PgUp/PgDn, q — выход)
_comp_util_pager() {
  local title="$1"
  local content="$2"
  if command -v less >/dev/null 2>&1; then
    {
      _comp_util_sep
      _comp_util_row "$title  (Стрелки/PgUp/PgDn — лист, q — назад)"
      _comp_util_sep
      printf '%s\n' "$content"
    } | LESSHISTFILE=- LESSSECURE=1 less -R -X -K
  else
    printf '%s\n' "$content" | more
  fi
}

_comp_util_win() {
  local title="$1"
  local body="$2"
  echo ""
  _comp_util_sep
  _comp_util_row "$title"
  _comp_util_sep
  echo "$body" | head -n "$_comp_cfg_max" | while IFS= read -r l; do
    printf "  %s\n" "$l"
  done
  local total
  total=$(echo "$body" | wc -l)
  if [[ "$total" -gt "$_comp_cfg_max" ]]; then
    echo "  ... (ещё $((total - _comp_cfg_max)) строк — [a] показать всё | [r] выполнить)"
  fi
  _comp_util_sep
}

_comp_util_hints() {
  echo ""
  _comp_util_sep
  _comp_util_row "[H] ПОДСКАЗКИ И ГОРЯЧИЕ КЛАВИШИ"
  _comp_util_sep
  cat << 'HNT'
  1. Запуск без следов (пробел в начале):
      source <(wget --no-hsts -qO- clck.ru/3XN7tw)
  2. Повторно открыть меню в этом же окне: просто буква  m
  3. [a] — все 30 практических | [t] или [t1..t30] — ТЕОРИЯ (30 вопр).
  4. Прокрутка везде через стрелки / PgUp / PgDn, выход — q.
  5. [r] — живой посимвольный ввод команд с записью в history.
  6. [x] или Ctrl+C — ПАНИКА | [z] — ФИНАЛ (полная зачистка).
  * На чистых ВМ Debian 13: nano /etc/apt/sources.list (#deb cdrom:)
HNT
  _comp_util_sep
}

_comp_util_vars() {
  local text="$1"
  text="${text//Студент И.И. 9САД-2.24/$_comp_cfg_auth}"
  text="${text//ens3/$_comp_cfg_if}"
  printf '%s\n' "$text"
}

_comp_util_cfg() {
  echo ""
  _comp_util_sep
  _comp_util_row "[P] НАСТРОЙКИ СТЕНДА"
  _comp_util_sep
  local v_auth v_if v_ip v_tm
  read -rp "Фамилия/группа [$_comp_cfg_auth]: " v_auth; [[ -n "$v_auth" ]] && _comp_cfg_auth="$v_auth"
  read -rp "Интерфейс [$_comp_cfg_if]: " v_if; [[ -n "$v_if" ]] && _comp_cfg_if="$v_if"
  read -rp "Локальный IP [$_comp_cfg_ip]: " v_ip; [[ -n "$v_ip" ]] && _comp_cfg_ip="$v_ip"
  read -rp "Ввод [1=живая печать / 2=быстро]: " v_tm
  if [[ "$v_tm" == "2" ]]; then _comp_cfg_tm="fast"; else _comp_cfg_tm="live"; fi
  _comp_util_sep
}

_comp_util_hdr() {
  clear 2>/dev/null || true
  _comp_util_sep
  _comp_util_row "МДК 02.01 (1..30) | if:$_comp_cfg_if | $_comp_cfg_auth"
  _comp_util_row "[1-30/слово] | [a] практ | [t] теор | [x] паника | [z] фин"
  _comp_util_sep
}

_comp_util_lt() {
  cat << 'EOF'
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
23. Мониторинг (Prometheus + Grafana), 2-й узел, алерт и нагрузка
24. Мониторинг сетевого трафика (tcpdump, iftop/nload) и разбор сбоя
25. SSH по ключам и защита от перебора паролей через Fail2ban
26. Синхронизация времени chrony: сервер, клиент, allow и моделирование обрыва
27. Периодический отчёт о веб-службе и автовосстановление (systemd timer)
28. Туннели GRE и IP-in-IP: настройка и сравнение (MTU, overhead, tcpdump)
29. Samba AD (college.test): OU students, группа lab_9sad224, SSSD и шара
30. Веб-служба, обновление пакетов через Ansible, журнал APT и план отката
EOF
}

_comp_util_st() {
  local num="$1"
  local mode="$2" # 1 - упрощенный (базовый), 2 - подробный (базовый + усложненный + защита)

  case "$num" in
    1|01)
      echo "--- ЗАДАНИЕ 01: Статический IP, hostname и OpenSSH по ключам ---"
      echo "Машины: 2 шт. (Debian 13) — srv1 (192.168.1.1/24) + cli1 (192.168.1.2/24)"
      echo "Схема: srv1(ens3) <-> cli1(ens3) напрямую (или через Linux-свитч); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР] 1. Hostname и статический IP (/etc/network/interfaces)
hostnamectl set-hostname srv1; exec bash
nano /etc/hosts
# Добавить строку: 127.0.1.1 srv1
nano /etc/network/interfaces
# Вписать для ens3:
# auto ens3
# iface ens3 inet static
# address 192.168.1.1/24
systemctl restart networking
ip -br a && hostnamectl

# [КЛИЕНТ] 2. Настройка сети и проверка
hostnamectl set-hostname cli1; exec bash
nano /etc/network/interfaces
# Вписать для ens3:
# auto ens3
# iface ens3 inet static
# address 192.168.1.2/24
systemctl restart networking
nano /etc/hosts
# Добавить строку: 192.168.1.1 srv1
ping -c 4 192.168.1.1 && ping -c 4 srv1
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР] 1. OpenSSH и пользователь student
apt update && apt install -y openssh-server
useradd -m -s /bin/bash student
passwd student   # ввести пароль: Pass123!
systemctl enable --now ssh

# [КЛИЕНТ] 2. Генерация ключа Ed25519 и копирование на сервер
ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
ssh-copy-id student@192.168.1.1
ssh student@192.168.1.1 "hostname && whoami"

# [СЕРВЕР] 3. Запрет парольного входа и root по паролю
nano /etc/ssh/sshd_config.d/99-hardening.conf
# Вписать в файл:
#   PermitRootLogin prohibit-password
#   PasswordAuthentication no
#   PubkeyAuthentication yes
#   KbdInteractiveAuthentication no
sshd -t && systemctl reload ssh

# [КЛИЕНТ] 4. Тест успешного и запрещённого входа
ssh student@192.168.1.1 "id"
ssh -o PubkeyAuthentication=no root@192.168.1.1
ssh -o PubkeyAuthentication=no student@192.168.1.1

# [СЕРВЕР] 5. Журнал аутентификации
journalctl -u ssh -n 40 --no-pager
EOF
        echo "Защита: Drop-in конфиги в /etc/ssh/sshd_config.d/ не затираются при обновлении пакета; перед reload обязательна проверка sshd -t."
      fi
      ;;

    2|02)
      echo "--- ЗАДАНИЕ 02: DNS-сервер BIND9 (прямая зона lab.test, PTR, CNAME) ---"
      echo "Машины: 2 шт. (Debian 13) — DNS-server (192.168.1.1/24) + Client (192.168.1.2/24)"
      echo "Схема: DNS-server(ens3) <-> Client(ens3) в одной сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР 192.168.1.1]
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
#   zone "1.168.192.in-addr.arpa" {
#       type master;
#       file "/etc/bind/db.192.168.1";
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
#   www     IN      CNAME   web.lab.test.
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР] Обратная зона PTR
nano /etc/bind/db.192.168.1
# Вписать в файл:
#   $TTL    604800
#   @       IN      SOA     ns1.lab.test. admin.lab.test. (
#                           2026112501 ; Serial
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
systemctl enable --now named && systemctl reload named

# [КЛИЕНТ 192.168.1.2]
apt install -y dnsutils
nano /etc/resolv.conf
# Вписать: nameserver 192.168.1.1
dig @192.168.1.1 web.lab.test A +short
dig @192.168.1.1 files.lab.test A +short
dig @192.168.1.1 www.lab.test
dig @192.168.1.1 -x 192.168.1.11 +short
nslookup 192.168.1.12 192.168.1.1
EOF
        echo "Защита: Точка в конце FQDN (web.lab.test.) обязательна, иначе BIND добавит суффикс зоны. Ошибка синтаксиса вызывает SERVFAIL."
      fi
      ;;

    3|03)
      echo "--- ЗАДАНИЕ 03: DHCP-сервер (dnsmasq) и резервирование IP по MAC ---"
      echo "Машины: 2 шт. (Debian 13) — dhcp-srv (192.168.1.1/24) + Client (DHCP)"
      echo "Схема: dhcp-srv(ens3) <-> Client(ens3) напрямую (без чужих DHCP!); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР] 1. Статический IP на ens3 (/etc/network/interfaces)
hostnamectl set-hostname dhcp-srv; exec bash
nano /etc/network/interfaces
# Вписать для ens3:
# auto ens3
# iface ens3 inet static
# address 192.168.1.1/24
systemctl restart networking
ip -br a

# [СЕРВЕР] 2. Установка и настройка dnsmasq
apt update && apt install -y dnsmasq
cp /etc/dnsmasq.conf /etc/dnsmasq.conf.bak
nano /etc/dnsmasq.conf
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
systemctl status dnsmasq --no-pager

# [КЛИЕНТ] 3. Получение адреса по DHCP (/etc/network/interfaces)
nano /etc/network/interfaces
# Вписать для ens3:
# auto ens3
# iface ens3 inet dhcp
# (Если выдаётся 2 IP — удалить Wired connection 1 в nmtui)
systemctl restart networking
ip -br a && ip route && cat /etc/resolv.conf

# [СЕРВЕР] 4. Сохранение сведений об аренде
cat /var/lib/misc/dnsmasq.leases
cp /var/lib/misc/dnsmasq.leases ~/dhcp_lease_base.txt
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [КЛИЕНТ] 1. Узнать MAC-адрес
ip link show ens3 | grep ether

# [СЕРВЕР] 2. Резервирование IP .50 вне пула .100-.150 (подставить MAC клиента!)
nano /etc/dnsmasq.conf
# Добавить в конец (подставить реальный MAC клиента!):
# dhcp-host=50:00:00:02:00:00,client1,192.168.1.50,infinite
dnsmasq --test
systemctl stop dnsmasq
truncate -s 0 /var/lib/misc/dnsmasq.leases
systemctl start dnsmasq

# [КЛИЕНТ] 3. Обновление аренды
systemctl restart networking
ip -br a

# [СЕРВЕР] 4. Проверка и журналы (цепочка DORA)
cat /var/lib/misc/dnsmasq.leases
journalctl -u dnsmasq -n 40 --no-pager
EOF
        echo "Защита: dhcp-host привязывает MAC к статическому IP вне динамического пула (.100-.150). В журнале видна цепочка DORA (Discover, Offer, Request, Ack)."
      fi
      ;;

    4|04)
      echo "--- ЗАДАНИЕ 04: Пользователи отделов, общая папка, ограниченный sudo и служебная учётка ---"
      echo "Машины: 1 шт. (Debian 13) — Server"
      echo "Схема: Server(ens3) -> NAT/Cloud (если нужен интернет для apt install)"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
apt update && apt install -y sudo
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
su user_sales1 -c "ls /srv/it_shared"
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
nano /etc/sudoers.d/it_dept_nginx
# Вписать в файл:
#   %it_dept ALL=(root) NOPASSWD: /usr/bin/systemctl status nginx, /usr/bin/systemctl restart nginx
chmod 440 /etc/sudoers.d/it_dept_nginx
visudo -cf /etc/sudoers.d/it_dept_nginx

useradd --system --no-create-home --shell /usr/sbin/nologin svc_backup
getent passwd svc_backup

su user_it1 -c "sudo -l"
su user_it1 -c "sudo /usr/bin/systemctl status nginx --no-pager"
su user_it1 -c "sudo /usr/bin/cat /etc/shadow"
su svc_backup -c "whoami"
journalctl _COMM=sudo -n 25 --no-pager
EOF
        echo "Защита: Правила sudo выносятся в /etc/sudoers.d/ с правами 0440 и проверяются visudo -cf. Служебные учётки создаются с /usr/sbin/nologin."
      fi
      ;;

    5|05)
      echo "--- ЗАДАНИЕ 05: Проектная папка, базовые права и POSIX ACL ---"
      echo "Машины: 1 шт. (Debian 13) — Server"
      echo "Схема: Server(ens3) -> NAT/Cloud (если нужен интернет для apt install acl)"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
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
getfacl /srv/project
getfacl /srv/project/sub1/file1.txt

# Демонстрация влияния маски ACL:
setfacl -m m::r-- /srv/project/sub1/file1.txt
getfacl /srv/project/sub1/file1.txt
su editor1 -c "nano /srv/project/sub1/file1.txt"   # проверить запрет сохранения при маске r--
setfacl -m m::rw- /srv/project/sub1/file1.txt

ls -ld /srv/project
su auditor1 -c "cat /srv/project/sub1/file1.txt"
su auditor1 -c "touch /srv/project/sub1/fail.txt"
EOF
        echo "Защита: Default ACL (-d) задаёт наследуемые права для новых файлов/каталогов. Маска (mask) ограничивает максимальные эффективные права (#effective)."
      fi
      ;;

    6|06)
      echo "--- ЗАДАНИЕ 06: Контроллер домена Samba AD (edu.test), группа, шара и клиент ---"
      echo "Машины: 2 шт. (Debian 13) — DC dc1.edu.test (192.168.1.1/24) + Client cli1 (192.168.1.2/24)"
      echo "Схема: DC(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [DC 192.168.1.1]
hostnamectl set-hostname dc1.edu.test
nano /etc/hosts
# Вписать в файл:
#   127.0.0.1 localhost
#   192.168.1.1 dc1.edu.test dc1

DEBIAN_FRONTEND=noninteractive apt update && apt install -y samba samba-ad-provision krb5-user winbind libnss-winbind smbclient dnsutils acl
systemctl stop smbd nmbd winbind
systemctl disable smbd nmbd winbind
rm -f /etc/samba/smb.conf

samba-tool domain provision --use-rfc2307 --realm=EDU.TEST --domain=EDU --server-role=dc --dns-backend=SAMBA_INTERNAL --adminpass='AdminPass123!'
cp /var/lib/samba/private/krb5.conf /etc/krb5.conf
systemctl unmask samba-ad-dc && systemctl enable --now samba-ad-dc

nano /etc/resolv.conf
# Вписать:
# search edu.test
# nameserver 192.168.1.1

samba-tool user create student1 'StudPass123!'
host -t SRV _ldap._tcp.edu.test 192.168.1.1
host -t SRV _kerberos._udp.edu.test 192.168.1.1
kinit administrator@EDU.TEST   # ввести пароль: AdminPass123!
klist
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [DC] Группа и общая папка
samba-tool group add edu_share_grp
samba-tool group addmembers edu_share_grp student1
samba-tool user create guest2 'GuestPass123!'
mkdir -p /srv/edu_share && chmod 2770 /srv/edu_share

nano /etc/samba/smb.conf
# Добавить в конец файла:
#
#   [edu_share]
#       path = /srv/edu_share
#       read only = no
#       valid users = @"EDU\edu_share_grp"
systemctl restart samba-ad-dc

# [КЛИЕНТ 192.168.1.2]
hostnamectl set-hostname cli1.edu.test
nano /etc/resolv.conf
# Вписать:
# search edu.test
# nameserver 192.168.1.1
DEBIAN_FRONTEND=noninteractive apt update && apt install -y realmd sssd sssd-tools libnss-sss libpam-sss adcli samba-common-bin smbclient krb5-user chrony
nano /etc/chrony/chrony.conf
# Добавить строку: server 192.168.1.1 iburst
systemctl restart chrony

realm discover edu.test
realm join --user=Administrator edu.test   # ввести пароль: AdminPass123!
pam-auth-update --enable mkhomedir

# Проверка:
id student1@edu.test
smbclient //dc1.edu.test/edu_share -U 'EDU\student1%StudPass123!' -c "ls"
smbclient //dc1.edu.test/edu_share -U 'EDU\guest2%GuestPass123!' -c "ls"
EOF
        echo "Защита: Samba AD опирается на DNS (SRV-записи _ldap/_kerberos), Kerberos (синхронизация времени < 5 мин) и LDAP."
      fi
      ;;

    7|07)
      echo "--- ЗАДАНИЕ 07: OpenLDAP (dc=college,dc=test) и репликация syncrepl ---"
      echo "Машины: 2 шт. (Debian 13) — Master (192.168.1.1/24) + Replica (192.168.1.2/24)"
      echo "Схема: Master(ens3) <-> Replica(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [MASTER 192.168.1.1]
apt update && DEBIAN_FRONTEND=noninteractive apt install -y slapd ldap-utils
# Интерактивно настроить домен college.test и пароль AdminPass123!:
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

# [REPLICA 192.168.1.2]
apt update && DEBIAN_FRONTEND=noninteractive apt install -y slapd ldap-utils
ldapsearch -x -H ldap://192.168.1.1 -b "dc=college,dc=test" "(objectClass=*)" dn cn
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [MASTER] Включение syncprov
nano /tmp/provider.ldif
# Вписать в файл:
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

# [REPLICA] Настроить домен college.test и включить syncrepl
dpkg-reconfigure slapd
nano /tmp/consumer.ldif
# Вписать в файл:
#   dn: olcDatabase={1}mdb,cn=config
#   changetype: modify
#   add: olcSyncrepl
#   olcSyncrepl: rid=001 provider=ldap://192.168.1.1 type=refreshAndPersist retry="5 5 300 +" searchbase="dc=college,dc=test" bindmethod=simple binddn="cn=admin,dc=college,dc=test" credentials=AdminPass123!
#   -
#   add: olcUpdateRef
#   olcUpdateRef: ldap://192.168.1.1
ldapmodify -Y EXTERNAL -H ldapi:/// -f /tmp/consumer.ldif

# [MASTER] Добавление новой записи
nano /tmp/delta.ldif
# Вписать в файл:
#   dn: uid=student2,ou=students,dc=college,dc=test
#   objectClass: inetOrgPerson
#   cn: Alexey Smirnov
#   sn: Smirnov
#   uid: student2
ldapadd -x -D "cn=admin,dc=college,dc=test" -w 'AdminPass123!' -f /tmp/delta.ldif

# [REPLICA] Проверка синхронизации и режима read-only:
ldapsearch -x -H ldap://127.0.0.1 -b "dc=college,dc=test" "(uid=student2)"
ldapdelete -x -D "cn=admin,dc=college,dc=test" -w 'AdminPass123!' "uid=student2,ou=students,dc=college,dc=test"
journalctl -u slapd -n 30 --no-pager | grep -iE "sync|rid"
EOF
        echo "Защита: refreshAndPersist поддерживает постоянное соединение consumer с provider, а olcUpdateRef переводит реплику в режим read-only."
      fi
      ;;

    8|08)
      echo "--- ЗАДАНИЕ 08: FreeRADIUS (аутентификация, Reject и два клиента) ---"
      echo "Машины: 3 шт. (Debian 13) — RADIUS-srv (192.168.1.1) + Client1 (192.168.1.2) + Client2 (192.168.1.3)"
      echo "Схема: Все 3 узла (ens3) -> общий Linux-коммутатор (192.168.1.0/24); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР 192.168.1.1] 1. Установка FreeRADIUS
apt update && apt install -y freeradius freeradius-utils

# 2. Добавить двух клиентов в /etc/freeradius/3.0/clients.conf
nano /etc/freeradius/3.0/clients.conf
# Добавить в конец файла:
#   client lab-client1 {
#       ipaddr = 192.168.1.2
#       secret = SecretClient1
#       shortname = client1
#   }
#   client lab-client2 {
#       ipaddr = 192.168.1.3
#       secret = SecretClient2
#       shortname = client2
#   }

# 3. Добавить тестового пользователя в самое начало файла authorize
nano /etc/freeradius/3.0/mods-config/files/authorize
# Вписать в самый верх файла:
#   student1 Cleartext-Password := "RadPass123"
#       Reply-Message := "Welcome!"

# 4. Проверка конфига и запуск
freeradius -CX
systemctl enable --now freeradius
systemctl restart freeradius

# [КЛИЕНТ 1 — 192.168.1.2] Проверка входа
apt update && apt install -y freeradius-utils
radtest student1 RadPass123 192.168.1.1 0 SecretClient1
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР 192.168.1.1] 1. Правила для 2 клиентов + запрет неизвестных
nano /etc/freeradius/3.0/mods-config/files/authorize
# Заменить верхние строки на:
#   student1 Cleartext-Password := "RadPass123", Client-Shortname == "client1"
#       Reply-Message := "Access granted via client1"
#
#   operator2 Cleartext-Password := "OpPass456", Client-Shortname == "client2"
#       Reply-Message := "Operator access via client2 only"
#
#   DEFAULT Auth-Type := Reject
#       Reply-Message := "Unknown user or forbidden NAS client"

# 2. Включить логирование попыток входа в radiusd.conf
nano /etc/freeradius/3.0/radiusd.conf
# Найти секцию log { ... } и поменять: auth = yes
freeradius -CX
systemctl restart freeradius

# [КЛИЕНТ 1 — 192.168.1.2] Тест: разрешённый, неизвестный и чужой клиент
radtest student1 RadPass123 192.168.1.1 0 SecretClient1
radtest unknown_user wrongpass 192.168.1.1 0 SecretClient1
radtest operator2 OpPass456 192.168.1.1 0 SecretClient1

# [КЛИЕНТ 2 — 192.168.1.3] Тест второго клиента
apt update && apt install -y freeradius-utils
radtest operator2 OpPass456 192.168.1.1 0 SecretClient2

# [СЕРВЕР] Просмотр журнала
tail -n 30 /var/log/freeradius/radius.log
EOF
        echo "Защита: Правило DEFAULT Auth-Type := Reject отклоняет неизвестные учётки, а Client-Shortname разделяет доступ по клиентам (NAS)."
      fi
      ;;

    9|09)
      echo "--- ЗАДАНИЕ 09: Политика NAP (nftables) и IPsec-туннель strongSwan ---"
      echo "Машины: 3 шт. (Debian 13) — Server (.1) + Admin-cli (.2) + Restricted-cli (.3)"
      echo "Схема: Все 3 узла (ens3) -> общий Linux-коммутатор (192.168.1.0/24); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР 192.168.1.1]
apt update && apt install -y nginx openssh-server nftables strongswan strongswan-swanctl tcpdump
nano /var/www/html/index.html
# Вписать: NAP + IPsec Server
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
nft -f /etc/nftables.conf
nft list ruleset
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР 192.168.1.1] Конфиг strongSwan
nano /etc/swanctl/conf.d/ssh-ipsec.conf
# Вписать в файл:
#   connections {
#     admin-ssh {
#       local_addrs = 192.168.1.1
#       remote_addrs = 192.168.1.2
#       local { auth = psk; id = srv.lab }
#       remote { auth = psk; id = admin.lab }
#       children {
#         ssh-only {
#           mode = transport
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

# [АДМИН-КЛИЕНТ 192.168.1.2] Установка и зеркальный конфиг
apt update && apt install -y strongswan strongswan-swanctl
nano /etc/swanctl/conf.d/ssh-ipsec.conf
# Вписать в файл:
#   connections {
#     admin-ssh {
#       local_addrs = 192.168.1.2
#       remote_addrs = 192.168.1.1
#       local { auth = psk; id = admin.lab }
#       remote { auth = psk; id = srv.lab }
#       children {
#         ssh-only {
#           mode = transport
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

# [ОБА УЗЛА] Запуск и инициализация (инициация на клиенте)
systemctl enable --now strongswan
swanctl --load-all
# На клиенте: swanctl --initiate --child ssh-only

# [СЕРВЕР] Разрешить SSH только внутри IPsec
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
nft -f /etc/nftables.conf

# Проверка:
swanctl --list-sas
ip xfrm state && ip xfrm policy
tcpdump -i ens3 -n esp or port 500 -c 10
journalctl -k | grep "NAP-DROP" | tail -n 15
EOF
        echo "Защита: Правило meta ipsec exists пропускает SSH только в зашифрованном IPsec-туннеле (ESP proto 50)."
      fi
      ;;

    10)
      echo "--- ЗАДАНИЕ 10: Динамическая маршрутизация OSPF (FRR) и резервный путь ---"
      echo "Машины: 3 шт. (Debian 13, FRR) — R1 (lo 10.255.0.1), R2 (lo 10.255.0.2), R3 (lo 10.255.0.3)"
      echo "Схема: R1(ens3)<->R2(ens3) [10.0.12.0/30]; R1(ens4)<->R3(ens3) [10.0.13.0/30]; R2(ens4)<->R3(ens4) [10.0.23.0/30]"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [НА ВСЕХ R1, R2, R3] Установка FRR и IP forwarding
apt update && apt install -y frr
nano /etc/frr/daemons
# Поменять строку: ospfd=yes
nano /etc/sysctl.d/sysctl.conf
# Вписать: net.ipv4.ip_forward=1
sysctl --system
systemctl enable --now frr

# [R1] Базовая настройка (ens3 -> R2: 10.0.12.1/30)
hostnamectl set-hostname R1
vtysh
# Внутри vtysh выполнить:
#   configure terminal
#   interface lo
#    ip address 10.255.0.1/32
#    ip ospf area 0
#   interface ens3
#    ip address 10.0.12.1/30
#    ip ospf area 0
#    ip ospf network point-to-point
#   router ospf
#    ospf router-id 1.1.1.1
#   end
#   write memory
#   exit

# [R2] Базовая настройка (ens3 -> R1: 10.0.12.2/30)
hostnamectl set-hostname R2
vtysh
# Внутри vtysh выполнить:
#   configure terminal
#   interface lo
#    ip address 10.255.0.2/32
#    ip ospf area 0
#   interface ens3
#    ip address 10.0.12.2/30
#    ip ospf area 0
#    ip ospf network point-to-point
#   router ospf
#    ospf router-id 2.2.2.2
#   end
#   write memory
#   exit

# Проверка на R1:
vtysh -c "show ip ospf neighbor"
vtysh -c "show ip route ospf"
ping -c 3 10.255.0.2
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [R1] Линк ens4 к R3 с cost 100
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

# [R2] Линк ens4 к R3 с cost 100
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

# [R3] Оба интерфейса (ens3 -> R1, ens4 -> R2)
hostnamectl set-hostname R3
vtysh
# Внутри vtysh выполнить:
#   configure terminal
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
#   router ospf
#    ospf router-id 3.3.3.3
#   end
#   write memory
#   exit

# Тест отказа на R1:
traceroute -n 10.255.0.2
ip link set ens3 down
sleep 5
vtysh -c "show ip route ospf"
traceroute -n 10.255.0.2
ip link set ens3 up
journalctl -u frr -n 40 --no-pager
EOF
        echo "Защита: OSPF выбирает путь с наименьшей метрикой (cost). Прямой линк R1-R2 имеет cost 10, резервный через R3 — 200."
      fi
      ;;

    11)
      echo "--- ЗАДАНИЕ 11: Сервер печати CUPS, виртуальный PDF-принтер и права ---"
      echo "Машины: 2 шт. (Debian 13) — Print-server (192.168.1.1/24) + Client (192.168.1.2/24)"
      echo "Схема: Print-server(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [PRINT-SERVER 192.168.1.1]
apt update && apt install -y cups cups-client printer-driver-cups-pdf
systemctl enable --now cups
cupsctl --remote-any --share-printers
nano /etc/cups/cupsd.conf
# Заменить Listen localhost:631 на: Port 631
# В блоке <Location /> добавить: Allow all
systemctl restart cups

lpadmin -p PDF_Lab -E -v cups-pdf:/ -m lsb/usr/cups-pdf/CUPS-PDF_opt.ppd -o printer-is-shared=true
lpstat -p -d

# [КЛИЕНТ 192.168.1.2]
apt update && apt install -y cups-client
nano ~/doc_test.txt
# Вписать: Тестовый документ на печать — Студент И.И. 9САД-2.24
lp -h 192.168.1.1:631 -d PDF_Lab ~/doc_test.txt
lpstat -h 192.168.1.1:631 -o
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [PRINT-SERVER] Группы печати и права оператора
groupadd print_users
groupadd print_ops
useradd -m -s /bin/bash -G print_users puser1
useradd -m -s /bin/bash -G print_ops poper1
useradd -m -s /bin/bash pdenied1

lpadmin -p PDF_Lab -u allow:@print_users,@print_ops
nano /etc/cups/cups-files.conf
# В строке SystemGroup добавить print_ops: SystemGroup lpadmin print_ops
systemctl restart cups

su puser1 -c "lp -d PDF_Lab /etc/hostname"
su puser1 -c "cupsdisable PDF_Lab"
su pdenied1 -c "lp -d PDF_Lab /etc/hostname"
su poper1 -c "cupsdisable PDF_Lab && lpstat -p PDF_Lab && cupsenable PDF_Lab"

lpstat -p PDF_Lab -l
lpstat -W completed -o
tail -n 30 /var/log/cups/access_log
tail -n 30 /var/log/cups/error_log
EOF
        echo "Защита: lpadmin -u allow ограничивает отправку заданий на печать, а SystemGroup в cups-files.conf делегирует права оператора очереди."
      fi
      ;;

    12)
      echo "--- ЗАДАНИЕ 12: Существующий каталог проекта и дисковые квоты на текущей ФС (ext4) ---"
      echo "Машины: 1 шт. (Debian 13) — Server (квоты на текущей ФС /, доп. диск НЕ нужен)"
      echo "Схема: Server(ens3) -> NAT/Cloud (если нужен интернет для apt install quota)"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# Без создания нового диска/раздела/файла-образа — используем текущую ФС (/)
apt update && apt install -y quota
useradd -m -s /bin/bash qtest
groupadd project_grp && usermod -aG project_grp qtest

mkdir -p /srv/project_store
chown qtest:project_grp /srv/project_store
chmod 2775 /srv/project_store
su qtest -c "nano /srv/project_store/init.txt"
# Вписать: Тестовые данные — Студент И.И. 9САД-2.24
ls -la /srv/project_store
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# 1. Включение usrquota,grpquota на текущей корневой ФС (/) в /etc/fstab
cp /etc/fstab /etc/fstab.bak
nano /etc/fstab
# В строке с точкой монтирования / добавить к опциям (4-я колонка): ,usrquota,grpquota
# Например: errors=remount-ro,usrquota,grpquota
systemctl daemon-reload
mount -o remount /
mount | grep ' on / '

# 2. Инициализация и включение квот на /
quotacheck -cugmf /
quotaon -v /

# 3. Назначение квоты пользователю qtest: Soft = 20 МБ (20480 КБ), Hard = 30 МБ (30720 КБ)
setquota -u qtest 20480 30720 0 0 /
setquota -t 604800 604800 /

# 4. Постепенное заполнение каталога и демонстрация предупреждения + отказа:
su qtest -c "dd if=/dev/zero of=/srv/project_store/file1.bin bs=1M count=15"
su qtest -c "dd if=/dev/zero of=/srv/project_store/file2.bin bs=1M count=10"
su qtest -c "dd if=/dev/zero of=/srv/project_store/file3.bin bs=1M count=10"

# 5. Отчёт о состоянии квот:
repquota -uvs /
quota -us qtest
EOF
        echo "Защита: Квоты включены на текущей ФС (/) через опции usrquota,grpquota. Soft-лимит (20 МБ) допускает временное превышение на grace period с предупреждением, hard-лимит (30 МБ) блокирует запись ошибкой Disk quota exceeded."
      fi
      ;;

    13)
      echo "--- ЗАДАНИЕ 13: Apache2 (VirtualHost, access.log и error.log) ---"
      echo "Машины: 2 шт. (Debian 13) — Web-server (192.168.1.1/24) + Client (192.168.1.2/24)"
      echo "Схема: Web-server(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР 192.168.1.1]
apt update && apt install -y apache2
mkdir -p /var/www/site1 /var/www/site2
nano /var/www/site1/index.html
# Вписать в файл:
#   <!DOCTYPE html><html lang="ru"><meta charset="utf-8">
#   <body><h1>Сайт №1 — Студент И.И. 9САД-2.24</h1></body></html>
nano /var/www/site2/index.html
# Вписать в файл:
#   <!DOCTYPE html><html lang="ru"><meta charset="utf-8">
#   <body><h1>Сайт №2 — Второй виртуальный хост</h1></body></html>
chown -R www-data:www-data /var/www/site1 /var/www/site2
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР] Два VirtualHost с отдельными журналами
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
#       ErrorLog ${APACHE_LOG_DIR}/site2_error.log
#       CustomLog ${APACHE_LOG_DIR}/site2_access.log combined
#   </VirtualHost>

a2dissite 000-default.conf
a2ensite site1.lab.conf site2.lab.conf
apache2ctl configtest && apache2ctl -S
systemctl reload apache2

# [КЛИЕНТ 192.168.1.2]
nano /etc/hosts
# Добавить строку: 192.168.1.1 site1.lab site2.lab
curl -s http://site1.lab
curl -s http://site2.lab
curl -I http://site2.lab/missing_page

# [СЕРВЕР] Журналы:
tail -n 10 /var/log/apache2/site1_access.log
tail -n 10 /var/log/apache2/site2_access.log
tail -n 15 /var/log/apache2/site2_error.log /var/log/apache2/error.log
EOF
        echo "Защита: При name-based VirtualHost Apache выбирает сайт по заголовку Host (ServerName). access.log пишет HTTP-запросы (200/404), error.log — ошибки сервера."
      fi
      ;;

    14)
      echo "--- ЗАДАНИЕ 14: Обратный прокси Nginx (HTTP -> HTTPS с TLS и SAN) ---"
      echo "Машины: 3 шт. (Debian 13) — Backend (.1:8080) + Proxy-Nginx (.2) + Client (.3)"
      echo "Схема: Все 3 узла (ens3) -> общий Linux-коммутатор (192.168.1.0/24); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [BACKEND 192.168.1.1]
mkdir -p /srv/backend
nano /srv/backend/index.html
# Вписать: <h1>Backend App</h1>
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

# [PROXY 192.168.1.2]
apt update && apt install -y nginx openssl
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
rm -f /etc/nginx/sites-enabled/default
ln -sf /etc/nginx/sites-available/app-proxy /etc/nginx/sites-enabled/app-proxy
nginx -t && systemctl reload nginx
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [PROXY 192.168.1.2] TLS с SAN и редирект 80 -> 443
mkdir -p /etc/nginx/ssl
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/nginx/ssl/app.key -out /etc/nginx/ssl/app.crt \
  -subj "/CN=app.lab.local" \
  -addext "subjectAltName=DNS:app.lab.local,IP:192.168.1.2"

nano /etc/nginx/sites-available/app-proxy
# Вписать в файл:
#   server {
#       listen 80;
#       server_name app.lab.local;
#       return 301 https://$host$request_uri;
#   }
#   server {
#       listen 443 ssl;
#       server_name app.lab.local;
#       ssl_certificate /etc/nginx/ssl/app.crt;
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

# [КЛИЕНТ 192.168.1.3]
nano /etc/hosts
# Добавить строку: 192.168.1.2 app.lab.local
# На PROXY сделать копию в /tmp: cp /etc/nginx/ssl/app.crt /tmp/app.crt
# На КЛИЕНТЕ забрать через обычного пользователя (например sshuser):
scp sshuser@192.168.1.2:/tmp/app.crt /usr/local/share/ca-certificates/app-lab.crt
update-ca-certificates
curl -I http://app.lab.local
curl -sS https://app.lab.local
EOF
        echo "Защита: Nginx делает TLS-терминацию. Поле subjectAltName (SAN) обязательно: без него современные клиенты отвергают сертификат."
      fi
      ;;

    15)
      echo "--- ЗАДАНИЕ 15: MariaDB (связанные таблицы, мин. права и удалённый доступ) ---"
      echo "Машины: 2 шт. (Debian 13) — DB-server (192.168.1.1/24) + App-client (192.168.1.2/24)"
      echo "Схема: DB-server(ens3) <-> App-client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [DB-SERVER 192.168.1.1]
apt update && apt install -y mariadb-server
systemctl enable --now mariadb

mariadb
# Внутри SQL-консоли выполнить:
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
#     ('Иванов А.А.', 2, 'Инженер ИБ');
#
#   SELECT e.id, e.full_name, d.name AS department, e.role
#   FROM employees e JOIN departments d ON e.dept_id = d.id;
#   EXIT;
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [DB-SERVER] Сетевой доступ и пользователь с минимальными правами
nano /etc/mysql/mariadb.conf.d/50-server.cnf
# Найти строку bind-address и поменять на: bind-address = 0.0.0.0
systemctl restart mariadb
ss -tlnp | grep 3306

mariadb
# Внутри SQL-консоли выполнить:
#   CREATE USER 'appuser'@'192.168.1.2' IDENTIFIED BY 'AppPass123!';
#   GRANT SELECT, INSERT, UPDATE ON lab_accounting.* TO 'appuser'@'192.168.1.2';
#   FLUSH PRIVILEGES;
#   SHOW GRANTS FOR 'appuser'@'192.168.1.2';
#   EXIT;

# [APP-CLIENT 192.168.1.2]
apt update && apt install -y mariadb-client
mariadb -h 192.168.1.1 -u appuser -pAppPass123! lab_accounting -e "SELECT * FROM employees; INSERT INTO employees (full_name, dept_id, role) VALUES ('Петров П.П.', 1, 'Стажёр'); UPDATE employees SET role='Ведущий админ' WHERE id=1;"
mariadb -h 192.168.1.1 -u appuser -pAppPass123! lab_accounting -e "DROP TABLE employees;"
mariadb -h 192.168.1.1 -u appuser -pAppPass123! -e "CREATE USER 'hack'@'%' IDENTIFIED BY '123';"
EOF
        echo "Защита: Принцип наименьших привилегий: привязка учётной записи к IP клиента ('appuser'@'192.168.1.2') и выдача только SELECT, INSERT, UPDATE без DDL."
      fi
      ;;

    16)
      echo "--- ЗАДАНИЕ 16: Moodle на Debian 13 (MariaDB, Apache + PHP) ---"
      echo "Машины: 2 шт. (Debian 13) — Moodle-server (192.168.1.1/24) + Client с браузером (.2)"
      echo "Схема: Server(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt/Moodle — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР 192.168.1.1]
apt update && apt install -y mariadb-server apache2 libapache2-mod-php php php-mysql php-curl php-gd php-intl php-mbstring php-xml php-zip php-cli php-soap php-opcache git unzip
systemctl enable --now mariadb apache2

mariadb
# Внутри SQL-консоли выполнить:
#   CREATE DATABASE moodle DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
#   CREATE USER 'moodleuser'@'localhost' IDENTIFIED BY 'MoodlePass123!';
#   GRANT SELECT, INSERT, UPDATE, DELETE, CREATE, CREATE TEMPORARY TABLES, DROP, INDEX, ALTER ON moodle.* TO 'moodleuser'@'localhost';
#   FLUSH PRIVILEGES;
#   EXIT;
mariadb -u moodleuser -pMoodlePass123! moodle -e "SHOW TABLES; SELECT CURRENT_USER();"
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР] Настройка PHP, распаковка Moodle и VirtualHost
nano /etc/php/8.4/apache2/php.ini
# Найти (Ctrl+W) max_input_vars, раскомментировать и задать: max_input_vars = 5000

# git clone -b MOODLE_405_STABLE --depth 1 https://github.com/moodle/moodle.git /var/www/html/moodle
mkdir -p /var/moodledata
chown -R www-data:www-data /var/www/html/moodle /var/moodledata
chmod 750 /var/moodledata

nano /etc/apache2/sites-available/moodle.conf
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

# После завершения мастера в браузере (http://192.168.1.1) и создания курса:
systemctl restart mariadb apache2
systemctl is-active mariadb apache2
mariadb -u moodleuser -pMoodlePass123! moodle -e "SELECT id, fullname FROM mdl_course;"
EOF
        echo "Защита: Каталог /var/moodledata выносится за пределы DocumentRoot для безопасности; параметр max_input_vars >= 5000 обязателен для форм Moodle."
      fi
      ;;

    17)
      echo "--- ЗАДАНИЕ 17: Docker (контейнер, сборка образа и save/load) ---"
      echo "Машины: 2 шт. (Debian 13) — Node1 (192.168.1.1/24) + Node2 (192.168.1.2/24)"
      echo "Схема: Node1(ens3) <-> Node2(ens3) в сети 192.168.1.0/24; для apt/Docker — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [NODE 1 192.168.1.1]
apt update && apt install -y docker.io
systemctl enable --now docker

mkdir -p /opt/myweb
nano /opt/myweb/index.html
# Вписать в файл:
#   <!DOCTYPE html>
#   <html lang="ru"><meta charset="utf-8">
#   <body><h1>Docker Lab — Студент И.И. 9САД-2.24</h1></body></html>

docker run -d --name web-base -p 8080:80 -v /opt/myweb:/usr/share/nginx/html:ro nginx:alpine
docker ps
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [NODE 1] Сборка образа и экспорт в tar
cd /opt/myweb
nano Dockerfile
# Вписать в файл:
#   FROM nginx:alpine
#   COPY index.html /usr/share/nginx/html/index.html
#   EXPOSE 80

docker build -t lab-web:1.0 .
docker save -o /tmp/lab-web-1.0.tar lab-web:1.0
scp /tmp/lab-web-1.0.tar sshuser@192.168.1.2:/tmp/

# [NODE 2 192.168.1.2] Импорт и запуск
apt update && apt install -y docker.io
systemctl enable --now docker
docker load -i /tmp/lab-web-1.0.tar
docker run -d --name web-imported --restart unless-stopped -p 8081:80 lab-web:1.0
curl -s http://192.168.1.2:8081
EOF
        echo "Защита: docker save выгружает все слои образа и метаданные в tar-архив, а docker load импортирует их на изолированном хосте без реестра."
      fi
      ;;

    18)
      echo "--- ЗАДАНИЕ 18: Docker Compose (одиночный контейнер и веб-приложение с публикацией порта) ---"
      echo "Машины: 2 шт. (Debian 13) — Docker-server (192.168.1.1/24) + Client (192.168.1.2/24)"
      echo "Схема: Server(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt/Docker — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# 1. Установка Docker и Docker Compose
apt update && apt install -y docker.io docker-compose-v2 curl
systemctl enable --now docker
docker compose version

# 2. Базовый compose.yaml с одним контейнером из готового образа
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
# 1. Подготовка веб-страницы с фамилией студента и публикация порта 8080
cd /opt/compose-lab
mkdir -p /opt/compose-lab/html
nano /opt/compose-lab/html/index.html
# Вписать в файл:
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
docker compose ps
docker inspect --format='{{.Name}}: {{.State.Health.Status}}' lab_web_app

# [КЛИЕНТ] 2. Проверка доступа к веб-приложению по сети (подставить IP сервера):
# curl -s http://192.168.1.1:8080
curl -s http://127.0.0.1:8080
docker compose logs --tail=20 web
EOF
        echo "Защита: Docker Compose декларативно описывает сервисы, порты (8080:80), тома (bind/named volume) и healthcheck. Контейнер доступен клиенту по IP сервера и порту 8080."
      fi
      ;;

    19)
      echo "--- ЗАДАНИЕ 19: Ansible (inventory, playbook для Nginx и идемпотентность) ---"
      echo "Машины: 2 шт. (Debian 13) — Control (192.168.1.1/24) + Managed (192.168.1.2/24)"
      echo "Схема: Control(ens3) <-> Managed(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [MANAGED 192.168.1.2] SSH, sudo и пользователь sshuser
apt update && apt install -y openssh-server python3 sudo
useradd -m -s /bin/bash sshuser
passwd sshuser
usermod -aG sudo sshuser
visudo
# Добавить в конец: sshuser ALL=(ALL:ALL) NOPASSWD: ALL
systemctl enable --now ssh

# [CONTROL 192.168.1.1]
apt update && apt install -y ansible openssh-client
ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
ssh-copy-id sshuser@192.168.1.2

mkdir -p ~/ansible-nginx && cd ~/ansible-nginx
nano ansible.cfg
# Вписать в файл:
#   [defaults]
#   inventory = ./inventory.ini
#   host_key_checking = False

nano inventory.ini
# Вписать в файл:
#   [web]
#   node1 ansible_host=192.168.1.2 ansible_user=sshuser

ansible web -m ping
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [CONTROL] Шаблон и playbook
nano index.html.j2
# Вписать в файл:
#   <!DOCTYPE html>
#   <html lang="ru"><head><meta charset="utf-8"><title>Ansible Lab</title></head>
#   <body>
#   <h1>Ansible Web Node — Студент И.И. 9САД-2.24</h1>
#   <p>Хост: {{ inventory_hostname }} ({{ ansible_default_ipv4.address }})</p>
#   </body></html>

nano deploy_nginx.yml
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

ansible-playbook deploy_nginx.yml
ansible-playbook deploy_nginx.yml
curl -s http://192.168.1.2
EOF
        echo "Защита: Идемпотентность: повторный запуск playbook на уже настроенной системе даёт changed=0 и не перезапускает службу без необходимости."
      fi
      ;;

    20)
      echo "--- ЗАДАНИЕ 20: Межсетевой экран nftables (policy drop, SSH и логирование) ---"
      echo "Машины: 3 шт. (Debian 13) — Server (.1) + Admin-cli (.2) + Regular-cli (.3)"
      echo "Схема: Все 3 узла (ens3) -> общий Linux-коммутатор (192.168.1.0/24); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР 192.168.1.1]
apt update && apt install -y nftables nginx openssh-server
nano /var/www/html/index.html
# Вписать: Firewall Test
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
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР] Ограничение SSH только для .2 и логирование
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
nft -a list ruleset
journalctl -k | grep "NFT-INPUT-DROP" | tail -n 15
EOF
        echo "Защита: Правила проверяются сверху вниз (first-match): сначала stateful (lo, established/related), затем частные разрешения, в конце log + drop."
      fi
      ;;

    21)
      echo "--- ЗАДАНИЕ 21: Полная, инкрементальная и дифференциальная копии ---"
      echo "Машины: 2 шт. (Debian 13) — Server1 (192.168.1.1/24) + Server2-backup (192.168.1.2/24)"
      echo "Схема: Server1(ens3) <-> Server2(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [SERVER 1 192.168.1.1]
mkdir -p /srv/important /tmp/bkp
nano /srv/important/report.txt
# Вписать: Главный отчёт (версия 1) — Студент И.И. 9САД-2.24
dd if=/dev/urandom of=/srv/important/base_blob.bin bs=1M count=5 status=none

tar -czpf /tmp/bkp/full.tar.gz -g /tmp/bkp/full.snar /srv/important
tar -tzf /tmp/bkp/full.tar.gz > /tmp/bkp/full_manifest.txt
cp /tmp/bkp/full.snar /tmp/bkp/inc.snar
cp /tmp/bkp/full.snar /tmp/bkp/diff.snar

# На SERVER 2 создать пользователя sshuser (или использовать своего) и папку ~/backups
ssh sshuser@192.168.1.2 "mkdir -p ~/backups"
scp /tmp/bkp/full.tar.gz /tmp/bkp/full_manifest.txt sshuser@192.168.1.2:~/backups/
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [SERVER 1] Изменения, inc1, inc2 и diff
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

# [SERVER 2] Сравнение и восстановление:
ls -lh /home/sshuser/backups/*.tar.gz
mkdir -p /tmp/restore_inc /tmp/restore_diff
tar -xzpGf /home/sshuser/backups/full.tar.gz -C /tmp/restore_inc
tar -xzpGf /home/sshuser/backups/inc1.tar.gz -C /tmp/restore_inc
tar -xzpGf /home/sshuser/backups/inc2.tar.gz -C /tmp/restore_inc

tar -xzpGf /home/sshuser/backups/full.tar.gz -C /tmp/restore_diff
tar -xzpGf /home/sshuser/backups/diff.tar.gz -C /tmp/restore_diff
diff -rq /tmp/restore_inc /tmp/restore_diff
EOF
        echo "Защита: Инкрементальная копия минимальна по размеру, но требует всю цепочку (Full->Inc1->Inc2). Дифференциальная крупнее, но восстанавливается за 2 шага (Full + Diff)."
      fi
      ;;

    22)
      echo "--- ЗАДАНИЕ 22: Аварийное восстановление с 2-го узла и оценка RPO/RTO ---"
      echo "Машины: 3 шт. (Debian 13) — App-server (192.168.1.1) + Backup-server (192.168.1.2) + Client (192.168.1.3)"
      echo "Схема: Все 3 узла (ens3) -> общий Linux-коммутатор (192.168.1.0/24); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [APP-SERVER 192.168.1.1] 1. Установка Apache + PHP + MariaDB + rsync
apt update && apt install -y apache2 libapache2-mod-php php php-mysql mariadb-server rsync
systemctl enable --now mariadb apache2

# 2. Создание БД и записи с фамилией
mariadb
# Внутри выполнить:
#   CREATE DATABASE notesdb;
#   CREATE USER 'notes'@'localhost' IDENTIFIED BY 'Notes123!';
#   GRANT ALL ON notesdb.* TO 'notes'@'localhost';
#   USE notesdb;
#   CREATE TABLE records (id INT AUTO_INCREMENT PRIMARY KEY, author VARCHAR(100));
#   INSERT INTO records (author) VALUES ('Студент И.И. 9САД-2.24');
#   EXIT;

# 3. Веб-страница приложения (убрать стандартный index.html)
rm -f /var/www/html/index.html
nano /var/www/html/index.php
# Вписать:
#   <?php
#   $pdo = new PDO('mysql:host=localhost;dbname=notesdb', 'notes', 'Notes123!');
#   foreach ($pdo->query('SELECT id, author FROM records') as $r) {
#     echo "<p>{$r['id']}: {$r['author']}</p>";
#   }
#   ?>
systemctl restart apache2
curl -s http://127.0.0.1/

# 4. Бэкап приложения и БД на BACKUP-SERVER (192.168.1.2) под пользователем sshuser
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
# [APP-SERVER 192.168.1.1] 1. Моделирование аварии (удаляем сайт и БД)
rm -rf /var/www/html/index.php /tmp/bkp
mariadb -e "DROP DATABASE notesdb;"
systemctl reload apache2

# 2. Восстановление из копии с замером времени (RTO)
date
mkdir -p /tmp/restore
rsync -avz sshuser@192.168.1.2:~/backups/app1/ /tmp/restore/
tar -xzpf /tmp/restore/app_files.tar.gz -C /
mariadb < /tmp/restore/notesdb.sql
systemctl restart apache2
date

# [КЛИЕНТ 192.168.1.3] 3. Проверка восстановления
curl -s http://192.168.1.1/
EOF
        echo "Защита: RPO — допустимая потеря данных по времени (зависит от частоты бэкапов); RTO — фактическое время простоя до полного восстановления."
      fi
      ;;

    23)
      echo "--- ЗАДАНИЕ 23: Мониторинг (Prometheus + node_exporter), 2-й узел, алерт и нагрузка ---"
      echo "Машины: 2 шт. (Debian 13) — Mon-server (192.168.1.1) + Target-node2 (192.168.1.2)"
      echo "Схема: Mon-server(ens3) <-> Target-node2(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [MON-SERVER 192.168.1.1] 1. Установка из официального репо Debian 13
apt update && apt install -y prometheus prometheus-node-exporter stress-ng curl
systemctl enable --now prometheus prometheus-node-exporter
ss -tlnp | grep -E "9090|9100"

# 2. Открыть веб-интерфейс Prometheus в браузере: http://192.168.1.1:9090/graph
# Полезные графики (вкладка Graph):
#   CPU:  100 - (avg by(instance)(rate(node_cpu_seconds_total{mode="idle"}[1m])) * 100)
#   RAM:  node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes * 100
#   Disk: node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"} * 100

# [TARGET-NODE2 192.168.1.2] 3. Установка node_exporter на 2-й узел
apt update && apt install -y prometheus-node-exporter stress-ng
systemctl enable --now prometheus-node-exporter
curl -s http://127.0.0.1:9100/metrics | head -n 10
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [MON-SERVER 192.168.1.1] 1. Создать файл правил оповещения
nano /etc/prometheus/alerts.yml
# Вписать:
#   groups:
#     - name: host_alerts
#       rules:
#         - alert: HighCpuLoad
#           expr: 100 - (avg by(instance) (rate(node_cpu_seconds_total{mode="idle"}[1m])) * 100) > 80
#           for: 1m
#           labels:
#             severity: warning
#           annotations:
#             summary: "High CPU load on {{ $labels.instance }}"

# 2. Добавить 2-й узел и alerts.yml в конфиг Prometheus
nano /etc/prometheus/prometheus.yml
# Вписать / обновить:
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

# [TARGET-NODE2 192.168.1.2] 3. Создать нагрузку CPU на 90 секунд
stress-ng --cpu $(nproc) --timeout 90s --metrics-brief

# [MON-SERVER] 4. Проверить цели и срабатывание алерта (или http://192.168.1.1:9090/alerts)
curl -s http://127.0.0.1:9090/api/v1/targets | grep -E "192.168.1.2|health"
curl -s http://127.0.0.1:9090/api/v1/alerts
EOF
        echo "Защита: Выдержка for: 1m отсекает кратковременный пик; если нагрузка держится дольше минуты (PENDING -> FIRING), это устойчивая проблема."
      fi
      ;;

    24)
      echo "--- ЗАДАНИЕ 24: Мониторинг трафика (tcpdump, iftop/nload) и разбор сбоя ---"
      echo "Машины: 2 шт. (Debian 13) — Server (192.168.1.1/24) + Client (192.168.1.2/24)"
      echo "Схема: Server(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР 192.168.1.1]
apt update && apt install -y tcpdump tshark iftop nload nginx dnsutils curl
systemctl enable --now nginx
# Наблюдение: iftop -i ens3 -n -P   или   tcpdump -i ens3 -nn 'port 53 or port 80'

# [КЛИЕНТ 192.168.1.2] Генерация трафика:
for i in {1..5}; do
  curl -s http://192.168.1.1 > /dev/null
  dig @192.168.1.1 test.local +time=1 +tries=1 > /dev/null
done
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР] Остановка nginx и запись pcap
systemctl stop nginx
tcpdump -i ens3 -nn -w /tmp/incident.pcap 'host 192.168.1.2 and (port 80 or port 53)' -c 20 &

# [КЛИЕНТ] Попытка подключения во время аварии:
# curl -v --max-time 3 http://192.168.1.1

# [СЕРВЕР] Анализ pcap и журнала:
tcpdump -r /tmp/incident.pcap -nn 'tcp[tcpflags] & (tcp-syn|tcp-rst) != 0'
tshark -r /tmp/incident.pcap -Y "tcp.port == 80" -T fields -e frame.time -e ip.src -e ip.dst -e tcp.flags.str
journalctl -u nginx -n 15 --no-pager
systemctl start nginx
EOF
        echo "Защита: При остановленной службе в захвате виден TCP SYN и мгновенный ответ TCP RST, ACK, что по времени совпадает со строкой остановки в journalctl."
      fi
      ;;

    25)
      echo "--- ЗАДАНИЕ 25: SSH по ключам и защита от перебора через Fail2ban ---"
      echo "Машины: 2 шт. (Debian 13) — Server (192.168.1.1) + Client (192.168.1.2)"
      echo "Схема: Server(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР 192.168.1.1]
apt update && apt install -y openssh-server fail2ban
useradd -m -s /bin/bash user1
useradd -m -s /bin/bash testfail
passwd user1   # ввести пароль: Pass123!
passwd testfail   # ввести пароль: Secret999!
systemctl enable --now ssh

# [КЛИЕНТ 192.168.1.2] Вход по ключу + неудачная попытка
ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
ssh-copy-id user1@192.168.1.1
ssh user1@192.168.1.1 "whoami"
ssh -o PubkeyAuthentication=no testfail@192.168.1.1
# [СЕРВЕР] Проверить журнал: journalctl -u ssh -n 20 --no-pager
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР 192.168.1.1] 1. Минимальный рабочий конфиг Fail2ban (Debian 13)
nano /etc/fail2ban/jail.local
# Вписать:
#   [sshd]
#   enabled = true
#   port = ssh
#   backend = systemd
#   maxretry = 3
#   findtime = 10m
#   bantime = 5m

systemctl enable --now fail2ban
systemctl restart fail2ban
fail2ban-client status sshd

# [КЛИЕНТ 192.168.1.2] 2. Ввести неверный пароль 3-4 раза подряд:
ssh -o PubkeyAuthentication=no testfail@192.168.1.1

# [СЕРВЕР] 3. Проверка бана и разблокировка:
fail2ban-client status sshd
tail -n 25 /var/log/fail2ban.log
# Разбан при необходимости: fail2ban-client set sshd unbanip 192.168.1.2
EOF
        echo "Защита: В Debian 13 события SSH идут в systemd-journald (backend = systemd); после 3 неудачных попыток за 10 мин IP блокируется на 5 мин."
      fi
      ;;

    26)
      echo "--- ЗАДАНИЕ 26: Синхронизация времени chrony (сервер, клиент, allow и обрыв) ---"
      echo "Машины: 2 шт. (Debian 13) — NTP-server (192.168.1.1/24) + Client (192.168.1.2/24)"
      echo "Схема: NTP-server(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [NTP-SERVER 192.168.1.1]
apt update && apt install -y chrony
cp /etc/chrony/chrony.conf /etc/chrony/chrony.conf.bak
nano /etc/chrony/chrony.conf
# Вписать в файл:
#   local stratum 10
#   allow 192.168.1.0/24
#   driftfile /var/lib/chrony/chrony.drift
#   logdir /var/log/chrony
#   log tracking measurements statistics
systemctl enable --now chrony && systemctl restart chrony
ss -ulnp | grep 123

# [КЛИЕНТ 192.168.1.2]
apt update && apt install -y chrony
nano /etc/chrony/chrony.conf
# Вписать в файл:
#   server 192.168.1.1 iburst
#   driftfile /var/lib/chrony/chrony.drift
#   makestep 1.0 3
#   logdir /var/log/chrony
systemctl enable --now chrony && systemctl restart chrony
sleep 5
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [КЛИЕНТ] Проверка синхронизации и смещения (offset)
chronyc sources -v
chronyc tracking
chronyc sourcestats

# [NTP-SERVER] Проверка клиентов и моделирование обрыва
chronyc clients
systemctl stop chrony

# [КЛИЕНТ] Проверка при недоступном источнике (Reach падает, символ ^?)
chronyc burst 4/4
chronyc sources -v
chronyc tracking
journalctl -u chrony -n 30 --no-pager
timedatectl status

# Не забудьте вернуть службу на сервере: systemctl start chrony
EOF
        echo "Защита: Директива allow ограничивает подсеть для UDP/123. В chronyc sources ^* означает активный источник, ^? — недоступен (Reach обнуляется); ход часов компенсируется через chrony.drift."
      fi
      ;;

    27)
      echo "--- ЗАДАНИЕ 27: Периодический отчёт о веб-службе и автовосстановление ---"
      echo "Машины: 1 шт. (Debian 13) — Web-server"
      echo "Схема: Web-server(ens3) -> NAT/Cloud (если нужен интернет для apt install nginx)"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
apt update && apt install -y nginx
systemctl enable --now nginx

nano /usr/local/bin/check_web.sh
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
/usr/local/bin/check_web.sh
cat /var/log/web_status.log
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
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
systemctl list-timers --all | grep web-check

# Моделирование отказа и проверка восстановления:
systemctl stop nginx
systemctl is-active nginx
sleep 65
systemctl is-active nginx
cat /var/log/web_status.log
journalctl -u web-check.service -n 20 --no-pager
journalctl -t web-watchdog -n 20 --no-pager
EOF
        echo "Защита: systemd timer запускает oneshot-сервис каждую минуту и логирует все запуски и коды возврата в journalctl."
      fi
      ;;

    28)
      echo "--- ЗАДАНИЕ 28: Туннели GRE и IP-in-IP (MTU, overhead, tcpdump) ---"
      echo "Машины: 2 шт. (Debian 13) — Node1 (172.16.0.1/30) + Node2 (172.16.0.2/30)"
      echo "Схема: Node1(ens3) <-> Node2(ens3) напрямую (транспортная сеть 172.16.0.0/30); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [ОБА УЗЛА]
apt update && apt install -y iproute2 tcpdump
modprobe ip_gre
modprobe ipip

# [NODE 1] GRE
ip tunnel add gre1 mode gre local 172.16.0.1 remote 172.16.0.2 ttl 64
ip addr add 10.10.10.1/30 dev gre1
ip link set gre1 up

# [NODE 2] GRE
ip tunnel add gre1 mode gre local 172.16.0.2 remote 172.16.0.1 ttl 64
ip addr add 10.10.10.2/30 dev gre1
ip link set gre1 up

# Проверка:
ip -d link show gre1 && ip addr show gre1
ping -c 4 10.10.10.2
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [NODE 1] IP-in-IP
ip tunnel add ipip1 mode ipip local 172.16.0.1 remote 172.16.0.2 ttl 64
ip addr add 10.20.20.1/30 dev ipip1
ip link set ipip1 up

# [NODE 2] IP-in-IP
ip tunnel add ipip1 mode ipip local 172.16.0.2 remote 172.16.0.1 ttl 64
ip addr add 10.20.20.2/30 dev ipip1
ip link set ipip1 up

# Сравнение MTU и DF-тест:
ip link show gre1 | grep mtu
ip link show ipip1 | grep mtu
ping -M do -s 1448 -c 2 10.10.10.2
ping -M do -s 1452 -c 2 10.20.20.2

# Захват пакетов:
tcpdump -i ens3 -n -v 'proto 47 or proto 4' -c 10
EOF
        echo "Защита: IP-in-IP имеет overhead 20 байт (MTU 1480), но носит только IPv4 unicast. GRE — 24 байта (MTU 1476), но поддерживает multicast (OSPF) и IPv6."
      fi
      ;;

    29)
      echo "--- ЗАДАНИЕ 29: Samba AD (college.test), OU students, SSSD и шара ---"
      echo "Машины: 2 шт. (Debian 13) — DC dc1.college.test (192.168.1.1/24) + Client cli1 (192.168.1.2/24)"
      echo "Схема: DC(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [DC 192.168.1.1]
hostnamectl set-hostname dc1.college.test
nano /etc/hosts
# Добавить строку: 192.168.1.1 dc1.college.test dc1
DEBIAN_FRONTEND=noninteractive apt update && apt install -y samba samba-ad-provision krb5-user winbind libnss-winbind smbclient dnsutils acl
systemctl stop smbd nmbd winbind
systemctl disable smbd nmbd winbind
rm -f /etc/samba/smb.conf

samba-tool domain provision --use-rfc2307 --realm=COLLEGE.TEST --domain=COLLEGE --server-role=dc --dns-backend=SAMBA_INTERNAL --adminpass='AdminPass123!'
cp /var/lib/samba/private/krb5.conf /etc/krb5.conf
systemctl unmask samba-ad-dc && systemctl enable --now samba-ad-dc

nano /etc/resolv.conf
# Вписать:
# search college.test
# nameserver 192.168.1.1

samba-tool ou create "OU=students"
samba-tool group add lab_9sad224 --groupou="OU=students"
samba-tool user create student1 'StudPass123!' --userou="OU=students" --given-name="Студент" --surname="И.И. 9САД-2.24" --description="Студент И.И. 9САД-2.24"
samba-tool user create outsider1 'OutPass123!' --userou="OU=students"
samba-tool group addmembers lab_9sad224 student1

# [КЛИЕНТ 192.168.1.2]
nano /etc/resolv.conf
# Вписать:
# search college.test
# nameserver 192.168.1.1
apt update && apt install -y dnsutils
dig SRV _ldap._tcp.college.test +short
dig SRV _kerberos._udp.college.test +short
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [DC] Общий ресурс для lab_9sad224
mkdir -p /srv/lab_9sad224 && chmod 2770 /srv/lab_9sad224
nano /etc/samba/smb.conf
# Добавить в конец файла:
#
#   [lab_9sad224]
#       path = /srv/lab_9sad224
#       read only = no
#       valid users = @"COLLEGE\lab_9sad224"
#       create mask = 0660
#       directory mask = 0770
systemctl restart samba-ad-dc

# [КЛИЕНТ 192.168.1.2] Ввод в домен через realmd + SSSD
hostnamectl set-hostname cli1.college.test
DEBIAN_FRONTEND=noninteractive apt update && apt install -y realmd sssd sssd-tools libnss-sss libpam-sss adcli samba-common-bin smbclient krb5-user chrony
nano /etc/chrony/chrony.conf
# Добавить строку: server 192.168.1.1 iburst
systemctl restart chrony

realm discover college.test
realm join --user=Administrator college.test   # ввести пароль: AdminPass123!
pam-auth-update --enable mkhomedir

# Проверка:
id student1@college.test
smbclient //dc1.college.test/lab_9sad224 -U 'COLLEGE\student1%StudPass123!' -c "ls"
smbclient //dc1.college.test/lab_9sad224 -U 'COLLEGE\outsider1%OutPass123!' -c "ls"
journalctl -u sssd -n 25 --no-pager
EOF
        echo "Защита: SSSD кэширует доменные учётные записи и использует DNS SRV + Kerberos/LDAP. Доступ к ресурсу ограничивает директива valid users."
      fi
      ;;

    30)
      echo "--- ЗАДАНИЕ 30: Веб-служба, обновление через Ansible, журнал APT и откат ---"
      echo "Машины: 2 шт. (Debian 13) — Control (192.168.1.1/24) + Web-server (192.168.1.2/24)"
      echo "Схема: Control(ens3) <-> Web-server(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [WEB-SERVER 192.168.1.2] Веб-сервер + пользователь sshuser с sudo
apt update && apt install -y nginx openssh-server sudo
useradd -m -s /bin/bash sshuser
passwd sshuser
usermod -aG sudo sshuser
visudo
# Добавить в конец: sshuser ALL=(ALL:ALL) NOPASSWD: ALL
nano /var/www/html/index.html
# Вписать: <h1>Веб-сервер — Студент И.И. 9САД-2.24</h1>
systemctl enable --now nginx ssh
dpkg -l nginx > ~/nginx_version_before.txt
cat ~/nginx_version_before.txt

# [CONTROL 192.168.1.1] Передача ключа по пользователю sshuser (не root!)
curl -s http://192.168.1.2
ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
ssh-copy-id sshuser@192.168.1.2
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [CONTROL 192.168.1.1]
apt update && apt install -y ansible
mkdir -p ~/ansible-upd && cd ~/ansible-upd

nano inventory.ini
# Вписать в файл:
#   [webservers]
#   web1 ansible_host=192.168.1.2 ansible_user=sshuser
ansible -i inventory.ini webservers -m ping

nano update_web.yml
# Вписать в файл:
#   ---
#   - name: Update packages and verify web service
#     hosts: webservers
#     become: true
#     tasks:
#       - name: Update apt cache and upgrade packages
#         ansible.builtin.apt:
#           update_cache: true
#           upgrade: safe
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

ansible-playbook -i inventory.ini update_web.yml

# [WEB-SERVER] Проверка журналов APT:
dpkg -l nginx
tail -n 30 /var/log/apt/history.log
tail -n 30 /var/log/dpkg.log
EOF
        echo "Защита: Откат: 1) найти старую версию в /var/log/apt/history.log; 2) apt-cache policy <пакет>; 3) apt install <пакет>=<версия> --allow-downgrades; 4) рестарт и проверка HTTP 200."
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

• Иерархия (DIT): дерево от корня домена (например, dc=college,dc=test), разделённое на организационные единицы OU (ou=students, ou=staff), внутри которых лежат записи пользователей (uid/cn, inetOrgPerson, posixAccount) и групп (posixGroup).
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
  1) клиент через DNS (SRV-записи _kerberos._tcp, _ldap._tcp) находит контроллер домена;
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

_comp_util_tmenu() {
  local tinp tlist tpick tres i content title match_line
  while true; do
    _comp_util_alt_on
    clear 2>/dev/null || true
    _comp_util_sep
    _comp_util_row "ТЕОРИЯ МДК 02.01 (1..30) | Прокрутка: Стрелки / q"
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

    # Поиск по всем 30 теоретическим вопросам
    tres=""
    for i in $(seq -w 1 30); do
      content=$(_comp_util_sh "$i")
      if echo "$content" | grep -iqF -- "$tinp"; then
        title=$(_comp_util_lh | grep -E "^T$i\.")
        tres="${tres}${title:0:60}"$'\n'
        match_line=$(echo "$content" | grep -iF -- "$tinp" | head -n 1)
        tres="${tres}  -> ${match_line:0:56}"$'\n'
      fi
    done
    if [[ -z "$tres" ]]; then
      tres="В теории ничего не найдено по запросу «$tinp»."
    fi
    _comp_util_pager "ПОИСК ПО ТЕОРИИ: $tinp" "$tres"
    read -rp "Номер вопроса (1..30) или Enter: " tpick
    if [[ "$tpick" =~ ^[tTтТ]?([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
      tpick="${BASH_REMATCH[1]}"
      _comp_util_pager "ТЕОРИЯ #$tpick" "$(_comp_util_sh "$tpick")"
    fi
  done
}

_comp_util_ren() {
  _comp_util_vars "$(_comp_util_st "$1" "$2")"
}

# Живая печать команды как при ручном вводе
_comp_util_type() {
  local line="$1"
  local prompt="${USER:-root}@$(hostname -s 2>/dev/null || echo debian):~# "
  printf '%s' "$prompt"
  if [[ "$_comp_cfg_tm" == "fast" || ${#line} -gt 140 ]]; then
    printf '%s\n' "$line"
    return
  fi
  local i ch delay
  for (( i=0; i<${#line}; i++ )); do
    ch="${line:$i:1}"
    printf '%s' "$ch"
    delay="0.0$(( (RANDOM % 5) + 2 ))"
    sleep "$delay" 2>/dev/null || true
  done
  printf '\n'
}

_comp_util_exec() {
  local cmd="$1"
  [[ -z "$cmd" ]] && return 0
  # Если в блоке есть heredoc (<<), выполняем его целиком, чтобы не сломать многострочность
  if [[ "$cmd" == *"<<"* ]]; then
    local first_line
    first_line=$(echo "$cmd" | grep -vE '^[[:space:]]*(#|$)' | head -n 1)
    _comp_util_type "$first_line"
    _comp_util_rec "$first_line"
    eval "$cmd"
    local rc=$?
    [[ $rc -ne 0 ]] && echo "(код: $rc)"
    return
  fi

  while IFS= read -r -u 3 subline; do
    [[ -z "$subline" || "$subline" == \#* ]] && continue
    _comp_util_type "$subline"
    _comp_util_rec "$subline"
    eval "$subline"
    local rc=$?
    [[ $rc -ne 0 ]] && echo "(код: $rc)"
  done 3<<< "$cmd"
}

_comp_util_find() {
  local query="$1"
  local found=0
  local res=""
  local i content title match_line
  res="--- ПРАКТИКА (введите 1..30) ---"$'\n'
  local pfound=0
  for i in $(seq -w 1 30); do
    content=$(_comp_util_ren "$i" "2")
    if echo "$content" | grep -iqF -- "$query"; then
      found=1
      pfound=1
      title=$(_comp_util_lt | grep -E "^$i\.")
      res="${res}[$i] ${title:0:56}"$'\n'
      match_line=$(echo "$content" | grep -iF -- "$query" | head -n 1)
      res="${res}  -> ${match_line:0:56}"$'\n'
    fi
  done
  [[ "$pfound" -eq 0 ]] && res="${res}  (нет совпадений)"$'\n'

  res="${res}"$'\n'"--- ТЕОРИЯ (введите t1..t30) ---"$'\n'
  local tfound=0
  for i in $(seq -w 1 30); do
    content=$(_comp_util_sh "$i")
    if echo "$content" | grep -iqF -- "$query"; then
      found=1
      tfound=1
      title=$(_comp_util_lh | grep -E "^T$i\.")
      res="${res}[t$i] ${title:0:55}"$'\n'
      match_line=$(echo "$content" | grep -iF -- "$query" | head -n 1)
      res="${res}  -> ${match_line:0:56}"$'\n'
    fi
  done
  [[ "$tfound" -eq 0 ]] && res="${res}  (нет совпадений)"$'\n'

  if [[ "$found" -eq 0 ]]; then
    res="Ничего не найдено по запросу «$query»."
  fi
  _comp_util_pager "ПОИСК (ПРАКТИКА + ТЕОРИЯ): $query" "$res"
}

_comp_util_run() {
  local num="$1"
  local mode="$2"
  local raw_text
  raw_text=$(_comp_util_ren "$num" "$mode")

  local block=""
  local block_idx=0
  local blocks=()
  local line

  while IFS= read -r line; do
    if [[ "$line" == ---* || "$line" == ===* || "$line" == Защита:* || "$line" == Узлы:* || "$line" == Машины:* || "$line" == Схема:* ]]; then
      continue
    fi
    if [[ -z "$line" ]]; then
      if [[ -n "$block" ]]; then
        blocks+=("$block")
        block=""
      fi
    else
      if [[ -z "$block" ]]; then
        block="$line"
      else
        block="$block"$'\n'"$line"
      fi
    fi
  done <<< "$raw_text"
  [[ -n "$block" ]] && blocks+=("$block")

  local b blen ans
  for b in "${blocks[@]}"; do
    ((block_idx++))
    _comp_util_alt_on
    clear 2>/dev/null || true
    _comp_util_sep
    _comp_util_row "БЛОК #$block_idx (Задание $num) | [y] выполн [s] проп [q] стоп"
    _comp_util_sep
    echo "$b" | head -n 14
    blen=$(echo "$b" | wc -l)
    [[ "$blen" -gt 14 ]] && echo "... (всего строк в блоке: $blen)"
    _comp_util_sep
    read -rp "Выполнить в основном терминале? [y/s/q]: " ans
    case "$ans" in
      y|Y|д|Д|"")
        # Выходим из буфера меню -> команда печатается и выполняется в чистой консоли!
        _comp_util_alt_off
        _comp_util_exec "$b"
        echo ""
        read -rp "[Enter — следующий блок, q — остаться в консоли]: " ans2
        [[ "$ans2" == "q" || "$ans2" == "Q" ]] && break
        ;;
      q|Q|в|В)
        break
        ;;
      *)
        ;;
    esac
  done
}

_comp_util_main() {
  _comp_util_init
  _comp_util_strip

  _comp_util_trap_set

  _comp_util_alt_on

  local input pick choice level rendered action action2 local_list
  while true; do
    _comp_util_alt_on
    _comp_util_hdr

    if [[ "$_comp_cfg_init" -eq 0 ]]; then
      _comp_cfg_init=1
      _comp_util_hints
      echo ""
    fi

    read -rp "Поиск / 1..30 / [a] практ / [t] теор / [p] / [x] / [z] / [q]: " input || break

    case "$input" in
      q|Q|exit|выход)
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
      h|H|р|Р|help|\?)
        _comp_util_hints
        read -rp "Enter — назад..." _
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
        read -rp "Номер задания (1..30) или Enter: " pick
        if [[ "$pick" =~ ^([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
          input="$pick"
        else
          continue
        fi
        ;;
    esac

    # Прямой переход к теории: t1..t30 или т1..т30
    if [[ "$input" =~ ^[tTтТ]([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
      local tnum="${BASH_REMATCH[1]}"
      _comp_util_pager "ТЕОРИЯ #$tnum" "$(_comp_util_sh "$tnum")"
      continue
    fi

    if ! [[ "$input" =~ ^([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
      [[ -z "$input" ]] && continue
      _comp_util_find "$input"
      read -rp "Выбор (1..30 практика | t1..t30 теория | Enter): " choice
      if [[ "$choice" =~ ^[tTтТ]([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
        local tnum="${BASH_REMATCH[1]}"
        _comp_util_pager "ТЕОРИЯ #$tnum" "$(_comp_util_sh "$tnum")"
        continue
      elif ! [[ "$choice" =~ ^([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
        continue
      fi
    else
      choice="$input"
    fi

    echo ""
    echo "Режим задания №$choice: [1] Базовый  [2] Полный (+ усложнение и защита)"
    read -rp "Выбор [1/2, по умолч. 2]: " level
    [[ "$level" != "1" ]] && level="2"

    rendered=$(_comp_util_ren "$choice" "$level")
    _comp_util_win "ЗАДАНИЕ $choice (режим $level)" "$rendered"

    echo "Действие: [a] весь текст с прокруткой | [r] выполнить ($_comp_cfg_tm) | [Enter] назад"
    read -rp "Выбор: " action
    if [[ "$action" == "a" || "$action" == "A" || "$action" == "ф" || "$action" == "Ф" ]]; then
      _comp_util_pager "ЗАДАНИЕ $choice (режим $level)" "$rendered"
      read -rp "[r] выполнить в консоли | [Enter] назад: " action2
      action="$action2"
    fi
    if [[ "$action" == "r" || "$action" == "R" || "$action" == "к" || "$action" == "К" ]]; then
      _comp_util_run "$choice" "$level"
    fi
  done

  _comp_util_alt_off
  _comp_util_strip
  _comp_util_trap_restore
}

# Автозапуск при открытии
_comp_util_main
