#!/usr/bin/env bash
# folio-copy-path: кнопка «Копировать путь» в колонке деталей Files (Folio),
# прямо над кнопкой «Открыть с помощью».
#
# Плагином это не делается: колонка деталей принимает от плагинов только
# строки «подпись — значение», а кнопки — свои, в src/PreviewPane.qml. QML
# Folio компилируется в бинарник, поэтому патч требует сборки. Собираем тег,
# равный версии из pacman, и кладём бинарник на место пакетного.
set -euo pipefail

PART_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly PART_DIR
readonly PATCH="${PART_DIR}/0001-copy-path-in-details.patch"
readonly CACHE="${XDG_CACHE_HOME:-${HOME}/.cache}/folio-copy-path"

usage() {
  cat <<'EOF'
использование: install.sh [параметры]

Собирает Files (Folio) из исходника версии, которая стоит в pacman, с патчем
«Копировать путь» в колонке деталей, и ставит бинарник в /usr/bin/folio.
Клон и сборка — в ~/.cache/folio-copy-path/folio-<версия> (около 2,5 минут).

Параметры:
  --dry-run     показать, что будет сделано, ничего не менять
  --uninstall   вернуть пакетный бинарник из /var/cache/pacman/pkg
  -h, --help    показать эту справку

После установки перезапустите Files: старое окно и сервис держат прежний
бинарник. После обновления пакета folio кнопка исчезнет — запустите этот
скрипт снова, он возьмёт новую версию.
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

run_root() {
  if [[ ${EUID} -eq 0 ]]; then
    run "$@"
  elif command -v sudo >/dev/null 2>&1; then
    run sudo "$@"
  else
    printf 'ошибка: нужен root или sudo для: %s\n' "$*" >&2
    exit 1
  fi
}

package_version() {
  pacman -Q folio | awk '{print $2}' | cut -d- -f1
}

package_file() {
  # Путь к пакету folio разбираемой версии, если он ещё лежит в кэше pacman.
  local ver="$1" found
  found=$(find /var/cache/pacman/pkg -maxdepth 1 -name "folio-${ver}-*.pkg.tar.zst" | sort | tail -1)
  [[ -n ${found} ]] && printf '%s' "${found}"
}

if [[ ${uninstall} == true ]]; then
  ver="$(package_version)"
  pkg="$(package_file "${ver}")"
  printf 'Возвращаю пакетный Files %s\n' "${ver}"
  if [[ -z ${pkg} ]]; then
    printf 'Пакета folio-%s в кэше pacman нет; поставьте его заново:\n' "${ver}"
    printf '  sudo pacman -S folio\n'
    exit 1
  fi
  if [[ ${dry_run} == true ]]; then
    printf '  + распаковать usr/bin/folio из %s и поставить в /usr/bin/folio\n' "${pkg}"
    exit 0
  fi
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  bsdtar -xf "$pkg" -C "$tmp" usr/bin/folio
  run_root install -Dm755 "$tmp/usr/bin/folio" /usr/bin/folio
  printf 'Готово. Перезапустите Files.\n'
  exit 0
fi

command -v git >/dev/null || { printf 'ошибка: нужен git\n' >&2; exit 1; }
command -v cmake >/dev/null || { printf 'ошибка: нужен cmake (пакет cmake)\n' >&2; exit 1; }
command -v pacman >/dev/null || { printf 'ошибка: нужен pacman\n' >&2; exit 1; }
command -v bsdtar >/dev/null || { printf 'ошибка: нужен bsdtar (пакет libarchive)\n' >&2; exit 1; }

ver="$(package_version)"
src="${CACHE}/folio-${ver}"
printf 'Files %s из пакета, сборка в %s\n' "${ver}" "${src}"

if [[ ! -d ${src}/.git ]]; then
  run mkdir -p "${CACHE}"
  run git clone --depth 1 --branch "v${ver}" https://github.com/omacom/folio "${src}"
else
  # Назад к тегу: прошлый запуск мог оставить применённый патч.
  run git -C "${src}" checkout -q -- .
fi

if ! git -C "${src}" apply --check "${PATCH}" 2>/dev/null; then
  if [[ ! -d ${src}/.git ]] && [[ ${dry_run} == true ]]; then
    : # в сухом прогоне клона ещё нет — некуда примерять патч
  elif git -C "${src}" apply --reverse --check "${PATCH}" 2>/dev/null; then
    printf 'Патч уже применён в %s\n' "${src}"
  else
    printf 'Патч не ложится на Folio %s: upstream поправил src/PreviewPane.qml.\n' "${ver}" >&2
    printf 'Переделайте %s под новый файл.\n' "$(basename "${PATCH}")" >&2
    exit 1
  fi
else
  run git -C "${src}" apply "${PATCH}"
fi

run cmake -S "${src}" -B "${src}/build" -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF
run cmake --build "${src}/build" -j"$(nproc)"

# Пакетный бинарник заменяется целиком: сервис FileManager1 и .desktop-запись
# зовут /usr/bin/folio, так что кнопка есть во всех окнах Files.
if [[ ${dry_run} == true ]]; then
  run_root install -Dm755 -v "${src}/build/folio" /usr/bin/folio
else
  run_root install -Dm755 "${src}/build/folio" /usr/bin/folio
fi

printf 'Установлено. Перезапустите Files:\n'
printf '  pkill -f "folio --file-manager-service"; folio ~\n'
printf 'Проверка: bash %s/verify.sh\n' "${PART_DIR}"
