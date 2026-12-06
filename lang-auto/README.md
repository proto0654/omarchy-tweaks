# lang-auto

Демон для Omarchy 4.5: слушает event-сокет Hyprland и переключает клавиатуру
на английскую раскладку, когда открывается меню Omarchy (layer surface) или
новое окно терминала.

Целевая раскладка — первая из `input:kb_layout` (например, `us,ru` → `us`).
Если значение пустое, используется `us`.

## Установка

```bash
lang-auto/install.sh
```

Скрипт копирует `lang-auto` в `~/.local/bin/lang-auto`, ставит
`~/.config/systemd/user/lang-auto.service` и запускает службу:

```bash
systemctl --user daemon-reload
systemctl --user enable --now lang-auto.service
```

Повторный запуск безопасен (идемпотентность).

## Проверка

```bash
./verify.sh
```

Скрипт проверяет `python3 -m py_compile`, русскую справку, `--once` на живом
Hyprland, `--dry-run` без Traceback и unit-файл. Состояние установленной
службы выводится отдельно: неактивная служба даёт предупреждение, а не FAIL.
Итог: `lang-auto: OK` или `lang-auto: FAIL`.

## `--now`: раскладка по нажатию префикса herdr

Префикс herdr — `Ctrl+Space`, и комбинации он сверяет с латинскими клавишами: в
русской раскладке `Префикс+V` приходит как `м` и не срабатывает. Поэтому на само
нажатие префикса вешается включение английской:

```lua
-- ~/.config/hypr/bindings.lua
o.bind("CTRL + space", "Английская раскладка после префикса herdr",
       "/home/proto/.local/bin/lang-auto --now", { non_consuming = true })
```

`non_consuming` не даёт Hyprland проглотить клавишу — префикс доходит до herdr.
`--now` не поднимает демон и не ждёт событий: читает `input:kb_layout`, если
английская уже активна — выходит, иначе `switchxkblayout all <index>` (~100 мс).
Раскладка остаётся английской, как после открытия терминала.

Ручная проверка:

```bash
hyprctl switchxkblayout all 1 && ~/.local/bin/lang-auto --now   # ru -> us
hyprctl binds -j | grep -A3 'префикса herdr'                    # бинд на месте, non_consuming
```
(нажатие самой клавиши эмуляция не проверяет: `wtype` не триггерит биндинги Hyprland)

Ручная проверка:
~/.local/bin/lang-auto --dry-run   # что было бы переключено
journalctl --user -u lang-auto.service -f
```

## Флаги

```
lang-auto              демон (режим по умолчанию)
lang-auto --once       проверить окружение и выйти
lang-auto --dry-run    печатать «переключил бы на us (class=foot)», ничего не менять
lang-auto --verbose    журнал каждого события
lang-auto --help
```

## Удаление

```bash
lang-auto/install.sh --uninstall
```

## Как это работает

- Терминалы определяются по классу окна из `openwindow>>...` (подстрока,
  регистронезависимо): `foot`, `alacritty`, `kitty`, `wezterm`, `ghostty`.
- Меню — по namespace из `openlayer>>...`, если он содержит `menu` или
  `omarchy`.
- Перед переключением проверяется `active_keymap` в `hyprctl devices -j`:
  если раскладка уже английская, переключение не выполняется.
- При перезапуске Hyprland демон переподключается к сокету и продолжает
  работу.
