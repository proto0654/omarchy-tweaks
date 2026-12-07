#!/usr/bin/env bash
# Проверяет записи значков бара: установлены, класс окна и иконка разрешаются.
set -euo pipefail

HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly HERE
readonly APPS_DIR="${XDG_DATA_HOME:-${HOME}/.local/share}/applications"
readonly BIN_DIR="${HOME}/.local/bin"

fail=0
ok() { printf 'OK    %s\n' "$*"; }
bad() {
  printf 'FAIL  %s\n' "$*"
  fail=1
}
warn() { printf 'WARN  %s\n' "$*"; }

icon_roots=(/usr/share/icons "${HOME}/.local/share/icons" /usr/share/pixmaps)

icon_exists() {
  local name=$1 root
  [[ -n ${name} ]] || return 1
  if [[ ${name} == /* ]]; then
    [[ -f ${name} ]]
    return
  fi
  for root in "${icon_roots[@]}"; do
    [[ -d ${root} ]] || continue
    if find "${root}" -type f -name "${name}.*" -print -quit 2>/dev/null | grep -q .; then
      return 0
    fi
  done
  return 1
}

# Живой Hyprland: без окружения hyprctl не видит сокет, поэтому подставляем сами.
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
if [[ -z ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
  sig=$(ls -d "${XDG_RUNTIME_DIR}"/hypr/*/ 2>/dev/null | head -1 || true)
  [[ -n ${sig} ]] && export HYPRLAND_INSTANCE_SIGNATURE="$(basename "${sig%/}")"
fi
live_classes=""
if command -v hyprctl >/dev/null 2>&1 && [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
  live_classes=$(hyprctl clients -j 2>/dev/null | python3 -c '
import json, sys
try:
    data = json.load(sys.stdin)
except Exception:
    raise SystemExit(0)
print("\n".join(sorted({(c.get("class") or "") for c in data if c.get("class")})))
' || true)
fi

shopt -s nullglob
entries=("${HERE}"/entries/*.desktop)
shopt -u nullglob

if ((${#entries[@]} == 0)); then
  bad 'в bar-icons/entries нет ни одной записи'
fi

for f in "${entries[@]}"; do
  name=$(basename "$f")
  target="${APPS_DIR}/${name}"
  if [[ ! -f ${target} ]]; then
    bad "${name}: не установлен (bar-icons/install.sh)"
    continue
  fi
  if cmp -s "$f" "$target"; then
    ok "${name}: установлен, совпадает с репозиторием"
  else
    bad "${name}: отличается от репозитория (правка не из репо?)"
  fi

  wm=$(grep -m1 '^StartupWMClass=' "$target" | cut -d= -f2- || true)
  icon=$(grep -m1 '^Icon=' "$target" | cut -d= -f2- || true)
  nd=$(grep -m1 -E '^(NoDisplay|Hidden)=true' "$target" || true)
  [[ -n ${nd} ]] || warn "${name}: нет NoDisplay=true — запись появится в меню приложений"

  if [[ -z ${wm} ]]; then
    bad "${name}: нет StartupWMClass — плагин такую запись не найдёт"
  else
    if [[ -n ${live_classes} ]] && grep -Fxq "${wm}" <<<"${live_classes}"; then
      ok "${name}: класс ${wm} подтверждён открытым окном"
    else
      warn "${name}: окно с классом ${wm} сейчас не открыто, сопоставление не проверено"
    fi
  fi

  if icon_exists "${icon}"; then
    ok "${name}: иконка ${icon} есть в теме"
  else
    bad "${name}: иконки ${icon} нет ни в /usr/share/icons, ни в ~/.local/share/icons"
  fi
done

if [[ -x ${BIN_DIR}/ws-icon-check ]]; then
  ok "${BIN_DIR}/ws-icon-check на месте"
else
  bad "${BIN_DIR}/ws-icon-check не установлен"
fi

# Окна без пары класс→.desktop: предупреждение, а не провал — набор открытых
# окон меняется. Разбор тот же, что в ws-icon-check, чтобы не держать две копии
# логики; окна спецворкспейсов в баре не показываются, их пропускаем.
if [[ -x ${BIN_DIR}/ws-icon-check ]]; then
  while read -r ws cls; do
    [[ -n ${cls} ]] || continue
    [[ ${ws} == special:* ]] && continue
    warn "окно ${cls} (воркспейс ${ws}): нет .desktop с таким классом — в баре будет заглушка (своя запись в bar-icons/entries)"
  done < <("${BIN_DIR}/ws-icon-check" 2>/dev/null | awk '$1 == "CLASS" { print $3, $4 }' || true)
fi

if ((fail == 0)); then
  printf 'bar-icons: OK\n'
else
  printf 'bar-icons: FAIL\n' >&2
  exit 1
fi
