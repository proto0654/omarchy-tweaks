"""Проверка text-keys/readline-keys.bash в настоящем bash через pty.

Последовательности — те же, что приходят из foot/herdr. Состояние строки
снимается отладочной клавишей (пишет READLINE_POINT/READLINE_LINE в файл),
буфер обмена — через wl-paste. Запуск: python3 tests/readline-keys-test.py
"""
import os
import pty
import select
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
KEYS = os.path.join(os.path.dirname(HERE), "readline-keys.bash")
TMP = tempfile.mkdtemp(prefix="text-keys-")
RC = os.path.join(TMP, "rc.bash")
STATE = os.path.join(TMP, "state")
INITRC = os.path.join(TMP, "inputrc")
open(INITRC, "w", encoding="utf-8").write("")
ENV = dict(os.environ, PS1="> ", TERM="xterm-256color", HISTFILE="/dev/null",
           INPUTRC=INITRC, WAYLAND_DISPLAY=os.environ.get("WAYLAND_DISPLAY", "wayland-1"))

open(RC, "w", encoding="utf-8").write(
    f'source "{KEYS}"\nPS1="> "\nset enable-bracketed-paste off\n'
    f'__tk_dump() {{ printf "%s|%s\\n" "$READLINE_POINT" "$READLINE_LINE" > {STATE}; }}\n'
    'bind -x \'"\\e9": __tk_dump\'\n'
)
DUMP = b"\x1b9"


def run(steps):
    try:
        os.remove(STATE)
    except OSError:
        pass
    pid, fd = pty.fork()
    if pid == 0:
        os.execvpe("bash", ["bash", "--noprofile", "--rcfile", RC, "-i"], ENV)

    def drain(seconds):
        end = time.time() + seconds
        while time.time() < end:
            ready, _, _ = select.select([fd], [], [], 0.05)
            if ready:
                try:
                    os.read(fd, 65536)
                except OSError:
                    return

    drain(1.2)
    for data, pause in steps:
        os.write(fd, data)
        drain(pause)
    os.write(fd, b"\x03")
    drain(0.3)
    os.close(fd)
    os.waitpid(pid, 0)
    if not os.path.exists(STATE):
        return None
    point, _, line = open(STATE, encoding="utf-8").read().rstrip("\n").partition("|")
    return int(point), line


def clip():
    return os.popen("wl-paste --no-newline 2>/dev/null").read()


fails = []


def check(name, ok, detail=None):
    print(("OK   " if ok else "FAIL ") + name + (f" — {detail}" if detail is not None and not ok else ""))
    if not ok:
        fails.append(name)


check("Ctrl+Backspace удаляет слово",
      run([(b"echo hello world", 0.4), (b"\x08", 0.4), (DUMP, 0.4)]) == (11, "echo hello "))
check("Ctrl+Left ставит курсор в начало предыдущего слова",
      run([(b"one two three", 0.4), (b"\x1b[1;5D\x1b[1;5D", 0.3), (DUMP, 0.4)]) == (4, "one two three"))
check("Ctrl+Right уводит на конец следующего слова",
      run([(b"one two three", 0.4), (b"\x1b[1;5D\x1b[1;5D\x1b[1;5C", 0.3), (DUMP, 0.4)]) == (7, "one two three"))
check("Ctrl+Delete удаляет слово вперёд",
      run([(b"echo hello world", 0.4), (b"\x1b[D" * 5, 0.2), (b"\x1b[3;5~", 0.4), (DUMP, 0.4)]) == (11, "echo hello "))
check("Ctrl+Z возвращает удалённое слово (undo, а не SIGTSTP)",
      run([(b"one two three", 0.4), (b"\x17", 0.4), (b"\x1a", 0.5), (DUMP, 0.4)]) == (13, "one two three"))

run([(b"echo hi there", 0.4), (b"\x1ba", 0.5), (DUMP, 0.4)])
check("Alt+A копирует всю строку в буфер", clip() == "echo hi there", repr(clip()))

run([(b"git commit --amend", 0.4), (b"\x1b[D" * 5, 0.2), (b"\x1bc", 0.5), (DUMP, 0.4)])
check("Alt+C копирует хвост от курсора", clip() == "amend", repr(clip()))

state = run([(b"rm -rf /tmp/x", 0.4), (b"\x1bx", 0.5), (DUMP, 0.4)])
check("Alt+X копирует строку", clip() == "rm -rf /tmp/x", repr(clip()))
check("Alt+X очищает строку", state == (0, ""), state)

run([(b"one two three", 0.4), (b"\x1b[D" * 5, 0.2), (b"\x1b[1;2H", 0.5), (DUMP, 0.4)])
check("SUPER+SHIFT+Home копирует от начала строки до курсора", clip() == "one two ", repr(clip()))

run([(b"one two three", 0.4), (b"\x1b[D" * 5, 0.2), (b"\x1b[1;2F", 0.5), (DUMP, 0.4)])
check("SUPER+SHIFT+End копирует от курсора до конца строки", clip() == "three", repr(clip()))

print("\nитог:", "OK" if not fails else f"FAIL ({len(fails)}): {', '.join(fails)}")
sys.exit(1 if fails else 0)
