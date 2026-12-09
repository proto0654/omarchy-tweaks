#!/usr/bin/env bash
# zelotes-c18: сборка c18ctl с пресетом button-table и установка в ~/.local/bin.
#
# Пресет пишет раскладку кнопок в прошивку мыши Zelotes C-18 (12c9:2003):
# слоты 7-10 (стик) -> F13..F16, слот 11 (нажатие) выключен, 1-6 заводские.
# Сама запись в мышь сюда не входит: установщик только собирает инструмент,
# dry-run и запись запускаются руками (sudo), см. devices/zelotes-c18/README.md.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly ROOT_DIR
readonly BIN_DIR="${HOME}/.local/bin"
readonly CACHE_DIR="${XDG_CACHE_HOME:-${HOME}/.cache}/zelotes-c18"
readonly SRC_DIR="${C18_SRC:-${CACHE_DIR}/src}"
readonly UPSTREAM="PadreAdamo/c18_reverseengineer"
readonly PATCH_FILE="${ROOT_DIR}/c18ctl-button-table.patch"

usage() {
  cat <<'EOF'
использование: install.sh [параметры]

Собирает c18ctl из PadreAdamo/c18_reverseengineer, накладывает патч
button-table и ставит бинарь в ~/.local/bin/c18ctl.

  --dry-run    показать команды, ничего не менять
  --uninstall  удалить ~/.local/bin/c18ctl и каталог сборки
  -h, --help   показать эту справку

Переменные:
  C18_SRC      готовый чекаут c18_reverseengineer (иначе клонируется в
               ~/.cache/zelotes-c18/src; нужен gh или git и сеть)

Запись в мышь установщик не делает: после установки
  c18ctl button-table fkeys 1 --dry-run   # посмотреть байты
  sudo c18ctl button-table fkeys 1        # записать в профиль 1
EOF
}

dry_run=false
uninstall=false
while (($#)); do
  case "$1" in
    --dry-run) dry_run=true ;;
    --uninstall) uninstall=true ;;
    -h | --help) usage; exit 0 ;;
    *) printf 'zelotes-c18/install.sh: неизвестный аргумент: %s\n' "$1" >&2; usage >&2; exit 2 ;;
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
  run rm -f "${BIN_DIR}/c18ctl"
  run rm -rf "${CACHE_DIR}"
  printf 'c18ctl удалён. Раскладка кнопок в мыши не тронута: откатить её —\n'
  printf '  c18ctl button-table factory 1   (после переустановки инструмента)\n'
  exit 0
fi

command -v gcc >/dev/null 2>&1 || { printf 'нужен gcc\n' >&2; exit 1; }
pkg-config --exists libusb-1.0 2>/dev/null || { printf 'нужен libusb (pkg-config libusb-1.0)\n' >&2; exit 1; }

if [[ ! -f ${SRC_DIR}/c18ctl.c ]]; then
  if command -v gh >/dev/null 2>&1; then
    run mkdir -p "$(dirname "${SRC_DIR}")"
    run gh repo clone "${UPSTREAM}" "${SRC_DIR}" -- --depth 1
  else
    run mkdir -p "$(dirname "${SRC_DIR}")"
    run git clone --depth 1 "https://github.com/${UPSTREAM}.git" "${SRC_DIR}"
  fi
fi

if [[ ${dry_run} == false ]]; then
  if grep -q 'button-table' "${SRC_DIR}/c18ctl.c"; then
    printf 'OK   патч уже наложен в %s\n' "${SRC_DIR}"
  else
    printf 'Накладываю %s\n' "$(basename "${PATCH_FILE}")"
    git -C "${SRC_DIR}" apply --check "${PATCH_FILE}"
    git -C "${SRC_DIR}" apply "${PATCH_FILE}"
  fi
fi

run mkdir -p "${CACHE_DIR}" "${BIN_DIR}"
if [[ ${dry_run} == true ]]; then
  printf '  + gcc -Wall -Wextra %s -o %s %s\n' "${SRC_DIR}/c18ctl.c" "${CACHE_DIR}/c18ctl" \
    "$(pkg-config --cflags --libs libusb-1.0)"
else
  # shellcheck disable=SC2046
  gcc -Wall -Wextra "${SRC_DIR}/c18ctl.c" -o "${CACHE_DIR}/c18ctl" \
    $(pkg-config --cflags --libs libusb-1.0)
fi
run install -Dm755 "${CACHE_DIR}/c18ctl" "${BIN_DIR}/c18ctl"

printf '\nДальше (руками):\n'
printf '  c18ctl button-table fkeys 1 --dry-run   # байты, без записи\n'
printf '  sudo c18ctl button-table fkeys 1        # запись в профиль 1\n'
printf 'Подробности и откат: %s/README.md\n' "${ROOT_DIR}"
