#!/usr/bin/env bash
# Проверка text-keys: файл клавиш на месте, подключён из ~/.bashrc, ключевые
# биндинги живы в свежем bash и тесты в pty проходят.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly ROOT_DIR
readonly TARGET="${XDG_CONFIG_HOME:-${HOME}/.config}/text-keys/readline-keys.bash"
fail=0

say() { printf '%s\n' "$*"; }

if bash -n "${ROOT_DIR}/readline-keys.bash"; then
  say "OK   синтаксис readline-keys.bash"
else
  say "FAIL синтаксис readline-keys.bash"
  fail=1
fi

if [[ -r ${TARGET} ]]; then
  say "OK   ${TARGET}"
else
  say "FAIL нет ${TARGET} — запустите text-keys/install.sh"
  fail=1
fi

if grep -q "text-keys/readline-keys.bash" "${HOME}/.bashrc" 2>/dev/null; then
  say "OK   подключено из ~/.bashrc"
else
  say "FAIL в ~/.bashrc нет подключения text-keys"
  fail=1
fi

binds="$(bash -ic 'bind -P' 2>/dev/null || true)"
for fn in forward-word backward-word backward-kill-word kill-word; do
  if grep -q "^${fn} " <<<"${binds}"; then
    say "OK   ${fn} привязан"
  else
    say "FAIL ${fn} не привязан"
    fail=1
  fi
done
if grep '^undo ' <<<"${binds}" | grep -qF '\C-z'; then
  say "OK   Ctrl+Z = undo (SIGTSTP на Alt+Z)"
else
  say "FAIL Ctrl+Z не отдан под undo"
  fail=1
fi

if bash -ic 'bind -X' 2>/dev/null | grep -q __tk_copy_all; then
  say "OK   Alt+A/C/X (функции __tk_*) зарегистрированы"
else
  say "FAIL функции __tk_* не зарегистрированы"
  fail=1
fi

if command -v python3 >/dev/null 2>&1; then
  if python3 "${ROOT_DIR}/tests/readline-keys-test.py" >/tmp/text-keys-tests.log 2>&1; then
    say "OK   тесты pty: $(grep -c '^OK' /tmp/text-keys-tests.log) проверок"
  else
    say "FAIL тесты pty: см. /tmp/text-keys-tests.log"
    fail=1
  fi
else
  say "WARN python3 нет — тесты pty пропущены"
fi

exit "${fail}"
