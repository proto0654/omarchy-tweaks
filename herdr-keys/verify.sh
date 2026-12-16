#!/usr/bin/env bash
# Проверка herdr-keys: скрипт на месте, карта строится из живого config.toml,
# попап-биндинг прописан, herdr принимает конфигурацию.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly ROOT_DIR
readonly HERDR_CONFIG="${XDG_CONFIG_HOME:-${HOME}/.config}/herdr/config.toml"
fail=0

say() { printf '%s\n' "$*"; }

if /usr/bin/python3 -m py_compile "${ROOT_DIR}/herdr-keys" 2>/tmp/herdr-keys-compile.log; then
  say "OK   синтаксис herdr-keys"
else
  say "FAIL синтаксис herdr-keys: см. /tmp/herdr-keys-compile.log"
  fail=1
fi

if [[ -x "${HOME}/.local/bin/herdr-keys" ]]; then
  say "OK   ~/.local/bin/herdr-keys"
else
  say "FAIL нет ~/.local/bin/herdr-keys — запустите herdr-keys/install.sh"
  fail=1
fi

if [[ -f ${HERDR_CONFIG} ]]; then
  say "OK   ${HERDR_CONFIG}"
  if out="$("${ROOT_DIR}/herdr-keys" --once 2>&1 | head -1)"; then
    if [[ ${out} == *"клавиши herdr"* ]]; then
      say "OK   карта клавиш строится: ${out}"
    else
      say "FAIL карта клавиш не построилась: ${out}"
      fail=1
    fi
  else
    say "FAIL herdr-keys --once упал"
    fail=1
  fi
  map="$(COLUMNS=64 LINES=60 "${ROOT_DIR}/herdr-keys" --once 2>/dev/null | sed 's/\x1b\[[0-9;]*m//g')"
  # карта живёт отдельным окном-шеллом в Quake-консоли: половина экрана 1920px
  # это ~109 колонок, 64 — осторожный минимум, ниже которого подписи не режем
  narrow="$(COLUMNS=64 LINES=70 "${ROOT_DIR}/herdr-keys" --once 2>/dev/null | sed 's/\x1b\[[0-9;]*m//g')"
  lines=$(grep -c '' <<<"${narrow}")
  if ((lines <= 70)); then
    say "OK   карта влезает в 70 строк (${lines})"
  else
    say "FAIL карта занимает ${lines} строк при лимите 70"
    fail=1
  fi
  if grep -q '…' <<<"${narrow}"; then
    say "FAIL в колонке 64 знака подписи обрезаются (…) — укоротите текст"
    fail=1
  else
    say "OK   подписи не обрезаются в 64 знаках"
  fi
  # так карта живёт в окне Quake-консоли: 24 строки — реальная высота окна
  # (stty -F /dev/pts/N size на живой панели даёт «24 103»), без агентов и шелла
  short="$(COLUMNS=64 LINES=24 "${ROOT_DIR}/herdr-keys" --once --short 2>/dev/null | sed 's/\x1b\[[0-9;]*m//g')"
  short_lines=$(grep -c '' <<<"${short}")
  if ((short_lines <= 24)); then
    say "OK   короткая карта влезает в 24 строки (${short_lines})"
  else
    say "FAIL короткая карта занимает ${short_lines} строк при лимите 24"
    fail=1
  fi
  if grep -q '…' <<<"${short}"; then
    say "FAIL в короткой карте подписи обрезаются (…)"
    fail=1
  fi
  if grep -q 'плагины' <<<"${short}"; then
    say "OK   в короткой карте есть секция «плагины»"
  elif ! awk '/^command *=/ && $0 !~ /herdr-keys/ {found=1} END{exit found?0:1}' "${HERDR_CONFIG}" 2>/dev/null; then
    # Свежий herdr без плагинов: собственный попап карты в секцию не идёт, и
    # показывать больше нечего. Это не провал карты.
    say "WARN в короткой карте нет секции «плагины» — в конфиге herdr нет биндингов плагинов"
  else
    say "FAIL в короткой карте нет секции «плагины»"
    fail=1
  fi
  for map_name in map short; do
    if grep -q 'copy mode' <<<"${!map_name}"; then
      say "OK   в карте ${map_name} есть секция «copy mode»"
    else
      say "FAIL в карте ${map_name} нет секции «copy mode»"
      fail=1
    fi
  done
  # полная карта с text-conv — только в 70-строчном окне: в 60 строках хвост
  # с «шелл / текст» обрезается, поэтому смотрим narrow
  if grep -q 'Ctrl+F2' <<<"${narrow}" && grep -q 'Ctrl+F1' <<<"${narrow}" \
     && grep -q 'Ctrl+Shift+F4' <<<"${narrow}"; then
    say "OK   в карте narrow есть text-conv (Ctrl+Shift+F4 / Ctrl+F2 / Ctrl+F1)"
  else
    say "FAIL в карте narrow нет text-conv (Ctrl+Shift+F4 / Ctrl+F2 / Ctrl+F1)"
    fail=1
  fi
  if grep -q 'Ctrl+Shift+F4 / F2 / F1' <<<"${short}"; then
    say "OK   в карте short есть text-conv (Ctrl+Shift+F4 / F2 / F1)"
  else
    say "FAIL в карте short нет text-conv (Ctrl+Shift+F4 / F2 / F1)"
    fail=1
  fi
  for agent in codex hermes opencode; do
    if grep -qx " ${agent}" <<<"${map}"; then
      say "OK   секция ${agent} в карте"
    else
      say "FAIL нет секции ${agent} в карте (COLUMNS=40 LINES=60)"
      fail=1
    fi
  done
  if grep -q 'шелл / текст' <<<"${narrow}"; then
    say "OK   секция «шелл / текст» в карте"
  else
    say "FAIL нет секции «шелл / текст»"
    fail=1
  fi
  # дубли в самой карте: заголовок один раз, разделы и пары (раздел, клавиша) уникальны
  dup_headers=$(grep -c 'клавиши herdr' <<<"${narrow}")
  if ((dup_headers == 1)); then
    say "OK   заголовок карты один"
  else
    say "FAIL заголовок карты встречается ${dup_headers} раз — в панели стопка"
    fail=1
  fi
  dup_rows=$(awk '/^ [^ ]/ { sect = $0; next } /^  / { print sect "|" $0 }' <<<"${narrow}" | sort | uniq -d)
  if [[ -z ${dup_rows} ]]; then
    say "OK   внутри разделов строки не дублируются"
  else
    say "FAIL дубли строк внутри раздела:"
    printf '%s\n' "${dup_rows}"
    fail=1
  fi
  for needle in "herdr-keys --once" "agent_panel_sort" "sidebar_width"; do
    if grep -q -- "${needle}" "${HERDR_CONFIG}"; then
      say "OK   в конфиге есть ${needle}"
    else
      say "WARN в конфиге нет ${needle} — см. ${ROOT_DIR}/config.snippet.toml"
    fi
  done
else
  say "WARN нет ${HERDR_CONFIG} — herdr не настроен на этой машине"
fi

if command -v herdr >/dev/null 2>&1; then
  if out="$(herdr config check 2>&1)"; then
    say "OK   ${out}"
  else
    say "FAIL herdr config check: ${out}"
    fail=1
  fi
  if pgrep -x herdr >/dev/null 2>&1; then
    live=false
    # ищем не текст на экране (он есть и в панели агента, где скрипт запускали),
    # а сам процесс herdr-keys в пейне herdr
    for pane in $(herdr pane list 2>/dev/null |
      /usr/bin/python3 -c 'import json,sys; [print(p["pane_id"]) for p in json.load(sys.stdin)["result"]["panes"]]' 2>/dev/null); do
      if herdr pane process-info --pane "${pane}" 2>/dev/null | grep -q 'herdr-keys'; then
        live=true
        live_pane=${pane}
        break
      fi
    done
    if [[ ${live} == true ]]; then
      say "OK   панель с картой висит в живой сессии (${live_pane})"
    else
      # карта переехала из панели herdr в отдельное окно Quake-консоли
      sig="$(basename "$(ls -dt "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"/hypr/*/ 2>/dev/null | head -1)" || true)"
      if [[ -n ${sig} ]] && HYPRLAND_INSTANCE_SIGNATURE=${sig} hyprctl clients -j 2>/dev/null |
        grep -q 'org.omarchy.herdrkeys'; then
        say "OK   карта живёт окном в Quake-консоли (SUPER + ~)"
      else
        say "WARN окна с картой нет — запустите herdr-keys-window --start (или попап prefix+alt+k)"
      fi
    fi
  else
    say "WARN сервер herdr не запущен — живую панель проверить нельзя"
  fi
else
  say "WARN herdr не установлен — проверка конфигурации пропущена"
fi

exit "${fail}"
