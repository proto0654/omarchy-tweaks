#!/usr/bin/env bash
# Установка herdr-keys-window: окно-шелл с живой картой клавиш herdr во второй
# половине Quake-консоли (special:qconsole), на SUPER + ~.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly ROOT_DIR
readonly BIN_DIR="${HOME}/.local/bin"
readonly HYPR_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}/hypr"
dry_run=false
uninstall=false

case "${1:-}" in
  --dry-run) dry_run=true ;;
  --uninstall) uninstall=true ;;
  -h | --help)
    printf 'использование: install.sh [--dry-run] [--uninstall]\n'
    exit 0
    ;;
  "") ;;
  *)
    printf 'install.sh: неизвестный аргумент: %s\n' "$1" >&2
    exit 2
    ;;
esac

run() {
  if [[ ${dry_run} == true ]]; then
    printf ' +'; printf ' %q' "$@"; printf '\n'
  else
    "$@"
  fi
}

if [[ ${uninstall} == true ]]; then
  printf 'Убираю herdr-keys-window\n'
  run rm -f "${BIN_DIR}/herdr-keys-window"
  printf 'Окно в консоли закроется само при выходе; строки в %s/autostart.lua и\n' "${HYPR_DIR}"
  printf '%s/bindings.lua удалите вручную (hyprctl reload).\n' "${HYPR_DIR}"
  exit 0
fi

command -v herdr-keys >/dev/null 2>&1 ||
  printf 'предупреждение: herdr-keys не найден — поставьте его: install.sh --with-herdr-keys\n' >&2

run install -Dm755 "${ROOT_DIR}/herdr-keys-window" "${BIN_DIR}/herdr-keys-window"

printf '\nДве строки в %s (если их ещё нет):\n\n' "${HYPR_DIR}"
printf '%s\n' 'autostart.lua:'
printf '%s\n' '  hl.exec_cmd("/home/'${USER}'/.local/bin/herdr-keys-window --start", { workspace = "special:qconsole silent" })'
printf '\n%s\n' 'bindings.lua:'
printf '%s\n' '  o.rebind("SUPER + SHIFT + code:49", "Клавиши herdr в консоли", "/home/'${USER}'/.local/bin/herdr-keys-window")'
printf '\nЗатем: hyprctl reload\n'
