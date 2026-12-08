#!/usr/bin/env bash
# terminal-keys: привычные клавиши терминала — вставка/копирование работают в
# любой раскладке, клавиша Menu отдаёт префикс herdr. Ставит сниппет
# ~/.config/ghostty/conf.d/terminal-keys.conf, подключает его из
# ~/.config/ghostty/config и добавляет в ~/.config/hypr/bindings.lua привязку,
# которая на Menu включает английскую раскладку.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly ROOT_DIR
readonly CONF_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}"
readonly SNIPPET="${CONF_DIR}/ghostty/conf.d/terminal-keys.conf"
readonly GHOSTTY_CONFIG="${CONF_DIR}/ghostty/config"
readonly HYPR_BINDINGS="${CONF_DIR}/hypr/bindings.lua"
readonly INCLUDE_LINE='config-file = ?"~/.config/ghostty/conf.d/terminal-keys.conf"'
readonly LANG_AUTO="${HOME}/.local/bin/lang-auto"
readonly CLIP_IMG="${HOME}/.local/bin/clip-img"
readonly MARKER="terminal-keys"

usage() {
  sed -n '2,6p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
  cat <<'EOF'

использование: install.sh [параметры]

  --uninstall  убрать сниппет, строку подключения, блок из bindings.lua и clip-img
  --dry-run    показать команды, ничего не менять
  -h, --help   показать эту справку

Перед правкой ~/.config/ghostty/config делается бэкап рядом
(config.bak-<дата>). Живое окно Ghostty подхватит клавиши после reload:
Ctrl+Shift+, или закрыть/открыть окно herdr.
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
      printf 'terminal-keys/install.sh: неизвестный аргумент: %s\n' "$1" >&2
      usage >&2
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

have_marker() { grep -q -- "^$2 ${MARKER}:begin" "$1" 2>/dev/null; }

add_include_block() {
  [[ -f ${GHOSTTY_CONFIG} ]] || {
    printf 'предупреждение: нет %s — Ghostty не настроен, сниппет не подключён\n' "${GHOSTTY_CONFIG}" >&2
    return 0
  }
  if have_marker "${GHOSTTY_CONFIG}" "#"; then
    printf 'OK   подключение в %s уже есть\n' "${GHOSTTY_CONFIG}"
    return 0
  fi
  # Строку могли вписать руками — второй include дал бы двойные привязки.
  if grep -qF 'ghostty/conf.d/terminal-keys.conf' "${GHOSTTY_CONFIG}"; then
    printf '  %s: сниппет подключён вручную, блок не добавляю\n' "${GHOSTTY_CONFIG}"
    return 0
  fi
  if [[ ${dry_run} == true ]]; then
    printf '  + дописать блок «%s» в %s\n' "${MARKER}" "${GHOSTTY_CONFIG}"
    return 0
  fi
  run cp -n "${GHOSTTY_CONFIG}" "${GHOSTTY_CONFIG}.bak-$(date +%Y%m%d-%H%M)"
  {
    printf '\n# %s:begin\n' "${MARKER}"
    printf '%s\n' "${INCLUDE_LINE}"
    printf '# %s:end\n' "${MARKER}"
  } >>"${GHOSTTY_CONFIG}"
  printf '  %s: блок «%s» добавлен (бэкап рядом: config.bak-*)\n' "${GHOSTTY_CONFIG}" "${MARKER}"
}

remove_include_block() {
  [[ -f ${GHOSTTY_CONFIG} ]] || return 0
  have_marker "${GHOSTTY_CONFIG}" "#" || return 0
  if [[ ${dry_run} == true ]]; then
    printf '  + убрать блок «%s» из %s\n' "${MARKER}" "${GHOSTTY_CONFIG}"
    return 0
  fi
  sed -i "/^# ${MARKER}:begin/,/^# ${MARKER}:end/d" "${GHOSTTY_CONFIG}"
  printf '  %s: блок «%s» убран\n' "${GHOSTTY_CONFIG}" "${MARKER}"
}

# Menu-клавиша: herdr сверяет префиксные комбинации с латинскими буквами,
# поэтому на само нажатие префикса включаем английскую раскладку — так же,
# как это уже сделано для CTRL + space. non_consuming пропускает клавишу
# дальше в herdr. Код 147 = evdev 139 (KEY_MENU) + 8, как code:49 для «`».
add_hypr_block() {
  [[ -f ${HYPR_BINDINGS} ]] || {
    printf 'предупреждение: нет %s — привязку Menu не добавляю\n' "${HYPR_BINDINGS}" >&2
    return 0
  }
  if have_marker "${HYPR_BINDINGS}" "--"; then
    printf 'OK   блок «%s» в %s уже есть\n' "${MARKER}" "${HYPR_BINDINGS}"
    return 0
  fi
  if [[ ! -x ${LANG_AUTO} ]]; then
    printf 'предупреждение: нет %s — привязку Menu пропускаю (поставьте lang-auto)\n' "${LANG_AUTO}" >&2
    return 0
  fi
  if [[ ${dry_run} == true ]]; then
    printf '  + дописать блок «%s» в %s\n' "${MARKER}" "${HYPR_BINDINGS}"
    return 0
  fi
  {
    printf '\n-- %s:begin\n' "${MARKER}"
    printf -- '-- Клавиша Menu — тот же префикс herdr, что Ctrl+Space: включаем\n'
    printf -- '-- английскую раскладку, иначе Prefix+V придёт как «м» и не сработает.\n'
    printf -- 'o.bind("code:147", "Английская раскладка после префикса herdr (Menu)", "%s --now", { non_consuming = true })\n' "${LANG_AUTO}"
    printf -- '-- %s:end\n' "${MARKER}"
  } >>"${HYPR_BINDINGS}"
  printf '  %s: блок «%s» добавлен\n' "${HYPR_BINDINGS}" "${MARKER}"
}

remove_hypr_block() {
  [[ -f ${HYPR_BINDINGS} ]] || return 0
  have_marker "${HYPR_BINDINGS}" "--" || return 0
  if [[ ${dry_run} == true ]]; then
    printf '  + убрать блок «%s» из %s\n' "${MARKER}" "${HYPR_BINDINGS}"
    return 0
  fi
  sed -i "/^-- ${MARKER}:begin/,/^-- ${MARKER}:end/d" "${HYPR_BINDINGS}"
  printf '  %s: блок «%s» убран\n' "${HYPR_BINDINGS}" "${MARKER}"
}

reload_hypr() {
  [[ ${dry_run} == true ]] && return 0
  command -v hyprctl >/dev/null 2>&1 || return 0
  hyprctl reload >/dev/null 2>&1 || true
}

if [[ ${uninstall} == true ]]; then
  remove_include_block
  remove_hypr_block
  run rm -f "${SNIPPET}"
  run rm -f "${CLIP_IMG}"
  reload_hypr
  printf 'terminal-keys удалён; сниппет, блоки и clip-img сняты\n'
  exit 0
fi

printf 'Ставлю %s\n' "${SNIPPET}"
run install -Dm644 "${ROOT_DIR}/keys.conf" "${SNIPPET}"
printf 'Ставлю %s (картинка из буфера → путь в буфере)\n' "${CLIP_IMG}"
run install -Dm755 "${ROOT_DIR}/clip-img" "${CLIP_IMG}"
add_include_block
add_hypr_block
reload_hypr

printf '\nГотово. Проверка: bash %s/verify.sh\n' "${ROOT_DIR}"
printf 'Живое окно Ghostty подхватит клавиши после reload: Ctrl+Shift+,\n'
printf 'Скриншот в буфере: clip-img → путь в буфере → Ctrl+Shift+V\n'
