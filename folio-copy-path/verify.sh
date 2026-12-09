#!/usr/bin/env bash
# Проверка folio-copy-path: в /usr/bin/folio лежит сборка патченного исходника
# той версии, что стоит в pacman, и ни один процесс не держит старый бинарник.
set -uo pipefail

PART_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly PART_DIR
readonly PATCH="${PART_DIR}/0001-copy-path-in-details.patch"
readonly CACHE="${XDG_CACHE_HOME:-${HOME}/.cache}/folio-copy-path"

bad=0
ok() { printf 'OK   %s\n' "$1"; }
warn() { printf 'WARN %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; bad=1; }

ver="$(pacman -Q folio 2>/dev/null | awk '{print $2}' | cut -d- -f1)"
src="${CACHE}/folio-${ver}"

if [[ -z ${ver} ]]; then
  fail 'пакет folio не установлен — Files ставится из omarchy-pkgs'
  exit "$bad"
fi

# 1. В бинарнике есть кнопка: objectName живёт в скомпилированном QML как UTF-16.
#    (grep без -q: с pipefail ранний выход strings даёт SIGPIPE и «ложный FAIL».)
if [[ -n $(strings -e l /usr/bin/folio 2>/dev/null | grep copyPathButton) ]]; then
  ok "в /usr/bin/folio есть кнопка «Копировать путь»"
else
  fail 'в /usr/bin/folio нет кнопки: стоит пакетный бинарник — запустите install.sh'
fi

# 2. Это наша сборка, а не файл из пакета.
if [[ -n $(pacman -Qkk folio 2>&1 | grep '/usr/bin/folio') ]]; then
  ok 'в /usr/bin/folio наша сборка (пакет видит файл изменённым)'
else
  fail '/usr/bin/folio совпадает с пакетным — патча нет'
fi

# 3. Исходник версии из pacman склонирован и патч в нём применён.
if [[ -d ${src}/.git ]]; then
  ok "исходник Folio ${ver} склонирован в ${src}"
  if git -C "$src" apply --reverse --check "$PATCH" >/dev/null 2>&1; then
    ok 'патч применён к этому исходнику'
  else
    fail 'в исходнике нет патча — запустите install.sh'
  fi
  if [[ -f ${src}/build/folio ]] && [[ ${src}/build/folio -nt ${src}/src/PreviewPane.qml ]]; then
    ok 'сборка не старше патченного исходника'
  else
    fail 'сборка старше исходника — пересоберите install.sh'
  fi
  if [[ -f ${src}/build/folio ]] &&
     [[ "$(sha256sum /usr/bin/folio | cut -d' ' -f1)" == "$(sha256sum "${src}/build/folio" | cut -d' ' -f1)" ]]; then
    ok 'установленный бинарник — ровно эта сборка'
  else
    fail 'установленный бинарник не совпадает со сборкой — запустите install.sh'
  fi
else
  fail "нет исходника Folio ${ver}: пакет обновился, нужен install.sh под новую версию"
fi

# 4. Живой случай: процесс, запущенный до установки, держит старый inode —
#    его окна без кнопки. Это WARN: набор процессов меняется сам по себе.
stale=0
for pid in $(pgrep -x folio 2>/dev/null); do
  exe_inode=$(stat -Lc '%i' "/proc/${pid}/exe" 2>/dev/null) || continue
  file_inode=$(stat -Lc '%i' /usr/bin/folio 2>/dev/null)
  if [[ -n ${exe_inode} && ${exe_inode} != "${file_inode}" ]]; then
    stale=$((stale + 1))
  fi
done
if ((stale > 0)); then
  warn "процессов folio со старым бинарником: ${stale} — окна без кнопки до перезапуска"
  warn '  перезапуск: pkill -f "folio --file-manager-service"; folio ~'
else
  ok 'все процессы folio запущены с установленным бинарником'
fi

exit "$bad"
