#!/usr/bin/env bash
# herdr-agent-detection: состояние агентов Hermes в herdr по экрану панели.
# Herdr узнаёт «работает / ждёт ответа» по правилам манифеста detection. Remote-манифест
# для hermes читает только OSC-заголовок окна (⏳ / ✓ / ⚠), а Hermes CLI его не выставляет:
# заголовок панели остаётся «proto@host:~». В итоге любой ход падал в fallback idle, и
# виджет proto.herdr-agents показывал «простой» у работающих сессий. Твик ставит локальный
# манифест ~/.config/herdr/agent-detection/hermes.toml (копия remote-правил + правила по
# нижним строкам TUI) и перезагружает detection в живом сервере.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly ROOT_DIR
readonly SRC="${ROOT_DIR}/hermes.toml"
readonly DEST_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}/herdr/agent-detection"
readonly DEST="${DEST_DIR}/hermes.toml"
readonly STATE_DIR="${XDG_STATE_HOME:-${HOME}/.local/state}/herdr/agent-detection"
readonly REMOTE="${STATE_DIR}/remote/hermes.toml"

usage() {
  sed -n '2,8p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
  cat <<'EOF'

использование: install.sh [параметры]

  --check      только сверить: установленная копия против репозитория и наша база
               против свежего remote-манифеста herdr (какие правила upstream добавил)
  --uninstall  убрать локальный манифест: hermes снова считается по remote-правилам
               (то есть «простой» во время хода) и перезагрузить detection
  --dry-run    показать, что изменится, ничего не записывать
  -h, --help   показать эту справку

Что ставится: ~/.config/herdr/agent-detection/hermes.toml
Почему: локальный файл перекрывает remote-манифест навсегда (source_kind
«local override»), поэтому после обновления detection-правил upstream запускайте
install.sh --check и сводите новые правила в hermes.toml руками.
EOF
}

dry_run=false
check=false
uninstall=false

while (($#)); do
  case "$1" in
    --dry-run) dry_run=true ;;
    --check) check=true ;;
    --uninstall) uninstall=true ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      printf 'herdr-agent-detection/install.sh: неизвестный аргумент: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

say() { printf '%s\n' "$*"; }
warn() { printf 'предупреждение: %s\n' "$*" >&2; }

have_herdr() { command -v herdr >/dev/null 2>&1; }
# `herdr api snapshot` не поднимает сервер (в отличие от `hc`): нет сервера — код 1.
server_alive() { herdr api snapshot >/dev/null 2>&1; }

base_version() { sed -n 's/^# base_version = "\(.*\)"/\1/p' "${SRC}" | head -n 1; }
remote_version() { sed -n 's/^version = "\(.*\)"/\1/p' "${REMOTE}" | head -n 1; }
rule_ids() { sed -n 's/^id = "\(.*\)"/\1/p' "$1"; }

# Сверка с upstream: версия базы и правила, которых у нас нет.
# Код 1 — есть расхождение (его видно и в --check, и в конце установки).
drift_report() {
  local rc=0 bv rv missing
  if [[ ! -f ${REMOTE} ]]; then
    warn "нет remote-манифеста ${REMOTE}: сверять не с чем (herdr ещё не скачивал detection-правила)"
    return 0
  fi
  bv="$(base_version)"
  rv="$(remote_version)"
  if [[ -n ${rv} && ${rv} != "${bv}" ]]; then
    say "  ⚠ upstream версия ${rv}, наша база ${bv} — свести правила:"
    say "    перенести новые блоки [[rules]] из ${REMOTE} в hermes.toml этого твика,"
    say "    поднять # base_version, затем install.sh и verify.sh"
    rc=1
  fi
  missing="$(comm -23 <(rule_ids "${REMOTE}" | sort -u) <(rule_ids "${SRC}" | sort -u) || true)"
  if [[ -n ${missing} ]]; then
    say "  ⚠ в нашем манифесте нет правил upstream:"
    while IFS= read -r id; do
      [[ -n ${id} ]] && say "    ${id}"
    done <<<"${missing}"
    rc=1
  fi
  if [[ ${rc} -eq 0 ]]; then
    say "  сверка с upstream: OK (база ${bv})"
  fi
  return "${rc}"
}

print_hermes_manifest() {
  have_herdr || return 0
  herdr server agent-manifests --json 2>/dev/null | python3 -c '
import json, sys
try:
    data = json.load(sys.stdin)["result"]["manifests"]
except Exception:
    sys.exit(0)
for m in data:
    if m.get("agent") == "hermes":
        print("  манифест: {source_kind} {active_version} — {source}".format(**m))
' || true
}

if [[ ${check} == true ]]; then
  say "Сверяю herdr-agent-detection"
  rc=0
  if [[ ! -f ${DEST} ]]; then
    say "  ⚠ локального манифеста нет: ${DEST} (hermes считается по remote-правилам)"
    rc=1
  elif ! cmp -s "${SRC}" "${DEST}"; then
    say "  ⚠ установленная копия отличается от репозитория: install.sh переустановит её"
    rc=1
  else
    say "  установленная копия совпадает с репозиторием"
  fi
  drift_report || rc=1
  exit "${rc}"
fi

if [[ ${uninstall} == true ]]; then
  if [[ ! -f ${DEST} ]]; then
    say "--   нет ${DEST}, пропускаю"
  else
    if [[ ${dry_run} == true ]]; then
      say "  + удалить ${DEST}"
    else
      rm -f -- "${DEST}"
      say "OK   ${DEST} удалён"
    fi
  fi
  if have_herdr && server_alive; then
    if [[ ${dry_run} == true ]]; then
      say "  + herdr server reload-agent-manifests"
    else
      herdr server reload-agent-manifests >/dev/null 2>&1 && say "OK   detection перезагружен"
    fi
    print_hermes_manifest
  fi
  say ''
  say 'Hermes снова считается по remote-правилам: панель будет показывать «простой» во время хода.'
  exit 0
fi

if [[ ! -f ${SRC} ]]; then
  printf 'ошибка: нет %s\n' "${SRC}" >&2
  exit 1
fi

say "Ставлю манифест detection для hermes"
if [[ ${dry_run} == true ]]; then
  say "  + ${DEST}"
else
  if [[ -f ${DEST} ]] && cmp -s "${SRC}" "${DEST}"; then
    say "OK   ${DEST} уже актуален"
  else
    mkdir -p -- "${DEST_DIR}"
    if [[ -f ${DEST} ]]; then
      backup="${DEST}.bak-$(date +%Y%m%d-%H%M)"
      cp -n -- "${DEST}" "${backup}" || true
      say "     бэкап: ${backup}"
    fi
    install -Dm644 "${SRC}" "${DEST}"
    say "OK   ${DEST}"
  fi
fi

if ! have_herdr; then
  warn 'herdr не найден в PATH — манифест скопирован, но не применён'
else
  if server_alive; then
    if [[ ${dry_run} == true ]]; then
      say "  + herdr server reload-agent-manifests"
    else
      herdr server reload-agent-manifests >/dev/null 2>&1
      say "OK   detection перезагружен в живом сервере"
    fi
    print_hermes_manifest
  else
    say "     сервер herdr не запущен — манифест применится при его старте"
  fi
fi

say ''
say 'Сверка с upstream (после обновления detection-правил):'
drift_report || true

say ''
say "Проверка: bash ${ROOT_DIR}/verify.sh"
