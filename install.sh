#!/usr/bin/env bash
# Установка omarchy-tweaks: lang-auto, сниппет switcher, файлы devices,
# apps-by-usage (--with-apps), telegram-webview, voice-duck, herdr-keys,
# herdr-agent-detection, text-keys, terminal-keys, agent-terminals, значки
# бара (--with-bar-icons) и кнопка «Копировать путь» в Files (--with-folio).
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
readonly ROOT_DIR
readonly HYPR_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}/hypr"

usage() {
  cat <<'EOF'
использование: install.sh [параметры]

Без параметров устанавливает только lang-auto (демон + user unit) и
включает службу.

Параметры:
  --with-switcher  скопировать switcher/bindings.snippet.lua в
                   ~/.config/hypr/bindings.snippet.lua и напомнить, как
                   заменить press-строки (файл сам не подключается)
  --with-udev      установить /etc/udev/rules.d/99-input-kit.rules (sudo)
  --with-zelotes-c18  собрать и поставить c18ctl: раскладка кнопок мыши C-18
                   пишется в её прошивку (нужны gcc, libusb, сеть)
  --with-apps      поставить apps-by-usage: клон плагина дока, в котором
                   сетка «Приложения» отсортирована по частоте запусков
  --with-telegram  починить мини-апки Telegram на Wayland+NVIDIA и краш вебвью
                   без звукового GStreamer-плагина: gst-plugins-good, drop-in для
                   юнита Telegram + environment.d для прочих WebKitGTK-приложений
  --with-voice-duck  ставить voice-duck: пауза видео в Chrome на время голосовой
                   диктовки (бинарь + user unit; нужны патчи Hermes 0009/0010)
  --with-herdr-keys  ставить herdr-keys: карта горячих клавиш herdr на виду
                   (бинарь + строки для ~/.config/herdr/config.toml)
  --with-herdr-detection  ставить herdr-agent-detection: локальный манифест
                   определения агентов herdr — «работает / ждёт ответа» по экрану
                   панели Hermes, а не по OSC-заголовку (которого CLI не ставит)
  --with-keymap-window  ставить herdr-keys-window: карта клавиш herdr отдельным
                   окном-шеллом в Quake-консоли на SUPER + ~
  --with-scrolling   лента (scrolling): скрипт ширины колонки в ~/.local/bin и обе
                    привязки в ~/.config/hypr маркерами (снимаются при --uninstall)
  --with-text-keys   привычные клавиши в bash: Ctrl+←/→, Ctrl+Backspace,
                   Ctrl+Z=undo, Alt+A/C/X для буфера обмена
  --with-terminal-keys  привычные клавиши терминала Ghostty: вставка и
                   копирование в любой раскладке, клавиша Menu = префикс herdr
  --with-bar-icons   значки приложений в баре: записи .desktop под классы окон
                   (incy, herdr) и скрипт ws-icon-check
  --with-agent-terminals  правило для агентов (opencode, Codex, Hermes): серверы
                   и watcher'ы запускаются в панели herdr, а не в невидимом фоне
  --with-folio   кнопка «Копировать путь» в колонке деталей Files (Folio):
                   сборка патченного исходника версии из pacman и установка в
                   /usr/bin/folio (около 2,5 минут; нужны git, cmake, qt6)
  --all            включить все части, не зависящие от железа: switcher, scrolling,
                   apps-by-usage, herdr-keys, herdr-agent-detection, keymap-window,
                   text-keys, terminal-keys,
                   agent-terminals, bar-icons, folio, voice-duck (если есть Hermes).
                   telegram-webview, udev и zelotes-c18 — отдельными флагами
  --uninstall      удалить lang-auto и сниппет; системные файлы удаляются
                   только вместе с --with-udev/--with-zelotes-c18, пакетный
                   Files — с --with-folio
  --dry-run        показать команды, ничего не менять
  -h, --help       показать эту справку

Ничего не пишется в /usr/share/omarchy.
EOF
}

dry_run=false
with_switcher=false
with_udev=false
with_zelotes_c18=false
with_apps=false
with_telegram=false
with_voice_duck=false
with_herdr_keys=false
with_herdr_detection=false
with_keymap_window=false
with_text_keys=false
with_terminal_keys=false
with_bar_icons=false
with_agent_terminals=false
with_folio=false
with_scrolling=false
with_all=false
uninstall=false

while (($#)); do
  case "$1" in
    -h | --help)
      usage
      exit 0
      ;;
    --dry-run)
      dry_run=true
      ;;
    --with-switcher)
      with_switcher=true
      ;;
    --with-udev)
      with_udev=true
      ;;
    --with-zelotes-c18)
      with_zelotes_c18=true
      ;;
    --with-apps)
      with_apps=true
      ;;
    --with-telegram)
      with_telegram=true
      ;;
    --with-voice-duck)
      with_voice_duck=true
      ;;
    --with-herdr-keys)
      with_herdr_keys=true
      ;;
    --with-herdr-detection)
      with_herdr_detection=true
      ;;
    --with-keymap-window)
      with_keymap_window=true
      ;;
    --with-text-keys)
      with_text_keys=true
      ;;
    --with-terminal-keys)
      with_terminal_keys=true
      ;;
    --with-bar-icons)
      with_bar_icons=true
      ;;
    --with-agent-terminals)
      with_agent_terminals=true
      ;;
    --with-folio)
      with_folio=true
      ;;
    --with-scrolling)
      with_scrolling=true
      ;;
    --all)
      with_all=true
      ;;
    --uninstall)
      uninstall=true
      ;;
    *)
      printf 'install.sh: неизвестный аргумент: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

# --all: включить всё, что не зависит от железа. Части под конкретную периферию
# и драйверы (telegram-webview под NVIDIA, udev и zelotes-c18 под своё железо) в --all
# не входят — они ставятся своими флагами там, где это железо есть.
if [[ ${with_all} == true ]]; then
  printf 'Режим --all: включаю все части\n'
  with_switcher=true
  with_scrolling=true
  with_apps=true
  with_herdr_keys=true
  with_herdr_detection=true
  with_keymap_window=true
  with_text_keys=true
  with_terminal_keys=true
  with_agent_terminals=true
  with_bar_icons=true
  with_folio=true

  if command -v hermes >/dev/null 2>&1; then
    with_voice_duck=true
  else
    printf '  voice-duck: пропускаю — Hermes не установлен\n'
  fi

  printf '  telegram-webview и devices (udev, zelotes-c18) — только флагами: зависят от GPU и периферии\n'
fi

# Вставляет сниппет в hypr-конфиг между маркерами, если их ещё нет.
apply_block() {
  local file=$1 marker=$2 snippet=$3 already=${4:-}
  [[ -f $file ]] || { printf 'предупреждение: нет %s\n' "$file" >&2; return 0; }
  if grep -q -- "^-- ${marker}:begin" "$file"; then
    printf '  %s: блок «%s» уже есть\n' "$file" "$marker"
    return 0
  fi
  # Привязки могли быть вписаны руками раньше (как на десктопе): тогда блок не
  # добавляем, иначе на одно действие окажется две привязки.
  if [[ -n $already ]] && grep -q -- "$already" "$file" 2>/dev/null; then
    printf '  %s: «%s» уже вписано руками, блок «%s» не добавляю\n' "$file" "$already" "$marker"
    return 0
  fi
  if [[ ${dry_run} == true ]]; then
    printf '  + дописать блок «%s» в %s\n' "$marker" "$file"
    return 0
  fi
  { printf '\n-- %s:begin\n' "$marker"; cat "$snippet"; printf -- '-- %s:end\n' "$marker"; } >>"$file"
  printf '  %s: блок «%s» добавлен\n' "$file" "$marker"
}

# Убирает блок маркеров (для --uninstall).
remove_block() {
  local file=$1 marker=$2
  [[ -f $file ]] || return 0
  grep -q -- "^-- ${marker}:begin" "$file" || return 0
  if [[ ${dry_run} == true ]]; then
    printf '  + убрать блок «%s» из %s\n' "$marker" "$file"
    return 0
  fi
  sed -i "/^-- ${marker}:begin/,/^-- ${marker}:end/d" "$file"
  printf '  %s: блок «%s» убран\n' "$file" "$marker"
}

run() {
  if [[ ${dry_run} == true ]]; then
    printf '  +'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

run_root() {
  if [[ ${EUID} -eq 0 ]]; then
    run "$@"
  elif command -v sudo >/dev/null 2>&1; then
    run sudo "$@"
  else
    printf 'ошибка: нужен root или sudo для: %s\n' "$*" >&2
    exit 1
  fi
}

if [[ ${uninstall} == true ]]; then
  printf 'Удаляю omarchy-tweaks\n'

  lang_args=(--uninstall)
  if [[ ${dry_run} == true ]]; then
    lang_args+=(--dry-run)
  fi
  run bash "${ROOT_DIR}/lang-auto/install.sh" "${lang_args[@]}"

  run rm -f "${HYPR_DIR}/bindings.snippet.lua"

  if [[ ${with_scrolling} == true ]]; then
    remove_block "${HYPR_DIR}/bindings.lua" scrolling
    remove_block "${HYPR_DIR}/looknfeel.lua" scrolling
    run rm -f "$HOME/.local/bin/hypr-scroll-size"
  fi

  if [[ ${with_udev} == true ]]; then
    run_root rm -f /etc/udev/rules.d/99-input-kit.rules
    run_root udevadm control --reload-rules
    run_root udevadm trigger --subsystem-match=hidraw
  fi

  if [[ ${with_zelotes_c18} == true ]]; then
    run bash "${ROOT_DIR}/devices/zelotes-c18/install.sh" --uninstall
  fi

  if [[ ${with_apps} == true ]]; then
    run omarchy plugin remove "${USER:-$(id -un)}.dock" --yes
  fi

  if [[ ${with_telegram} == true ]]; then
    telegram_args=(--uninstall)
    if [[ ${dry_run} == true ]]; then
      telegram_args+=(--dry-run)
    fi
    run bash "${ROOT_DIR}/telegram-webview/install.sh" "${telegram_args[@]}"
  fi

  if [[ ${with_text_keys} == true ]]; then
    text_args=(--uninstall)
    if [[ ${dry_run} == true ]]; then
      text_args+=(--dry-run)
    fi
    run bash "${ROOT_DIR}/text-keys/install.sh" "${text_args[@]}"
  fi

  if [[ ${with_terminal_keys} == true ]]; then
    term_args=(--uninstall)
    if [[ ${dry_run} == true ]]; then
      term_args+=(--dry-run)
    fi
    run bash "${ROOT_DIR}/terminal-keys/install.sh" "${term_args[@]}"
  fi

  if [[ ${with_keymap_window} == true ]]; then
      win_args=(--uninstall)
      if [[ ${dry_run} == true ]]; then
        win_args+=(--dry-run)
      fi
      run bash "${ROOT_DIR}/keymap-window/install.sh" "${win_args[@]}"
    fi

    if [[ ${with_herdr_keys} == true ]]; then
    keys_args=(--uninstall)
    if [[ ${dry_run} == true ]]; then
      keys_args+=(--dry-run)
    fi
    run bash "${ROOT_DIR}/herdr-keys/install.sh" "${keys_args[@]}"
  fi

  if [[ ${with_herdr_detection} == true ]]; then
    det_args=(--uninstall)
    if [[ ${dry_run} == true ]]; then
      det_args+=(--dry-run)
    fi
    run bash "${ROOT_DIR}/herdr-agent-detection/install.sh" "${det_args[@]}"
  fi

  if [[ ${with_voice_duck} == true ]]; then
    duck_args=(--uninstall)
    if [[ ${dry_run} == true ]]; then
      duck_args+=(--dry-run)
    fi
    run bash "${ROOT_DIR}/voice-duck/install.sh" "${duck_args[@]}"
  fi

  if [[ ${with_bar_icons} == true ]]; then
    icons_args=(--uninstall)
    if [[ ${dry_run} == true ]]; then
      icons_args+=(--dry-run)
    fi
    run bash "${ROOT_DIR}/bar-icons/install.sh" "${icons_args[@]}"
  fi

  if [[ ${with_agent_terminals} == true ]]; then
    agents_args=(--uninstall)
    if [[ ${dry_run} == true ]]; then
      agents_args+=(--dry-run)
    fi
    run bash "${ROOT_DIR}/agent-terminals/install.sh" "${agents_args[@]}"
  fi

  if [[ ${with_folio} == true ]]; then
    folio_args=(--uninstall)
    if [[ ${dry_run} == true ]]; then
      folio_args+=(--dry-run)
    fi
    run bash "${ROOT_DIR}/folio-copy-path/install.sh" "${folio_args[@]}"
  fi

  printf 'Готово\n'
  exit 0
fi

printf 'Устанавливаю lang-auto\n'
lang_args=()
if [[ ${dry_run} == true ]]; then
  lang_args+=(--dry-run)
fi
run bash "${ROOT_DIR}/lang-auto/install.sh" "${lang_args[@]}"

if [[ ${with_switcher} == true ]]; then
  printf 'Копирую сниппет switcher\n'
  run install -Dm644 "${ROOT_DIR}/switcher/bindings.snippet.lua" "${HYPR_DIR}/bindings.snippet.lua"
  printf '\nВажно: сниппет не подключается автоматически.\n'
  printf 'Замените четыре press-строки в %s\n' "${HYPR_DIR}/bindings.lua"
  printf 'на содержимое %s и выполните: hyprctl reload\n' "${HYPR_DIR}/bindings.snippet.lua"
fi

if [[ ${with_scrolling} == true ]]; then
  printf 'Ставлю scrolling: скрипт ширины колонки и привязки\n'
  run install -Dm755 "${ROOT_DIR}/scrolling/hypr-scroll-size" "$HOME/.local/bin/hypr-scroll-size"
  apply_block "${HYPR_DIR}/bindings.lua" scrolling "${ROOT_DIR}/scrolling/bindings.snippet.lua" 'SUPER + ALT + V'
  apply_block "${HYPR_DIR}/looknfeel.lua" scrolling "${ROOT_DIR}/scrolling/looknfeel.snippet.lua" 'explicit_column_widths'
  if command -v hyprctl >/dev/null 2>&1; then
    run hyprctl reload >/dev/null 2>&1 || true
  fi
  printf 'Проверка: bash scrolling/verify.sh\n'
fi

if [[ ${with_udev} == true ]]; then
  printf 'Устанавливаю udev-правило\n'
  run_root install -Dm644 "${ROOT_DIR}/devices/udev/99-input-kit.rules" /etc/udev/rules.d/99-input-kit.rules
  run_root udevadm control --reload-rules
  run_root udevadm trigger --subsystem-match=hidraw
  printf 'Проверка: getfacl -p /dev/hidraw0\n'
fi

if [[ ${with_zelotes_c18} == true ]]; then
  printf 'Собираю c18ctl (раскладка кнопок мыши C-18 в прошивке)\n'
  c18_args=()
  if [[ ${dry_run} == true ]]; then
    c18_args+=(--dry-run)
  fi
  run bash "${ROOT_DIR}/devices/zelotes-c18/install.sh" "${c18_args[@]}"
fi

if [[ ${with_apps} == true ]]; then
  printf 'Устанавливаю apps-by-usage\n'
  apps_args=()
  if [[ ${dry_run} == true ]]; then
    apps_args+=(--dry-run)
  fi
  run bash "${ROOT_DIR}/apps-by-usage/install.sh" "${apps_args[@]}"
fi

if [[ ${with_telegram} == true ]]; then
  printf 'Устанавливаю telegram-webview\n'
  telegram_args=()
  if [[ ${dry_run} == true ]]; then
    telegram_args+=(--dry-run)
  fi
  run bash "${ROOT_DIR}/telegram-webview/install.sh" "${telegram_args[@]}"
fi

if [[ ${with_voice_duck} == true ]]; then
  printf 'Устанавливаю voice-duck\n'
  duck_args=()
  if [[ ${dry_run} == true ]]; then
    duck_args+=(--dry-run)
  fi
  run bash "${ROOT_DIR}/voice-duck/install.sh" "${duck_args[@]}"
fi

if [[ ${with_herdr_keys} == true ]]; then
  printf 'Устанавливаю herdr-keys\n'
  keys_args=()
  if [[ ${dry_run} == true ]]; then
    keys_args+=(--dry-run)
  fi
  run bash "${ROOT_DIR}/herdr-keys/install.sh" "${keys_args[@]}"
fi

if [[ ${with_herdr_detection} == true ]]; then
  printf 'Устанавливаю herdr-agent-detection\n'
  det_args=()
  if [[ ${dry_run} == true ]]; then
    det_args+=(--dry-run)
  fi
  run bash "${ROOT_DIR}/herdr-agent-detection/install.sh" "${det_args[@]}"
fi

if [[ ${with_keymap_window} == true ]]; then
  printf 'Устанавливаю herdr-keys-window\n'
  win_args=()
  if [[ ${dry_run} == true ]]; then
    win_args+=(--dry-run)
  fi
  run bash "${ROOT_DIR}/keymap-window/install.sh" "${win_args[@]}"
fi

if [[ ${with_text_keys} == true ]]; then
  printf 'Устанавливаю text-keys\n'
  text_args=()
  if [[ ${dry_run} == true ]]; then
    text_args+=(--dry-run)
  fi
  run bash "${ROOT_DIR}/text-keys/install.sh" "${text_args[@]}"
fi

if [[ ${with_terminal_keys} == true ]]; then
  printf 'Устанавливаю terminal-keys\n'
  term_args=()
  if [[ ${dry_run} == true ]]; then
    term_args+=(--dry-run)
  fi
  run bash "${ROOT_DIR}/terminal-keys/install.sh" "${term_args[@]}"
fi

if [[ ${with_bar_icons} == true ]]; then
  printf 'Ставлю значки бара\n'
  icons_args=()
  if [[ ${dry_run} == true ]]; then
    icons_args+=(--dry-run)
  fi
  run bash "${ROOT_DIR}/bar-icons/install.sh" "${icons_args[@]}"
fi

if [[ ${with_agent_terminals} == true ]]; then
  printf 'Ставлю agent-terminals: правило агентов про herdr\n'
  agents_args=()
  if [[ ${dry_run} == true ]]; then
    agents_args+=(--dry-run)
  fi
  run bash "${ROOT_DIR}/agent-terminals/install.sh" "${agents_args[@]}"
fi

if [[ ${with_folio} == true ]]; then
  printf 'Собираю Files (Folio) с кнопкой «Копировать путь»\n'
  folio_args=()
  if [[ ${dry_run} == true ]]; then
    folio_args+=(--dry-run)
  fi
  run bash "${ROOT_DIR}/folio-copy-path/install.sh" "${folio_args[@]}"
fi

printf '\nГотово. Проверка всего: bash %s/verify.sh\n' "${ROOT_DIR}"
printf 'Для строгой проверки ACL: bash %s/verify.sh --live\n' "${ROOT_DIR}"
