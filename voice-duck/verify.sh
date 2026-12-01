#!/usr/bin/env bash
# Проверка voice-duck: тесты, бинарь, активный юнит, живой status и Hermes-патчи.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly ROOT_DIR
fail=0

say() { printf '%s\n' "$*"; }

if /usr/bin/python3 -m unittest discover -s "${ROOT_DIR}/tests" >/tmp/voice-duck-tests.log 2>&1; then
  say "OK   тесты: $(tail -1 /tmp/voice-duck-tests.log)"
else
  say "FAIL тесты: см. /tmp/voice-duck-tests.log"
  fail=1
fi

if [[ -x "${HOME}/.local/bin/voice-duck" ]]; then
  say "OK   ~/.local/bin/voice-duck"
else
  say "FAIL нет ~/.local/bin/voice-duck"
  fail=1
fi

if systemctl --user is-enabled --quiet voice-duck.service; then
  say "OK   unit включён"
else
  say "FAIL unit не включён"
  fail=1
fi

if systemctl --user is-active --quiet voice-duck.service; then
  say "OK   unit запущен"
else
  say "FAIL unit не запущен"
  fail=1
fi

if out="$(voice-duck status 2>/dev/null)"; then
  say "OK   status ${out}"
else
  say "FAIL voice-duck status не отвечает"
  fail=1
fi

# Патчи Hermes: 0009 даёт shared-lock шим, 0010 — переключатель voice.media_pause.
if [[ -f "${HOME}/.hermes/hermes-agent/tools/voice_duck_hold.py" ]]; then
  say "OK   Hermes-шим (патч 0009)"
else
  say "WARN нет tools/voice_duck_hold.py — патч 0009 не применён, диктовка не ставит паузу"
fi

if grep -q "media_pause" "${HOME}/.hermes/config.yaml" 2>/dev/null; then
  say "OK   voice.media_pause в конфиге (патч 0010)"
else
  say "WARN ключа voice.media_pause нет — патч 0010 не применён или ключ не сохранён (по умолчанию включено)"
fi

exit "${fail}"
