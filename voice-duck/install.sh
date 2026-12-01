#!/usr/bin/env bash
# voice-duck: пауза видео в Chrome (YouTube/VK) на время голосовой диктовки.
# Ставит ~/.local/bin/voice-duck и user unit voice-duck.service.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly ROOT_DIR

dry_run=false
uninstall=false

while (($#)); do
  case "$1" in
    --dry-run) dry_run=true ;;
    --uninstall) uninstall=true ;;
    -h | --help)
      sed -n '2,4p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      printf 'voice-duck/install.sh: неизвестный аргумент: %s\n' "$1" >&2
      exit 2
      ;;
  esac
  shift
done

run() {
  if [[ ${dry_run} == true ]]; then
    printf '  +'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

if [[ ${uninstall} == true ]]; then
  run systemctl --user disable --now voice-duck.service || true
  run rm -f "${HOME}/.config/systemd/user/voice-duck.service"
  run systemctl --user daemon-reload
  run rm -f "${HOME}/.local/bin/voice-duck"
  printf 'voice-duck удалён\n'
  exit 0
fi

run install -Dm755 "${ROOT_DIR}/voice_duck.py" "${HOME}/.local/bin/voice-duck"
run install -Dm644 "${ROOT_DIR}/voice-duck.service" "${HOME}/.config/systemd/user/voice-duck.service"
run systemctl --user daemon-reload
run systemctl --user enable --now voice-duck.service
run systemctl --user restart voice-duck.service

if [[ ${dry_run} == false ]]; then
  systemctl --user --no-pager status voice-duck.service | head -5
fi
