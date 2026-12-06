#!/usr/bin/env bash
# Проверка keymap-window: бинарь, автозапуск в Quake-консоли, привязка SUPER + ~.
# Отсутствие самого окна — не ошибка: консоль поднимается при логине и живёт
# в special:qconsole, пока её не вызовут.
#
#   bash keymap-window/verify.sh
#
# Руками: SUPER + ~ — окно карты в консоли; SUPER + K — шпаргалка рядом.

set -uo pipefail

fail=0
ok() { printf 'OK    %s\n' "$*"; }
bad() { printf 'FAIL  %s\n' "$*"; fail=1; }
note() { printf '      %s\n' "$*"; }

BIN="$HOME/.local/bin/herdr-keys-window"
HYPR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
AUTOSTART="$HYPR/autostart.lua"
BINDINGS="$HYPR/bindings.lua"

if [[ -x $BIN ]]; then
  ok "$BIN исполняемый"
else
  bad "нет исполняемого $BIN (bash keymap-window/install.sh)"
fi

if grep -q 'herdr-keys-window --start' "$AUTOSTART" 2>/dev/null; then
  ok "autostart.lua: окно поднимается при логине"
else
  bad "в autostart.lua нет herdr-keys-window --start"
fi

if grep -q 'herdr-keys-window' "$BINDINGS" 2>/dev/null \
  && grep -q 'SUPER + SHIFT + code:49' "$BINDINGS" 2>/dev/null; then
  ok "bindings.lua: SUPER + ~ открывает карту в консоли"
else
  bad "в bindings.lua нет привязки SUPER + SHIFT + code:49 на herdr-keys-window"
fi

# Окно печатает herdr-keys --short; проверяем, что карта собирается из config.toml.
if out=$("$HOME/.local/bin/herdr-keys" --short 2>/dev/null | head -3) && [[ -n $out ]]; then
  ok "herdr-keys --short печатает карту для окна"
else
  note "herdr-keys --short ничего не напечатал — проверьте ~/.config/herdr/config.toml"
fi

if [[ -z ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
  sig=$(ls "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr" 2>/dev/null | head -1)
  [[ -n $sig ]] && export HYPRLAND_INSTANCE_SIGNATURE=$sig
fi

if [[ -z ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
  note "сеанс не найден: окно в клиентах не проверял"
else
  if hyprctl clients -j 2>/dev/null | grep -qi 'herdr-keys\|herdrkeys'; then
    ok "окно карты поднято"
  else
    note "окна карты сейчас нет (SUPER + ~ поднимет его в консоли)"
  fi
  if hyprctl configerrors 2>/dev/null | grep -qv '^$'; then
    bad "hyprctl configerrors не пуст: $(hyprctl configerrors 2>/dev/null | head -3 | tr '\n' ' ')"
  else
    ok "hyprctl configerrors пуст"
  fi
fi

exit "$fail"
