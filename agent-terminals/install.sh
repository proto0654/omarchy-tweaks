#!/usr/bin/env bash
# agent-terminals: общее правило для агентов (opencode, Codex, Hermes) —
# долгоиграющие процессы (dev-серверы, watcher'ы, seed/deploy, тесты) живут
# в панели Herdr, а не в невидимом фоне. Ставит блок-маркер в
# ~/.config/opencode/AGENTS.md, ~/.codex/AGENTS.md и ~/.hermes/SOUL.md;
# остальной текст этих файлов не трогает.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly ROOT_DIR
readonly SRC="${ROOT_DIR}/agent-workflow.md"
readonly BEGIN='<!-- agent-terminals:begin -->'
readonly END='<!-- agent-terminals:end -->'
readonly CONFIG_HOME="${XDG_CONFIG_HOME:-${HOME}/.config}"
readonly HERMES_HOME="${HERMES_HOME:-${HOME}/.hermes}"

readonly SRC_TITLE="$(head -n 1 "${SRC}" 2>/dev/null || true)"

usage() {
  sed -n '2,6p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
  cat <<'EOF'

использование: install.sh [параметры]

  --uninstall  убрать блок правила из AGENTS.md и SOUL.md (файлы, состоявшие
               только из блока, удаляются)
  --dry-run    показать, что изменится, ничего не записывать
  -h, --help   показать эту справку

Файлы с блоком:
  ~/.config/opencode/AGENTS.md   глобальные инструкции opencode
  ~/.codex/AGENTS.md             глобальные инструкции Codex
  ~/.hermes/SOUL.md              личность и правила Hermes (блок в конце)

Hermes не читает ~/.codex/AGENTS.md намеренно (см. agent/AGENTS.md в его
дереве), поэтому ему правило нужно именно в SOUL.md.
EOF
}

dry_run=false
uninstall=false

while (($#)); do
  case "$1" in
    --dry-run) dry_run=true ;;
    --uninstall) uninstall=true ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      printf 'agent-terminals/install.sh: неизвестный аргумент: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

readonly -a TARGETS=(
  "${CONFIG_HOME}/opencode/AGENTS.md"
  "${HOME}/.codex/AGENTS.md"
  "${HERMES_HOME}/SOUL.md"
)

say() { printf '%s\n' "$*"; }

strip_block() {
  awk -v b="${BEGIN}" -v e="${END}" '
    $0 == b { skip = 1; next }
    $0 == e { skip = 0; next }
    !skip { print }
  ' "$1"
}

upsert() {
  local file=$1 tmp backup
  if [[ ${dry_run} == true ]]; then
    say "  + блок в ${file}"
    return 0
  fi
  mkdir -p -- "$(dirname -- "${file}")"
  tmp="$(mktemp)"
  if [[ -f ${file} ]]; then
    strip_block "${file}" >"${tmp}"
    # Правило уже лежало без маркеров (ставили руками до появления твика):
    # файл считается нашим целиком, иначе текст задвоится.
    if grep -qF -- "${SRC_TITLE}" "${tmp}"; then
      say "     ${file}: правило без маркеров — заменяю блоком"
      : >"${tmp}"
    elif [[ -s ${tmp} ]]; then
      # файл без перевода строки в конце — дописать его
      if [[ $(tail -c 1 "${tmp}" | wc -l) -eq 0 ]]; then
        printf '\n' >>"${tmp}"
      fi
      # пустая строка между чужим текстом и блоком
      if [[ -n $(tail -n 1 "${tmp}") ]]; then
        printf '\n' >>"${tmp}"
      fi
    fi
  fi
  printf '%s\n' "${BEGIN}" >>"${tmp}"
  cat "${SRC}" >>"${tmp}"
  printf '%s\n' "${END}" >>"${tmp}"
  if [[ -f ${file} ]] && cmp -s "${tmp}" "${file}"; then
    say "OK   ${file} уже актуален"
    rm -f "${tmp}"
    return 0
  fi
  if [[ -f ${file} ]]; then
    backup="${file}.bak-$(date +%Y%m%d-%H%M)"
    cp -n -- "${file}" "${backup}" || true
    say "     бэкап: ${backup}"
  fi
  cat "${tmp}" >"${file}"
  rm -f "${tmp}"
  say "OK   ${file}"
}

remove() {
  local file=$1 tmp
  if [[ ! -f ${file} ]]; then
    say "--   нет ${file}, пропускаю"
    return 0
  fi
  if ! grep -qF -- "${BEGIN}" "${file}"; then
    say "OK   в ${file} блока нет"
    return 0
  fi
  if [[ ${dry_run} == true ]]; then
    say "  + убрать блок из ${file}"
    return 0
  fi
  tmp="$(mktemp)"
  strip_block "${file}" >"${tmp}"
  if grep -q '[^[:space:]]' "${tmp}"; then
    cat "${tmp}" >"${file}"
    say "OK   ${file}: блок убран"
  else
    rm -f -- "${file}"
    say "OK   ${file}: файл состоял только из блока — удалён"
  fi
  rm -f "${tmp}"
}

if [[ ${uninstall} == true ]]; then
  for file in "${TARGETS[@]}"; do
    remove "${file}"
  done
  say "agent-terminals удалён"
  exit 0
fi

if [[ ! -f ${SRC} ]]; then
  printf 'ошибка: нет %s\n' "${SRC}" >&2
  exit 1
fi

for file in "${TARGETS[@]}"; do
  upsert "${file}"
done

if ! command -v herdr >/dev/null 2>&1; then
  say 'предупреждение: herdr не найден в PATH — правило требует запускать процессы'
  say '              в его панелях; поставьте Herdr или поправьте правило'
fi

say ''
say "Готово. Проверка: bash ${ROOT_DIR}/verify.sh"
