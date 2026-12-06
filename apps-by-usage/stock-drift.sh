#!/usr/bin/env bash
# Дрейф стокового дока: обновление Omarchy может переписать плагин, на котором
# стоит клон. Тогда патчи и клон надо перепроверить — этот скрипт говорит, когда.
#
#   bash apps-by-usage/stock-drift.sh save    запомнить текущий сток как опорный
#   bash apps-by-usage/stock-drift.sh check   сравнить сток с опорным (код 1 = дрейф)
#
# Опорный слепок делается ТОЛЬКО когда клон собран из этого же стока и verify.sh
# зелёный. Иначе он запомнит то, чего клон не соответствует.

set -uo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
STOCK_DIR="${OMARCHY_PATH:-/usr/share/omarchy}/shell/plugins/dock"
BASELINE="$ROOT_DIR/stock-baseline/dock.sha256"

snapshot() {
  (cd "$STOCK_DIR" && find . -type f -print0 | sort -z | xargs -0 sha256sum)
}

usage() {
  printf 'использование: stock-drift.sh save|check\n' >&2
  exit 2
}

[[ -d $STOCK_DIR ]] || { printf 'нет %s\n' "$STOCK_DIR" >&2; exit 2; }

case "${1:-}" in
  save)
    mkdir -p "$(dirname "$BASELINE")"
    snapshot >"$BASELINE"
    printf 'опорный слепок стока: %s (%s файлов)\n' "$BASELINE" "$(wc -l <"$BASELINE")"
    ;;
  check)
    [[ -f $BASELINE ]] || { printf 'опорного слепка нет: %s (сначала save)\n' "$BASELINE" >&2; exit 2; }
    if diff -u "$BASELINE" <(snapshot) >/tmp/dock-drift.diff; then
      printf 'сток не менялся с опорного слепка\n'
    else
      printf 'СТОК ИЗМЕНИЛСЯ — перепроверьте клон и патчи:\n'
      sed -n '1,40p' /tmp/dock-drift.diff
      printf '\nдальше: сверить с /usr/share/omarchy/shell/plugins/dock, перегенерировать\n'
      printf 'AppGrid.patch и Dock.patch (см. README), затем bash apps-by-usage/verify.sh\n'
      exit 1
    fi
    ;;
  *) usage ;;
esac
