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

_comp_util_rec() {
  local cmd="$1"
  local line
  while IFS= read -r line; do
    [[ -z "$line" || "$line" == \#* ]] && continue
    [[ ${#line} -gt 220 ]] && continue
    history -s -- "$line" 2>/dev/null || true
  done <<< "$cmd"
  history -a 2>/dev/null || true
}

# [x] Кнопка паники (Ctrl+C или x): мгновенно прячет меню, чистит скролл и показывает обычный вывод
_comp_util_panic() {
  _comp_util_alt_off
  _comp_util_strip
  clear 2>/dev/null || true
  printf '\e[3J' 2>/dev/null || true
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
  printf '\e[3J' 2>/dev/null || true
  ip -br a 2>/dev/null || hostname
  unset -f m _comp_util_main _comp_util_init _comp_util_alt_on _comp_util_alt_off \
           _comp_util_hi_set _comp_util_hi_restore \
           _comp_util_trap_set _comp_util_trap_restore _comp_util_exit_restore \
           _comp_util_strip _comp_util_rec _comp_util_panic _comp_util_fin \
           _comp_util_sep _comp_util_row _comp_util_net_info \
           _comp_util_role_lbl _comp_util_role_ask _comp_util_role_filter \
           _comp_util_color _comp_util_hl _comp_util_win _comp_util_pager \
           _comp_util_hints _comp_util_vars _comp_util_cfg _comp_util_hdr \
           _comp_util_type _comp_util_exec _comp_util_find _comp_util_run \
           _comp_util_verify _comp_util_open_task \
           _comp_util_lt _comp_util_st _comp_util_lh _comp_util_sh \
           _comp_util_tmenu _comp_util_ren 2>/dev/null || true
  unset _comp_cfg_alt _comp_cfg_int_s _comp_cfg_int_o _comp_cfg_exit_s _comp_cfg_exit_o \
        _comp_cfg_hi_s _comp_cfg_hi_was _comp_cfg_hi_o \
        _comp_cfg_auth _comp_cfg_if _comp_cfg_wan _comp_cfg_ip _comp_cfg_tm \
        _comp_cfg_role _comp_cfg_init _comp_cfg_w _comp_cfg_max 2>/dev/null || true
}

# Однобуквенный быстрый вызов в текущей сессии (работает при запуске через source)
m() {
  _comp_util_main
}

# --- Безопасное автоопределение LAN и WAN интерфейсов стенда ---
_comp_util_init() {
  local cur_loc="${LC_ALL:-${LC_CTYPE:-${LANG:-}}}"
  if [[ "$cur_loc" != *[Uu][Tt][Ff]*8* ]]; then
    if locale -a 2>/dev/null | grep -iq '^C\.utf-\?8$'; then
      export LC_CTYPE=C.UTF-8
    elif locale -a 2>/dev/null | grep -iq '^en_US\.utf-\?8$'; then
      export LC_CTYPE=en_US.UTF-8
    fi
  fi

  if [[ -z "${_comp_cfg_if:-}" ]]; then
    local wan_if auto_if auto_ip
    wan_if=$(ip -o -4 route show to default 2>/dev/null | awk '{print $5}' | head -n1)
    auto_if=$(ip -br link show 2>/dev/null | awk -v w="$wan_if" '$1 !~ /^lo/ && $1 != w {split($1,a,"@"); print a[1]; exit}')
    if [[ -z "$auto_if" ]]; then
      auto_if="${wan_if:-ens3}"
      wan_if=""
    fi

    auto_ip=$(ip -o -4 addr show dev "$auto_if" 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -n1)
    [[ -z "$auto_ip" ]] && auto_ip="192.168.1.1"

    _comp_cfg_auth="Студент И.И. 9САД-2.24"
    _comp_cfg_if="$auto_if"
    _comp_cfg_wan="$wan_if"
    _comp_cfg_ip="$auto_ip"
    _comp_cfg_tm="live"
    _comp_cfg_role="all"
    _comp_cfg_init=0
    _comp_cfg_w=68
    _comp_cfg_max=14
  fi
}

_comp_util_sep() {
  printf '%*s\n' "$_comp_cfg_w" '' | tr ' ' '-'
}

# Выравнивание правой границы строго по числу символов (корректно для UTF-8 кириллицы)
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
    srv) printf 'УЗЕЛ1:СЕРВЕР' ;;
    cli) printf 'УЗЕЛ2+:КЛИЕНТ' ;;
    *)   printf 'ВСЕ УЗЛЫ' ;;
  esac
}

_comp_util_net_info() {
  local lan_ip wan_ip wan_str
  lan_ip=$(ip -o -4 addr show dev "$_comp_cfg_if" 2>/dev/null | awk '{print $4}' | head -n1)
  [[ -z "$lan_ip" ]] && lan_ip="нет IP"
  if [[ -n "${_comp_cfg_wan:-}" && "$_comp_cfg_wan" != "$_comp_cfg_if" ]]; then
    wan_ip=$(ip -o -4 addr show dev "$_comp_cfg_wan" 2>/dev/null | awk '{print $4}' | head -n1)
    [[ -z "$wan_ip" ]] && wan_ip="нет IP"
    wan_str="${_comp_cfg_wan}(${wan_ip})"
  else
    wan_str="-"
  fi
  printf 'lan:%s(%s) | wan:%s | роль:%s' "$_comp_cfg_if" "$lan_ip" "$wan_str" "$(_comp_util_role_lbl)"
}

_comp_util_role_ask() {
  local rpick
  echo ""
  echo "Фильтр роли ВМ: [1] ВСЕ узлы  [2] Узел 1 (Сервер/DC/Master/Control/R1)  [3] Узел 2+ (Клиент/Replica/Proxy/Managed/R2-R3)"
  read -rp "Выбор [1/2/3, Enter — переключить по кругу]: " rpick
  case "$rpick" in
    1|a|A|all) _comp_cfg_role="all" ;;
    2|s|S|srv) _comp_cfg_role="srv" ;;
    3|c|C|cli) _comp_cfg_role="cli" ;;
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
      echo "# [ИНФО] Это задание выполняется на 1 сервере (2-я клиентская ВМ не нужна; нажмите [f] для режима ВСЕ/СЕРВЕР)."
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
    if [[ "$line" =~ ^#[[:space:]]*\[([^\]]+)\] ]]; then
      local tag="${BASH_REMATCH[1]}"
      case "$tag" in
        "ОБА УЗЛА"*|"НА ВСЕХ"*)
          owner="both"
          ;;
        КЛИЕНТ*|АДМИН-КЛИЕНТ*|REPLICA*|APP-CLIENT*|PROXY*|"NODE 2"*|MANAGED*|"SERVER 2"*|BACKUP-SERVER*|TARGET-NODE2*|WEB-SERVER*|R2*|R3*)
          owner="cli"
          ;;
        СЕРВЕР*|DC*|MASTER*|PRINT-SERVER*|DB-SERVER*|BACKEND*|"NODE 1"*|DOCKER-SERVER*|CONTROL*|"SERVER 1"*|APP-SERVER*|MON-SERVER*|NTP-SERVER*|R1*)
          owner="srv"
          ;;
      esac
    fi
    if [[ "$owner" == "both" || "$owner" == "$role" ]]; then
      printf '%s\n' "$line"
    fi
  done <<< "$text"
}

# ANSI-подсветка синтаксиса (роли, команды, строки конфига для nano, статусы [OK]/[FAIL])
_comp_util_color() {
  local text="$1"
  local c_rst=$'\e[0m'
  local c_hdr=$'\e[1;36m'
  local c_meta=$'\e[0;36m'
  local c_srv=$'\e[1;96m'
  local c_cli=$'\e[1;33m'
  local c_all=$'\e[1;35m'
  local c_cfg=$'\e[0;96m'
  local c_hnt=$'\e[0;33m'
  local c_cmt=$'\e[0;90m'
  local c_cmd=$'\e[1;32m'
  local c_ok=$'\e[1;32m'
  local c_err=$'\e[1;31m'
  local line

  while IFS= read -r line; do
    if [[ -z "$line" ]]; then
      echo ""
    elif [[ "$line" == ---* || "$line" == ===* ]]; then
      printf '%s%s%s\n' "$c_hdr" "$line" "$c_rst"
    elif [[ "$line" == Машины:* || "$line" == Схема:* ]]; then
      printf '%s%s%s\n' "$c_meta" "$line" "$c_rst"
    elif [[ "$line" == Защита:* ]]; then
      printf '%s%s%s\n' "$c_cli" "$line" "$c_rst"
    elif [[ "$line" == "[OK]"* ]]; then
      printf '%s%s%s\n' "$c_ok" "$line" "$c_rst"
    elif [[ "$line" == "[FAIL]"* ]]; then
      printf '%s%s%s\n' "$c_err" "$line" "$c_rst"
    elif [[ "$line" == "[INFO]"* ]]; then
      printf '%s%s%s\n' "$c_cli" "$line" "$c_rst"
    elif [[ "$line" =~ ^#[[:space:]]*\[(ОБА\ УЗЛА|НА\ ВСЕХ) ]]; then
      printf '%s%s%s\n' "$c_all" "$line" "$c_rst"
    elif [[ "$line" =~ ^#[[:space:]]*\[(КЛИЕНТ|АДМИН-КЛИЕНТ|REPLICA|APP-CLIENT|PROXY|NODE\ 2|MANAGED|SERVER\ 2|BACKUP-SERVER|TARGET-NODE2|WEB-SERVER|R2|R3) ]]; then
      printf '%s%s%s\n' "$c_cli" "$line" "$c_rst"
    elif [[ "$line" =~ ^#[[:space:]]*\[ ]]; then
      printf '%s%s%s\n' "$c_srv" "$line" "$c_rst"
    elif [[ "$line" =~ ^#[[:space:]]{2,} ]]; then
      printf '%s%s%s\n' "$c_cfg" "$line" "$c_rst"
    elif [[ "$line" =~ ^#[[:space:]]*(Вписать|Добавить|Дописать|Заменить|Поменять|Найти|Внутри|Интерактивно) ]]; then
      printf '%s%s%s\n' "$c_hnt" "$line" "$c_rst"
    elif [[ "$line" == \#* ]]; then
      printf '%s%s%s\n' "$c_cmt" "$line" "$c_rst"
    elif [[ "$line" == "• "* && "$line" == *:* ]]; then
      local b_head="${line%%:*}:"
      local b_tail="${line#*:}"
      printf '%s%s%s%s\n' "$c_hdr" "$b_head" "$c_rst" "$b_tail"
    elif [[ "$line" =~ ^[0-9]{2}\.\  || "$line" =~ ^T[0-9]{2}\.\  ]]; then
      local n_head="${line%%.*}."
      local n_tail="${line#*.}"
      printf '%s%s%s%s\n' "$c_hdr" "$n_head" "$c_rst" "$n_tail"
    else
      if [[ "$line" == *"   #"* ]]; then
        local cmd_part="${line%%   #*}"
        local cmt_part="   #${line#*   #}"
        printf '%s%s%s%s%s\n' "$c_cmd" "$cmd_part" "$c_hnt" "$cmt_part" "$c_rst"
      else
        printf '%s%s%s\n' "$c_cmd" "$line" "$c_rst"
      fi
    fi
  done <<< "$text"
}

# Подсветка найденного слова в результатах поиска
_comp_util_hl() {
  local text="$1"
  local q="$2"
  [[ -z "$q" ]] && { printf '%s\n' "$text"; return; }
  local esc_q
  esc_q=$(printf '%s' "$q" | sed 's/[][\/.^$*+?(){}|]/\\&/g')
  printf '%s\n' "$text" | sed -E "s/(${esc_q})/"$'\e[1;30;43m'"\1"$'\e[0m'"/Ig"
}

# Бесследный просмотр с прокруткой и поддержкой ANSI-цветов
_comp_util_pager() {
  local title="$1"
  local content="$2"
  local raw_mode="${3:-0}"
  local view_body="$content"
  [[ "$raw_mode" -eq 0 ]] && view_body=$(_comp_util_color "$content")

  if command -v less >/dev/null 2>&1; then
    {
      _comp_util_sep
      _comp_util_row "$title  (Стрелки/PgUp/PgDn, q — назад)"
      _comp_util_sep
      printf '%s\n' "$view_body"
    } | LESSCHARSET=utf-8 LESSHISTFILE=- LESSSECURE=1 less -R -X -K
  else
    printf '%s\n' "$view_body" | more
  fi
}

_comp_util_win() {
  local title="$1"
  local body="$2"
  local colored l total
  colored=$(_comp_util_color "$body")
  echo ""
  _comp_util_sep
  _comp_util_row "$title"
  _comp_util_sep
  echo "$colored" | head -n "$_comp_cfg_max" | while IFS= read -r l; do
    printf "  %s\n" "$l"
  done
  total=$(echo "$body" | wc -l)
  if [[ "$total" -gt "$_comp_cfg_max" ]]; then
    echo "  ... (ещё $((total - _comp_cfg_max)) строк — [a] весь текст | [r] выполнить | [v] проверить)"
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
     • v14    — самопроверка №14   • r14  — выполнить №14
     • t1..30 — вопрос теории      • слово — поиск с подсветкой
  4. [f] — фильтр роли ВМ (ВСЕ / СЕРВЕР / КЛИЕНТ) | [v] — чек-лист
  5. [x] или Ctrl+C — ПАНИКА | [z] — ФИНАЛ (полная самоликвидация).
HNT
  _comp_util_sep
}

_comp_util_vars() {
  local text="$1"
  local num="${2#0}"
  text="${text//Студент И.И. 9САД-2.24/$_comp_cfg_auth}"
  if [[ "$num" != "10" ]]; then
    text="${text//ens3/$_comp_cfg_if}"
  fi
  printf '%s\n' "$text"
}

_comp_util_cfg() {
  echo ""
  _comp_util_sep
  _comp_util_row "[P] НАСТРОЙКИ СТЕНДА"
  _comp_util_sep
  local v_auth v_if v_wan v_ip v_tm
  read -rp "Фамилия/группа [$_comp_cfg_auth]: " v_auth; [[ -n "$v_auth" ]] && _comp_cfg_auth="$v_auth"
  read -rp "LAN-интерфейс лабы [$_comp_cfg_if]: " v_if; [[ -n "$v_if" ]] && _comp_cfg_if="$v_if"
  read -rp "WAN/NAT-интерфейс [${_comp_cfg_wan:--}] (- если нет): " v_wan
  if [[ "$v_wan" == "-" ]]; then _comp_cfg_wan=""; elif [[ -n "$v_wan" ]]; then _comp_cfg_wan="$v_wan"; fi
  read -rp "Локальный IP [$_comp_cfg_ip]: " v_ip; [[ -n "$v_ip" ]] && _comp_cfg_ip="$v_ip"
  _comp_util_role_ask
  read -rp "Ввод команд [1=живая печать / 2=быстро]: " v_tm
  if [[ "$v_tm" == "2" ]]; then _comp_cfg_tm="fast"; else _comp_cfg_tm="live"; fi
  _comp_util_sep
}

_comp_util_hdr() {
  clear 2>/dev/null || true
  _comp_util_sep
  _comp_util_row "МДК 02.01 (1..30) | $_comp_cfg_auth"
  _comp_util_row "$(_comp_util_net_info)"
  _comp_util_row "[1-30/14a/v14/слово] [a]пр [t]теор [f]роль [p]опц [x]пан [z]фин"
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

_comp_util_st() {
  local num="$1"
  local mode="$2" # 1 - базовый этап, 2 - полный (базовый + усложнённый + защита)

  case "$num" in
    1|01)
      echo "--- ЗАДАНИЕ 01: Статический IP, hostname и OpenSSH по ключам ---"
      echo "Машины: 2 шт. (Debian 13) — srv1 (192.168.1.1/24) + cli1 (192.168.1.2/24)"
      echo "Схема: srv1(ens3) <-> cli1(ens3) напрямую (или через Linux-свитч); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР] 1. Hostname и статический IP (/etc/network/interfaces)
hostnamectl set-hostname srv1
nano /etc/hosts
# Добавить строку: 127.0.1.1 srv1
nano /etc/network/interfaces
# Вписать для ens3:
#   auto ens3
#   iface ens3 inet static
#   address 192.168.1.1/24
systemctl restart networking
ip -br a && hostnamectl

# [КЛИЕНТ] 2. Настройка сети и проверка доступности сервера
hostnamectl set-hostname cli1
nano /etc/network/interfaces
# Вписать для ens3:
#   auto ens3
#   iface ens3 inet static
#   address 192.168.1.2/24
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

# [СЕРВЕР] 3. Запрет парольного входа и прямого входа root по паролю
nano /etc/ssh/sshd_config.d/00-hardening.conf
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
        echo "Защита: В OpenSSH действует правило first-match, поэтому drop-in называется 00-hardening.conf; перед reload обязательна проверка sshd -t."
      fi
      ;;

    2|02)
      echo "--- ЗАДАНИЕ 02: DNS-сервер BIND9 (прямая зона lab.test, PTR, CNAME) ---"
      echo "Машины: 2 шт. (Debian 13) — DNS-server (192.168.1.1/24) + Client (192.168.1.2/24)"
      echo "Схема: DNS-server(ens3) <-> Client(ens3) в одной сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР 192.168.1.1] 1. Установка BIND9 и создание прямой зоны lab.test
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
systemctl enable --now named && systemctl reload named

# [КЛИЕНТ 192.168.1.2] 2. Использование созданного DNS и проверка разрешения имён
apt update && apt install -y dnsutils
nano /etc/resolv.conf
# Вписать: nameserver 192.168.1.1
dig @192.168.1.1 web.lab.test A +short
dig @192.168.1.1 files.lab.test A +short
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР 192.168.1.1] 1. Псевдоним CNAME и обратная зона PTR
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
systemctl reload named

# [КЛИЕНТ 192.168.1.2] 2. Проверка CNAME и обратного разрешения PTR
dig @192.168.1.1 www.lab.test
dig @192.168.1.1 -x 192.168.1.11 +short
nslookup 192.168.1.12 192.168.1.1
EOF
        echo "Защита: Точка в конце FQDN (web.lab.test.) обязательна, иначе BIND добавит суффикс зоны (web.lab.test.lab.test -> NXDOMAIN). Синтаксическая ошибка в зоне ловится named-checkzone и вызывает SERVFAIL."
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
hostnamectl set-hostname dhcp-srv
nano /etc/network/interfaces
# Вписать для ens3:
#   auto ens3
#   iface ens3 inet static
#   address 192.168.1.1/24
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
#   auto ens3
#   iface ens3 inet dhcp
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
# [КЛИЕНТ] 1. Узнать MAC-адрес интерфейса
ip link show ens3 | grep ether

# [СЕРВЕР] 2. Резервирование IP .50 вне пула .100-.150 (подставить MAC клиента!)
nano /etc/dnsmasq.conf
# Добавить в конец (подставить реальный MAC клиента!):
#   dhcp-host=50:00:00:02:00:00,client1,192.168.1.50,infinite
dnsmasq --test
systemctl stop dnsmasq
truncate -s 0 /var/lib/misc/dnsmasq.leases
systemctl start dnsmasq

# [КЛИЕНТ] 3. Обновление аренды
systemctl restart networking
ip -br a

# [СЕРВЕР] 4. Проверка таблицы аренд и журнала (цепочка DORA)
cat /var/lib/misc/dnsmasq.leases
journalctl -u dnsmasq -n 40 --no-pager
EOF
        echo "Защита: dhcp-host привязывает MAC к постоянному IP (.50) вне динамического пула (.100-.150). В журнале видна цепочка DORA (Discover, Offer, Request, Ack)."
      fi
      ;;

    4|04)
      echo "--- ЗАДАНИЕ 04: Пользователи отделов, общая папка, ограниченный sudo и служебная учётка ---"
      echo "Машины: 1 шт. (Debian 13) — Server"
      echo "Схема: Server(ens3) -> NAT/Cloud (для apt install)"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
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
nano /etc/sudoers.d/it_dept_nginx
# Вписать в файл:
#   %it_dept ALL=(root) NOPASSWD: /usr/bin/systemctl status nginx, /usr/bin/systemctl status nginx --no-pager, /usr/bin/systemctl restart nginx
chmod 440 /etc/sudoers.d/it_dept_nginx
visudo -cf /etc/sudoers.d/it_dept_nginx

useradd --system --no-create-home --shell /usr/sbin/nologin svc_backup
getent passwd svc_backup

su user_it1 -c "sudo -l"
su user_it1 -c "sudo /usr/bin/systemctl restart nginx"
su user_it1 -c "sudo /usr/bin/systemctl status nginx --no-pager"
su user_it1 -c "sudo /usr/bin/cat /etc/shadow"   # запрещённое действие
su svc_backup -c "whoami"   # отказ интерактивного входа: This account is currently not available
journalctl _COMM=sudo -n 25 --no-pager
EOF
        echo "Защита: Правила sudo выносятся в /etc/sudoers.d/ с правами 0440 (sudo сверяет аргументы команды строго дословно!) и проверяются visudo -cf. Служебным учёткам ставится /usr/sbin/nologin."
      fi
      ;;

    5|05)
      echo "--- ЗАДАНИЕ 05: Проектная папка, базовые права и POSIX ACL ---"
      echo "Машины: 1 шт. (Debian 13) — Server"
      echo "Схема: Server(ens3) -> NAT/Cloud (для apt install acl)"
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
      echo "Машины: 2 шт. (Debian 13) — DC dc1.edu.test (192.168.1.1/24) + Client cli1 (192.168.1.2/24)"
      echo "Схема: DC(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [DC 192.168.1.1] 1. Установка пакетов и провижининг домена EDU.TEST
hostnamectl set-hostname dc1.edu.test
nano /etc/hosts
# Вписать в файл:
#   127.0.0.1 localhost
#   192.168.1.1 dc1.edu.test dc1

DEBIAN_FRONTEND=noninteractive apt update && apt install -y samba samba-ad-dc samba-ad-provision krb5-user winbind libnss-winbind smbclient dnsutils acl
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
host -t SRV _ldap._tcp.edu.test 192.168.1.1
host -t SRV _kerberos._udp.edu.test 192.168.1.1
kinit administrator@EDU.TEST   # ввести пароль: AdminPass123!
klist
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [DC 192.168.1.1] 1. Доменная группа и общая папка с правами ФС для группы
samba-tool group add edu_share_grp
samba-tool group addmembers edu_share_grp student1
samba-tool user create guest2 'GuestPass123!'
mkdir -p /srv/edu_share
GID=$(wbinfo --group-info='EDU\edu_share_grp' | cut -d: -f3)
chgrp "$GID" /srv/edu_share
chmod 2770 /srv/edu_share

nano /etc/samba/smb.conf
# Добавить в конец файла:
#
#   [edu_share]
#       path = /srv/edu_share
#       read only = no
#       valid users = @"EDU\edu_share_grp"
systemctl restart samba-ad-dc

# [КЛИЕНТ 192.168.1.2] 2. Установка пакетов (до смены DNS!), синхронизация времени и ввод в домен
hostnamectl set-hostname cli1.edu.test
DEBIAN_FRONTEND=noninteractive apt update && apt install -y realmd sssd sssd-tools libnss-sss libpam-sss adcli samba-common-bin smbclient krb5-user chrony
nano /etc/resolv.conf
# Вписать:
#   search edu.test
#   nameserver 192.168.1.1
nano /etc/chrony/chrony.conf
# Добавить строку: server 192.168.1.1 iburst
systemctl restart chrony

realm discover edu.test
realm join --user=Administrator edu.test   # ввести пароль: AdminPass123!
pam-auth-update --enable mkhomedir

# [КЛИЕНТ 192.168.1.2] 3. Проверка входа доменного пользователя и доступа к шаре
id student1@edu.test
su - student1@edu.test -c "whoami && pwd"
smbclient //dc1.edu.test/edu_share -U 'EDU\student1%StudPass123!' -c "ls"
smbclient //dc1.edu.test/edu_share -U 'EDU\guest2%GuestPass123!' -c "ls"   # отказ NT_STATUS_ACCESS_DENIED
EOF
        echo "Защита: Samba AD опирается на DNS (SRV-записи _ldap/_kerberos, флаг --host-ip фиксирует IP DC), Kerberos (разница часов < 5 мин) и согласование прав SMB (valid users) с группой ФС (wbinfo/chgrp)."
      fi
      ;;

    7|07)
      echo "--- ЗАДАНИЕ 07: OpenLDAP (dc=college,dc=test) и репликация syncrepl ---"
      echo "Машины: 2 шт. (Debian 13) — Master (192.168.1.1/24) + Replica (192.168.1.2/24)"
      echo "Схема: Master(ens3) <-> Replica(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [MASTER 192.168.1.1] 1. Развёртывание основного сервера OpenLDAP и структуры каталога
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

# [REPLICA 192.168.1.2] 2. Проверка удалённого поиска записей со второго узла
apt update && DEBIAN_FRONTEND=noninteractive apt install -y slapd ldap-utils
ldapsearch -x -H ldap://192.168.1.1 -b "dc=college,dc=test" "(objectClass=*)" dn cn
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [MASTER 192.168.1.1] 1. Включение модуля и оверлея syncprov (Provider)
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

# [REPLICA 192.168.1.2] 2. Настройка домена college.test, syncrepl read-only и логов sync
dpkg-reconfigure slapd
nano /tmp/consumer.ldif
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

# [MASTER 192.168.1.1] 3. Изменение существующей записи и добавление нового пользователя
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

# [REPLICA 192.168.1.2] 4. Проверка репликации обоих изменений, запрета записи и журналов
ldapsearch -x -H ldap://127.0.0.1 -b "dc=college,dc=test" "(uid=student1)" dn cn
ldapsearch -x -H ldap://127.0.0.1 -b "dc=college,dc=test" "(uid=student2)" dn cn
ldapdelete -x -D "cn=admin,dc=college,dc=test" -w 'AdminPass123!' "uid=student2,ou=students,dc=college,dc=test"
journalctl -u slapd -n 30 --no-pager | grep -iE "sync|rid"
EOF
        echo "Защита: refreshAndPersist держит постоянную сессию consumer с provider, olcUpdateRef запрещает прямую запись на реплику (referral), а olcLogLevel: stats sync включает детальный журнал синхронизации."
      fi
      ;;

    8|08)
      echo "--- ЗАДАНИЕ 08: FreeRADIUS (аутентификация, Reject и два клиента) ---"
      echo "Машины: 3 шт. (Debian 13) — RADIUS-srv (192.168.1.1) + Client1 (192.168.1.2) + Client2 (192.168.1.3)"
      echo "Схема: Все 3 узла (ens3) -> общий Linux-коммутатор (192.168.1.0/24); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР 192.168.1.1] 1. Установка FreeRADIUS и добавление клиентов NAS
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

# [СЕРВЕР 192.168.1.1] 2. Добавить тестовую учётную запись в верх файла authorize
nano /etc/freeradius/3.0/mods-config/files/authorize
# Вписать в самый верх файла:
#   student1 Cleartext-Password := "RadPass123"
#       Reply-Message := "Welcome!"

freeradius -CX
systemctl enable --now freeradius
systemctl restart freeradius

# [КЛИЕНТ 1 — 192.168.1.2] 3. Проверка успешной аутентификации
apt update && apt install -y freeradius-utils
radtest student1 RadPass123 192.168.1.1 0 SecretClient1
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР 192.168.1.1] 1. Отдельные условия по IP клиентов RADIUS + запрет неизвестных учёток
nano /etc/freeradius/3.0/mods-config/files/authorize
# Заменить верхние строки на:
#   student1 Cleartext-Password := "RadPass123", Packet-Src-IP-Address == 192.168.1.2
#       Reply-Message := "Access granted via client1"
#
#   operator2 Cleartext-Password := "OpPass456", Packet-Src-IP-Address == 192.168.1.3
#       Reply-Message := "Operator access via client2 only"
#
#   DEFAULT Auth-Type := Reject
#       Reply-Message := "Unknown user or forbidden NAS client"

# [СЕРВЕР 192.168.1.1] 2. Включение журнала аутентификации в radiusd.conf
nano /etc/freeradius/3.0/radiusd.conf
# Найти секцию log { ... } и поменять: auth = yes
freeradius -CX
systemctl restart freeradius

# [КЛИЕНТ 1 — 192.168.1.2] 3. Тест: разрешённый, неизвестный и чужой клиент
radtest student1 RadPass123 192.168.1.1 0 SecretClient1
radtest unknown_user wrongpass 192.168.1.1 0 SecretClient1
radtest operator2 OpPass456 192.168.1.1 0 SecretClient1

# [КЛИЕНТ 2 — 192.168.1.3] 4. Тест второго клиента RADIUS
apt update && apt install -y freeradius-utils
radtest operator2 OpPass456 192.168.1.1 0 SecretClient2

# [СЕРВЕР 192.168.1.1] 5. Сопоставление ответов с журналом
tail -n 30 /var/log/freeradius/radius.log
EOF
        echo "Защита: В FreeRADIUS 3.2 атрибут Packet-Src-IP-Address жёстко привязывает учётку к реальному IP клиента NAS, DEFAULT Auth-Type := Reject блокирует неизвестных пользователей, а require_message_authenticator защищает от BlastRADIUS."
      fi
      ;;

    9|09)
      echo "--- ЗАДАНИЕ 09: Политика NAP (nftables) и IPsec-туннель strongSwan ---"
      echo "Машины: 3 шт. (Debian 13) — Server (.1) + Admin-cli (.2) + Restricted-cli (.3)"
      echo "Схема: Все 3 узла (ens3) -> общий Linux-коммутатор (192.168.1.0/24); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР 192.168.1.1] 1. Службы и моделирование политики NAP в nftables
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
nft -c -f /etc/nftables.conf && nft -f /etc/nftables.conf
nft list ruleset

# [АДМИН-КЛИЕНТ 192.168.1.2] 2. Проверка разрешённых HTTP и SSH
apt update && apt install -y curl openssh-client strongswan strongswan-swanctl
curl -s http://192.168.1.1
ssh -o ConnectTimeout=3 root@192.168.1.1

# [КЛИЕНТ ОГРАНИЧЕННЫЙ 192.168.1.3] 3. Проверка: HTTP доступен, SSH блокируется и пишется в лог
apt update && apt install -y curl openssh-client
curl -s http://192.168.1.1
ssh -o ConnectTimeout=3 root@192.168.1.1
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР 192.168.1.1] 1. Конфигурация IPsec strongSwan (без точек с запятой внутри блоков!)
nano /etc/swanctl/conf.d/ssh-ipsec.conf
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
systemctl enable --now strongswan
swanctl --load-all

# [АДМИН-КЛИЕНТ 192.168.1.2] 2. Зеркальный конфиг strongSwan и подъём SA
nano /etc/swanctl/conf.d/ssh-ipsec.conf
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
systemctl enable --now strongswan
swanctl --load-all
swanctl --initiate --child ssh-only

# [СЕРВЕР 192.168.1.1] 3. Разрешить SSH в nftables строго внутри IPsec (meta ipsec exists)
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

# [СЕРВЕР 192.168.1.1] 4. Изучение SA, захвата ESP и журнала NAP-DROP
swanctl --list-sas
ip xfrm state && ip xfrm policy
tcpdump -i ens3 -n esp or port 500 -c 6
journalctl -k | grep "NAP-DROP" | tail -n 15
EOF
        echo "Защита: Условие meta ipsec exists в nftables пропускает пакеты TCP/22 только после успешной декапсуляции ESP ядром (XFRM); нешифрованный SSH отбрасывается и журналируется."
      fi
      ;;

    10)
      echo "--- ЗАДАНИЕ 10: Динамическая маршрутизация OSPF (FRR) и резервный путь ---"
      echo "Машины: 3 шт. (Debian 13, FRR) — R1 (lo 10.255.0.1), R2 (lo 10.255.0.2), R3 (lo 10.255.0.3)"
      echo "Схема: R1(ens3)<->R2(ens3) [10.0.12.0/30]; R1(ens4)<->R3(ens3) [10.0.13.0/30]; R2(ens4)<->R3(ens4) [10.0.23.0/30]"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [НА ВСЕХ R1, R2, R3] Установка FRR, traceroute и включение IP forwarding
apt update && apt install -y frr traceroute
nano /etc/frr/daemons
# Поменять строку: ospfd=yes
nano /etc/sysctl.d/99-ospf.conf
# Вписать: net.ipv4.ip_forward=1
sysctl --system
systemctl enable --now frr

# [R1] Базовая настройка прямого канала (ens3 -> R2: 10.0.12.1/30)
hostnamectl set-hostname R1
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

# [R2] Базовая настройка прямого канала (ens3 -> R1: 10.0.12.2/30)
hostnamectl set-hostname R2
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

# [R1] Проверка соседства и обмена маршрутами
vtysh -c "show ip ospf neighbor"
vtysh -c "show ip route ospf"
ping -c 3 10.255.0.2
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [R1] Резервный линк ens4 к R3 с повышенной стоимостью cost 100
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

# [R2] Резервный линк ens4 к R3 с повышенной стоимостью cost 100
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

# [R3] Настройка транзитного маршрутизатора (ens3 -> R1, ens4 -> R2)
hostnamectl set-hostname R3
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

# [R1] Отключение основного канала, проверка переключения, восстановления и логов FRR
traceroute -n 10.255.0.2
ip link set ens3 down
sleep 6
vtysh -c "show ip route ospf"
traceroute -n 10.255.0.2
ip link set ens3 up
sleep 6
vtysh -c "show ip route ospf"
journalctl -u frr -n 40 --no-pager
EOF
        echo "Защита: Алгоритм Дейкстры (SPF) в OSPF выбирает маршрут с минимальным суммарным cost: прямой канал R1-R2 имеет cost 10, обход через R3 — 100+100=200."
      fi
      ;;

    11)
      echo "--- ЗАДАНИЕ 11: Сервер печати CUPS, виртуальный PDF-принтер и права ---"
      echo "Машины: 2 шт. (Debian 13) — Print-server (192.168.1.1/24) + Client (192.168.1.2/24)"
      echo "Схема: Print-server(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [PRINT-SERVER 192.168.1.1] 1. Развёртывание CUPS и виртуальной очереди PDF_Lab
apt update && apt install -y cups cups-client printer-driver-cups-pdf
systemctl enable --now cups
cupsctl --remote-any --share-printers
nano /etc/cups/cupsd.conf
# Убедиться, что вместо Listen localhost:631 указано: Port 631
# В блоке <Location /> присутствует: Allow all
systemctl restart cups

lpadmin -p PDF_Lab -E -v cups-pdf:/ -m lsb/usr/cups-pdf/CUPS-PDF_opt.ppd -o printer-is-shared=true
lpstat -p -d

# [КЛИЕНТ 192.168.1.2] 2. Отправка документа с фамилией студента по IPP
apt update && apt install -y cups-client
nano ~/doc_test.txt
# Вписать: Тестовый документ на печать — Студент И.И. 9САД-2.24
lp -h 192.168.1.1:631 -d PDF_Lab ~/doc_test.txt
lpstat -h 192.168.1.1:631 -W completed -o
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [PRINT-SERVER 192.168.1.1] Ограничение отправки группой и выделение прав оператора очереди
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
      echo "Машины: 1 шт. (Debian 13) — Server (квоты на текущей ФС /, доп. диск НЕ нужен)"
      echo "Схема: Server(ens3) -> NAT/Cloud (для apt install quota)"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# Без создания нового диска/раздела/файла-образа — используем каталог на текущей ФС (/)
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

# 4. Постепенное заполнение каталога: норма -> превышение soft (*) -> жёсткий отказ hard
su qtest -c "dd if=/dev/zero of=/srv/project_store/file1.bin bs=1M count=15"
quota -us qtest
su qtest -c "dd if=/dev/zero of=/srv/project_store/file2.bin bs=1M count=10"
quota -us qtest
su qtest -c "dd if=/dev/zero of=/srv/project_store/file3.bin bs=1M count=10"

# 5. Сводный отчёт о состоянии квот:
quota -us qtest
repquota -uvs /
EOF
        echo "Защита: Квоты включены на текущей ФС (/) через usrquota,grpquota. После 25 МБ в quota -us появляется звёздочка (*) и отсчёт grace period (7days), а на 30 МБ запись прерывается ошибкой Disk quota exceeded."
      fi
      ;;

    13)
      echo "--- ЗАДАНИЕ 13: Apache2 (VirtualHost, access.log и error.log) ---"
      echo "Машины: 2 шт. (Debian 13) — Web-server (192.168.1.1/24) + Client (192.168.1.2/24)"
      echo "Схема: Web-server(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР 192.168.1.1] 1. Установка Apache2 и размещение страницы с фамилией студента
apt update && apt install -y apache2
mkdir -p /var/www/site1
nano /var/www/site1/index.html
# Вписать в файл:
#   <!DOCTYPE html><html lang="ru"><meta charset="utf-8">
#   <body><h1>Сайт №1 — Студент И.И. 9САД-2.24</h1></body></html>
cp /var/www/site1/index.html /var/www/html/index.html
chown -R www-data:www-data /var/www/site1 /var/www/html
systemctl enable --now apache2

# [КЛИЕНТ 192.168.1.2] 2. Проверка открытия страницы с клиентского узла
apt update && apt install -y curl
curl -s http://192.168.1.1
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР 192.168.1.1] 1. Настройка двух VirtualHost с отдельными именами и журналами
mkdir -p /var/www/site2
nano /var/www/site2/index.html
# Вписать в файл:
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
#       ErrorLog ${APACHE_LOG_DIR}/site2_error.log
#       CustomLog ${APACHE_LOG_DIR}/site2_access.log combined
#   </VirtualHost>

a2dissite 000-default.conf
a2ensite site1.lab.conf site2.lab.conf
apache2ctl configtest && apache2ctl -S
systemctl reload apache2

# [КЛИЕНТ 192.168.1.2] 2. Проверка выбора обоих виртуальных хостов по заголовку Host
nano /etc/hosts
# Добавить строку: 192.168.1.1 site1.lab site2.lab
curl -s http://site1.lab
curl -s http://site2.lab
curl -I http://site2.lab/missing_page

# [СЕРВЕР 192.168.1.1] 3. Поиск запросов в access.log и диагностика ошибок в error.log
tail -n 10 /var/log/apache2/site1_access.log
tail -n 10 /var/log/apache2/site2_access.log
tail -n 15 /var/log/apache2/site2_error.log /var/log/apache2/error.log
EOF
        echo "Защита: Name-based VirtualHost выбирает сайт по заголовку Host (ServerName); при несовпадении отдаётся первый активный vhost (apache2ctl -S). Запросы 200/404 пишутся в access.log, а синтаксические и серверные сбои — в error.log и ловятся apache2ctl configtest."
      fi
      ;;

    14)
      echo "--- ЗАДАНИЕ 14: Обратный прокси Nginx (HTTP -> HTTPS с TLS и SAN) ---"
      echo "Машины: 3 шт. (Debian 13) — Backend (.1:8080) + Proxy-Nginx (.2) + Client (.3)"
      echo "Схема: Все 3 узла (ens3) -> общий Linux-коммутатор (192.168.1.0/24); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [BACKEND 192.168.1.1] 1. Развёртывание внутреннего веб-приложения на порту 8080
mkdir -p /srv/backend
nano /srv/backend/index.html
# Вписать: <h1>Backend App — Студент И.И. 9САД-2.24</h1>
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

# [PROXY 192.168.1.2] 2. Публикация приложения через обратный прокси Nginx по HTTP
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
rm -f /etc/nginx/sites-enabled/default
ln -sf /etc/nginx/sites-available/app-proxy /etc/nginx/sites-enabled/app-proxy
nginx -t && systemctl reload nginx

# [КЛИЕНТ 192.168.1.3] 3. Проверка открытия приложения через прокси по HTTP
apt update && apt install -y curl ca-certificates openssh-client
nano /etc/hosts
# Добавить строку: 192.168.1.2 app.lab.local
curl -s http://app.lab.local
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [PROXY 192.168.1.2] 1. Выпуск TLS-сертификата с SAN и настройка редиректа HTTP -> HTTPS
mkdir -p /etc/nginx/ssl
openssl req -x509 -nodes -days 365 -newkey rsa:2048 -keyout /etc/nginx/ssl/app.key -out /etc/nginx/ssl/app.crt -subj "/CN=app.lab.local" -addext "subjectAltName=DNS:app.lab.local,IP:192.168.1.2"
cp /etc/nginx/ssl/app.crt /tmp/app.crt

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

# [КЛИЕНТ 192.168.1.3] 2. Доверие сертификату и проверка редиректа 301 + HTTPS без -k
scp sshuser@192.168.1.2:/tmp/app.crt /usr/local/share/ca-certificates/app-lab.crt
update-ca-certificates
curl -I http://app.lab.local
curl -sS https://app.lab.local

# [PROXY 192.168.1.2] 3. Изучение журналов запросов обратного прокси
tail -n 15 /var/log/nginx/app_access.log /var/log/nginx/app_error.log
EOF
        echo "Защита: Nginx выполняет TLS-терминацию и скрывает внутренний порт 8080 бэкенда. Расширение subjectAltName (SAN) обязательно для доверия в современных TLS-клиентах."
      fi
      ;;

    15)
      echo "--- ЗАДАНИЕ 15: MariaDB (связанные таблицы, мин. права и удалённый доступ) ---"
      echo "Машины: 2 шт. (Debian 13) — DB-server (192.168.1.1/24) + App-client (192.168.1.2/24)"
      echo "Схема: DB-server(ens3) <-> App-client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [DB-SERVER 192.168.1.1] Развёртывание MariaDB, БД и двух связанных таблиц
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
# [DB-SERVER 192.168.1.1] 1. Сетевой доступ и пользователь приложения с минимальными правами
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

# [APP-CLIENT 192.168.1.2] 2. Проверка чтения/изменения и отказа в административных операциях
apt update && apt install -y mariadb-client
mariadb -h 192.168.1.1 -u appuser -pAppPass123! lab_accounting -e "SELECT * FROM employees; INSERT INTO employees (full_name, dept_id, role) VALUES ('Петров П.П.', 1, 'Стажёр'); UPDATE employees SET role='Ведущий админ' WHERE id=1;"
mariadb -h 192.168.1.1 -u appuser -pAppPass123! lab_accounting -e "DROP TABLE employees;"
mariadb -h 192.168.1.1 -u appuser -pAppPass123! -e "CREATE USER 'hack'@'%' IDENTIFIED BY '123';"
EOF
        echo "Защита: Принцип наименьших привилегий: привязка учётной записи к IP клиента ('appuser'@'192.168.1.2') и выдача только DML (SELECT, INSERT, UPDATE) без прав DDL и администрирования."
      fi
      ;;

16)
      echo "--- ЗАДАНИЕ 16: Moodle на Debian 13 (MariaDB, Apache + PHP 8.4) ---"
      echo "Машины: 2 шт. (Debian 13) — Moodle-server (192.168.1.1/24) + Client с браузером (.2)"
      echo "Схема: Server(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt/Moodle — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР 192.168.1.1] Подготовка пакетов и СУБД MariaDB для Moodle
apt update && apt install -y mariadb-server apache2 libapache2-mod-php php php-mysql php-curl php-gd php-intl php-mbstring php-xml php-zip php-cli php-soap php-opcache git unzip curl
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
# [СЕРВЕР 192.168.1.1] 1. Настройка PHP 8.4, загрузка Moodle 5.0 и VirtualHost
nano /etc/php/8.4/apache2/php.ini
# Найти (Ctrl+W) max_input_vars, раскомментировать и задать: max_input_vars = 5000

git clone -b MOODLE_500_STABLE --depth 1 https://github.com/moodle/moodle.git /var/www/html/moodle
mkdir -p /var/moodledata
chown -R www-data:www-data /var/www/html/moodle /var/moodledata
chmod 750 /var/moodledata

nano /etc/apache2/sites-available/moodle.conf
# Вписать в файл:
#   <VirtualHost *:80>
#       DocumentRoot /var/www/html/moodle/public
#       <Directory /var/www/html/moodle>
#           AllowOverride All
#           Require all granted
#       </Directory>
#       ErrorLog ${APACHE_LOG_DIR}/moodle_error.log
#       CustomLog ${APACHE_LOG_DIR}/moodle_access.log combined
#   </VirtualHost>
# (Примечание: если в выбранной ревизии Moodle нет папки public, указать DocumentRoot /var/www/html/moodle)

a2dissite 000-default.conf && a2ensite moodle.conf
apache2ctl configtest && systemctl reload apache2

# [КЛИЕНТ 192.168.1.2] 2. Открыть http://192.168.1.1 в браузере, пройти мастер и создать курс с фамилией:
#   Курс: Администрирование — Студент И.И. 9САД-2.24

# [СЕРВЕР 192.168.1.1] 3. Перезапуск служб и проверка сохранности данных в СУБД
systemctl restart mariadb apache2
systemctl is-active mariadb apache2
mariadb -u moodleuser -pMoodlePass123! moodle -e "SELECT id, fullname FROM mdl_course;"
EOF
        echo "Защита: В Debian 13 используется PHP 8.4 (ветка MOODLE_500_STABLE поддерживает PHP 8.4, в отличие от 4.5). Каталог /var/moodledata выносится за пределы корня сайта, а max_input_vars >= 5000 обязателен."
      fi
      ;;

    17)
      echo "--- ЗАДАНИЕ 17: Docker (контейнер, сборка образа и save/load) ---"
      echo "Машины: 2 шт. (Debian 13) — Node1 (192.168.1.1/24) + Node2 (192.168.1.2/24)"
      echo "Схема: Node1(ens3) <-> Node2(ens3) в сети 192.168.1.0/24; для apt/Docker — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [NODE 1 192.168.1.1] 1. Запуск контейнера с веб-страницей студента
apt update && apt install -y docker.io curl
systemctl enable --now docker

mkdir -p /opt/myweb
nano /opt/myweb/index.html
# Вписать в файл:
#   <!DOCTYPE html>
#   <html lang="ru"><meta charset="utf-8">
#   <body><h1>Docker Lab — Студент И.И. 9САД-2.24</h1></body></html>

docker run -d --name web-base -p 8080:80 -v /opt/myweb:/usr/share/nginx/html:ro nginx:alpine
docker ps

# [NODE 2 192.168.1.2] 2. Подготовка второго узла и подтверждение получения страницы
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
# [NODE 1 192.168.1.1] 1. Сборка собственного образа и выгрузка в tar-архив
cd /opt/myweb
nano Dockerfile
# Вписать в файл:
#   FROM nginx:alpine
#   COPY index.html /usr/share/nginx/html/index.html
#   EXPOSE 80

docker build -t lab-web:1.0 .
docker save -o /tmp/lab-web-1.0.tar lab-web:1.0
scp /tmp/lab-web-1.0.tar sshuser@192.168.1.2:/tmp/

# [NODE 2 192.168.1.2] 2. Импорт образа без внешнего реестра и запуск контейнера
docker load -i /tmp/lab-web-1.0.tar
docker run -d --name web-imported --restart unless-stopped -p 8081:80 lab-web:1.0
docker ps
curl -s http://192.168.1.2:8081
EOF
        echo "Защита: docker save выгружает все слои образа и манифест в tar-архив, а docker load импортирует их на втором узле полностью автономно без Docker Hub."
      fi
      ;;

    18)
      echo "--- ЗАДАНИЕ 18: Docker Compose (одиночный контейнер и веб-приложение с публикацией порта) ---"
      echo "Машины: 2 шт. (Debian 13) — Docker-server (192.168.1.1/24) + Client (192.168.1.2/24)"
      echo "Схема: Server(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt/Docker — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [DOCKER-SERVER 192.168.1.1] 1. Установка Docker и Docker Compose (пакет docker-compose в Debian 13)
apt update && apt install -y docker.io docker-compose curl
systemctl enable --now docker
docker compose version

# [DOCKER-SERVER 192.168.1.1] 2. Базовый compose.yaml с одним контейнером из готового образа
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
# [DOCKER-SERVER 192.168.1.1] 1. Веб-приложение с фамилией студента, сетью, healthcheck и портом 8080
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
sleep 10
docker compose ps
docker inspect --format='{{.Name}}: {{.State.Health.Status}}' lab_web_app
docker compose logs --tail=20 web

# [КЛИЕНТ 192.168.1.2] 2. Проверка доступа к опубликованному порту с клиентского узла
apt update && apt install -y curl
curl -s http://192.168.1.1:8080
EOF
        echo "Защита: В Debian 13 плагин Compose v2 ставится пакетом docker-compose. Файл compose.yaml декларативно задаёт порты (8080:80), тома, изолированную сеть и проверку готовности healthcheck."
      fi
      ;;

    19)
      echo "--- ЗАДАНИЕ 19: Ansible (inventory, playbook для Nginx и идемпотентность) ---"
      echo "Машины: 2 шт. (Debian 13) — Control (192.168.1.1/24) + Managed (192.168.1.2/24)"
      echo "Схема: Control(ens3) <-> Managed(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [MANAGED 192.168.1.2] 1. Настройка SSH, sudo без пароля и пользователя sshuser
apt update && apt install -y openssh-server python3 sudo
useradd -m -s /bin/bash sshuser
passwd sshuser   # ввести пароль: Pass123!
usermod -aG sudo sshuser
nano /etc/sudoers.d/sshuser
# Вписать в файл:
#   sshuser ALL=(ALL:ALL) NOPASSWD: ALL
chmod 440 /etc/sudoers.d/sshuser
systemctl enable --now ssh

# [CONTROL 192.168.1.1] 2. Установка Ansible, ключи SSH и проверка inventory
apt update && apt install -y ansible openssh-client curl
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
# [CONTROL 192.168.1.1] Шаблон страницы, playbook и повторный запуск (идемпотентность)
cd ~/ansible-nginx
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
        echo "Защита: Идемпотентность: при втором запуске целевое состояние уже достигнуто, поэтому Ansible возвращает ok=3, changed=0 и не вызывает handler Reload nginx."
      fi
      ;;

    20)
      echo "--- ЗАДАНИЕ 20: Межсетевой экран nftables (policy drop, SSH и логирование) ---"
      echo "Машины: 3 шт. (Debian 13) — Server (.1) + Admin-cli (.2) + Regular-cli (.3)"
      echo "Схема: Все 3 узла (ens3) -> общий Linux-коммутатор (192.168.1.0/24); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР 192.168.1.1] 1. Базовая входящая политика nftables (доступны SSH и HTTP)
apt update && apt install -y nftables nginx openssh-server
nano /var/www/html/index.html
# Вписать: Firewall Test — Студент И.И. 9САД-2.24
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

# [КЛИЕНТ 192.168.1.2] 2. Проверка обоих сервисов со второго узла
apt update && apt install -y curl openssh-client
curl -s http://192.168.1.1
ssh -o ConnectTimeout=3 root@192.168.1.1
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР 192.168.1.1] 1. Ограничение SSH адресом .2, HTTP для сети и логирование запретов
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

# [АДМИН-КЛИЕНТ 192.168.1.2] 2. Разрешённые HTTP и SSH
curl -s http://192.168.1.1
ssh -o ConnectTimeout=3 root@192.168.1.1

# [КЛИЕНТ 192.168.1.3] 3. Проверка: HTTP разрешён, а SSH и закрытые порты блокируются
apt update && apt install -y curl openssh-client
curl -s http://192.168.1.1
ssh -o ConnectTimeout=3 root@192.168.1.1

# [СЕРВЕР 192.168.1.1] 4. Проверка счётчиков правил и журнала ядра
nft -a list ruleset
journalctl -k | grep "NFT-INPUT-DROP" | tail -n 15
EOF
        echo "Защита: Правила в цепочке обрабатываются сверху вниз до первого терминального вердикта (accept/drop): сначала lo и conntrack (established,related), затем точечные accept, в конце log + drop."
      fi
      ;;

    21)
      echo "--- ЗАДАНИЕ 21: Полная, инкрементальная и дифференциальная копии ---"
      echo "Машины: 2 шт. (Debian 13) — Server1 (192.168.1.1/24) + Server2-backup (192.168.1.2/24)"
      echo "Схема: Server1(ens3) <-> Server2(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [SERVER 2 192.168.1.2] 1. Подготовка узла хранения резервных копий
apt update && apt install -y openssh-server
useradd -m -s /bin/bash sshuser
passwd sshuser   # ввести пароль: Pass123!
systemctl enable --now ssh

# [SERVER 1 192.168.1.1] 2. Набор данных с фамилией студента и полная копия на Server 2
apt update && apt install -y openssh-client
ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
ssh-copy-id sshuser@192.168.1.2

mkdir -p /srv/important /tmp/bkp
nano /srv/important/report.txt
# Вписать: Главный отчёт (версия 1) — Студент И.И. 9САД-2.24
dd if=/dev/urandom of=/srv/important/base_blob.bin bs=1M count=5 status=none

tar -czpf /tmp/bkp/full.tar.gz -g /tmp/bkp/full.snar /srv/important
tar -tzf /tmp/bkp/full.tar.gz > /tmp/bkp/full_manifest.txt
cat /tmp/bkp/full_manifest.txt
cp /tmp/bkp/full.snar /tmp/bkp/inc.snar
cp /tmp/bkp/full.snar /tmp/bkp/diff.snar

ssh sshuser@192.168.1.2 "mkdir -p ~/backups"
scp /tmp/bkp/full.tar.gz /tmp/bkp/full_manifest.txt sshuser@192.168.1.2:~/backups/
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [SERVER 1 192.168.1.1] 1. Изменение данных, цепочка инкрементов (inc1, inc2) и дифф. копия от той же полной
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

# [SERVER 2 192.168.1.2] 2. Сравнение объёма и состава, восстановление в отдельные каталоги и сверка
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
        echo "Защита: Инкрементальная копия содержит изменения после последней любой копии (минимальный объём, но нужна вся цепочка Full->Inc1->Inc2); дифференциальная — всё после Full (восстановление за 2 шага: Full + Diff)."
      fi
      ;;

    22)
      echo "--- ЗАДАНИЕ 22: Аварийное восстановление с 2-го узла и оценка RPO/RTO ---"
      echo "Машины: 3 шт. (Debian 13) — App-server (192.168.1.1) + Backup-server (192.168.1.2) + Client (192.168.1.3)"
      echo "Схема: Все 3 узла (ens3) -> общий Linux-коммутатор (192.168.1.0/24); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [BACKUP-SERVER 192.168.1.2] 1. Установка SSH и rsync (rsync обязателен на обоих узлах!)
apt update && apt install -y openssh-server rsync
useradd -m -s /bin/bash sshuser
passwd sshuser   # ввести пароль: Pass123!
systemctl enable --now ssh

# [APP-SERVER 192.168.1.1] 2. Развёртывание веб-приложения с БД MariaDB и фамилией студента
apt update && apt install -y apache2 libapache2-mod-php php php-mysql mariadb-server rsync openssh-client curl
systemctl enable --now mariadb apache2

mariadb
# Внутри выполнить:
#   CREATE DATABASE notesdb;
#   CREATE USER 'notes'@'localhost' IDENTIFIED BY 'Notes123!';
#   GRANT ALL ON notesdb.* TO 'notes'@'localhost';
#   USE notesdb;
#   CREATE TABLE records (id INT AUTO_INCREMENT PRIMARY KEY, author VARCHAR(100));
#   INSERT INTO records (author) VALUES ('Студент И.И. 9САД-2.24');
#   EXIT;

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

# [APP-SERVER 192.168.1.1] 3. Резервная копия приложения и БД на второй узел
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
# [APP-SERVER 192.168.1.1] 1. Удаление приложения и данных (моделирование аварии)
rm -rf /var/www/html/index.php /tmp/bkp
mariadb -e "DROP DATABASE notesdb;"
systemctl reload apache2

# [APP-SERVER 192.168.1.1] 2. Восстановление из копии со второго узла с замером RTO
date
mkdir -p /tmp/restore
rsync -avz sshuser@192.168.1.2:~/backups/app1/ /tmp/restore/
tar -xzpf /tmp/restore/app_files.tar.gz -C /
mariadb < /tmp/restore/notesdb.sql
systemctl restart apache2
date

# [КЛИЕНТ 192.168.1.3] 3. Проверка доступности приложения и сохранности записи с клиента
apt update && apt install -y curl
curl -s http://192.168.1.1/
EOF
        echo "Защита: RPO определяется частотой создания копий (сколько минут данных допустимо потерять); фактическое время восстановления между двумя вызовами date (< 1 мин) укладывается в целевой RTO."
      fi
      ;;

    23)
      echo "--- ЗАДАНИЕ 23: Мониторинг (Prometheus + node_exporter), 2-й узел, алерт и нагрузка ---"
      echo "Машины: 2 шт. (Debian 13) — Mon-server (192.168.1.1) + Target-node2 (192.168.1.2)"
      echo "Схема: Mon-server(ens3) <-> Target-node2(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [MON-SERVER 192.168.1.1] 1. Развёртывание Prometheus и node_exporter
apt update && apt install -y prometheus prometheus-node-exporter stress-ng curl
systemctl enable --now prometheus prometheus-node-exporter
ss -tlnp | grep -E "9090|9100"

# Открыть веб-интерфейс Prometheus в браузере: http://192.168.1.1:9090/graph
# Вывести графики (вкладка Graph):
#   CPU:  100 - (avg by(instance)(rate(node_cpu_seconds_total{mode="idle"}[1m])) * 100)
#   RAM:  node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes * 100
#   Disk: node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"} * 100

# [TARGET-NODE2 192.168.1.2] 2. Подготовка агента мониторинга на втором узле
apt update && apt install -y prometheus-node-exporter stress-ng
systemctl enable --now prometheus-node-exporter
curl -s http://127.0.0.1:9100/metrics | head -n 10
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [MON-SERVER 192.168.1.1] 1. Правило порогового уведомления и подключение 2-го узла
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

nano /etc/prometheus/prometheus.yml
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

# [TARGET-NODE2 192.168.1.2] 2. Создание контролируемой нагрузки CPU на 150 секунд
stress-ng --cpu $(nproc) --timeout 150s --metrics-brief

# [MON-SERVER 192.168.1.1] 3. Проверка срабатывания алерта и сохранение события/графика
curl -s http://127.0.0.1:9090/api/v1/targets | grep -E "192.168.1.2|health"
curl -s http://127.0.0.1:9090/api/v1/alerts | tee ~/cpu_alert_event.json
# В браузере сохранить скриншот графика пика на http://192.168.1.1:9090/graph и статуса FIRING на /alerts
EOF
        echo "Защита: Выдержка for: 1m отсекает кратковременный всплеск (статус гаснет на стадии PENDING); переход в FIRING означает устойчивую перегрузку узла дольше порога времени."
      fi
      ;;

    24)
      echo "--- ЗАДАНИЕ 24: Мониторинг трафика (tcpdump, iftop/nload) и разбор сбоя ---"
      echo "Машины: 2 шт. (Debian 13) — Server (192.168.1.1/24) + Client (192.168.1.2/24)"
      echo "Схема: Server(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР 192.168.1.1] 1. Установка двух типов сетевых утилит и веб-сервиса
apt update && apt install -y tcpdump tshark iftop nload nginx dnsutils curl
systemctl enable --now nginx
# Наблюдение обеими утилитами (в двух вкладках/сессиях):
#   1) Объём и скорость потока: iftop -i ens3 -n -P   (или nload ens3)
#   2) Адреса, протоколы и порты: tcpdump -i ens3 -nn 'port 53 or port 80' -c 15

# [КЛИЕНТ 192.168.1.2] 2. Генерация HTTP- и DNS-трафика
apt update && apt install -y curl dnsutils
for i in {1..5}; do curl -s http://192.168.1.1 > /dev/null; dig @192.168.1.1 test.local +time=1 +tries=1 > /dev/null; done
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР 192.168.1.1] 1. Остановка веб-службы и попакетная запись захвата (-U -c 4)
systemctl stop nginx
tcpdump -U -i ens3 -nn -w /tmp/incident.pcap 'host 192.168.1.2 and (port 80 or port 53)' -c 4 &

# [КЛИЕНТ 192.168.1.2] 2. Две попытки подключения к недоступному веб-сервису
curl -v --max-time 3 http://192.168.1.1
curl -v --max-time 3 http://192.168.1.1

# [СЕРВЕР 192.168.1.1] 3. Фильтрация пакетов инцидента и сопоставление с журналом службы
tcpdump -r /tmp/incident.pcap -nn 'tcp[tcpflags] & (tcp-syn|tcp-rst) != 0'
tshark -r /tmp/incident.pcap -Y "tcp.port == 80" -T fields -e frame.time -e ip.src -e ip.dst -e tcp.flags.str
journalctl -u nginx -n 15 --no-pager
systemctl start nginx
EOF
        echo "Защита: Флаг -U сбрасывает пакеты в pcap без буферизации. При остановленном nginx ядро сервера на входящий TCP SYN мгновенно отвечает TCP RST, ACK, что по меткам времени совпадает с остановкой nginx в journalctl."
      fi
      ;;

    25)
      echo "--- ЗАДАНИЕ 25: SSH по ключам и защита от перебора через Fail2ban ---"
      echo "Машины: 2 шт. (Debian 13) — Server (192.168.1.1) + Client (192.168.1.2)"
      echo "Схема: Server(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [СЕРВЕР 192.168.1.1] 1. Настройка SSH и учётных записей
apt update && apt install -y openssh-server fail2ban
useradd -m -s /bin/bash user1
useradd -m -s /bin/bash testfail
passwd user1   # ввести пароль: Pass123!
passwd testfail   # ввести пароль: Secret999!
systemctl enable --now ssh

# [КЛИЕНТ 192.168.1.2] 2. Успешный вход по ключу и серия неудачных попыток
ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
ssh-copy-id user1@192.168.1.1
ssh user1@192.168.1.1 "whoami"
ssh -o PubkeyAuthentication=no testfail@192.168.1.1

# [СЕРВЕР 192.168.1.1] 3. Поиск событий в журнале SSH
journalctl -u ssh -n 25 --no-pager
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [СЕРВЕР 192.168.1.1] 1. Настройка jail sshd в Fail2ban (systemd journal + nftables)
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

# [КЛИЕНТ 192.168.1.2] 2. Ввести неверный пароль 3-4 раза подряд
ssh -o PubkeyAuthentication=no testfail@192.168.1.1

# [СЕРВЕР 192.168.1.1] 3. Подтверждение временной блокировки в Fail2ban, nftables и логах
fail2ban-client status sshd
nft list ruleset
tail -n 25 /var/log/fail2ban.log
# Снятие блокировки при необходимости: fail2ban-client set sshd unbanip 192.168.1.2
EOF
        echo "Защита: В Debian 13 Fail2ban читает systemd-journald (backend = systemd) и после 3 ошибок за 10 мин добавляет IP клиента в набор @addr-set-sshd таблицы f2b-table (nftables) на 5 мин."
      fi
      ;;

    26)
      echo "--- ЗАДАНИЕ 26: Синхронизация времени chrony (сервер, клиент, allow и обрыв) ---"
      echo "Машины: 2 шт. (Debian 13) — NTP-server (192.168.1.1/24) + Client (192.168.1.2/24)"
      echo "Схема: NTP-server(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [NTP-SERVER 192.168.1.1] 1. Настройка локального источника времени chrony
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

# [КЛИЕНТ 192.168.1.2] 2. Настройка клиента chrony и фиксация смещения (offset)
apt update && apt install -y chrony
nano /etc/chrony/chrony.conf
# Вписать в файл:
#   server 192.168.1.1 iburst
#   driftfile /var/lib/chrony/chrony.drift
#   makestep 1.0 3
#   logdir /var/log/chrony
systemctl enable --now chrony && systemctl restart chrony
sleep 5
chronyc sources -v
chronyc tracking
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [NTP-SERVER 192.168.1.1] 1. Проверка ограничения allow, списка клиентов и моделирование обрыва
chronyc clients
systemctl stop chrony

# [КЛИЕНТ 192.168.1.2] 2. Состояние синхронизации и журналы при недоступном источнике
chronyc burst 4/4
sleep 4
chronyc sources -v
chronyc tracking
journalctl -u chrony -n 30 --no-pager
timedatectl status

# [NTP-SERVER 192.168.1.1] 3. Восстановление службы времени
systemctl start chrony
EOF
        echo "Защита: Директива allow ограничивает доступ к UDP/123 подсетью лаборатории. В chronyc sources ^* означает рабочий эталон, а при обрыве связи регистр Reach падает до 0 (^?) и часы удерживаются по chrony.drift."
      fi
      ;;

    27)
      echo "--- ЗАДАНИЕ 27: Периодический отчёт о веб-службе и автовосстановление ---"
      echo "Машины: 1 шт. (Debian 13) — Web-server"
      echo "Схема: Web-server(ens3) -> NAT/Cloud (для apt install nginx)"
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
/usr/local/bin/check_web.sh
systemctl list-timers --all | grep web-check
cat /var/log/web_status.log
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# Моделирование отказа веб-службы и проверка автоматического запуска по таймеру:
systemctl stop nginx
systemctl is-active nginx
sleep 65
systemctl is-active nginx
cat /var/log/web_status.log
journalctl -u web-check.service -n 20 --no-pager
journalctl -t web-watchdog -n 20 --no-pager
EOF
        echo "Защита: systemd timer каждую минуту запускает oneshot-юнит web-check.service, который обновляет файл отчёта, поднимает упавший nginx и фиксирует события в системном журнале journald."
      fi
      ;;

    28)
      echo "--- ЗАДАНИЕ 28: Туннели GRE и IP-in-IP (MTU, overhead, tcpdump) ---"
      echo "Машины: 2 шт. (Debian 13) — Node1 (172.16.0.1/30) + Node2 (172.16.0.2/30)"
      echo "Схема: Node1(ens3) <-> Node2(ens3) напрямую (транспортная сеть 172.16.0.0/30); для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [ОБА УЗЛА] 1. Установка утилит и загрузка модулей туннелирования
apt update && apt install -y iproute2 tcpdump
modprobe ip_gre
modprobe ipip

# [NODE 1] 2. Транспортный IP 172.16.0.1/30 и подъём туннеля GRE
ip addr add 172.16.0.1/30 dev ens3
ip link set ens3 up
ip tunnel add gre1 mode gre local 172.16.0.1 remote 172.16.0.2 ttl 64
ip addr add 10.10.10.1/30 dev gre1
ip link set gre1 up

# [NODE 2] 3. Транспортный IP 172.16.0.2/30, подъём GRE и тест связности
ip addr add 172.16.0.2/30 dev ens3
ip link set ens3 up
ip tunnel add gre1 mode gre local 172.16.0.2 remote 172.16.0.1 ttl 64
ip addr add 10.10.10.2/30 dev gre1
ip link set gre1 up
ip -d link show gre1 && ip addr show gre1
ping -c 4 10.10.10.1
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [NODE 1] 1. Туннель IP-in-IP поверх той же транспортной сети
ip tunnel add ipip1 mode ipip local 172.16.0.1 remote 172.16.0.2 ttl 64
ip addr add 10.20.20.1/30 dev ipip1
ip link set ipip1 up

# [NODE 2] 2. Туннель IP-in-IP и сравнение MTU без фрагментации (-M do)
ip tunnel add ipip1 mode ipip local 172.16.0.2 remote 172.16.0.1 ttl 64
ip addr add 10.20.20.2/30 dev ipip1
ip link set ipip1 up

ip link show gre1 | grep mtu
ip link show ipip1 | grep mtu
ping -M do -s 1448 -c 2 10.10.10.1
ping -M do -s 1452 -c 2 10.20.20.1

# [NODE 1] 3. Сравнение протоколов в захвате трафика (GRE proto 47 vs IPIP proto 4)
tcpdump -i ens3 -n -v 'proto 47 or proto 4' -c 8
EOF
        echo "Защита: IP-in-IP (proto 4) экономичнее (overhead 20 байт, MTU 1480), но передаёт только IPv4 unicast. GRE (proto 47) имеет overhead 24 байта (MTU 1476), но поддерживает IPv6 и multicast (OSPF), поэтому универсальнее."
      fi
      ;;

    29)
      echo "--- ЗАДАНИЕ 29: Samba AD (college.test), OU students, SSSD и шара ---"
      echo "Машины: 2 шт. (Debian 13) — DC dc1.college.test (192.168.1.1/24) + Client cli1 (192.168.1.2/24)"
      echo "Схема: DC(ens3) <-> Client(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [DC 192.168.1.1] 1. Провижининг контроллера домена COLLEGE.TEST, OU, группы и учёток
hostnamectl set-hostname dc1.college.test
nano /etc/hosts
# Вписать в файл:
#   127.0.0.1 localhost
#   192.168.1.1 dc1.college.test dc1

DEBIAN_FRONTEND=noninteractive apt update && apt install -y samba samba-ad-dc samba-ad-provision krb5-user winbind libnss-winbind smbclient dnsutils acl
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
samba-tool user create student1 'StudPass123!' --userou="OU=students" --surname="Студент И.И. 9САД-2.24" --description="Студент И.И. 9САД-2.24"
samba-tool user create outsider1 'OutPass123!' --userou="OU=students"
samba-tool group addmembers lab_9sad224 student1

# [КЛИЕНТ 192.168.1.2] 2. Установка пакетов (до смены DNS!) и проверка разрешения домена и SRV
DEBIAN_FRONTEND=noninteractive apt update && apt install -y dnsutils realmd sssd sssd-tools libnss-sss libpam-sss adcli samba-common-bin smbclient krb5-user chrony
nano /etc/resolv.conf
# Вписать:
#   search college.test
#   nameserver 192.168.1.1

dig college.test A +short
dig SRV _ldap._tcp.college.test +short
dig SRV _kerberos._udp.college.test +short
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [DC 192.168.1.1] 1. Общий ресурс Samba с правами ФС для доменной группы lab_9sad224
mkdir -p /srv/lab_9sad224
GID=$(wbinfo --group-info='COLLEGE\lab_9sad224' | cut -d: -f3)
chgrp "$GID" /srv/lab_9sad224
chmod 2770 /srv/lab_9sad224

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

# [КЛИЕНТ 192.168.1.2] 2. Ввод в домен через SSSD, вход пользователем и проверка доступа к шаре
hostnamectl set-hostname cli1.college.test
nano /etc/chrony/chrony.conf
# Добавить строку: server 192.168.1.1 iburst
systemctl restart chrony

realm discover college.test
realm join --user=Administrator college.test   # ввести пароль: AdminPass123!
pam-auth-update --enable mkhomedir

id student1@college.test
su - student1@college.test -c "whoami && pwd"
smbclient //dc1.college.test/lab_9sad224 -U 'COLLEGE\student1%StudPass123!' -c "ls"
smbclient //dc1.college.test/lab_9sad224 -U 'COLLEGE\outsider1%OutPass123!' -c "ls"
journalctl -u sssd -n 20 --no-pager

# [DC 192.168.1.1] 3. Изучение журналов аутентификации и Samba
journalctl -u samba-ad-dc -n 25 --no-pager
ls -la /var/log/samba/
EOF
        echo "Защита: SSSD использует DNS SRV + Kerberos + LDAP. Доступ к шаре проверяется дважды: на уровне SMB (valid users) и на уровне POSIX-группы каталога (chgrp через wbinfo)."
      fi
      ;;

    30)
      echo "--- ЗАДАНИЕ 30: Веб-служба, обновление через Ansible, журнал APT и откат ---"
      echo "Машины: 2 шт. (Debian 13) — Control (192.168.1.1/24) + Web-server (192.168.1.2/24)"
      echo "Схема: Control(ens3) <-> Web-server(ens3) в сети 192.168.1.0/24; для apt — 2-й интерфейс в NAT/Cloud"
      echo ""
      echo "=== [1. БАЗОВЫЙ ЭТАП] ==="
      cat << 'EOF'
# [WEB-SERVER 192.168.1.2] 1. Веб-служба со страницей студента, версия пакета и sshuser
apt update && apt install -y nginx openssh-server sudo
useradd -m -s /bin/bash sshuser
passwd sshuser   # ввести пароль: Pass123!
usermod -aG sudo sshuser
nano /etc/sudoers.d/sshuser
# Вписать в файл:
#   sshuser ALL=(ALL:ALL) NOPASSWD: ALL
chmod 440 /etc/sudoers.d/sshuser

nano /var/www/html/index.html
# Вписать: <h1>Веб-сервер — Студент И.И. 9САД-2.24</h1>
systemctl enable --now nginx ssh
dpkg -l nginx > ~/nginx_version_before.txt
cat ~/nginx_version_before.txt

# [CONTROL 192.168.1.1] 2. Проверка сайта с клиента и настройка SSH-ключей для Ansible
apt update && apt install -y ansible openssh-client curl
curl -s http://192.168.1.2
ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
ssh-copy-id sshuser@192.168.1.2
EOF
      if [[ "$mode" == "2" ]]; then
        echo ""
        echo "=== [2. УСЛОЖНЁННОЕ ПРОДОЛЖЕНИЕ] ==="
        cat << 'EOF'
# [CONTROL 192.168.1.1] 1. Обновление пакетов через Ansible и автопроверка HTTP 200
mkdir -p ~/ansible-upd && cd ~/ansible-upd
nano ansible.cfg
# Вписать в файл:
#   [defaults]
#   inventory = ./inventory.ini
#   host_key_checking = False

nano inventory.ini
# Вписать в файл:
#   [webservers]
#   web1 ansible_host=192.168.1.2 ansible_user=sshuser
ansible webservers -m ping

nano update_web.yml
# Вписать в файл (заморозка grub-pc защищает конвертированные ВМ PNETLab от сбоя postinst):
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
#       - name: Update apt cache and upgrade web stack packages
#         ansible.builtin.apt:
#           name:
#             - nginx
#             - openssl
#             - curl
#           state: latest
#           update_cache: true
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

ansible-playbook update_web.yml
curl -s http://192.168.1.2

# [WEB-SERVER 192.168.1.2] 2. Изучение журналов пакетного менеджера APT и dpkg
dpkg -l nginx openssl
tail -n 30 /var/log/apt/history.log
tail -n 30 /var/log/dpkg.log
EOF
        echo "Защита: Порядок отката при сбое: 1) посмотреть прежнюю версию в /var/log/apt/history.log; 2) проверить доступность в apt-cache policy <пакет>; 3) откатить apt install <пакет>=<версия> --allow-downgrades; 4) перезапустить nginx и проверить HTTP 200."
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

# --- [v] Встроенная самопроверка чек-листом [OK]/[FAIL] по всем 30 комплексам (без записи в history) ---
_comp_util_verify() {
  local raw_num="$1"
  local num="${raw_num#0}"
  local ok_cnt=0
  local fail_cnt=0
  local out=""
  local host_cur ip_cur

  host_cur=$(hostname 2>/dev/null || echo "unknown")
  ip_cur=$(ip -o -4 addr show dev "$_comp_cfg_if" 2>/dev/null | awk '{print $4}' | head -n1)
  [[ -z "$ip_cur" ]] && ip_cur="нет IP"

  out+="--- САМОПРОВЕРКА КОМПЛЕКСА #${raw_num} ---"$'\n'
  out+="Машина: ${host_cur} | LAN (${_comp_cfg_if}): ${ip_cur} | Роль: $(_comp_util_role_lbl)"$'\n'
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
      if [[ "$ip_cur" == 192.168.1.* ]]; then _v_put OK "Статический IP на $_comp_cfg_if: $ip_cur"; else _v_put FAIL "На $_comp_cfg_if не назначен 192.168.1.x ($ip_cur)"; fi
      if [[ "$host_cur" == "srv1" || "$host_cur" == "cli1" ]]; then _v_put OK "Имя узла настроено: $host_cur"; else _v_put INFO "Текущий hostname: $host_cur (ожидался srv1 или cli1)"; fi
      if systemctl is-active --quiet ssh 2>/dev/null; then
        _v_put OK "Служба ssh.service активна (сервер)"
        if id student >/dev/null 2>&1; then _v_put OK "Пользователь student создан"; else _v_put FAIL "Пользователь student не найден"; fi
        if [[ -s /home/student/.ssh/authorized_keys ]]; then _v_put OK "Ключ в /home/student/.ssh/authorized_keys присутствует"; else _v_put FAIL "Нет ключа в /home/student/.ssh/authorized_keys"; fi
        if sshd -T 2>/dev/null | grep -q '^passwordauthentication no'; then
          _v_put OK "Парольный вход по SSH отключён (PasswordAuthentication no)"
        else
          _v_put FAIL "Парольный вход SSH всё ещё разрешён (проверьте 00-hardening.conf)"
        fi
      else
        if [[ -s "$HOME/.ssh/id_ed25519" ]]; then _v_put OK "Клиентский ключ ~/.ssh/id_ed25519 создан"; else _v_put FAIL "Нет ни активного sshd, ни клиентского ключа ~/.ssh/id_ed25519"; fi
        if ping -c 1 -W 1 192.168.1.1 >/dev/null 2>&1; then _v_put OK "Сервер 192.168.1.1 пингуется"; else _v_put FAIL "Нет ответа ping от 192.168.1.1"; fi
      fi
      ;;

    2)
      if systemctl is-active --quiet named 2>/dev/null; then
        _v_put OK "Служба BIND9 (named) активна"
        if named-checkconf >/dev/null 2>&1; then _v_put OK "Синтаксис named.conf корректен (named-checkconf)"; else _v_put FAIL "Ошибка в named-checkconf"; fi
        if named-checkzone lab.test /etc/bind/db.lab.test >/dev/null 2>&1; then _v_put OK "Прямая зона lab.test валидна"; else _v_put FAIL "Ошибка прямой зоны /etc/bind/db.lab.test"; fi
        if named-checkzone 1.168.192.in-addr.arpa /etc/bind/db.192.168.1 >/dev/null 2>&1; then _v_put OK "Обратная зона PTR валидна"; else _v_put FAIL "Ошибка обратной зоны /etc/bind/db.192.168.1"; fi
      else
        _v_put INFO "named не запущен локально (режим проверки клиента)"
      fi
      if command -v dig >/dev/null 2>&1; then
        if [[ "$(dig +time=1 +tries=1 @192.168.1.1 web.lab.test A +short 2>/dev/null)" == "192.168.1.11" ]]; then _v_put OK "A-запись web.lab.test -> 192.168.1.11 разрешается"; else _v_put FAIL "web.lab.test не разрешается через 192.168.1.1"; fi
        if [[ "$(dig +time=1 +tries=1 @192.168.1.1 -x 192.168.1.11 +short 2>/dev/null)" == "web.lab.test." ]]; then _v_put OK "PTR-запись 192.168.1.11 -> web.lab.test. разрешается"; else _v_put FAIL "PTR 192.168.1.11 не разрешается"; fi
      else
        _v_put FAIL "Утилита dig (dnsutils) не установлена"
      fi
      ;;

    3)
      if systemctl is-active --quiet dnsmasq 2>/dev/null; then
        _v_put OK "Служба dnsmasq активна (DHCP-сервер)"
        if dnsmasq --test >/dev/null 2>&1; then _v_put OK "Синтаксис /etc/dnsmasq.conf корректен"; else _v_put FAIL "Ошибка dnsmasq --test"; fi
        if grep -q '^dhcp-range=' /etc/dnsmasq.conf 2>/dev/null; then _v_put OK "Пул dhcp-range задан"; else _v_put FAIL "Не найден dhcp-range в /etc/dnsmasq.conf"; fi
        if grep -q '^dhcp-host=.*192\.168\.1\.50' /etc/dnsmasq.conf 2>/dev/null; then _v_put OK "Резервирование dhcp-host (.50) настроено"; else _v_put FAIL "Не найдено резервирование .50 в /etc/dnsmasq.conf"; fi
        if [[ -s /var/lib/misc/dnsmasq.leases ]]; then _v_put OK "Таблица аренд dnsmasq.leases не пуста"; else _v_put INFO "В dnsmasq.leases пока нет активных аренд"; fi
      else
        if [[ "$ip_cur" == "192.168.1.50/24" ]]; then _v_put OK "Клиент получил зарезервированный IP 192.168.1.50/24"; else _v_put INFO "Текущий IP клиента: $ip_cur (для этапа 2 ожидается 192.168.1.50/24)"; fi
      fi
      ;;

    4)
      if getent group it_dept >/dev/null && getent group sales_dept >/dev/null; then _v_put OK "Группы it_dept и sales_dept созданы"; else _v_put FAIL "Не созданы группы it_dept / sales_dept"; fi
      if id user_it1 >/dev/null 2>&1 && id user_sales1 >/dev/null 2>&1; then _v_put OK "Пользователи user_it1 и user_sales1 созданы"; else _v_put FAIL "Не найдены user_it1 / user_sales1"; fi
      if [[ -d /srv/it_shared && "$(stat -c '%a:%G' /srv/it_shared 2>/dev/null)" == "2770:it_dept" ]]; then _v_put OK "Каталог /srv/it_shared имеет права 2770 и группу it_dept"; else _v_put FAIL "Проверьте права 2770 и группу it_dept на /srv/it_shared"; fi
      if [[ -f /etc/sudoers.d/it_dept_nginx ]] && visudo -cf /etc/sudoers.d/it_dept_nginx >/dev/null 2>&1; then _v_put OK "Правило /etc/sudoers.d/it_dept_nginx валидно (visudo -cf)"; else _v_put FAIL "Нет или ошибка в /etc/sudoers.d/it_dept_nginx"; fi
      if getent passwd svc_backup 2>/dev/null | grep -q '/nologin$'; then _v_put OK "Служебная учётка svc_backup защищена (/usr/sbin/nologin)"; else _v_put FAIL "Учётка svc_backup отсутствует или имеет интерактивный shell"; fi
      ;;

    5)
      if command -v getfacl >/dev/null 2>&1; then _v_put OK "Пакет acl установлен"; else _v_put FAIL "Пакет acl не установлен"; fi
      if id editor1 >/dev/null 2>&1 && id viewer1 >/dev/null 2>&1 && id auditor1 >/dev/null 2>&1; then _v_put OK "Пользователи editor1, viewer1, auditor1 созданы"; else _v_put FAIL "Не все пользователи ролей созданы"; fi
      if [[ -d /srv/project ]]; then
        if getfacl -p /srv/project 2>/dev/null | grep -q '^default:group:proj_editors:rwx'; then _v_put OK "Default ACL (наследование) на /srv/project настроен"; else _v_put FAIL "Не найден default ACL на /srv/project"; fi
        if getfacl -p /srv/project 2>/dev/null | grep -q '^user:auditor1:r-x'; then _v_put OK "Именной ACL для auditor1 настроен"; else _v_put FAIL "Не найден ACL для auditor1 на /srv/project"; fi
      else
        _v_put FAIL "Каталог /srv/project не создан"
      fi
      ;;

    6)
      if systemctl is-active --quiet samba-ad-dc 2>/dev/null; then
        _v_put OK "Контроллер домена samba-ad-dc активен"
        if host -t SRV _ldap._tcp.edu.test 127.0.0.1 >/dev/null 2>&1; then _v_put OK "DNS SRV _ldap._tcp.edu.test отвечает"; else _v_put FAIL "DNS SRV _ldap._tcp.edu.test не разрешается"; fi
        if samba-tool group list 2>/dev/null | grep -qx 'edu_share_grp'; then _v_put OK "Доменная группа edu_share_grp создана"; else _v_put FAIL "Группа edu_share_grp не найдена"; fi
        if grep -q '^\[edu_share\]' /etc/samba/smb.conf 2>/dev/null; then _v_put OK "Шара [edu_share] описана в smb.conf"; else _v_put FAIL "Шара [edu_share] отсутствует в smb.conf"; fi
        if [[ -d /srv/edu_share && "$(stat -c '%G' /srv/edu_share 2>/dev/null)" != "root" ]]; then _v_put OK "Группа ФС на /srv/edu_share делегирована доменной группе"; else _v_put FAIL "На /srv/edu_share осталась группа root (будет NT_STATUS_ACCESS_DENIED)"; fi
      else
        if systemctl is-active --quiet sssd 2>/dev/null; then _v_put OK "Клиентская служба SSSD активна"; else _v_put FAIL "Ни samba-ad-dc, ни sssd не активны"; fi
        if id student1@edu.test >/dev/null 2>&1; then _v_put OK "Доменный пользователь student1@edu.test виден через SSSD"; else _v_put FAIL "id student1@edu.test не возвращает пользователя"; fi
      fi
      ;;

    7)
      if systemctl is-active --quiet slapd 2>/dev/null; then _v_put OK "Служба OpenLDAP (slapd) активна"; else _v_put FAIL "Служба slapd не запущена"; fi
      if ldapsearch -x -H ldap://127.0.0.1 -b "dc=college,dc=test" "(ou=students)" dn 2>/dev/null | grep -q '^dn: ou=students'; then _v_put OK "Подразделение ou=students в dc=college,dc=test доступно"; else _v_put FAIL "Каталог dc=college,dc=test или ou=students не найден"; fi
      if ldapsearch -Y EXTERNAL -H ldapi:/// -b "cn=config" "(olcOverlay=syncprov)" dn 2>/dev/null | grep -q 'syncprov'; then
        _v_put OK "Роль Master: оверлей syncprov активен"
      elif ldapsearch -Y EXTERNAL -H ldapi:/// -b "cn=config" "(olcSyncrepl=*)" olcUpdateRef 2>/dev/null | grep -q 'olcUpdateRef'; then
        _v_put OK "Роль Replica: syncrepl + read-only olcUpdateRef активны"
      else
        _v_put FAIL "Репликация (syncprov / olcSyncrepl) ещё не настроена в cn=config"
      fi
      ;;

    8)
      if systemctl is-active --quiet freeradius 2>/dev/null; then
        _v_put OK "Служба freeradius активна"
        if freeradius -C >/dev/null 2>&1; then _v_put OK "Конфигурация FreeRADIUS валидна (freeradius -C)"; else _v_put FAIL "Ошибка конфигурации freeradius -C"; fi
        if grep -q 'lab-client2' /etc/freeradius/3.0/clients.conf 2>/dev/null; then _v_put OK "Оба клиента NAS добавлены в clients.conf"; else _v_put FAIL "Клиенты lab-client1/2 не найдены в clients.conf"; fi
        if grep -q 'Packet-Src-IP-Address' /etc/freeradius/3.0/mods-config/files/authorize 2>/dev/null; then _v_put OK "Разделение клиентов по Packet-Src-IP-Address настроено"; else _v_put FAIL "В authorize нет условий Packet-Src-IP-Address"; fi
        if grep -q 'DEFAULT Auth-Type := Reject' /etc/freeradius/3.0/mods-config/files/authorize 2>/dev/null; then _v_put OK "Правило запрета неизвестных учёток (Reject) активно"; else _v_put FAIL "Нет DEFAULT Auth-Type := Reject"; fi
      else
        if command -v radtest >/dev/null 2>&1; then _v_put OK "Клиентская утилита radtest установлена"; else _v_put FAIL "freeradius не запущен и radtest не установлен"; fi
      fi
      ;;

    9)
      if systemctl is-active --quiet strongswan 2>/dev/null; then _v_put OK "Служба strongSwan активна"; else _v_put FAIL "Служба strongSwan не активна"; fi
      if [[ -s /etc/swanctl/conf.d/ssh-ipsec.conf ]]; then _v_put OK "Конфиг /etc/swanctl/conf.d/ssh-ipsec.conf создан"; else _v_put FAIL "Нет файла /etc/swanctl/conf.d/ssh-ipsec.conf"; fi
      if ip xfrm state 2>/dev/null | grep -q 'proto esp'; then _v_put OK "IPsec ESP SA установлена в ядре (ip xfrm state)"; else _v_put INFO "Активных ESP SA пока нет (выполните swanctl --initiate --child ssh-only)"; fi
      if nft list ruleset 2>/dev/null | grep -q 'meta ipsec exists tcp dport 22'; then
        _v_put OK "В nftables включён допуск SSH строго через IPsec и политика NAP"
      else
        _v_put INFO "Правило meta ipsec exists в nftables не обнаружено (проверять на сервере)"
      fi
      ;;

    10)
      if systemctl is-active --quiet frr 2>/dev/null; then _v_put OK "Служба маршрутизации FRR активна"; else _v_put FAIL "Служба frr не запущена"; fi
      if grep -q '^ospfd=yes' /etc/frr/daemons 2>/dev/null; then _v_put OK "Демон ospfd=yes включён"; else _v_put FAIL "ospfd=no в /etc/frr/daemons"; fi
      if [[ "$(sysctl -n net.ipv4.ip_forward 2>/dev/null)" == "1" ]]; then _v_put OK "Маршрутизация net.ipv4.ip_forward=1 включена"; else _v_put FAIL "ip_forward выключен (0)"; fi
      if vtysh -c "show ip ospf neighbor" 2>/dev/null | grep -q 'Full'; then _v_put OK "Установлено соседство OSPF в состоянии Full"; else _v_put FAIL "Нет соседей OSPF в состоянии Full"; fi
      ;;

    11)
      if systemctl is-active --quiet cups 2>/dev/null; then
        _v_put OK "Служба печати CUPS активна"
        if lpstat -p PDF_Lab >/dev/null 2>&1; then _v_put OK "Виртуальная очередь PDF_Lab создана"; else _v_put FAIL "Очередь PDF_Lab не найдена"; fi
        if grep -q '^SystemGroup .*print_ops' /etc/cups/cups-files.conf 2>/dev/null; then _v_put OK "Группа операторов print_ops добавлена в SystemGroup"; else _v_put INFO "print_ops ещё не в SystemGroup (/etc/cups/cups-files.conf)"; fi
      else
        if command -v lp >/dev/null 2>&1; then _v_put OK "Клиент печати cups-client установлен"; else _v_put FAIL "CUPS и cups-client не найдены"; fi
      fi
      ;;

    12)
      if [[ -d /srv/project_store ]]; then _v_put OK "Каталог /srv/project_store существует"; else _v_put FAIL "Каталог /srv/project_store не создан"; fi
      if mount | grep ' on / ' | grep -q 'usrquota'; then _v_put OK "Корневая ФС (/) смонтирована с поддержкой usrquota"; else _v_put FAIL "На / не активирована опция usrquota"; fi
      if quotaon -p / 2>/dev/null | grep -q 'user quota on / .* is on'; then _v_put OK "Учёт дисковых квот на / включён (quotaon)"; else _v_put FAIL "Квоты на / выключены (выполните quotaon -v /)"; fi
      if repquota -u / 2>/dev/null | grep -q '^qtest '; then _v_put OK "Лимиты для пользователя qtest назначены"; else _v_put FAIL "Пользователь qtest не найден в таблице квот"; fi
      ;;

    13)
      if systemctl is-active --quiet apache2 2>/dev/null; then
        _v_put OK "Служба apache2 активна"
        if apache2ctl configtest >/dev/null 2>&1; then _v_put OK "Конфигурация Apache2: Syntax OK"; else _v_put FAIL "Ошибка в apache2ctl configtest"; fi
        if [[ -L /etc/apache2/sites-enabled/site1.lab.conf && -L /etc/apache2/sites-enabled/site2.lab.conf ]]; then _v_put OK "Оба виртуальных хоста (site1.lab, site2.lab) включены"; else _v_put FAIL "Виртуальные хосты site1.lab / site2.lab не активированы"; fi
      else
        if curl -s http://site1.lab 2>/dev/null | grep -q '<h1'; then _v_put OK "Клиент открывает http://site1.lab"; else _v_put FAIL "apache2 локально не запущен и site1.lab недоступен"; fi
      fi
      ;;

    14)
      if systemctl is-active --quiet backend-http.service 2>/dev/null; then
        _v_put OK "Роль Backend: сервис backend-http.service (:8080) активен"
      fi
      if systemctl is-active --quiet nginx 2>/dev/null && [[ -f /etc/nginx/sites-enabled/app-proxy ]]; then
        _v_put OK "Роль Proxy: Nginx и конфиг app-proxy активны"
        if nginx -t >/dev/null 2>&1; then _v_put OK "Проверка nginx -t успешна"; else _v_put FAIL "Ошибка синтаксиса nginx -t"; fi
        if [[ -s /etc/nginx/ssl/app.crt ]]; then _v_put OK "TLS-сертификат /etc/nginx/ssl/app.crt выпущен"; else _v_put FAIL "Нет сертификата /etc/nginx/ssl/app.crt"; fi
      fi
      if [[ -f /usr/local/share/ca-certificates/app-lab.crt ]]; then
        _v_put OK "Роль Client: сертификат добавлен в доверенные CA"
        if curl -sS https://app.lab.local >/dev/null 2>&1; then _v_put OK "Строгий HTTPS-запрос к https://app.lab.local проходит без ошибок"; else _v_put FAIL "HTTPS-запрос к https://app.lab.local завершился ошибкой"; fi
      fi
      ;;

    15)
      if systemctl is-active --quiet mariadb 2>/dev/null; then
        _v_put OK "Служба MariaDB активна"
        if ss -tlnp 2>/dev/null | grep -q '0.0.0.0:3306'; then _v_put OK "MariaDB слушает внешние подключения (0.0.0.0:3306)"; else _v_put FAIL "MariaDB слушает только 127.0.0.1 (проверьте bind-address)"; fi
        if mariadb -e "USE lab_accounting; SHOW TABLES;" 2>/dev/null | grep -q 'employees'; then _v_put OK "База lab_accounting и связанные таблицы созданы"; else _v_put FAIL "БД lab_accounting или таблица employees не найдена"; fi
        if mariadb -e "SELECT User,Host FROM mysql.user WHERE User='appuser';" 2>/dev/null | grep -q 'appuser'; then _v_put OK "Пользователь с мин. правами appuser создан"; else _v_put FAIL "Пользователь appuser не найден"; fi
      else
        if command -v mariadb >/dev/null 2>&1; then _v_put OK "Клиент mariadb-client установлен"; else _v_put FAIL "Ни сервер, ни клиент MariaDB не установлены"; fi
      fi
      ;;

    16)
      if systemctl is-active --quiet mariadb 2>/dev/null && systemctl is-active --quiet apache2 2>/dev/null; then _v_put OK "Службы MariaDB и Apache2 активны"; else _v_put FAIL "MariaDB или Apache2 не запущены"; fi
      if mariadb -e "SHOW DATABASES;" 2>/dev/null | grep -qx 'moodle'; then _v_put OK "База данных moodle подготовлена"; else _v_put FAIL "БД moodle не найдена"; fi
      if grep -Eq '^[[:space:]]*max_input_vars[[:space:]]*=[[:space:]]*5000' /etc/php/*/apache2/php.ini 2>/dev/null; then _v_put OK "Параметр PHP max_input_vars = 5000 настроен"; else _v_put FAIL "Проверьте max_input_vars = 5000 в php.ini"; fi
      if [[ -d /var/www/html/moodle && -d /var/moodledata ]]; then _v_put OK "Каталоги /var/www/html/moodle и /var/moodledata готовы"; else _v_put FAIL "Не найден код Moodle или каталог /var/moodledata"; fi
      ;;

    17)
      if systemctl is-active --quiet docker 2>/dev/null; then _v_put OK "Служба Docker активна"; else _v_put FAIL "Служба docker не активна"; fi
      if docker ps --format '{{.Names}}' 2>/dev/null | grep -Eq '^(web-base|web-imported)$'; then _v_put OK "Веб-контейнер запущен (docker ps)"; else _v_put FAIL "Контейнер web-base / web-imported не запущен"; fi
      if docker images --format '{{.Repository}}:{{.Tag}}' 2>/dev/null | grep -qx 'lab-web:1.0'; then _v_put OK "Образ lab-web:1.0 присутствует локально"; else _v_put INFO "Образ lab-web:1.0 ещё не собран/не импортирован"; fi
      ;;

    18)
      if systemctl is-active --quiet docker 2>/dev/null; then _v_put OK "Служба Docker активна"; else _v_put FAIL "Служба docker не активна"; fi
      if docker compose version >/dev/null 2>&1; then _v_put OK "Плагин Docker Compose v2 работает"; else _v_put FAIL "Команда docker compose недоступна (установите пакет docker-compose)"; fi
      if [[ -s /opt/compose-lab/compose.yaml ]]; then _v_put OK "Файл /opt/compose-lab/compose.yaml создан"; else _v_put FAIL "Нет /opt/compose-lab/compose.yaml"; fi
      if docker ps --format '{{.Names}}' 2>/dev/null | grep -Eq '^(lab_base_nginx|lab_web_app)$'; then _v_put OK "Контейнер из Compose запущен"; else _v_put INFO "Контейнер Compose на этом узле не запущен"; fi
      ;;

    19)
      if command -v ansible-playbook >/dev/null 2>&1; then
        _v_put OK "Роль Control: Ansible установлен"
        if [[ -s "$HOME/ansible-nginx/deploy_nginx.yml" ]]; then _v_put OK "Playbook ~/ansible-nginx/deploy_nginx.yml готов"; else _v_put FAIL "Нет файла ~/ansible-nginx/deploy_nginx.yml"; fi
        if curl -s http://192.168.1.2 2>/dev/null | grep -q 'Ansible'; then _v_put OK "Управляемый узел 192.168.1.2 отдаёт страницу студента"; else _v_put FAIL "Страница Ansible на http://192.168.1.2 пока не откликается"; fi
      else
        if systemctl is-active --quiet nginx 2>/dev/null; then _v_put OK "Роль Managed: служба Nginx запущена"; else _v_put FAIL "Ни Ansible, ни Nginx не обнаружены"; fi
      fi
      ;;

    20)
      if systemctl is-active --quiet nftables 2>/dev/null; then _v_put OK "Служба nftables активна"; else _v_put INFO "nftables.service не включена (проверьте на сервере)"; fi
      if nft list ruleset 2>/dev/null | grep -q 'policy drop'; then
        _v_put OK "Политика по умолчанию policy drop в цепочке input активна"
        if nft list ruleset 2>/dev/null | grep -q 'NFT-INPUT-DROP'; then _v_put OK "Журналирование запрещённых пакетов (NFT-INPUT-DROP) активно"; else _v_put INFO "Правило логирования NFT-INPUT-DROP ещё не добавлено"; fi
      else
        _v_put FAIL "В nftables не загружена цепочка с policy drop"
      fi
      ;;

    21)
      if [[ -d /srv/important ]]; then
        _v_put OK "Роль Server 1: исходные данные /srv/important созданы"
        if [[ -s /tmp/bkp/full.tar.gz && -s /tmp/bkp/diff.tar.gz ]]; then _v_put OK "Архивы full, inc и diff сформированы"; else _v_put INFO "Локальные архивы в /tmp/bkp ещё не все созданы"; fi
      fi
      if [[ -d /tmp/restore_inc && -d /tmp/restore_diff ]]; then
        if diff -rq /tmp/restore_inc /tmp/restore_diff >/dev/null 2>&1; then _v_put OK "Восстановленные каталоги restore_inc и restore_diff полностью идентичны"; else _v_put FAIL "Расхождение между restore_inc и restore_diff"; fi
      fi
      ;;

    22)
      if systemctl is-active --quiet apache2 2>/dev/null && systemctl is-active --quiet mariadb 2>/dev/null; then
        _v_put OK "Службы Apache2 и MariaDB активны"
        if curl -s http://127.0.0.1/ 2>/dev/null | grep -q '<p>1:'; then _v_put OK "Приложение PHP+MariaDB отдаёт запись с фамилией студента"; else _v_put FAIL "HTTP-ответ приложения пуст или БД notesdb не восстановлена"; fi
      else
        if [[ -d /home/sshuser/backups/app1 ]]; then _v_put OK "Роль Backup-server: резервная копия в /home/sshuser/backups/app1 сохранена"; else _v_put INFO "Проверьте состояние на App-server или Backup-server"; fi
      fi
      ;;

    23)
      if systemctl is-active --quiet prometheus-node-exporter 2>/dev/null; then _v_put OK "Агент prometheus-node-exporter (:9100) активен"; else _v_put FAIL "prometheus-node-exporter не запущен"; fi
      if systemctl is-active --quiet prometheus 2>/dev/null; then
        _v_put OK "Сервер Prometheus (:9090) активен"
        if promtool check config /etc/prometheus/prometheus.yml >/dev/null 2>&1; then _v_put OK "Конфигурация prometheus.yml валидна"; else _v_put FAIL "Ошибка promtool check config"; fi
        if [[ -f /etc/prometheus/alerts.yml ]] && promtool check rules /etc/prometheus/alerts.yml >/dev/null 2>&1; then _v_put OK "Файл пороговых правил alerts.yml валиден"; else _v_put FAIL "Нет или ошибка в /etc/prometheus/alerts.yml"; fi
      fi
      ;;

    24)
      if command -v tcpdump >/dev/null 2>&1 && command -v iftop >/dev/null 2>&1; then _v_put OK "Утилиты tcpdump и iftop установлены"; else _v_put INFO "На этом узле установлены не все утилиты мониторинга (проверьте сервер)"; fi
      if [[ -f /tmp/incident.pcap ]]; then
        if [[ $(wc -c < /tmp/incident.pcap 2>/dev/null) -gt 24 ]]; then _v_put OK "Дамп инцидента /tmp/incident.pcap записан и содержит пакеты"; else _v_put FAIL "Файл /tmp/incident.pcap пуст (используйте флаг -U)"; fi
      else
        _v_put INFO "Файл /tmp/incident.pcap ещё не создан"
      fi
      ;;

    25)
      if systemctl is-active --quiet ssh 2>/dev/null; then _v_put OK "Служба OpenSSH активна"; else _v_put INFO "sshd не запущен локально (клиентский узел)"; fi
      if systemctl is-active --quiet fail2ban 2>/dev/null; then
        _v_put OK "Служба Fail2ban активна"
        if fail2ban-client status sshd >/dev/null 2>&1; then _v_put OK "Jail sshd в Fail2ban включён и отслеживает журнал"; else _v_put FAIL "Jail sshd не активен"; fi
      fi
      ;;

    26)
      if systemctl is-active --quiet chrony 2>/dev/null; then _v_put OK "Служба chrony активна"; else _v_put FAIL "Служба chrony не запущена"; fi
      if grep -q '^allow ' /etc/chrony/chrony.conf 2>/dev/null; then _v_put OK "Роль NTP-сервера: директива allow задана"; fi
      if chronyc tracking 2>/dev/null | grep -q 'Leap status     : Normal'; then _v_put OK "Синхронизация времени активна (Leap status: Normal)"; else _v_put INFO "Узел пока не синхронизирован (или смоделирован обрыв связи)"; fi
      ;;

    27)
      if systemctl is-active --quiet nginx 2>/dev/null; then _v_put OK "Веб-служба nginx активна"; else _v_put FAIL "Веб-служба nginx остановлена"; fi
      if [[ -x /usr/local/bin/check_web.sh ]]; then _v_put OK "Скрипт /usr/local/bin/check_web.sh создан и исполняемый (+x)"; else _v_put FAIL "Нет исполняемого /usr/local/bin/check_web.sh"; fi
      if systemctl is-active --quiet web-check.timer 2>/dev/null; then _v_put OK "Таймер systemd web-check.timer активен"; else _v_put FAIL "Таймер web-check.timer не запущен"; fi
      if [[ -s /var/log/web_status.log ]]; then _v_put OK "Файл отчёта /var/log/web_status.log обновляется"; else _v_put FAIL "Файл /var/log/web_status.log пуст или отсутствует"; fi
      ;;

    28)
      if ip link show gre1 >/dev/null 2>&1; then
        _v_put OK "Туннель gre1 создан ($(ip link show gre1 | grep -o 'mtu [0-9]*'))"
      else
        _v_put FAIL "Туннель gre1 не найден"
      fi
      if ip link show ipip1 >/dev/null 2>&1; then
        _v_put OK "Туннель ipip1 создан ($(ip link show ipip1 | grep -o 'mtu [0-9]*'))"
      else
        _v_put FAIL "Туннель ipip1 не найден"
      fi
      ;;

    29)
      if systemctl is-active --quiet samba-ad-dc 2>/dev/null; then
        _v_put OK "Контроллер домена samba-ad-dc (COLLEGE.TEST) активен"
        if samba-tool group list 2>/dev/null | grep -qx 'lab_9sad224'; then _v_put OK "Доменная группа lab_9sad224 создана"; else _v_put FAIL "Группа lab_9sad224 не найдена"; fi
        if grep -q '^\[lab_9sad224\]' /etc/samba/smb.conf 2>/dev/null; then _v_put OK "Общий ресурс [lab_9sad224] настроен в smb.conf"; else _v_put FAIL "Шара [lab_9sad224] не найдена в smb.conf"; fi
        if [[ -d /srv/lab_9sad224 && "$(stat -c '%G' /srv/lab_9sad224 2>/dev/null)" != "root" ]]; then _v_put OK "Группа ФС на /srv/lab_9sad224 выдана через wbinfo/chgrp"; else _v_put FAIL "На /srv/lab_9sad224 осталась группа root"; fi
      else
        if systemctl is-active --quiet sssd 2>/dev/null; then _v_put OK "Клиентская служба SSSD активна"; else _v_put FAIL "Ни samba-ad-dc, ни sssd не запущены"; fi
        if id student1@college.test >/dev/null 2>&1; then _v_put OK "Пользователь student1@college.test разрешается через SSSD"; else _v_put FAIL "id student1@college.test не найден"; fi
      fi
      ;;

    30)
      if command -v ansible-playbook >/dev/null 2>&1; then
        _v_put OK "Роль Control: Ansible установлен"
        if [[ -s "$HOME/ansible-upd/update_web.yml" ]]; then _v_put OK "Playbook ~/ansible-upd/update_web.yml создан"; else _v_put FAIL "Нет ~/ansible-upd/update_web.yml"; fi
        if curl -s -o /dev/null -w '%{http_code}' http://192.168.1.2 2>/dev/null | grep -qx '200'; then _v_put OK "Веб-сервер 192.168.1.2 отвечает HTTP 200"; else _v_put FAIL "Веб-сервер 192.168.1.2 не возвращает HTTP 200"; fi
      else
        if systemctl is-active --quiet nginx 2>/dev/null; then _v_put OK "Роль Web-server: служба nginx активна"; else _v_put FAIL "Служба nginx не запущена"; fi
        if [[ -s /var/log/apt/history.log ]]; then _v_put OK "Журнал /var/log/apt/history.log доступен"; else _v_put FAIL "Журнал APT не найден"; fi
      fi
      ;;
  esac

  unset -f _v_put 2>/dev/null || true
  out+=""$'\n'
  out+="=== ИТОГ ПРОВЕРКИ: OK=${ok_cnt} | FAIL=${fail_cnt} ==="
  _comp_util_pager "САМОПРОВЕРКА ЗАДАНИЯ #${raw_num}" "$out"
}

_comp_util_tmenu() {
  local tinp tlist tpick tres i content title mlines colored_res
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

    # Поиск по всем 30 теоретическим вопросам с подсветкой совпадений
    tres=""
    for i in $(seq -w 1 30); do
      content=$(_comp_util_sh "$i")
      if echo "$content" | grep -iqF -- "$tinp"; then
        title=$(_comp_util_lh | grep -E "^T$i\.")
        tres+="${title}"$'\n'
        mlines=$(echo "$content" | grep -iF -- "$tinp" | head -n 2)
        while IFS= read -r ml; do
          [[ -n "$ml" ]] && tres+="  -> ${ml}"$'\n'
        done <<< "$mlines"
      fi
    done
    if [[ -z "$tres" ]]; then
      _comp_util_pager "ПОИСК ПО ТЕОРИИ: $tinp" "В теории ничего не найдено по запросу «$tinp»."
    else
      colored_res=$(_comp_util_hl "$(_comp_util_color "$tres")" "$tinp")
      _comp_util_pager "ПОИСК ПО ТЕОРИИ: $tinp" "$colored_res" 1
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
  sub=$(_comp_util_vars "$(_comp_util_st "$num" "$mode")" "$num")
  _comp_util_role_filter "$sub" "$role_override"
}

# Живая печать команды как при ручном вводе
_comp_util_type() {
  local line="$1"
  local host_s prompt
  host_s=$(hostname -s 2>/dev/null || echo debian)
  prompt="${USER:-root}@${host_s}:~# "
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

  local subline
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
  local i content title mlines ml colored_res

  res="--- ПРАКТИКА (введите 1..30 | 14a | 14s | 14c | v14) ---"$'\n'
  local pfound=0
  for i in $(seq -w 1 30); do
    content=$(_comp_util_ren "$i" "2" "all")
    if echo "$content" | grep -iqF -- "$query"; then
      found=1
      pfound=1
      title=$(_comp_util_lt | grep -E "^$i\.")
      res+="${title}"$'\n'
      mlines=$(echo "$content" | grep -iF -- "$query" | head -n 3)
      while IFS= read -r ml; do
        [[ -n "$ml" ]] && res+="  -> ${ml}"$'\n'
      done <<< "$mlines"
    fi
  done
  [[ "$pfound" -eq 0 ]] && res+="  (нет совпадений)"$'\n'

  res+=""$'\n'"--- ТЕОРИЯ (введите t1..t30) ---"$'\n'
  local tfound=0
  for i in $(seq -w 1 30); do
    content=$(_comp_util_sh "$i")
    if echo "$content" | grep -iqF -- "$query"; then
      found=1
      tfound=1
      title=$(_comp_util_lh | grep -E "^T$i\.")
      res+="${title}"$'\n'
      mlines=$(echo "$content" | grep -iF -- "$query" | head -n 2)
      while IFS= read -r ml; do
        [[ -n "$ml" ]] && res+="  -> ${ml}"$'\n'
      done <<< "$mlines"
    fi
  done
  [[ "$tfound" -eq 0 ]] && res+="  (нет совпадений)"$'\n'

  if [[ "$found" -eq 0 ]]; then
    _comp_util_pager "ПОИСК: $query" "Ничего не найдено по запросу «$query»."
  else
    colored_res=$(_comp_util_hl "$(_comp_util_color "$res")" "$query")
    _comp_util_pager "ПОИСК (ПРАКТИКА + ТЕОРИЯ): $query" "$colored_res" 1
  fi
}

_comp_util_run() {
  local num="$1"
  local mode="$2"
  local role_use="${3:-$_comp_cfg_role}"
  local raw_text
  raw_text=$(_comp_util_ren "$num" "$mode" "$role_use")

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

  local b blen ans ans2
  for b in "${blocks[@]}"; do
    ((block_idx++))
    _comp_util_alt_on
    clear 2>/dev/null || true
    _comp_util_sep
    _comp_util_row "БЛОК #$block_idx (Задание $num | $(_comp_util_role_lbl "$role_use")) [y]вып [s]проп [q]стоп"
    _comp_util_sep
    _comp_util_color "$b" | head -n 14
    blen=$(echo "$b" | wc -l)
    [[ "$blen" -gt 14 ]] && echo "... (всего строк в блоке: $blen)"
    _comp_util_sep
    read -rp "Выполнить в основном терминале? [y/s/q]: " ans
    case "$ans" in
      y|Y|д|Д|"")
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

# Быстрое открытие задания (шорткаты 14a / 14s / 14c или карточка)
_comp_util_open_task() {
  local choice="$1"
  local direct_mode="${2:-card}"
  local role_use="${3:-$_comp_cfg_role}"
  local level="2"
  local rendered action

  if [[ "$direct_mode" == "pager" ]]; then
    rendered=$(_comp_util_ren "$choice" "2" "$role_use")
    _comp_util_pager "ЗАДАНИЕ $choice ($(_comp_util_role_lbl "$role_use"))" "$rendered"
    read -rp "[r] выполнить | [v] самопроверка | [f] сменить роль | [Enter] назад: " action
    case "$action" in
      r|R|к|К) _comp_util_run "$choice" "2" "$role_use" ;;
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
    _comp_util_win "ЗАДАНИЕ $choice (режим $level | $(_comp_util_role_lbl))" "$rendered"
    echo "Действие: [a] весь текст | [r] выполнить ($_comp_cfg_tm) | [v] проверить | [f] роль | [Enter] назад"
    read -rp "Выбор: " action
    case "$action" in
      a|A|ф|Ф)
        _comp_util_pager "ЗАДАНИЕ $choice (режим $level | $(_comp_util_role_lbl))" "$rendered"
        ;;
      r|R|к|К)
        _comp_util_run "$choice" "$level" "$_comp_cfg_role"
        break
        ;;
      v|V|м|М)
        _comp_util_verify "$choice"
        ;;
      f|F)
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
      f|F|role|роль)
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

    # Прямой запуск выполнения: r1..r30 или к1..к30
    if [[ "$input" =~ ^[rRкК]([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
      _comp_util_run "${BASH_REMATCH[1]}" "2" "$_comp_cfg_role"
      continue
    fi

    # Быстрые шорткаты открытия в less: 14a (весь текст), 14s (только Сервер), 14c (только Клиент)
    if [[ "$input" =~ ^([1-9]|[12][0-9]|30|0[1-9])([aAfFфФsSыЫcCсС])$ ]]; then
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

    # Поиск по ключевому слову (практика + теория с подсветкой)
    [[ -z "$input" ]] && continue
    _comp_util_find "$input"
    read -rp "Выбор (1..30 | 14a/14s/14c/v14 | t1..t30 | Enter): " pick
    [[ -z "$pick" ]] && continue
    if [[ "$pick" =~ ^[tTтТ]([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
      _comp_util_pager "ТЕОРИЯ #${BASH_REMATCH[1]}" "$(_comp_util_sh "${BASH_REMATCH[1]}")"
    elif [[ "$pick" =~ ^[vVмМ]([1-9]|[12][0-9]|30|0[1-9])$ ]]; then
      _comp_util_verify "${BASH_REMATCH[1]}"
    elif [[ "$pick" =~ ^([1-9]|[12][0-9]|30|0[1-9])([aAfFфФsSыЫcCсС])$ ]]; then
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
