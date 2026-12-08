# terminal-keys

Привычные клавиши терминала: вставка и копирование работают в любой раскладке,
клавиша **Menu** отдаёт herdr префикс, как это было в foot.

Ставится:

| Что | Куда |
|---|---|
| сниппет привязок | `~/.config/ghostty/conf.d/terminal-keys.conf` |
| строка подключения внутри маркеров `# terminal-keys:begin/end` | `~/.config/ghostty/config` |
| блок `-- terminal-keys:begin/end` | `~/.config/hypr/bindings.lua` |

```bash
terminal-keys/install.sh      # поставить
bash terminal-keys/verify.sh  # проверить
terminal-keys/install.sh --uninstall
```

## Зачем физические клавиши

Ghostty сверяет триггер `ctrl+shift+v` с **символом**, который даёт раскладка (в
его документации: «these are impacted by keyboard layouts»), а `KeyV` — с
физической клавишей «regardless of the keyboard layout». В русской раскладке
Ctrl+Shift+V — это «м» (U+041C = 1052), привязка промахивается, и так как herdr
включает kitty keyboard protocol, клавиша приходит к нему как `CSI 1052;5u` и
печатается в панель текстом `[1052;5u` вместо вставки. Поэтому в сниппете
`ctrl+shift+KeyV` / `ctrl+shift+KeyC`, а не буквы.

Дублировать привязки по кириллице не нужно: физический код не зависит от
раскладки. `ghostty +list-keybinds` физические триггеры **не печатает**, так что
их отсутствие в выводе ничего не значит — проверять по файлу (`verify.sh`
сравнивает сниппет с репозиторием через `cmp`).

## Shift+Home / Shift+End

По умолчанию Ghostty на этих клавишах листает вьюпорт (`shift+home=scroll_to_top`,
`shift+end=scroll_to_bottom`) — в редакторе они ожидаются как «выделить до начала
строки», поэтому сниппет ставит:

```ini
keybind = shift+home=adjust_selection:beginning_of_line
keybind = shift+end=adjust_selection:end_of_line
```

`adjust_selection` ведёт себя как Shift+стрелки: **расширяет** уже существующее
выделение (в документации Ghostty — «does nothing when there currently isn't
one»), поэтому та же пара с `SUPER` делает то, что можно сделать без выделения:
отдаёт приложению xterm-последовательности Shift+Home/End, а readline из части
`text-keys` копирует по ним в буфер:

```ini
keybind = super+shift+home=csi:1;2H
keybind = super+shift+end=csi:1;2F
```

`SUPER+SHIFT+Home` — от начала строки до курсора, `SUPER+SHIFT+End` — от курсора
до конца (то же, что `Alt+C`). Привязки живут в `text-keys/readline-keys.bash`,
pty-тесты части проверяют обе.

## Клавиша Menu и раскладка

`context_menu=text:\x00` отдаёт NUL — тот же байт, что Ctrl+Space, то есть
префикс herdr. Имя клавиши у Ghostty именно `ContextMenu`/`context_menu`:
`menu`, `Menu`, `contextmenu`, `key_menu` дают `InvalidFormat` (быстрая проверка
кандидата — `ghostty +validate-config --config-file=<файл>`).

Префиксные комбинации herdr сверяет с латинскими буквами, поэтому на само
нажатие префикса включается английская раскладка. Для Ctrl+Space это делает
`lang-auto` (привязка живёт в `~/.config/hypr/bindings.lua` руками), для Menu
её добавляет этот сниппет:

```lua
o.bind("code:147", "Английская раскладка после префикса herdr (Menu)",
       "/home/proto/.local/bin/lang-auto --now", { non_consuming = true })
```

`code:147` = evdev 139 (`KEY_MENU`) + 8, как `code:49` для «`».
`non_consuming = true` пропускает клавишу дальше, в herdr. Без `lang-auto` блок
не ставится (иначе бинд звал бы несуществующий скрипт).

## Скриншот из буфера: clip-img

Терминал вставляет только текст. Если в буфере лежит `image/png` без текстового
типа, `Ctrl+Shift+V` не вставляет **ничего** — это и читается как «скриншот не
появляется». Агенту в панели нужен путь к файлу, который он прочитает сам:

```bash
clip-img     # сохранит картинку и положит её ПУТЬ в буфер
```

Дальше обычный `Ctrl+Shift+V` печатает путь
(`~/Pictures/screens/clip-20261209-004311.png`). Флаги: `--no-copy` (не трогать
буфер), `--dir КАТАЛОГ` (другой каталог, по умолчанию `~/Pictures/screens` или
`$CLIP_IMG_DIR`). Если картинки в буфере нет, скрипт печатает, какие типы там
есть, и выходит с кодом 1.

Omarchy сам складывает копии картинок в
`~/.local/state/omarchy/clipboard-images/<sha256>.png` (0600, имя — хеш), поэтому
`clip-img` нужен именно ради понятного имени и пути в буфере.

## Проверка руками

Автоматика проверяет файлы, валидацию конфига и живой бинд, но нажатие
проверить не может: `wtype` на этой машине выходит с кодом 0 и не доставляет
ничего ни в foot, ни в Ghostty, поэтому клавиши нажимает человек.

1. `Ctrl+Shift+,` в окне herdr (reload конфига Ghostty).
2. В русской раскладке `Ctrl+Shift+V` — вставляется буфер, без `[1052;5u`.
3. Клавиша Menu — включается префикс herdr (дальше, например, `Prefix+?`).
