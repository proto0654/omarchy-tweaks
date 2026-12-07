#!/usr/bin/env bash
# Ставит записи .desktop для значков приложений в баре Omarchy
# (плагин lucasjr76.workspace-icons) и скрипт проверки ws-icon-check.
set -euo pipefail

HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly HERE
readonly APPS_DIR="${XDG_DATA_HOME:-${HOME}/.local/share}/applications"
readonly BIN_DIR="${HOME}/.local/bin"

usage() {
  cat <<'EOF'
использование: bar-icons/install.sh [--dry-run | --uninstall]

Кладёт в ~/.local/share/applications записи из bar-icons/entries/ и скрипт
~/.local/bin/ws-icon-check. Записи нужны, когда класс окна приложения не
совпадает ни с одним .desktop (или чужой .desktop приложение перезаписывает
при каждом запуске) — иначе в баре вместо значка рисуется заглушка.

Параметры:
  --dry-run    показать, что будет сделано
  --uninstall  убрать установленные записи и ws-icon-check
  -h, --help   эта справка

Проверка: bash bar-icons/verify.sh; значок в живом баре: ws-icon-check
EOF
}

dry_run=false
uninstall=false
while (($#)); do
  case "$1" in
    -h | --help)
      usage
      exit 0
      ;;
    --dry-run) dry_run=true ;;
    --uninstall) uninstall=true ;;
    *)
      printf 'install.sh: неизвестный аргумент: %s\n' "$1" >&2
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

shopt -s nullglob
entries=("${HERE}"/entries/*.desktop)
shopt -u nullglob
if ((${#entries[@]} == 0)); then
  printf 'ошибка: в bar-icons/entries нет ни одной записи\n' >&2
  exit 1
fi

if [[ ${uninstall} == true ]]; then
  printf 'Убираю значки бара\n'
  for f in "${entries[@]}"; do
    target="${APPS_DIR}/$(basename "$f")"
    if [[ -f ${target} ]]; then
      run rm -f "$target"
    else
      printf '  %s уже нет\n' "$target"
    fi
  done
  run rm -f "${BIN_DIR}/ws-icon-check"
  if [[ ${dry_run} == false ]] && command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$APPS_DIR" >/dev/null 2>&1 || true
  fi
  printf 'Готово\n'
  exit 0
fi

printf 'Ставлю значки бара\n'
for f in "${entries[@]}"; do
  run install -Dm644 "$f" "${APPS_DIR}/$(basename "$f")"
done
run install -Dm755 "${HERE}/ws-icon-check" "${BIN_DIR}/ws-icon-check"

if [[ ${dry_run} == false ]] && command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$APPS_DIR" >/dev/null 2>&1 || true
fi

printf '\nПроверка: bash %s/verify.sh\n' "${HERE}"
printf 'Значок в живом баре: ws-icon-check\n'
