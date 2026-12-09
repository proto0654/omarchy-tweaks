#!/usr/bin/env bash
# Проверка zelotes-c18: инструмент собран, пресет печатает ожидаемые байты,
# keyd-обходня убрана, herdr знает F13..F16.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly ROOT_DIR
readonly BIN="${HOME}/.local/bin/c18ctl"
readonly HERDR_CONFIG="${XDG_CONFIG_HOME:-${HOME}/.config}/herdr/config.toml"
fail=0

say() { printf '%s\n' "$*"; }
ok() { say "OK   $*"; }
warn() { say "WARN $*"; }
bad() { say "FAIL $*"; fail=1; }

# --- файлы части --------------------------------------------------------
for f in c18ctl-button-table.patch README.md install.sh; do
  if [[ -f ${ROOT_DIR}/${f} ]]; then ok "файл части: ${f}"; else bad "нет ${f}"; fi
done

# --- собранный инструмент ----------------------------------------------
if [[ -x ${BIN} ]]; then
  ok "${BIN}"
  out="$(COLUMNS=100 "${BIN}" button-table fkeys 1 --dry-run 2>&1 || true)"
  if [[ ${out} == *"00 00 68 00 00 00 69 00 00 00 6a 00 00 00 6b 00"* ]]; then
    ok "пресет fkeys: слоты 7-10 = F13..F16"
  else
    bad "пресет fkeys не печатает F13..F16 — пересоберите (install.sh)"
  fi
  if [[ ${out} == *"01 00 f3 00 07 00 03 00 00 00 00 00 00 00 00 00"* ]]; then
    ok "пресет fkeys: слот 11 (нажатие стика) выключен"
  else
    bad "слот 11 не выключен в пресете"
  fi
  if [[ ${out} == *"Prepare (checksum 0x71): 0d 01 80 00 00 00 00 71"* &&
        ${out} == *"Select/commit (checksum 0xfc): 02 01 00 00 00 00 00 fc"* ]]; then
    ok "control-пакеты и контрольные суммы совпадают с протоколом"
  else
    bad "control-пакеты не совпадают с протоколом (prepare 0x71 / commit 0xfc)"
  fi
  for preset in factory previous; do
    if "${BIN}" button-table "${preset}" 1 --dry-run >/dev/null 2>&1; then
      ok "пресет ${preset} на месте (откат)"
    else
      bad "пресет ${preset} не работает — откат недоступен"
    fi
  done
else
  bad "нет ${BIN} — запустите devices/zelotes-c18/install.sh"
fi

# --- обходной путь через keyd должен быть убран -------------------------
if [[ -f /etc/keyd/zelotes-c18.conf ]]; then
  warn "остался /etc/keyd/zelotes-c18.conf — прошивка уже отдаёт F13..F16, конфиг лишний"
else
  ok "конфига keyd для этой мыши нет (раскладка в прошивке)"
fi
if systemctl is-enabled keyd.service >/dev/null 2>&1; then
  warn "служба keyd включена (нужна только другим устройствам)"
else
  ok "служба keyd выключена"
fi

# --- herdr знает эти клавиши -------------------------------------------
if [[ -f ${HERDR_CONFIG} ]]; then
  if grep -q '"f13"' "${HERDR_CONFIG}" && grep -q '"f16"' "${HERDR_CONFIG}"; then
    ok "herdr config.toml: f13..f16 привязаны"
  else
    bad "в ${HERDR_CONFIG} нет привязок f13..f16 — стик ничего не переключит"
  fi
else
  warn "нет ${HERDR_CONFIG} — проверить привязки herdr нечем"
fi

# --- железо (живая проверка, не FAIL) ----------------------------------
if grep -qi "SOAI USB Gaming Mouse" /proc/bus/input/devices 2>/dev/null; then
  ok "мышь 12c9:2003 на шине"
else
  warn "мышь не подключена — раскладку в прошивке проверить нельзя"
fi

if ((fail)); then
  say "zelotes-c18: FAIL"
  exit 1
fi
say "zelotes-c18: OK"
