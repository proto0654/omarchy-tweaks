#!/usr/bin/env bash
# Проверка terminal-keys: сниппет на месте и совпадает с репозиторием, подключён
# из ~/.config/ghostty/config, конфиг Ghostty проходит валидацию, привязка Menu
# есть в ~/.config/hypr/bindings.lua и жива в текущем Hyprland.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly ROOT_DIR
readonly CONF_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}"
readonly SNIPPET="${CONF_DIR}/ghostty/conf.d/terminal-keys.conf"
readonly GHOSTTY_CONFIG="${CONF_DIR}/ghostty/config"
readonly HYPR_BINDINGS="${CONF_DIR}/hypr/bindings.lua"
readonly MARKER="terminal-keys"
fail=0

say() { printf '%s\n' "$*"; }

if bash -n "${ROOT_DIR}/install.sh"; then
  say "OK   синтаксис install.sh"
else
  say "FAIL синтаксис install.sh"
  fail=1
fi

if [[ -r ${SNIPPET} ]]; then
  if cmp -s "${ROOT_DIR}/keys.conf" "${SNIPPET}"; then
    say "OK   ${SNIPPET} совпадает с репозиторием"
  else
    say "FAIL ${SNIPPET} отличается от terminal-keys/keys.conf — переустановите часть"
    fail=1
  fi
else
  say "FAIL нет ${SNIPPET} — запустите terminal-keys/install.sh"
  fail=1
fi

if [[ -f ${GHOSTTY_CONFIG} ]] && grep -q -- "^# ${MARKER}:begin" "${GHOSTTY_CONFIG}"; then
  say "OK   сниппет подключён из ${GHOSTTY_CONFIG}"
elif [[ -f ${GHOSTTY_CONFIG} ]] && grep -qF 'ghostty/conf.d/terminal-keys.conf' "${GHOSTTY_CONFIG}"; then
  say "OK   сниппет подключён из ${GHOSTTY_CONFIG} (вручную, без маркеров)"
else
  say "FAIL в ${GHOSTTY_CONFIG} нет подключения terminal-keys"
  fail=1
fi

if command -v ghostty >/dev/null 2>&1; then
  if [[ -f ${GHOSTTY_CONFIG} ]] && ghostty +validate-config --config-file="${GHOSTTY_CONFIG}" >/dev/null 2>&1; then
    say "OK   ghostty +validate-config: конфиг и сниппет валидны"
  else
    say "FAIL ghostty +validate-config ругается на конфиг — смотрите вывод команды"
    fail=1
  fi
  # Физические триггеры (KeyV/KeyC) list-keybinds не печатает вообще, поэтому
  # здесь проверяется только то, что реально выводится: привязка Menu.
  if ghostty +list-keybinds 2>/dev/null | grep -q 'context_menu=text:\\x00'; then
    say "OK   Menu → NUL (context_menu) загружен Ghostty"
  else
    say "FAIL привязка context_menu не видна в ghostty +list-keybinds"
    fail=1
  fi
  for trig in 'ctrl+shift+KeyV=paste_from_clipboard' 'ctrl+shift+KeyC=copy_to_clipboard:mixed'; do
    if grep -qF -- "${trig}" "${SNIPPET}" 2>/dev/null; then
      say "OK   физический триггер ${trig%%=*}"
    else
      say "FAIL в сниппете нет ${trig%%=*}"
      fail=1
    fi
  done
  if ghostty +list-keybinds 2>/dev/null | grep -q 'shift+home=adjust_selection:beginning_of_line' &&
    ghostty +list-keybinds 2>/dev/null | grep -q 'shift+end=adjust_selection:end_of_line'; then
    say "OK   Shift+Home/End тянут выделение (adjust_selection), а не листают вьюпорт"
  else
    say "FAIL Shift+Home/End не переопределены — Ghostty будет листать вьюпорт"
    fail=1
  fi
else
  say "WARN ghostty не установлен — проверка конфига пропущена"
fi

if bash -n "${ROOT_DIR}/clip-img"; then
  say "OK   синтаксис clip-img"
else
  say "FAIL синтаксис clip-img"
  fail=1
fi

clip_img="${HOME}/.local/bin/clip-img"
if [[ -x ${clip_img} ]]; then
  if cmp -s "${ROOT_DIR}/clip-img" "${clip_img}"; then
    say "OK   ${clip_img} совпадает с репозиторием"
  else
    say "FAIL ${clip_img} отличается от terminal-keys/clip-img — переустановите часть"
    fail=1
  fi
  probe_dir="$(mktemp -d)"
  if types="$(wl-paste --list-types 2>/dev/null || true)" && printf '%s\n' "${types}" | grep -q '^image/'; then
    if out="$("${clip_img}" --no-copy --dir "${probe_dir}" 2>/dev/null)" && [[ -s ${out} ]]; then
      say "OK   clip-img сохранил картинку из буфера ($(wc -c <"${out}") байт)"
    else
      say "FAIL clip-img не смог сохранить картинку из буфера"
      fail=1
    fi
  else
    say "WARN в буфере нет картинки — живой прогон clip-img пропущен"
  fi
  rm -rf "${probe_dir}"
else
  say "FAIL нет ${clip_img} — запустите terminal-keys/install.sh"
  fail=1
fi

if [[ -f ${HYPR_BINDINGS} ]] && grep -q -- "^-- ${MARKER}:begin" "${HYPR_BINDINGS}"; then
  say "OK   блок Menu в ${HYPR_BINDINGS}"
else
  say "FAIL в ${HYPR_BINDINGS} нет блока terminal-keys (Menu → английская раскладка)"
  fail=1
fi

if command -v hyprctl >/dev/null 2>&1; then
  if live="$(hyprctl binds -j 2>/dev/null)" && [[ -n ${live} ]]; then
    if printf '%s' "${live}" | python3 -c '
import json, sys
binds = json.load(sys.stdin)
ok = any(b.get("keycode") == 147 and b.get("non_consuming") for b in binds)
sys.exit(0 if ok else 1)
' 2>/dev/null; then
      say "OK   живой бинд code:147 (Menu) с non_consuming"
    else
      say "FAIL в живом Hyprland нет бинда code:147 — сделайте hyprctl reload"
      fail=1
    fi
  else
    say "WARN Hyprland не отвечает — живой бинд не проверить"
  fi
else
  say "WARN hyprctl нет — живой бинд не проверить"
fi

say ""
say "Клавиши в уже открытом окне Ghostty обновляются после reload (Ctrl+Shift+,)."
say "Нажать и проверить может только человек: вставка Ctrl+Shift+V в русской раскладке."

exit "${fail}"
