#!/usr/bin/env bash
# Проверка agent-terminals: блок правила стоит в AGENTS.md opencode и Codex,
# в SOUL.md Hermes, совпадает с источником, herdr установлен.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly ROOT_DIR
readonly SRC="${ROOT_DIR}/agent-workflow.md"
readonly BEGIN='<!-- agent-terminals:begin -->'
readonly END='<!-- agent-terminals:end -->'
readonly CONFIG_HOME="${XDG_CONFIG_HOME:-${HOME}/.config}"
readonly HERMES_HOME="${HERMES_HOME:-${HOME}/.hermes}"
fail=0

say() { printf '%s\n' "$*"; }

extract_block() {
  awk -v b="${BEGIN}" -v e="${END}" '
    $0 == b { keep = 1; next }
    $0 == e { keep = 0; next }
    keep { print }
  ' "$1"
}

if [[ -s ${SRC} ]]; then
  say "OK   источник ${SRC}"
else
  say "FAIL нет источника ${SRC}"
  fail=1
fi

for file in "${CONFIG_HOME}/opencode/AGENTS.md" "${HOME}/.codex/AGENTS.md" "${HERMES_HOME}/SOUL.md"; do
  if [[ ! -f ${file} ]]; then
    say "FAIL нет ${file} — запустите agent-terminals/install.sh"
    fail=1
    continue
  fi
  if ! grep -qF -- "${BEGIN}" "${file}"; then
    say "FAIL в ${file} нет блока agent-terminals"
    fail=1
    continue
  fi
  tmp="$(mktemp)"
  extract_block "${file}" >"${tmp}"
  if diff -q "${SRC}" "${tmp}" >/dev/null 2>&1; then
    say "OK   ${file}: блок совпадает с источником"
  else
    say "FAIL ${file}: блок отличается от ${SRC} — перезапустите install.sh"
    fail=1
  fi
  rm -f "${tmp}"
done

if command -v herdr >/dev/null 2>&1; then
  say "OK   herdr $(herdr --version 2>/dev/null | head -1)"
else
  say "FAIL нет herdr в PATH — правило ссылается на его панели"
  fail=1
fi

if [[ ${HERDR_ENV:-} == 1 ]]; then
  say "OK   проверка идёт из панели Herdr (HERDR_ENV=1)"
else
  say "--   проверка вне Herdr: контроль панелей извне не проверить"
fi

exit "${fail}"
