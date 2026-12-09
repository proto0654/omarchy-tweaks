#!/usr/bin/env bash
# Запускает все три проверки и печатает итог по каждой части.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly ROOT_DIR

usage() {
  cat <<'EOF'
использование: verify.sh [--live]

Запускает проверки:
  lang-auto/verify.sh  — синтаксис, справка и живой запуск демона;
  switcher/verify.sh   — привязки раскладки и регистра в живом Hyprland;
  devices/verify.sh    — udev и наличие интерфейсов устройств;
  devices/zelotes-c18/verify.sh — c18ctl, пресет button-table и привязки F13..F16;
  apps-by-usage/verify.sh — клон дока, патчи и включённый плагин;
  telegram-webview/verify.sh — конфиги мини-апок Telegram и окружение живого клиента.
  voice-duck/verify.sh — тесты, юнит, живой status и Hermes-патчи паузы медиа;
  herdr-keys/verify.sh — скрипт, карта клавиш из config.toml, попап-биндинг;
  herdr-agent-detection/verify.sh — манифест detection и фактическое состояние панелей;
  keymap-window/verify.sh — окно карты в Quake-консоли (бинарь, автозапуск, SUPER + ~);
  scrolling/verify.sh — привязки и конфиг ленты в живом Hyprland;
  text-keys/verify.sh — клавиши строки в bash: биндинги и тесты в pty;
  terminal-keys/verify.sh — клавиши терминала Ghostty: физические триггеры, Menu-префикс;
  agent-terminals/verify.sh — блок правила в AGENTS.md opencode/Codex и SOUL.md Hermes;
  bar-icons/verify.sh — записи .desktop для значков приложений в баре;
  folio-copy-path/verify.sh — кнопка в колонке деталей Files и сборка /usr/bin/folio.

Масштаб дока после обновления отдельно:
  bash apps-by-usage/stock-drift.sh check   — менялся ли стоковый док под клоном.

Параметры:
  --live      для devices дополнительно требовать uaccess-ACL;
  -h, --help  показать эту справку

Итог печатается как OK или FAIL по каждой части.
EOF
}

live=false
if (($#)); then
  case "$1" in
    -h | --help)
      usage
      exit 0
      ;;
    --live)
      live=true
      ;;
    *)
      printf 'verify.sh: неизвестный аргумент: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
fi

overall=0

run_part() {
  local part="$1"
  shift
  printf '\n=== %s ===\n' "${part}"
  if bash "${ROOT_DIR}/${part}/verify.sh" "$@"; then
    printf '%s: OK\n' "${part}"
  else
    printf '%s: FAIL\n' "${part}" >&2
    overall=1
  fi
}

run_part lang-auto
run_part switcher
run_part apps-by-usage
run_part telegram-webview
run_part voice-duck
run_part herdr-keys
run_part herdr-agent-detection
run_part keymap-window
run_part scrolling
run_part text-keys
run_part terminal-keys
run_part agent-terminals
run_part bar-icons
run_part folio-copy-path
run_part devices/zelotes-c18

if [[ ${live} == true ]]; then
  run_part devices --live
else
  run_part devices
fi

printf '\n'
if [[ ${overall} -eq 0 ]]; then
  printf 'Итог: OK — все части прошли проверку\n'
else
  printf 'Итог: FAIL — есть непрошедшие проверки (см. вывод выше)\n' >&2
fi

exit "${overall}"
