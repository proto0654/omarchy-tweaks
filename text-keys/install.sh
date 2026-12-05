#!/usr/bin/env bash
# text-keys: привычные клавиши редактирования строки в bash (Ctrl+Left/Right,
# Ctrl+Backspace, Ctrl+Z=undo, Alt+A/C/X для буфера). Ставит
# ~/.config/text-keys/readline-keys.bash и подключает его из ~/.bashrc.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly ROOT_DIR
readonly TARGET_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}/text-keys"
readonly TARGET="${TARGET_DIR}/readline-keys.bash"
readonly BASHRC="${HOME}/.bashrc"
readonly MARKER="# text-keys: привычное редактирование строки (omarchy-tweaks)"

usage() {
  sed -n '2,3p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
  cat <<'EOF'

использование: install.sh [параметры]

  --uninstall  убрать подключение из ~/.bashrc и удалить файл клавиш
  --dry-run    показать команды, ничего не менять
  -h, --help   показать эту справку

Бэкап ~/.bashrc делается рядом (.bashrc.bak-<дата>), файл клавиш свой и
перезаписывается как есть.
EOF
}

dry_run=false
uninstall=false

while (($#)); do
  case "$1" in
    --dry-run) dry_run=true ;;
    --uninstall) uninstall=true ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      printf 'text-keys/install.sh: неизвестный аргумент: %s\n' "$1" >&2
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
  if [[ -f ${BASHRC} ]] && grep -qF "${MARKER}" "${BASHRC}"; then
    run cp -n "${BASHRC}" "${BASHRC}.bak-$(date +%Y%m%d-%H%M)"
    if [[ ${dry_run} == true ]]; then
      printf '  + sed -i "/text-keys: привычное редактирование/,+1d" %q\n' "${BASHRC}"
    else
      sed -i '/# text-keys: привычное редактирование строки/,+1d' "${BASHRC}"
    fi
  fi
  run rm -f "${TARGET}"
  printf 'text-keys удалён; откройте новый терминал\n'
  exit 0
fi

printf 'Ставлю %s\n' "${TARGET}"
run install -Dm644 "${ROOT_DIR}/readline-keys.bash" "${TARGET}"

if [[ -f ${BASHRC} ]] && grep -qF "${MARKER}" "${BASHRC}"; then
  printf 'OK   подключение в ~/.bashrc уже есть\n'
else
  if [[ ! -f ${BASHRC} ]]; then
    printf 'ошибка: нет %s\n' "${BASHRC}" >&2
    exit 1
  fi
  run cp -n "${BASHRC}" "${BASHRC}.bak-$(date +%Y%m%d-%H%M)"
  if [[ ${dry_run} == true ]]; then
    printf '  + дописать в %s блок MARKER + source\n' "${BASHRC}"
  else
    {
      printf '\n%s\n' "${MARKER}"
      printf '[[ -r %q ]] && source %q\n' "${TARGET}" "${TARGET}"
    } >>"${BASHRC}"
    printf 'OK   подключено из ~/.bashrc (бэкап рядом: .bashrc.bak-*)\n'
  fi
fi

printf '\nГотово. Проверка: bash %s/verify.sh\n' "${ROOT_DIR}"
printf 'Новый терминал подхватит клавиши сразу; в текущем: source ~/.bashrc\n'
