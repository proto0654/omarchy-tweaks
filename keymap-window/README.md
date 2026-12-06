# keymap-window

Карта горячих клавиш herdr отдельным окном-шеллом в Quake-консоли
(`special:qconsole`), на `SUPER + ~`. Вторая колонка рядом со шпаргалкой Omarchy.

Зачем вне herdr: панель внутри herdr возвращается обычным шеллом после
`herdr server stop/start` и делит высоту с рабочей вкладкой. Окно в консоли
переживает и рестарт сервера, и перезагрузку конфига — оно просто отдельный
`foot`, который поднимается при логине.

`herdr-keys` при этом не меняется: он читает `~/.config/herdr/config.toml`,
поэтому карта не расходится с привязками. Окно запускает его в режиме
`--short` (~25 строк: клавиши herdr и плагины) — высота колонки в консоли
меньше полной карты, которую по-прежнему печатает `herdr-keys --once` для попапа.

## Установка

```bash
bash keymap-window/install.sh                       # бинарь в ~/.local/bin
bash keymap-window/install.sh --uninstall           # убрать бинарь
```

Затем две строки в конфиг Hyprland (install.sh их печатает):

```lua
-- ~/.config/hypr/autostart.lua
hl.exec_cmd("/home/proto/.local/bin/herdr-keys-window --start", { workspace = "special:qconsole silent" })

-- ~/.config/hypr/bindings.lua
o.rebind("SUPER + SHIFT + code:49", "Клавиши herdr в консоли", "/home/proto/.local/bin/herdr-keys-window")
```

`SUPER + SHIFT + code:49` — это `SUPER + ~`, по коду клавиши, поэтому
работает и в русской раскладке. На этом сочетании у Omarchy висит
«перенести окно в консоль», тоже по `code:49`; `o.rebind` заменяет его, чтобы одно нажатие делало
одно действие. Вернуть сток: `hl.unbind("SUPER + SHIFT + code:49")` и убрать
`o.rebind`.

## Режимы

```bash
herdr-keys-window           # показать консоль с картой / убрать, если фокус в карте
herdr-keys-window --start   # тихо поставить окно в консоль (autostart)
herdr-keys-window --run     # внутреннее: запустить само окно отдельным процессом
```

## Что проверить

```bash
bash herdr-keys/verify.sh    # карта строится, влезает, окно живёт в консоли
```

Вручную: `SUPER + ~` — консоль с картой; `hyprctl clients -j | grep
org.omarchy.herdrkeys` — окно на месте; лог — `~/.cache/herdr-keys-window.log`.

Готчи:

- два окна в консоли дают две колонки по 960×520, а не одну панель 1040×520:
  полувысотная форма 2:1 бывает только у консоли с одним окном;
- консоль при создании сама заводит агента Omarchy — скрипт закрывает только
  тех, кто появился с момента снимка, открытый человеком агент остаётся;
- автозапуск срабатывает на каждый `hyprctl reload`, поэтому окно ставится под
  `flock` и при уже существующем окне скрипт выходит.
