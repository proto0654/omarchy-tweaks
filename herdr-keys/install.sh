#!/usr/bin/env bash
# herdr-keys: карта горячих клавиш herdr на виду. Ставит ~/.local/bin/herdr-keys
# и показывает, какие строки дописать в ~/.config/herdr/config.toml.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly ROOT_DIR
readonly BIN_DIR="${HOME}/.local/bin"
readonly HERDR_CONFIG="${XDG_CONFIG_HOME:-${HOME}/.config}/herdr/config.toml"

usage() {
  sed -n '2,3p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
  cat <<'EOF'

использование: install.sh [параметры]

  --dock PANE_ID  сразу прицепить панель справа к указанной панели herdr
                  (id вида wB:p1; пусто — только напечатать команды)
  --uninstall     удалить ~/.local/bin/herdr-keys
  --dry-run       показать команды, ничего не менять
  -h, --help      показать эту справку
EOF
}

dry_run=false
uninstall=false
dock_pane=""

while (($#)); do
  case "$1" in
    --dry-run) dry_run=true ;;
    --uninstall) uninstall=true ;;
    --dock)
      if (($# < 2)); then
        printf 'herdr-keys/install.sh: --dock требует id панели\n' >&2
        exit 2
      fi
      dock_pane="$2"
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      printf 'herdr-keys/install.sh: неизвестный аргумент: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

run() {
  if [[ ${dry_run} == true ]]; then
    printf '  +'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

if [[ ${uninstall} == true ]]; then
  run rm -f "${BIN_DIR}/herdr-keys"
  printf 'herdr-keys удалён\n'
  printf 'Строки в %s остались: удалите блок [[keys.command]] и herdr-keys --once вручную.\n' "${HERDR_CONFIG}"
  printf 'Панель в herdr закрывается так: herdr pane close <PANE_ID> (подпись keys в herdr pane list).\n'
  exit 0
fi

printf 'Ставлю herdr-keys в %s\n' "${BIN_DIR}"
run install -Dm755 "${ROOT_DIR}/herdr-keys" "${BIN_DIR}/herdr-keys"

if [[ -f ${HERDR_CONFIG} ]] && grep -q 'herdr-keys --once' "${HERDR_CONFIG}"; then
  printf 'OK   попап уже прописан в %s\n' "${HERDR_CONFIG}"
else
  printf '\nНужно дописать в %s (образец: %s):\n\n' "${HERDR_CONFIG}" "${ROOT_DIR}/config.snippet.toml"
  grep -v '^#' "${ROOT_DIR}/config.snippet.toml" | sed 's/^/  /'
  printf '\nСтроки [[keys.command]] ставятся отдельным блоком до следующей [таблицы],\n'
  printf 'остальные — внутрь уже существующих [keys] и [ui]: второй [keys] в файле\n'
  printf 'будет ошибкой duplicate key.\n'
fi

if command -v herdr >/dev/null 2>&1; then
  printf '\nПроверка конфигурации:\n'
  run herdr config check
  run herdr server reload-config
else
  printf 'предупреждение: herdr не установлен; конфигурацию проверить нечем\n' >&2
fi

if [[ -n ${dock_pane} ]]; then
  if ! command -v herdr >/dev/null 2>&1; then
    printf 'ошибка: для --dock нужен установленный herdr\n' >&2
    exit 1
  fi
  printf 'Ставлю панель справа от %s\n' "${dock_pane}"
  if [[ ${dry_run} == true ]]; then
    printf '  + herdr pane split %s --direction right --ratio 0.87\n' "${dock_pane}"
    printf '  + herdr pane run <новая панель> herdr-keys\n'
    printf '  + herdr pane rename <новая панель> keys\n'
  else
    new_pane="$(herdr pane split "${dock_pane}" --direction right --ratio 0.87 |
      /usr/bin/python3 -c 'import json,sys; print(json.load(sys.stdin)["result"]["pane"]["pane_id"])')"
    read -r _ <<<"${new_pane}"
    herdr pane run "${new_pane}" 'herdr-keys'
    herdr pane rename "${new_pane}" keys >/dev/null
    printf 'OK   панель %s показывает карту клавиш (закрыть: prefix+x в ней)\n' "${new_pane}"
  fi
else
  cat <<EOF

Панель справа ставится так (id панели — из herdr pane list):

  herdr pane split <PANE_ID> --direction right --ratio 0.87   # ratio — доля ПЕРВОЙ панели
  herdr pane run <НОВАЯ> herdr-keys
  herdr pane rename <НОВАЯ> keys

После перезапуска сервера herdr панель возвращается обычным шеллом: запустите
herdr-keys там же или откройте карту попапом — prefix+alt+k.
EOF
fi
