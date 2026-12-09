#!/usr/bin/env bash
# Проверка herdr-agent-detection: установленная копия манифеста, источник в живом herdr
# и — главное — фактическое состояние: если экран панели показывает идущий ход, herdr
# обязан отвечать working/blocked, а не fallback idle.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly ROOT_DIR
readonly SRC="${ROOT_DIR}/hermes.toml"
readonly DEST="${XDG_CONFIG_HOME:-${HOME}/.config}/herdr/agent-detection/hermes.toml"
readonly REMOTE="${XDG_STATE_HOME:-${HOME}/.local/state}/herdr/agent-detection/remote/hermes.toml"

usage() {
  cat <<'EOF'
использование: verify.sh

Проверяет:
  1. установленный ~/.config/herdr/agent-detection/hermes.toml совпадает с репозиторием;
  2. в живом herdr источник манифеста для hermes — «local override»;
  3. живые панели: где на экране идёт ход, `herdr agent explain` отвечает working/blocked;
  4. сверка базы с remote-манифестом (расхождение печатается как WARN, не FAIL:
     правила upstream обновляет сеть, а не эта машина).

Параметры:
  -h, --help  показать эту справку
EOF
}

case "${1:-}" in
  -h | --help)
    usage
    exit 0
    ;;
  '') ;;
  *)
    printf 'verify.sh: неизвестный аргумент: %s\n' "$1" >&2
    usage >&2
    exit 2
    ;;
esac

fail=0
ok() { printf 'OK   %s\n' "$*"; }
bad() {
  printf 'FAIL %s\n' "$*" >&2
  fail=1
}
note() { printf '     %s\n' "$*"; }

# 1. установленная копия
if [[ ! -f ${DEST} ]]; then
  bad "нет ${DEST} — манифест не установлен"
elif cmp -s "${SRC}" "${DEST}"; then
  ok "манифест установлен и совпадает с репозиторием"
else
  bad "${DEST} отличается от репозитория (install.sh переустановит)"
fi

# 4. сверка с upstream (предупреждение, не провал)
if [[ -f ${REMOTE} ]]; then
  base="$(sed -n 's/^# base_version = "\(.*\)"/\1/p' "${SRC}" | head -n 1)"
  upstream="$(sed -n 's/^version = "\(.*\)"/\1/p' "${REMOTE}" | head -n 1)"
  missing="$(comm -23 <(sed -n 's/^id = "\(.*\)"/\1/p' "${REMOTE}" | sort -u) \
                      <(sed -n 's/^id = "\(.*\)"/\1/p' "${SRC}" | sort -u) || true)"
  if [[ -n ${upstream} && ${upstream} != "${base}" ]]; then
    printf 'WARN upstream-версия %s, наша база %s — свести правила (install.sh --check)\n' \
      "${upstream}" "${base}"
  elif [[ -n ${missing} ]]; then
    printf 'WARN у нас нет правил upstream: %s\n' "$(printf '%s ' ${missing})"
  else
    ok "сверка с upstream (база ${base})"
  fi
else
  note "remote-манифеста нет — сверку с upstream пропускаю"
fi

# 2 и 3. живой herdr
if ! command -v herdr >/dev/null 2>&1; then
  note 'herdr не найден в PATH — живую проверку пропускаю'
  exit "${fail}"
fi
if ! herdr api snapshot >/dev/null 2>&1; then
  note 'сервер herdr не запущен — живую проверку пропускаю'
  exit "${fail}"
fi

if ! herdr server agent-manifests --json 2>/dev/null | python3 -c '
import json, sys
data = json.load(sys.stdin)["result"]["manifests"]
m = next((x for x in data if x.get("agent") == "hermes"), None)
if m is None:
    print("нет манифеста для hermes"); sys.exit(1)
print("{} ({}), {}".format(m.get("source_kind"), m.get("active_version"), m.get("source")))
sys.exit(0 if m.get("source_kind") == "local override" else 1)
'; then
  bad 'живой herdr использует не local override'
else
  ok 'живой herdr: local override'
fi

# 3. фактическое состояние панелей
if ! python3 - "${SRC}" <<'PY'
import json
import re
import subprocess
import sys

BUSY = ("type to redirect this turn",
        "type to steer this turn",
        "type to queue a message for after this turn",
        "пишите, чтобы перенаправить этот ход",
        "пишите, чтобы направить этот ход",
        "пишите, чтобы поставить сообщение в очередь",
        "press Esc to stop")
SPINNER = re.compile(r"^──\s+[⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏]")


def run(*args):
    return subprocess.run(args, capture_output=True, text=True, timeout=10)


try:
    snap = json.loads(run("herdr", "api", "snapshot").stdout)["result"]["snapshot"]
except Exception as exc:
    print("снимок herdr не разобран: %s" % exc)
    sys.exit(1)

panes = [a["pane_id"] for a in snap.get("agents") or [] if a.get("agent") == "hermes"]
if not panes:
    print("     панелей hermes сейчас нет — фактическое состояние проверить не на чем")
    sys.exit(0)

busy_checked = 0
failed = 0
for pane in panes[:5]:
    dump = run("herdr", "agent", "read", pane, "--source", "detection", "--lines", "20")
    text = dump.stdout
    busy = any(marker in text for marker in BUSY) or any(
        SPINNER.match(line) for line in text.splitlines())
    state = ""
    rule = ""
    for line in run("herdr", "agent", "explain", pane).stdout.splitlines():
        if line.startswith("state: "):
            state = line.split(": ", 1)[1].strip()
        elif line.startswith("rule: "):
            rule = line.split(": ", 1)[1].strip()
    if not busy:
        print("      %s: %s — экран свободен, ожидание не проверяется" % (pane, state or "?"))
        continue
    busy_checked += 1
    if state in ("working", "blocked"):
        print("OK   %s: на экране идёт ход → %s (%s)" % (pane, state, rule))
    else:
        print("FAIL %s: на экране идёт ход, а herdr отвечает %s (%s)" % (pane, state or "?", rule))
        failed += 1

if busy_checked == 0:
    print("     ни одна панель сейчас не работает — переход working не проверен")
sys.exit(1 if failed else 0)
PY
then
  fail=1
fi

printf '\n'
if [[ ${fail} -eq 0 ]]; then
  printf 'herdr-agent-detection: OK\n'
else
  printf 'herdr-agent-detection: FAIL\n' >&2
fi
exit "${fail}"
