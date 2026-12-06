#!/usr/bin/env bash
# Проверка scrolling: обе привязки живут в Hyprland, конфиг ленты на месте,
# скрипт ширины колонки исполняемый, ошибок конфига нет.
#
#   bash scrolling/verify.sh
#
# Интерактив (реальная ширина колонки и направление ленты) проверяется руками:
# воркспейс в режиме scrolling, SUPER+ALT+W дважды, SUPER+ALT+V дважды.

set -uo pipefail

fail=0
ok() { printf 'OK    %s\n' "$*"; }
bad() { printf 'FAIL  %s\n' "$*"; fail=1; }
note() { printf '      %s\n' "$*"; }

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." >/dev/null 2>&1 && pwd)"
BINDINGS="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/bindings.lua"
LOOKNFEEL="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/looknfeel.lua"
SIZE_SCRIPT="$HOME/.local/bin/hypr-scroll-size"

[[ -f $BINDINGS ]] && ok "bindings.lua на месте" || bad "нет $BINDINGS"

if grep -q '"SUPER + ALT + W"' "$BINDINGS" 2>/dev/null; then
  ok "привязка ширины колонки (SUPER + ALT + W)"
else
  bad "нет привязки SUPER + ALT + W — сниппет scrolling не подключён"
fi

if grep -q '"SUPER + ALT + V"' "$BINDINGS" 2>/dev/null \
  && grep -q 'scrolling.direction' "$BINDINGS" 2>/dev/null; then
  ok "привязка направления ленты (SUPER + ALT + V)"
else
  bad "нет привязки SUPER + ALT + V со сменой scrolling.direction"
fi

if grep -q 'hypr-scroll-size' "$BINDINGS" 2>/dev/null; then
  if [[ -x $SIZE_SCRIPT ]]; then
    ok "$SIZE_SCRIPT исполняемый"
  else
    bad "привязка зовёт $SIZE_SCRIPT, а его нет (SUPER+ALT+W ничего не сделает)"
  fi
elif grep -q 'colresize' "$BINDINGS" 2>/dev/null; then
  ok "ширина колонки — штатный colresize, внешний скрипт не нужен"
else
  bad "SUPER + ALT + W без действия: нет ни colresize, ни $SIZE_SCRIPT"
fi

if grep -q 'explicit_column_widths' "$LOOKNFEEL" 2>/dev/null; then
  ok "looknfeel.lua: explicit_column_widths = 0.5 / 1.0"
else
  bad "в looknfeel.lua нет explicit_column_widths — сниппет не подключён"
fi

# Живые привязки и ошибки конфига: нужен сеанс Hyprland.
if [[ -z ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
  sig=$(ls "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr" 2>/dev/null | head -1)
  [[ -n $sig ]] && export HYPRLAND_INSTANCE_SIGNATURE=$sig
fi
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-1}"

if [[ -z ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
  note "сеанс не найден: живые привязки не проверял"
else
  binds=$(hyprctl binds 2>/dev/null)
  if grep -q 'Scrolling' <<<"$binds"; then
    ok "Hyprland зарегистрировал привязки Scrolling"
  else
    bad "в hyprctl binds нет привязок Scrolling (hyprctl reload?)"
  fi

  if hyprctl configerrors 2>/dev/null | grep -qv '^$'; then
    bad "hyprctl configerrors не пуст: $(hyprctl configerrors 2>/dev/null | head -3 | tr '\n' ' ')"
  else
    ok "hyprctl configerrors пуст"
  fi
fi

note "руками: воркспейс в scrolling — SUPER+ALT+W дважды (50% / 100%), SUPER+ALT+V дважды (лента вниз / вправо)"
exit "$fail"
