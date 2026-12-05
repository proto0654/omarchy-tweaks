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
  map="$(COLUMNS=40 LINES=60 "${ROOT_DIR}/herdr-keys" --once 2>/dev/null | sed 's/\x1b\[[0-9;]*m//g')"
  # панель живёт в колонке 32x55: за высоту не вылезаем и подписи не режем
  narrow="$(COLUMNS=32 LINES=55 "${ROOT_DIR}/herdr-keys" --once 2>/dev/null | sed 's/\x1b\[[0-9;]*m//g')"
  lines=$(grep -c '' <<<"${narrow}")
  if ((lines <= 55)); then
    say "OK   карта влезает в 55 строк (${lines})"
  else
    say "FAIL карта занимает ${lines} строк при лимите 55"
    fail=1
  fi
  if grep -q '…' <<<"${narrow}"; then
    say "FAIL в колонке 32 знака подписи обрезаются (…) — укоротите текст"
    fail=1
  else
    say "OK   подписи не обрезаются в 32 знаках"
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
    for pane in $(herdr pane list 2>/dev/null |
      /usr/bin/python3 -c 'import json,sys; [print(p["pane_id"]) for p in json.load(sys.stdin)["result"]["panes"]]' 2>/dev/null); do
      if herdr pane read "${pane}" --lines 60 2>/dev/null | grep -q 'клавиши herdr'; then
        live=true
        live_pane=${pane}
        break
      fi
    done
    if [[ ${live} == true ]]; then
      say "OK   панель с картой висит в живой сессии (${live_pane})"
    else
      say "WARN панели с картой в живой сессии нет — доступна попапом prefix+alt+k"
    fi
  else
    say "WARN сервер herdr не запущен — живую панель проверить нельзя"
  fi
else
  say "WARN herdr не установлен — проверка конфигурации пропущена"
fi

exit "${fail}"
