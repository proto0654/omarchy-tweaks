# Привычные клавиши редактирования строки в bash (readline).
# Подключается из ~/.bashrc. Влияет только на bash: TUI-приложения
# (codex, opencode, hermes) держат свои клавиши и ничего не теряют.

# --- слова: Ctrl+Left/Right, Ctrl+Backspace, Ctrl+Delete ---
# Ctrl+Left/Right в readline уже были; фиксируем явно, чтобы не зависеть от
# раскладки терминала. Ctrl+Backspace приходит как ^H (foot и herdr), в других
# терминалах — как DEL или CSI-u, поэтому привязаны все три варианта.
bind '"\e[1;5C": forward-word'
bind '"\e[1;5D": backward-word'
bind '"\C-h": backward-kill-word'
bind '"\C-?": backward-kill-word'
bind '"\e[127;5u": backward-kill-word'
bind '"\e[3;5~": kill-word'

# --- отмена: Ctrl+Z = undo, приостановка переехала на Alt+Z ---
# По умолчанию ^Z до readline не доходит: символ susp обрабатывает сам терминал
# и шлёт SIGTSTP. Убираем susp-символ, чтобы ^Z стал обычной клавишей, а
# приостановка осталась на Alt+Z (шлёт SIGTSTP всей группе процессов).
# Приложения, которые приостанавливаются сами (vim — ^Z в normal mode),
# не страдают: они обрабатывают клавишу внутри себя, а не через терминал.
stty susp undef 2>/dev/null || true
bind '"\C-z": undo'
bind -x '"\ez": kill -TSTP 0'

# --- буфер обмена: строка ввода и её хвост ---
# Выделение мышью в терминале и копирование Ctrl+Shift+C / SUPER+C работают
# отдельно (это делает foot) и здесь не переопределяются.

__tk_copy() { printf '%s' "$1" | wl-copy 2>/dev/null; }

__tk_copy_all() {  # Alt+A — вся строка в буфер, строка остаётся
  __tk_copy "$READLINE_LINE"
  return 0
}

__tk_copy_head() {  # SUPER+SHIFT+Home — от начала строки до курсора
  __tk_copy "${READLINE_LINE:0:READLINE_POINT}"
  return 0
}

__tk_copy_tail() {  # Alt+C — от курсора до конца строки
  __tk_copy "${READLINE_LINE:READLINE_POINT}"
  return 0
}

__tk_cut_all() {  # Alt+X — вся строка в буфер и очистка
  __tk_copy "$READLINE_LINE"
  READLINE_LINE=""
  READLINE_POINT=0
  return 0
}

bind -x '"\ea": __tk_copy_all'
bind -x '"\ec": __tk_copy_tail'
bind -x '"\ex": __tk_cut_all'

# --- SUPER+SHIFT+Home / SUPER+SHIFT+End: копия до края строки ---
# В терминале выделение readline не рисуется, поэтому «выделить» заменено на
# «скопировать в буфер»: до курсора (Home) и от курсора (End, он же Alt+C).
# Ghostty отправляет для этой пары xterm-последовательности Shift+Home/End.
bind -x '"\e[1;2H": __tk_copy_head'
bind -x '"\e[1;2F": __tk_copy_tail'
