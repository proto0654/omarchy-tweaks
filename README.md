# omarchy-tweaks

Твики под конкретную машину: Omarchy 4.5 (Arch + Hyprland, Lua-конфиг), мышь
**Zelotes C-18** (`12c9:2003`, «SOAI USB Gaming Mouse») и клавиатура
**DEXP First Blood** (`1a2c:635a`, «SEMICO USB Keyboard»).

Один репозиторий на все локальные правки рабочего стола: каждая часть — свой
каталог со своим `install.sh`/`verify.sh`, общие скрипты в корне прогоняют их
все. Части независимы: можно поставить одну.

Шестнадцать частей:

| Каталог | Задача | Что ставится |
|---|---|---|
| `lang-auto/` | английская раскладка при открытии терминала или меню Omarchy | `~/.local/bin/lang-auto`, user unit |
| `scrolling/` | управление шириной колонки и направлением scrolling | сниппеты для `~/.config/hypr/` |
| `switcher/` | убрать конфликт `Shift+Pause` с DevTools в Chrome | сниппет для `~/.config/hypr/bindings.lua` |
| `devices/` | udev и документация по обеим устройствам | правило udev, docs |
| `devices/zelotes-c18/` | раскладка кнопок мыши C-18 в её прошивке: стик → F13..F16, без демона | `~/.local/bin/c18ctl` (сборка из upstream + патч `button-table`) |
| `apps-by-usage/` | сетка «Приложения» в стартовом меню: сортировка по частоте запусков | клон плагина `omarchy.dock` + два патча |
| `telegram-webview/` | мини-апки Telegram: убрать краш вебвью на Wayland+NVIDIA и краш WebKitGTK без `autoaudiosink` | `gst-plugins-good` + systemd drop-in юнита Telegram + `environment.d` |
| `voice-duck/` | пауза видео в Chrome (YouTube/VK) на время голосовой диктовки | `~/.local/bin/voice-duck`, user unit; переключатель в настройках Hermes |
| `herdr-keys/` | карта горячих клавиш herdr на виду: панель справа или попап | `~/.local/bin/herdr-keys`, строки для `~/.config/herdr/config.toml` |
| `herdr-agent-detection/` | состояние агентов в herdr по экрану панели: «работает / ждёт ответа» вместо вечного «простоя» | локальный манифест `~/.config/herdr/agent-detection/hermes.toml` |
| `keymap-window/` | та же карта отдельным окном-шеллом во второй половине Quake-консоли (`SUPER + ~`) | `~/.local/bin/herdr-keys-window`, строки для `~/.config/hypr/{autostart,bindings}.lua` |
| `text-keys/` | привычные клавиши редактирования строки в bash | `~/.config/text-keys/readline-keys.bash` + подключение из `~/.bashrc` |
| `terminal-keys/` | привычные клавиши терминала Ghostty: вставка/копирование в любой раскладке, Menu = префикс herdr | `~/.config/ghostty/conf.d/terminal-keys.conf` + строка подключения и блок в `~/.config/hypr/bindings.lua` |
| `agent-terminals/` | правило для агентов: серверы, watcher'ы и тесты запускаются в панели herdr, а не в невидимом фоне | блок-маркер в `~/.config/opencode/AGENTS.md`, `~/.codex/AGENTS.md`, `~/.hermes/SOUL.md` |
| `bar-icons/` | значки приложений в баре: своя запись `.desktop` там, где класс окна не совпадает | `.desktop` в `~/.local/share/applications`, `~/.local/bin/ws-icon-check` |
| `folio-copy-path/` | кнопка «Копировать путь» в колонке деталей Files — над «Открыть с помощью» | патч `src/PreviewPane.qml` и сборка Folio версии из pacman в `/usr/bin/folio` |

Всё написано на python3 (stdlib) и bash. Внешние зависимости: `hyprctl`
(есть в Hyprland); для части `zelotes-c18` — `gcc` и `libusb`, для сборки
`c18ctl` нужен клон upstream-репозитория; для `folio-copy-path` — `git`,
`cmake` и qt6 из Omarchy, плюс клон Folio с GitHub и сборка (~2,5 минуты); для
`telegram-webview` — `pacman` и `sudo` (доустановка `gst-plugins-good`).
В `/usr/share/omarchy/` ничего не пишется.

## Быстрая установка

```bash
cd ~/Work/omarchy-tweaks

./install.sh                  # lang-auto + user unit, включает службу
./install.sh --all            # всё сразу: машинно-зависимые части — по факту железа
./install.sh --with-switcher  # скопировать сниппет switcher (см. ниже)
./install.sh --with-scrolling # лента: скрипт ширины колонки + привязки в ~/.config/hypr
./install.sh --with-udev      # правило udev для hidraw (sudo)
./install.sh --with-zelotes-c18  # c18ctl: раскладка кнопок мыши в прошивку (gcc, libusb, сеть)
./install.sh --with-apps      # сортировка «Приложений» по частоте (клон дока)
./install.sh --with-telegram  # починить мини-апки Telegram (Wayland + NVIDIA; ставит gst-plugins-good)
./install.sh --with-voice-duck  # пауза видео в Chrome на время диктовки
./install.sh --with-herdr-keys  # карта горячих клавиш herdr на виду
./install.sh --with-herdr-detection  # состояние агентов herdr по экрану панели (Hermes)
./install.sh --with-keymap-window  # карта клавиш herdr окном в Quake-консоли (SUPER + ~)
./install.sh --with-text-keys   # Ctrl+←/→, Ctrl+Z=undo, Alt+A/C/X в bash
./install.sh --with-terminal-keys  # вставка/копирование в любой раскладке, Menu = префикс herdr
./install.sh --with-agent-terminals  # правило агентов: долгие процессы — в панели herdr
./install.sh --with-bar-icons   # значки приложений в баре: записи .desktop + ws-icon-check
./install.sh --with-folio      # кнопка «Копировать путь» в Files: сборка из исходника (~2,5 мин)
```

`install.sh` понимает `--dry-run`, `--uninstall` и `--help`. Системные файлы
(`/etc/udev/rules.d`), сборка `c18ctl` и патченный бинарник Files ставятся
только с явными флагами `--with-udev`/`--with-zelotes-c18`/`--with-folio`.

### switcher: сниппет не подключается сам

Замените существующие привязки `text-conv` блоком из
`~/.config/hypr/bindings.snippet.lua`. Удалите старые варианты для
`Shift+Pause`, `Alt+Pause` и `Ctrl+Pause`, включая их варианты с Break.
Выполните `hyprctl reload`, затем `bash switcher/verify.sh`.

### scrolling: управление лентой

Ставится установщиком:

```bash
./install.sh --with-scrolling      # скрипт в ~/.local/bin + блоки в ~/.config/hypr, hyprctl reload
bash scrolling/verify.sh
```

Он кладёт `scrolling/hypr-scroll-size` в `~/.local/bin`, дописывает оба сниппета в
`~/.config/hypr/{bindings,looknfeel}.lua` между маркерами `-- scrolling:begin/end` и не
дублирует блок, если привязки уже вписаны руками (как на десктопе). `--uninstall
--with-scrolling` снимает и блоки, и скрипт.

Почему скрипт, а не голый `colresize`: `colresize` — сообщение только scrolling-layout,
на tiled-воркспейсе оно молча ничего не делает. `hypr-scroll-size` сначала переключает
воркспейс в `scrolling` (и запоминает это так же, как штатный переключатель режима), потом
меняет ширину. Проверка это учитывает: если конфиг зовёт `colresize` напрямую, скрипт не
требуется.
`Super+Alt+W` переключает ширину активной колонки между 50% и 100%,
`Super+Alt+V` меняет направление ленты между `right` и `down`. Бинды
предназначены для рабочих пространств с layout `scrolling`; по умолчанию здесь
используется `dwindle`. Направление сбрасывается при перезагрузке конфигурации.
Hyprland 0.56 с Lua использует `hl.config`, поскольку `hyprctl keyword` здесь
не поддерживается. При одной колонке её видимая ширина может определяться
настройкой `scrolling.fullscreen_on_one_column`.

## Проверка одной командой

```bash
bash verify.sh          # все части, итог OK/FAIL по каждой
bash verify.sh --live   # плюс строгая проверка uaccess-ACL для devices
```

По отдельности:

```bash
bash lang-auto/verify.sh
bash switcher/verify.sh
bash devices/verify.sh
bash apps-by-usage/verify.sh -v
bash telegram-webview/verify.sh
bash herdr-keys/verify.sh
bash herdr-agent-detection/verify.sh
bash text-keys/verify.sh
bash terminal-keys/verify.sh
bash agent-terminals/verify.sh
bash bar-icons/verify.sh
bash folio-copy-path/verify.sh
```

`keymap-window` своей проверки не имеет: окно проверяет `herdr-keys/verify.sh`
(бинд, окно `org.omarchy.herdrkeys` в консоли, высота короткой карты).

Что именно проверяется:

- `lang-auto`: `python3 -m py_compile`, русская справка, `--once` на живом
  Hyprland, `--dry-run` без Traceback, unit-файл; состояние установленной
  службы выводится предупреждением.
- `switcher`: Shift срабатывает при отпускании, Ctrl при нажатии. Проверка
  также ищет дубли и ошибки конфигурации Hyprland.
- `devices`: `udevadm verify`, наличие `uaccess` для обоих id, 3 интерфейса
  мыши; у клавиатуры — минимум один hidraw и живое event-устройство, отсутствие
  второго (consumer/vendor) печатается предупреждением с причиной из ядра.
  С `--live` ещё требуется ACL на `/dev/hidraw*`.
- `devices/zelotes-c18`: `c18ctl` собран, пресет `button-table fkeys` печатает
  ожидаемые байты (слоты 7–10 = F13..F16, слот 11 выключен) и совпадающие
  контрольные суммы, пресеты отката `factory`/`previous` работают, конфига
  keyd для мыши нет, в `~/.config/herdr/config.toml` привязаны `f13..f16`.
- `apps-by-usage`: клон плагина на месте, оба патча наложены, в манифесте есть
  kind `menu`, клон включён, стоковый `omarchy.dock` выключен. С `-v` печатает
  верх журнала запусков.
- `telegram-webview`: оба конфига на месте, `gst-plugins-good` установлен и
  `gst-inspect-1.0` находит `autoaudiosink`, у живого Telegram в окружении есть
  `__EGL_VENDOR_LIBRARY_FILENAMES` (Mesa) и нет `WEBKIT_DISABLE_DMABUF_RENDERER`,
  за сутки нет core dump Telegram/WebKitWebProcess.
- `herdr-agent-detection`: установленный манифест совпадает с репозиторием, живой
  herdr берёт его как `local override`, и там, где экран панели показывает идущий
  ход, `herdr agent explain` отвечает `working`/`blocked` (а не fallback `idle`);
  расхождение с remote-манифестом upstream печатается как WARN.
- `herdr-keys`: скрипт компилируется, лежит в `~/.local/bin`, строит карту из
  живого `config.toml`, в конфиге есть попап-биндинг и настройки сайдбара,
  `herdr config check` отвечает `config: ok`, карта живёт окном в Quake-консоли
  (или панелью/попапом — иначе предупреждение). Обе карты обязаны влезать без
  обрезки подписей: полная в 70 строк по 64 знака, короткая (`--short`) в 24 —
  это реальная высота окна в консоли (`stty size` даёт «24 103»). В обеих есть
  строки text-conv: `Ctrl+Shift+F4` (выделение или весь ввод, herdr), `Ctrl+F2`
  (слово, Hermes/bash), `Ctrl+F1` (регистр, Hermes/bash).
- `text-keys`: файл клавиш на месте и подключён из `~/.bashrc`, нужные биндинги
  живы в свежем `bash -ic`, плюс 11 проверок в pty — слово вперёд/назад,
  Ctrl+Backspace/Delete, undo, копирование строки, хвоста и вырезание.
- `terminal-keys`: сниппет на месте и совпадает с репозиторием (`cmp`), подключён
  из `~/.config/ghostty/config`, `ghostty +validate-config` проходит, привязка
  `context_menu` видна в `ghostty +list-keybinds`, Shift+Home/End переопределены
  на `adjust_selection` (иначе Ghostty листает вьюпорт), `clip-img` установлен,
  совпадает с репозиторием и сохраняет картинку из буфера (если она там есть —
  иначе предупреждение), блок Menu есть в
  `~/.config/hypr/bindings.lua` и живой бинд `code:147` с `non_consuming` не
  пропал. Физические триггеры `KeyV`/`KeyC` `+list-keybinds` не печатает — они
  проверяются сравнением файла, а само нажатие проверяет человек.
- `agent-terminals`: блок правила есть в `~/.config/opencode/AGENTS.md`,
  `~/.codex/AGENTS.md` и `~/.hermes/SOUL.md`, блок между маркерами совпадает с
  `agent-workflow.md` (`diff`), `herdr` есть в `PATH`; запуск из панели herdr
  (`HERDR_ENV=1`) печатается отдельной строкой.
- `bar-icons`: каждая запись из `bar-icons/entries` установлена и совпадает с
  репозиторием, `StartupWMClass` подтверждается открытым окном (иначе
  предупреждение), иконка из `Icon=` находится в теме, `ws-icon-check` на месте.
  Окна без своей записи печатаются предупреждениями — их набор зависит от того,
  что открыто сейчас.
- `folio-copy-path`: в `/usr/bin/folio` есть кнопка (objectName в скомпилированном
  QML), файл отличается от пакетного, исходник версии из pacman склонирован и
  патч в нём применён, сборка не старше исходника и совпадает с установленной по
  sha256. Процессы `folio`, запущенные до установки, печатаются предупреждением:
  их окна без кнопки до перезапуска.

## 1. lang-auto

Демон читает `$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock`
(если сигнатура устарела — ищет самый свежий живой сокет) и реагирует на:

- `openwindow>>ADDR,WORKSPACE,CLASS,TITLE` — если `CLASS` — терминал из
  списка (`foot`, `Alacritty`, `kitty`, `org.wezfurlong.wezterm`,
  `com.mitchellh.ghostty`, `ghostty`; сравнение по подстроке без учёта
  регистра, чтобы ловить `footclient`);
- `openlayer>>NAMESPACE` — если в `NAMESPACE` есть `menu` или `omarchy`.

Перед переключением демон читает `hyprctl -j getoption input:kb_layout`
(берёт первый элемент, на этой машине `us`) и `hyprctl -j devices`. Если все
клавиатуры уже на нужной раскладке, `hyprctl switchxkblayout` не вызывается.
Переключение идёт по индексу раскладки (`all <index>`), потому что Hyprland
на этой машине не принимает имя раскладки в `switchxkblayout`. Одинаковые
ошибки `hyprctl` пишутся в журнал один раз, а не на каждое окно.

```bash
lang-auto --once      # проверить сокет, hyprctl и раскладки, выйти
lang-auto --dry-run   # показать, что было бы переключено
lang-auto --verbose   # подробный журнал
lang-auto --now       # сразу на английскую и выйти: биндинг на префикс herdr
```

`--now` — быстрый путь без демона (~100 мс): читает `input:kb_layout`, если
английская уже активна — выходит, иначе `switchxkblayout all <index>`. Висит на
нажатии префикса herdr, иначе в русской раскладке `Префикс+V` приходит как `м`
и биндинг не срабатывает:

```lua
-- ~/.config/hypr/bindings.lua
o.bind("CTRL + space", "Английская раскладка после префикса herdr",
       "/home/proto/.local/bin/lang-auto --now", { non_consuming = true })
```

`non_consuming` = `bind = …, pass`: клавиша не поглощается и префикс доходит до
herdr. Свой `switch_ascii_input_source_in_prefix` у herdr есть только для
macOS/Windows. Раскладка остаётся английской — как в терминале, который открыл
демон; вернуть русскую надо своей клавишей переключения.

Служба:

```bash
systemctl --user status lang-auto.service
journalctl --user -u lang-auto.service -f
```

Установка и удаление:

```bash
bash lang-auto/install.sh
bash lang-auto/install.sh --uninstall
```

Подробности: `lang-auto/README.md`.

## 2. switcher

Сниппет `switcher/bindings.snippet.lua` задаёт `Shift+Pause` для смены
раскладки и `Ctrl+Pause` для инверсии регистра. Shift срабатывает при
отпускании, чтобы физический модификатор с меньшей вероятностью открыл
DevTools в Chrome. Ctrl срабатывает при нажатии. Удержанный Alt превращал
вставку в `Ctrl+Alt+V` и запускал голосовой чат Hermes.

Подробности о Chrome и Codex описаны в `switcher/conflicts.md`. Живые
привязки и ошибки конфигурации проверяет `switcher/verify.sh`.

## 3. devices

### Zelotes C-18

Три HID-интерфейса: `hidraw0` — мышь (5 кнопок + consumer `0x0238`),
`hidraw1` — эмуляция клавиатуры (джойстик и боковые кнопки шлют обычные
клавиши, по умолчанию `W/S/A/D/Space`), `hidraw2` — vendor page `0xFF00`
(DPI/подсветка, протокол не документирован).

- udev: `devices/udev/99-input-kit.rules` даёт `uaccess` на hidraw обоих
  устройств (имя файла историческое — чтобы не переустанавливать правило
  в `/etc/udev/rules.d`, оно осталось прежним).
- раскладка кнопок: `devices/zelotes-c18/` — протокол вендорского интерфейса
  (`0xFF00`) реверснут в `PadreAdamo/c18_reverseengineer`, наш патч добавляет
  `c18ctl button-table`. Пресет `fkeys` пишет в прошивку слоты 7–10 = F13..F16
  (стик), слот 11 выключен; боковые кнопки 4/5 остаются заводскими
  (вперёд/назад) и свободны под будущие привязки. Демон для этого не нужен —
  прежний keyd-обход удалён (конфиг возвращается из истории git).
- Подробно: `devices/docs/zelotes-c18.md` (11 кнопок, DPI
  1500/2500/4000/7000/10000, проверка, статус libratbag).

### DEXP First Blood

Два интерфейса: `hidraw5` — boot-клавиатура (6KRO), `hidraw6` — consumer,
vendor `0xFF00/0x01` (RGB, 8 байт) и клавиатура. `FN+F12` — калькулятор,
`FN+F1..F12` — медиа.

Подробно: `devices/docs/dexp-first-blood.md` (медиа-слой, подсветка
`FN+SCROLL`, яркость/скорость `FN+стрелки`, блокировка Win `FN+WIN`, что
работает без вендорского софта).

Второй интерфейс (`…:1.1`, `protocol Mouse` — там же consumer-канал и RGB)
поднимается не всегда: `usbhid` срывается на чтении HID-дескриптора
(`can't add hid device: -110`, `probe with driver usbhid failed with error
-71`), драйвер к интерфейсу не привязывается, и hidraw у него не появляется.
Клавиатура при этом работает целиком через первый интерфейс (hidraw +
event-устройство), недоступен только вендорный канал, протокол которого всё
равно не документирован. Поэтому `devices/verify.sh` в этом случае пишет
предупреждение с причиной из `journalctl -k`, а не FAIL.

Вернуть второй узел: переподключить клавиатуру в другой порт (лучше USB2) и
посмотреть `ls /sys/class/hidraw/`, либо вручную:

```bash
echo 1-5:1.1 | sudo tee /sys/bus/usb/drivers/usbhid/bind
```

Установка системных файлов:

```bash
sudo install -Dm644 devices/udev/99-input-kit.rules /etc/udev/rules.d/99-input-kit.rules  # имя прежнее, см. выше
sudo udevadm control --reload-rules
sudo udevadm trigger --subsystem-match=hidraw

./install.sh --with-zelotes-c18      # соберёт ~/.local/bin/c18ctl
c18ctl button-table fkeys 1 --dry-run # байты, без записи
sudo c18ctl button-table fkeys 1      # запись в профиль 1
```

Без root после udev-правила:

```bash
evtest /dev/input/by-id/usb-SOAI_USB_Gaming_Mouse-if01-event-kbd
evtest /dev/input/by-id/usb-SEMICO_USB_Keyboard-if01-event-kbd
```

## 4. apps-by-usage

Задача: в стартовом меню (`SUPER+SPACE` → «Приложения») сетка всегда шла по
алфавиту, и нужные приложения приходилось каждый раз искать.

Что сделано:

- стоковый плагин дока клонируется в `~/.config/omarchy/plugins/${USER}.dock`;
- `AppGrid.qml`: при пустом поле поиска плитки идут по числу запусков **из этой
  же сетки** — не по глобальной статистике окон и не по запускам из дока.
  Первая плитка — самая частая, а фокус при открытии и так стоит на первой.
  Как только начинаешь печатать, порядок снова по релевантности запроса;
- карточка сетки остаётся штатно отцентрированной (`anchors.centerIn`):
  привязку к левому верхнему углу пробовали и откатили — карточка должна стоять
  по центру, как в стоке;
- и там же выделение больше не перескакивает на плитку под неподвижной мышью.
  Стоковая сетка ставит фокус на плитку под курсором, как только тот оказывается
  над карточкой (в том числе просто потому, что панель появилась под курсором
  после перезагрузки) — это и сбивало «фокус всегда на первой». Теперь работает
  как в штатном меню Omarchy: первый сэмпл наведения отбрасывается
  (`PointerMoveGate` из `qs.Ui`), выделение двигает только реальное движение
  мыши;
- `Dock.qml`: клон живёт в scoped-shell без `appLibrary` и без `shellConfig`,
  поэтому в манифесте добавлен kind `menu` (только с ним шелл выдаёт клону
  app library через прокси), а секцию `dock` из `~/.config/omarchy/shell.json`
  клон читает сам — `omarchy dock` и правки файла подхватываются на лету;
- журнал запусков: `~/.local/state/omarchy/app-launch-usage`, одна строка =
  одно нажатие. Удалить файл — счётчики обнулятся.

```bash
bash apps-by-usage/install.sh     # клон + патчи + kind menu + рестарт шелла
bash apps-by-usage/verify.sh -v   # проверка и текущий верх журнала
bash apps-by-usage/seed.sh        # стартовые счётчики, если журнал пуст
```

**Поднимается сама, без сервисов.** Ни демона, ни cron в этой части нет:
`quickshell` при каждом старте читает `~/.config/omarchy/shell.json`, где клон
стоит в `plugins[]`, а стоковый `omarchy.dock` — в `disabledPlugins[]`, и
поднимает `~/.config/omarchy/plugins/${USER}.dock` обычным плагином. Проверка
того же холодного старта, что при логине, — `omarchy restart shell`: после него
сетка открывается с сортировкой по частоте и с фокусом на первой плитке.
Единственное, что может «потерять» твик, — перезапись `shell.json`
(`omarchy refresh shell`, некоторые миграции `omarchy update`): каталог клона
остаётся на месте, а `install.sh` идемпотентно возвращает его в `plugins[]`
(`omarchy plugin enable`).

В `/usr/share/omarchy/` ничего не пишется: правка пакета была бы затёрта
обновлением. Откат к штатной сетке:

```bash
omarchy plugin remove ${USER}.dock
```

Ограничение: клон — это снимок дока на момент установки. Правки дока из
обновлений Omarchy в клон сами не попадают: после крупного обновления
посмотрите `bash apps-by-usage/install.sh` (он переклонирует при отсутствии
клона) и при необходимости обновите патчи из `apps-by-usage/*.patch`.

## 5. telegram-webview

Задача: мини-апки Telegram не открывались — окно умирало, а следом падала вся
телега; отдельно вебвью падало с SIGABRT, когда в мини-апке появлялся
звук или видео.

Причина в трёх слоях (рендерер), плюс отдельная причина (GStreamer), и лечится
она не в Telegram:

- мини-апки на Linux tdesktop рисует через WebKitGTK (`webkit2gtk-4.1`), а не
  через Qt WebEngine;
- на Wayland с проприетарным NVIDIA у WebKit падает DMA-BUF рендерер: GTK
  получает `Error 71 (Protocol error) dispatching to Wayland display`,
  Hyprland пишет `error in client communication`, а tdesktop следом падает в
  `QPainter::drawPixmap` (SIGSEGV в `libQt6Gui`);
- очевидный костыль `WEBKIT_DISABLE_DMABUF_RENDERER=1` краш убирает, но на
  WebKitGTK 2.54 ломает прозрачные окна: рисуются только области, которые
  перерисовались (наведение мышью), остальное остаётся прозрачным. Окно
  мини-апки у tdesktop как раз прозрачное и без рамки.

Вторая причина — отсутствие `gst-plugins-good`. `webkit2gtk-4.1` в Arch не
тянет его как зависимость, и в базовом наборе Omarchy пакета нет. Когда
мини-апка просит звук/видео, WebKit в
`MediaPlayerPrivateGStreamer::createAudioSink()` не находит `autoaudiosink` и
падает на `RELEASE_ASSERT(audioSink)`. В журнале перед `SIGABRT`:

```text
GStreamer element autoaudiosink not found. Please install it
WebKitWebProcess[PID]: invalid (NULL) pointer instance
WebKitWebProcess[PID]: g_signal_connect_data: assertion 'G_TYPE_CHECK_INSTANCE (instance)' failed
```

Это известная проблема WebKitGTK/Arch, а не Telegram:

- WebKit bug 226081 «WebProcess crashes when certain elements are missing» —
  <https://bugs.webkit.org/show_bug.cgi?id=226081>;
- инструкции Wails/Tauri для Linux: при `autoaudiosink not found` поставить
  `gst-plugins-good` — <https://v2.wails.io/docs/next/guides/linux/>;
- отчёты Arch/Omarchy с тем же `WebKitWebProcess` + `autoaudiosink`:
  <https://github.com/block/buzz/issues/5309> и
  <https://github.com/block/buzz/issues/2560>.

`autoaudiosink` поставляет `/usr/lib/gstreamer-1.0/libgstautodetect.so` из
`gst-plugins-good`.

Что делает эта часть: ставит `gst-plugins-good` (если его нет), DMA-BUF **не**
отключает (это и есть источник артефактов), а уводит EGL вебвью на Mesa (Intel
iGPU), где DMA-BUF работает. Ставятся два файла и пакет:

| Пакет / файл | Что задаёт |
|---|---|
| `gst-plugins-good` | `autoaudiosink` для WebKitGTK: без него `WebKitWebProcess` абортится на звуке/видео |
| `~/.config/systemd/user/dbus-:1.1-org.telegram.desktop@.service.d/telegram-webview.conf` | только юниту Telegram: `GDK_SCALE=1`, `__EGL_VENDOR_LIBRARY_FILENAMES=…/50_mesa.json`, снятие `WEBKIT_DISABLE_DMABUF_RENDERER` и `WEBKIT_DISABLE_COMPOSITING_MODE` |
| `~/.config/environment.d/90-webkit-dmabuf.conf` | всем прочим WebKitGTK-приложениям: `WEBKIT_DISABLE_DMABUF_RENDERER=1` (без неё они падают с тем же `Error 71`) |

```bash
bash telegram-webview/install.sh      # gst-plugins-good + оба файла + перезапуск Telegram
bash telegram-webview/verify.sh       # пакет/autoaudiosink, файлы, окружение живого клиента, краши
```

Проверять руками: открыть любую мини-апку (Zarub/Wallet) и поводить мышкой —
блоки не должны исчезать, фон не должен просвечивать.

Ограничения:

- Отдельное окно мини-апки — не баг, а поведение tdesktop 7.x на Linux: мини-апки
  идут через процесс `Telegram -webviewhelper` со своим GTK-окном, встроенного
  режима «внутри чата» на Linux нет.
- На WebKitGTK 2.54.x это обход, а не починка: при обновлении `webkit2gtk-4.1`
  перепроверьте `bash telegram-webview/verify.sh` и саму мини-апку. Если снова
  начнёт ломаться — откат на 2.52.6 из архива Arch:
  `https://archive.archlinux.org/packages/w/webkit2gtk-4.1/`.
- `GDK_SCALE=1` в drop-in ставится потому, что у GTK в сессии `GDK_SCALE=2`, и
  иначе окно мини-апки открывается вдвое крупнее.
- `--uninstall` не удаляет `gst-plugins-good`: это системная библиотека для всех
  WebKitGTK-приложений, а не файл твика.

## 6. voice-duck

Задача: пока идёт голосовая диктовка, видео в Chrome (YouTube/VK) должно стоять на
паузе, а после вставки текста — играть дальше.

Главная ловушка: «идёт запись» нельзя определить по микрофону. CLI Hermes держит
`InputStream` открытым между дублями, а любой захват (созвон, рекордер) тоже выглядит
как диктовка. Поэтому держатель объявляет себя сам: `flock(LOCK_SH)` на
`$XDG_RUNTIME_DIR/voice-duck.lock` на время диктовки — из STT-lease десктопа и из
push-to-talk в CLI (патчи Hermes `0009`/`0010` в `hermes-local-patches`). Демон каждые
120 мс пробует `LOCK_EX|LOCK_NB`; ядро снимает лок при смерти процесса, так что упавший
гейтвей не оставит видео на паузе.

superwhisper (opencode, T3, codex, любой терминал) читается из его control-сокета по
белому списку фаз: `cancelled` на этой сборке залипает, и проверка «фаза ≠ idle»
держала бы паузу вечно.

MPRIS трогается только у Chrome и только при `Playing`+`CanPause`; пауза подтверждается
повторным чтением статуса, запоминается `mpris:trackid`, и `Play` уходит лишь если тот
же трек всё ещё на паузе.

Переключатель — `voice.media_pause` в настройках Hermes (вкладка Voice), демон читает
`~/.hermes/config.yaml` сам, перезапуск не нужен.

```bash
bash voice-duck/install.sh      # или ./install.sh --with-voice-duck
voice-duck status
voice-duck hold 5               # пауза/резюм без микрофона
bash voice-duck/verify.sh
```

## 7. herdr-keys

Задача: горячие клавиши herdr должны быть на виду, а не только в `prefix+?`.

Почему это не настройка: правого сайдбара в TUI нет — позиция зашита в
`layout()` (`Rect::new(0, 0, sidebar_width, rows)`, панели начинаются с
`x = sidebar_width`), а оба запроса upstream закрыл как not planned (#5728 с
`ui.sidebar_position`, #6088 про панель агентов справа). Панели плагинов умеют
только overlay/popup/split/tab, постоянной колонки не дают. Поэтому карта — это
обычная панель в раскладке вкладки: справа от рабочей, тянется за разделитель и
живёт, пока вкладка открыта.

`herdr-keys` читает `~/.config/herdr/config.toml` (`[keys]` и `[[keys.command]]`),
поэтому карта не может разойтись с настоящими привязками: поменяли бинд — панель
перерисовалась. Секции: панели, copy mode, джойстик мыши, вкладки, воркспейсы,
агенты, плагины, плюс подсказки агентов и шелла в полной карте. В короткой карте
консоли остаются панели, copy mode с text-conv, джойстик, вкладки и плагины.

В секции «шелл / текст» (в короткой карте — строкой в «copy mode / текст») есть
text-conv: `Ctrl+F2` — раскладка слова, `Ctrl+F1` — регистр слова, `Ctrl+Shift+F4`
— раскладка выделения (если оно есть) или всего ввода в активной панели herdr
(`text-conv-pane` через `herdr api snapshot`; панель сама опознаётся: Hermes,
bash, Codex, OpenCode). В bash выделения нет (readline его не умеет): там ключ
конвертирует строку целиком, а слово под курсором — `Ctrl+F2`.

«Джойстик мыши» — это F13..F16, которые записаны в прошивку мыши Zelotes C-18
(`devices/zelotes-c18/`): вертикаль листает спейсы, горизонталь — вкладки. Строки строятся по тем же `previous/next_workspace` и
`previous/next_tab` из `config.toml`, поэтому убрали бинд — пропала и строка.

Обозначения — словами, без шифра: модификаторы и служебные клавиши через `+`
(`Ctrl+Space+V / Alt+Shift+Enter`), префикс herdr пишется целиком как
`Ctrl+Space` (у нас `ctrl+space`). Все комбинации действия показываются через
` / `, как в `prefix+?`: панель с одной комбинацией врала о второй. Стрелки
остаются глифами (`←→↑↓`).

```bash
bash herdr-keys/install.sh                 # бинарь + подсказка по config.toml
bash herdr-keys/install.sh --dock wB:p1    # сразу прицепить панель справа
herdr-keys --once                          # разовая печать в терминал (полная карта)
herdr-keys --short                         # только клавиши herdr и плагины (окно в консоли)
bash herdr-keys/verify.sh
```

Ещё в панели — базовые клавиши рабочих агентов, чтобы не держать их в голове:

| Агент | Что показано | Где полный список |
|---|---|---|
| `codex` | `Ctrl+C` прервать, `esc esc` история, `Ctrl+P/Ctrl+N` история ←→, `Ctrl+J` перенос, `/keymap` | `/keymap` в TUI |
| `hermes` | голос (`voice.record_key`, у нас `Ctrl+O`), `Ctrl+J` перенос, `esc esc` стереть ввод, `Ctrl+L` перерисовка, `Ctrl+C` прервать/выход | `/help` в Hermes |
| `opencode` | `Ctrl+X` лидер, `Ctrl+P` палитра, `Ctrl+O` сессии, `⇥` смена агента, `esc` прервать, `Ctrl+C` выход | `https://opencode.ai/docs/cli/keybinds/` |

Клавиша голоса Hermes не хардкодится: скрипт читает `voice.record_key` из
`~/.hermes/config.yaml`, поэтому панель не соврёт после смены настройки. Это
отобранные «базовые» клавиши, а не полные списки. Секция `herdr` тоже сжата до
частого — остальное по `prefix+?`. Если строк не хватает по высоте, панель
обрезает хвост и ставит `…`, а не ломает раскладку.

Строки для конфига — `herdr-keys/config.snippet.toml`: попап
`[[keys.command]] key = "prefix+alt+k"` (`type = "popup"`, `command = "herdr-keys
--once"`), `toggle_sidebar = "prefix+b"`, узкий сайдбар `sidebar_width = 22` с
`agent_panel_sort = "priority"` и строка агента `[[state_icon, agent, tab],
[terminal_title_stripped]]`. Вставлять их надо внутрь существующих `[keys]` и
`[ui]`: второй `[keys]` ниже в файле — duplicate key, herdr такой конфиг
отвергает.

### Клавиша консоли — штатная

`SUPER + ~` (он же `SUPER + grave`) не переопределяется: это стоковое
`Toggle Quake console` из `default/hypr/bindings/tiling.lua`, привязанное **по коду
клавиши** (`code:49`). Панели просто заранее лежат в `special:qconsole` (autostart
запускает `keys-window --start` и `herdr-keys-window --start`), поэтому консоль
открывается сразу с ними. Своя привязка на эту комбинацию не нужна: `rebind` по
`grave` стоковый бинд по `code:49` не снимает, и получается «открылась и тут же
закрылась». Клавиша карты herdr (`SUPER + ~`) — наоборот, привязана по `code:49`,
чтобы заменить стоковое «перенести окно в консоль».

### Карта окном в Quake-консоли (`keymap-window/`)

Панель внутри herdr не переживает `herdr server stop/start` (возвращается обычным
шеллом) и делит высоту с рабочей вкладкой. Поэтому основная карта живёт вне herdr:
вторым окном-шеллом в той же Quake-консоли, рядом со шпаргалкой Omarchy.

```bash
bash keymap-window/install.sh          # бинарь в ~/.local/bin/herdr-keys-window
./install.sh --with-keymap-window      # то же из корневого установщика
```

```lua
-- ~/.config/hypr/autostart.lua: окно стоит в консоли с логина, консоль скрыта
hl.exec_cmd("/home/proto/.local/bin/herdr-keys-window --start", { workspace = "special:qconsole silent" })

-- ~/.config/hypr/bindings.lua: SUPER + ~ (то есть SUPER+SHIFT+`)
-- Привязка идёт по коду клавиши: сток в 4.6 держит эту комбинацию как code:49,
-- а rebind по keysym (grave) стоковый бинд не снимает — тогда срабатывают оба
-- действия и консоль открывается и сразу закрывается.
o.rebind("SUPER + SHIFT + code:49", "Клавиши herdr в консоли", "/home/proto/.local/bin/herdr-keys-window")
```

`SUPER + ~` на этой клавише раньше держало стоковое «перенести окно в консоль» —
`o.rebind` его заменил, одно нажатие = одно действие. Повторное нажатие убирает
консоль, но только если фокус в окне карты; иначе фокусирует карту. В консоли два
окна (шпаргалка и карта) дают две колонки по 960×520 вместо одной панели 1040×520 —
полувысотная форма 2:1 бывает только у консоли с одним окном. Карта в окне идёт
в режиме `--short` (~25 строк): клавиши herdr и плагины, без подсказок агентов и
шелла — они в полной карте и в попапе.

Панель справа (запасной вариант, если карта нужна внутри herdr) ставится в три
команды (ratio — доля ПЕРВОЙ панели, 0.87 даёт правой около 32 колонок):

```bash
herdr pane split wB:p1 --direction right --ratio 0.87
herdr pane run wB:p7 'herdr-keys'
herdr pane rename wB:p7 keys
```

Перерисовка не оставляет следов: перед каждым кадром панель шлёт `ED 3`
(`\e[3J`), то есть стирает и прокрутку, а не только видимый экран, и берёт
блокировку на свой терминал — второй экземпляр в той же панели сразу выходит.
Без этих двух вещей повторный запуск выглядит как «дубли»: старые копии карты
уезжают в историю и стоят стопкой над новой.

Ограничения:

- панель внутри herdr после `herdr server stop`/`start` возвращается обычным
  шеллом — запустите в ней `herdr-keys` (основная карта теперь в консоли, `SUPER + ~`);
- `pane run` печатает строку команды уже после первой отрисовки, поэтому скрипт
  стирает её повторной отрисовкой через 0.4 с;
- `--current` в `herdr pane split` требует `HERDR_PANE_ID` из окружения панели, а
  из скрипта/крона его нет — передавайте id панели явно;
- карта показывает только то, что прописано в конфиге: незаданные действия с
  дефолтными биндами (`focus_agent` и т. п.) появятся, когда добавлены явно.

## 8. text-keys

Задача: в терминале должны работать привычные графические клавиши — прыжки по
словам, удаление слова, отмена, копирование строки.

Главное, что выяснено до правок: **вход в систему здесь bash, а не zsh**
(`SHELL=/usr/bin/bash`, `~/.zshrc` нет, zsh не установлен). Поэтому клавиши
сделаны для readline — общего слоя редактирования строки в bash. Влияют только
на командную строку: codex, opencode и hermes держат свои клавиши внутри себя и
ничего не теряют.

Что работает сейчас:

| Клавиша | Действие |
|---|---|
| `Ctrl+Left` / `Ctrl+Right` | слово назад / вперёд |
| `Ctrl+Backspace` | удалить слово назад (приходит как `^H`) |
| `Ctrl+Delete` | удалить слово вперёд (`\e[3;5~`; в herdr-панелях клавиша до readline не доходит) |
| `Ctrl+Z` | отмена (undo) |
| `Alt+Z` | приостановить оболочку (SIGTSTP) |
| `Alt+A` | вся строка → буфер обмена (`wl-copy`), строка остаётся |
| `Alt+C` | от курсора до конца строки → буфер |
| `Alt+X` | вся строка → буфер и очистка |
| `SUPER+SHIFT+Home` / `SUPER+SHIFT+End` | от начала строки до курсора / от курсора до конца → буфер (терминальная пара из `terminal-keys`, приходит как `\e[1;2H` / `\e[1;2F`) |

Почему `Ctrl+Z` пришлось освобождать: по умолчанию `^Z` до readline не доходит,
терминал сам шлёт SIGTSTP. Скрипт делает `stty susp undef`, поэтому приостановка
переехала на `Alt+Z` (шлёт сигнал всей группе процессов). Приложения, которые
приостанавливаются сами (vim — `^Z` в normal mode), не страдают; теряют только те,
что полагались на susp-символ драйвера.

**Привязки читаются при старте bash** и сами не перечитываются. Правка
`readline-keys.bash` не меняет уже открытые оболочки — в них нужен
`source ~/.config/text-keys/readline-keys.bash` (или новое окно). Это не баг
части: readline не перечитывает конфиг на лету. Симптом старой оболочки —
клавиша «мигает вьюпортом» (звонок на неизвестную последовательность) и ничего не
копирует.

Чего сделать нельзя (проверено, не догадки):

- **Выделение `Shift+←/→` в терминале.** В foot все `select-*` — это
  `[mouse-bindings]`, у клавиатуры нет начала выделения, поэтому Shift+стрелки в
  foot ничего не выделяют.
- **Выделение строки ввода с подсветкой.** readline умеет регион (`set-mark`), но
  эта сборка bash 5.3 его не перерисовывает: даже штатные `Ctrl+@` + `Ctrl+B` не
  выдают ни одного цветового кода. Поэтому в шпаргалке нет `Shift`-выделения, а
  вместо него — копирование строки/хвоста на `Alt+A` / `Alt+C`.
- **`Super+C` / `Super+V` в foot.ini.** `SUPER` уже занят Hyprland: Omarchy
  (`default/hypr/bindings/clipboard.lua`) на `SUPER+C` в терминале сам посылает
  `CTRL+SHIFT+C`, на `SUPER+V` — `CTRL+SHIFT+V`, и foot это уже принимает
  (`clipboard-copy` / `clipboard-paste`). Дублировать в `foot.ini` нечего, менять
  ничего не нужно.
- **`Ctrl+Delete` внутри herdr-панели.** `herdr pane send-keys` вообще не знает
  клавишу delete (`unsupported key`), поэтому проверить её через API нельзя; в
  голом foot биндинг отработает по стандартной последовательности.

```bash
bash text-keys/install.sh      # файл клавиш + подключение из ~/.bashrc
bash text-keys/install.sh --uninstall
bash text-keys/verify.sh       # биндинги + 9 тестов в pty
```

`install.sh` делает бэкап `~/.bashrc` рядом (`.bashrc.bak-<дата>`) и дописывает
блок с маркером `# text-keys: ...`, повторный запуск ничего не дублирует. Тесты
лежат в `text-keys/tests/readline-keys-test.py` — они поднимают настоящий bash в
pty и шлют те же последовательности, что приходят из foot/herdr.

## 9. bar-icons — значки приложений в баре

Плагин бара `lucasjr76.workspace-icons` рисует рядом с номером воркспейса значки
открытых приложений. Значок он ищет по **классу окна**: берёт `.desktop`, у
которого `StartupWMClass` равен классу (или чей id совпадает с классом), и
подставляет его `Icon=`. Не нашёл — рисует заглушку `application-x-executable`
(в текущей теме это ромб: синий у активного воркспейса, серый у неактивных).

Диагностика — `ws-icon-check` (ставится этой частью, лежит в `~/.local/bin`):

```bash
ws-icon-check              # по всем открытым окнам
ws-icon-check java-lang-Thread   # по одному классу
```

`OK` — всё сходится; `ICON` — запись есть, а иконки с таким именем в теме нет;
`CLASS` — `.desktop` с таким классом нет, в баре будет заглушка.

**Правило: чужой `.desktop` не править.** Соблазн — дописать `StartupWMClass=`
в `.desktop` самого приложения. Так делать нельзя: приложение может
перезаписывать этот файл **при каждом запуске** и возвращать туда свой класс, а
пакетный `.desktop` в `/usr/share/applications` перезапишет обновление пакета.
Именно на этом сгорел первый фикс INCY: класс окна у него `java-lang-Thread`
(XWayland-приложение на Java, AWT сам даёт такое имя), правка в `incy.desktop`
жила до следующего старта клиента, и после ребута значок снова становился
ромбом — со стороны это выглядело как «настройки сбились».

Проверка, кто перезаписывает файл, — по времени: `stat -c '%y %n' файл` рядом с
`ps -o lstart -p <pid>` приложения. Совпадает с моментом старта — файл
генерируется приложением.

Рецепт для нового приложения (подробно — `bar-icons/README.md`):

1. Взять настоящий класс окна: `hyprctl clients -j` → `class`.
2. Положить в `bar-icons/entries/` файл `<имя>.desktop` с `StartupWMClass=<класс>`,
   `Icon=<иконка из темы>`, `NoDisplay=true` (запись не появится в меню и её не
   увидит док, но Quickshell её индексирует и плагин находит по классу).
3. `bash bar-icons/install.sh` → `bash bar-icons/verify.sh` → `ws-icon-check <класс>`.
   Плагин следит за каталогом, значок перерисовывается сам; если нет —
   `omarchy restart shell`.
4. Убедиться глазами: `grim -o <монитор>` и кроп верхних 26 px.

Что уже есть в репозитории:

| Запись | Класс окна | Почему нужна |
|---|---|---|
| `incy-bar-icon.desktop` | `java-lang-Thread` | INCY перезаписывает свой `incy.desktop` при каждом запуске |
| `herdr.desktop` | `org.omarchy.herdr` | пакет `herdr` своего `.desktop` не ставит, а окно поднимает со своим app-id |

Окна спецворкспейсов (`org.omarchy.cheatsheet`, `org.omarchy.herdrkeys`,
`org.omarchy.agent`) записей не требуют: в баре показываются только обычные
воркспейсы, `ws-icon-check` печатает их как `CLASS` просто потому, что видит все
окна.

```bash
bash bar-icons/install.sh      # записи .desktop + ~/.local/bin/ws-icon-check
bash bar-icons/verify.sh
bash bar-icons/install.sh --uninstall
```

## 10. terminal-keys — клавиши терминала в любой раскладке

Терминал по умолчанию — Ghostty (`~/.config/ghostty/config`), herdr живёт в нём
как `ghostty --class=org.omarchy.herdr -e herdr`. При переходе с foot два твика
не перенеслись, и это читается как «слетели бинды»:

1. **Вставка.** Ghostty сверяет триггер `ctrl+shift+v` с символом, который даёт
   раскладка (в документации: «these are impacted by keyboard layouts»), а
   `KeyV` — с физической клавишей «regardless of the keyboard layout». В русской
   раскладке Ctrl+Shift+V — это «м» (U+041C = 1052), привязка промахивается, и
   herdr, у которого включён kitty keyboard protocol, получает `CSI 1052;5u` и
   печатает в панель `[1052;5u` вместо вставки. Поэтому в сниппете физические
   `ctrl+shift+KeyV` / `ctrl+shift+KeyC` — дублировать по кириллице не нужно.
2. **Shift+Home / Shift+End.** По умолчанию Ghostty на них листает вьюпорт
   (`scroll_to_top` / `scroll_to_bottom`) — отсюда «не работают». В сниппете они
   тянут выделение до начала/конца строки (`adjust_selection:beginning_of_line`
   / `end_of_line`), как Shift+стрелки: выделение не создаётся, а расширяется,
   поэтому сначала мышью выделяют кусок текста.
3. **Клавиша Menu** (префикс herdr). В foot это был `[text-bindings] \x00=Menu`;
   у Ghostty имя клавиши — `context_menu` (`menu`, `Menu`, `contextmenu`,
   `key_menu` дают `InvalidFormat`), действие — `text:\x00`, то есть NUL = тот
   же байт, что Ctrl+Space. Плюс блок в `~/.config/hypr/bindings.lua`, который на
   Menu включает английскую раскладку (`code:147` = evdev 139 `KEY_MENU` + 8,
   `non_consuming`): herdr сверяет префиксные комбинации с латинскими буквами.

```bash
terminal-keys/install.sh            # сниппет + строка подключения + блок Menu
bash terminal-keys/verify.sh        # файл, валидация, живой бинд
terminal-keys/install.sh --uninstall
```

**Скриншот из буфера.** Терминал вставляет только текст, поэтому `image/png`
без текстового типа не вставляется вообще. `clip-img` (ставится этой же частью в
`~/.local/bin`) сохраняет картинку в `~/Pictures/screens` и кладёт в буфер её
**путь** — дальше `Ctrl+Shift+V` печатает путь, который агент прочитает сам.
Omarchy рядом держит свои копии в `~/.local/state/omarchy/clipboard-images/`
(имя — sha256, 0600).

Живое окно Ghostty подхватывает клавиши после reload (`Ctrl+Shift+,`). Нажатие
автоматика проверить не может: и `wtype`, и `hl.dsp.send_key_state` на этой
машине отвечают успехом, но в окно ничего не доставляют (ни в foot, ни в
Ghostty), поэтому Ctrl+Shift+V в русской раскладке и клавишу Menu проверяет
человек.

## 11. agent-terminals — агенты не прячут терминалы

Агент по умолчанию уводит dev-сервер, watcher или длинный тест в фон: `&`,
`nohup`, detached `tmux` или фоновый shell харнесса. На этой машине всё
смотрится в herdr, поэтому такой запуск — «сделал и спрятал»: процесс жив, а
окна нет. Твик ставит общее правило в глобальные инструкции агентов и держит
его блоком между маркерами `<!-- agent-terminals:begin/end -->`, остальной текст
файлов не трогая:

| Файл | Кто читает |
|---|---|
| `~/.config/opencode/AGENTS.md` | opencode — глобальные инструкции для всех проектов |
| `~/.codex/AGENTS.md` | Codex — глобальные инструкции для всех проектов |
| `~/.hermes/SOUL.md` | Hermes — блок в конце SOUL.md |

Hermes **не** читает `~/.codex/AGENTS.md`: его `agent/AGENTS.md` прямо требует
не подмешивать `~/.codex/AGENTS.md` и `~/.claude/CLAUDE.md` извне рабочего
каталога, а глобальные правила у него — `SOUL.md` в `$HERMES_HOME`. Поэтому
правило дублируется в три файла, а не в один.

Что именно требует правило (источник — `agent-terminals/agent-workflow.md`,
по-английски, потому что это текст инструкции модели):

- серверу — своя вкладка herdr (`herdr tab create … --no-focus`, затем
  `herdr pane run`), короткой задаче — сплит в текущей; пользователю сообщается,
  где это живёт (метка вкладки, pane id, порт);
- никаких `&`, `nohup`, `setsid`, detached `tmux`/`screen` и фоновых shell'ов
  харнесса — herdr единственный мультиплексор;
- сначала проверяется порт (`ss -ltnp`): слушатель значит сервис уже поднят и
  его надо переиспользовать, а не запускать второй; чужой процесс не убивается
  без спроса.

```bash
agent-terminals/install.sh            # блок в три файла, бэкапы .bak-<дата>
bash agent-terminals/verify.sh        # блоки на месте и совпадают с источником
agent-terminals/install.sh --uninstall
```

Повторный запуск идемпотентен: блок перезаписывается, при отсутствии изменений
печатается «уже актуален». `--uninstall` удаляет только блок; файл, состоявший
из одного блока (как `AGENTS.md`, который ставит этот твик), удаляется целиком.

## 12. herdr-agent-detection — состояние агентов по экрану

Herdr не угадывает состояние агента по выводу: он применяет правила из манифеста
detection. Remote-манифест для `hermes` (`~/.local/state/herdr/agent-detection/remote/hermes.toml`)
читает OSC-заголовок окна: `⏳` — работает, `✓` — простой, `⚠` — ждёт ответа. Hermes CLI
этот заголовок не ставит, в панели остаётся `proto@host:~`, поэтому ни одно правило не
срабатывало и herdr отвечал fallback `default_known_agent_idle_fallback` — «простой» у
агента, который в этот момент печатал ответ. Виджет `proto.herdr-agents` пересказывал это
честно, и лампа врала не сама.

```
herdr agent explain wC:p9
state: idle
rule: none
fallback_reason: default_known_agent_idle_fallback
```

Твик ставит локальный манифест `~/.config/herdr/agent-detection/hermes.toml`: копия
remote-правил плюс правила по нижним строкам экрана TUI.

| Правило | Состояние | Что узнаёт |
|---|---|---|
| `cli_busy_composer` | working | плейсхолдер занятого композера: `type to redirect this turn` (и русский вариант) |
| `cli_tool_spinner` | working | строка инструмента со спиннером: `── ⠹ 🐍 …` — остаётся, даже когда в композер уже набирают текст |
| `cli_retry_notice` | working | ожидание провайдера: `press Esc to stop`, `retrying automatically` |
| `cli_approval_panel` | blocked | панель одобрения: `Approve Once` + `Always Approve` (или `Одобрить один раз` + `Одобрять всегда`) |
| `cli_slash_confirm` | blocked | подтверждение слеш-команды: `type 1/2/3` + `Enter to confirm` |

```bash
herdr-agent-detection/install.sh          # манифест + reload-agent-manifests в живом сервере
herdr-agent-detection/install.sh --check  # сверка: наша база против remote-манифеста upstream
bash herdr-agent-detection/verify.sh      # установлен? local override? ход виден как working?
herdr-agent-detection/install.sh --uninstall
```

Проверка идёт по факту, а не по наличию файла: `verify.sh` берёт живые панели Hermes,
смотрит их экран (`herdr agent read <pane> --source detection`) и требует, чтобы там, где
идёт ход, `herdr agent explain` отвечал `working` или `blocked`.

**После обновления правил detection.** Локальный файл перекрывает remote навсегда
(`local_override_shadowing_remote: true`), новая версия upstream сама не приедет.
`install.sh --check` печатает версию базы (`# base_version` в манифесте) и правила,
которых у нас нет; их переносят в `herdr-agent-detection/hermes.toml`, поднимают
`# base_version`, затем `install.sh` и `verify.sh`.

## 13. folio-copy-path — «Копировать путь» в колонке деталей Files

Колонка деталей Files (Folio) в режиме колонок показывает даты, права, «Открывать
с помощью» и одну кнопку внизу — «Открыть с помощью …». Пункт «Копировать путь» в
контекстном меню (`Ctrl+Shift+C`) был единственным способом забрать путь, и он
спрятан в меню.

Твик ставит кнопку **«Копировать путь»** прямо над зелёной кнопкой: путь
выбранного файла уходит в буфер, в строке состояния появляется «Путь скопирован.».

Плагином это не сделать: колонка деталей принимает от плагинов только строки
«подпись — значение», и только ниже своих. Кнопка над «Открыть с помощью» — своя,
`openButton` в `src/PreviewPane.qml`, а QML Folio компилируется в бинарник — нужна
сборка.

```bash
folio-copy-path/install.sh            # клон тега = версия pacman, патч, сборка, /usr/bin/folio
folio-copy-path/install.sh --dry-run  # показать шаги
bash folio-copy-path/verify.sh        # в /usr/bin/folio наша сборка?
folio-copy-path/install.sh --uninstall  # вернуть пакетный Files из кэша pacman
```

Клон и сборка — `~/.cache/folio-copy-path/folio-<версия>`, около 2,5 минут;
пакетный `/usr/bin/folio` заменяется целиком, поэтому кнопка есть и в обычных
окнах, и в диалогах открытия (их запускает тот же бинарник).

**После обновления пакета folio** кнопка исчезнет: `pacman` вернёт свой бинарник
(это безопасно — устаревшая сборка не затеняет свежую). Запустить
`install.sh` снова; если upstream переделает `PreviewPane.qml`, скрипт
остановится с сообщением, что патч не ложится. `verify.sh` отдельно
предупреждает, что живой процесс `folio --file-manager-service` ещё держит
старый бинарник, — его окна без кнопки до перезапуска
(`pkill -f "folio --file-manager-service"; folio ~`).

Снимок того, что должно быть видно — `folio-copy-path/panel.png` в репозитории.

## После обновления Omarchy

Порядок один и тот же для любого обновления — сначала проверка, потом починка:

```bash
export HYPRLAND_INSTANCE_SIGNATURE=$(ls /run/user/1000/hypr | head -1) WAYLAND_DISPLAY=wayland-1
bash verify.sh                        # все части: что живо после обновления
bash apps-by-usage/stock-drift.sh check   # менялся ли стоковый док под клоном
ws-icon-check                         # значки в баре: нет ли снова заглушек
```

`verify.sh` без сеансового окружения валит `lang-auto` и `switcher` — это не поломка
твиков, а отсутствие `hyprctl`. Если `stock-drift.sh check` говорит, что сток изменился,
клон надо переносить, а не патчить поверх: скопировать новый стоковый док, заново
наложить твик, перегенерировать `AppGrid.patch`/`Dock.patch` и только потом
`bash apps-by-usage/verify.sh`. Опорный слепок после удачного переноса обновляется
`stock-drift.sh save`, раньше — нельзя.

Отдельно стоит проверить конфликты биндов: после обновления сток добавляет новые
привязки, и они могут лечь на твои. Команда, которая их находит:

```bash
hyprctl binds | python3 -c 'import sys,re,collections
rows=[]
for b in sys.stdin.read().split("\n\n"):
    m=re.search(r"(?m)^\s*modmask: (\d+)",b); k=re.search(r"(?m)^\s*key: (.+)$",b)
    d=re.search(r"(?m)^\s*description: (.*)$",b); fl=re.search(r"(?m)^\s*flags: (.*)$",b)
    if m and k: rows.append((int(m[1]),k[1].strip().upper(),"release" in (fl[1] if fl else ""),d[1] if d else ""))
c=collections.Counter((r[0],r[1],r[2]) for r in rows)
[print(f"modmask={m} key={k} {\"release\" if r else \"press\"}: " + " | ".join(x[3] for x in rows if (x[0],x[1],x[2])==(m,k,r))) for (m,k,r),v in c.items() if v>1]'
```

Разбор на 4.6: `CTRL+SPACE` — намеренный (наш бинд `non_consuming`, сток получает клавишу
тоже); пары `ALT+TAB` / `ALT+SHIFT+TAB` — дубли самого стока; `SUPER+SHIFT+M` —
стоковая «Музыка» (`regions/global.lua`) против нашего `obs-memory`, тут нужен выбор
владельца клавиши.

Что 4.6 заменил и как это легло на твики (подробный разбор — `notes/omarchy-4.6-review.md`):

| Замена в 4.6 | Состояние твиков |
|---|---|
| Nautilus → Folio («Files»), диалоги открытия/сохранения | правок под Nautilus не было; ассоциации `inode/directory` → `folio.desktop` |
| Evince → Papers | `application/pdf` и `epub+zip` переставлены на `org.gnome.Papers.desktop` (были в Chrome) |
| imv/mpv → Omaview | `image/*` и `video/*` → `omaview.desktop`; voice-duck по-прежнему паузит только Chrome, это осознанно |
| док получил новые раскладку/видимость | `apps-by-usage` перенесён на сток 4.6 целиком, твик сортировки и `PointerMoveGate` сохранены |
| `qtengine` вместо GTK-platform-theme для Qt | на Telegram это не влияет: там свой WebKitGTK-фикс (`telegram-webview`) |
| расширения Chrome ставятся политикой | старые `--load-extension` не возвращаем; voice-duck работает через MPRIS |
| масштаб мониторов переехал в панель и `~/.local/state/omarchy/monitors` | `monitors.lua` после миграции — стоковый шаблон, свой масштаб 1.25 живёт в состоянии панели |
| масштаб панели: стоковая `omarchy display text size` пишет тот же `[font] base-size` | наш `omarchy-bar-scale` (сейчас 150%) и стоковый размер текста — один ключ, побеждает последний записавший |

## Скриншот-проверка (что должно быть видно)

Это текстовые «скриншоты»: команда и ожидаемая картинка. Реальные снимки
экрана можно сделать в любой момент, они не нужны для работы.

**Снимок 1 — терминал на английском.** Откройте новый терминал (`SUPER+Return`)
и выполните:

```bash
hyprctl -j devices | grep -m1 active_keymap
```

Ожидается `"active_keymap": "English (US)"`. В меню Omarchy (`SUPER`) ввод
тоже должен идти латиницей.

**Снимок 2 — журнал lang-auto.** В терминале:

```bash
journalctl --user -u lang-auto.service -n 5 --no-pager
```

Ожидается строка вида `переключил на us` или
`раскладка уже us` и отсутствие повторяющихся ошибок `hyprctl` на каждое окно.

**Снимок 3 — хоткеи text-conv.** Выполните `bash switcher/verify.sh`.
Затем выделите слово в поле ввода. `Shift+Pause` меняет раскладку,
`Ctrl+Pause` инвертирует регистр. В Chrome при этом не открывается DevTools.

**Снимок 4 — сетка «Приложений».** `SUPER+SPACE` → «Приложения». Карточка
открывается в левом верхнем углу экрана, верхние плитки — те, что чаще всего
запускались из этой сетки, курсор стоит на первой (в углу).
`bash apps-by-usage/verify.sh -v` показывает те же счётчики в терминале.

**Снимок 5 — устройства и права.** Выполните:

```bash
bash devices/verify.sh --live
getfacl -p /dev/hidraw0
```

Ожидается `devices: OK` и ACL-строка `user:proto:rw-` (ваш пользователь)
на hidraw-узлах. Если ACL нет — правило udev не установлено или устройство
не переподключено.

**Снимок 6 — карта клавиш в консоли.** `SUPER + ~`. Ожидается половина экрана
(960×520) с заголовком «клавиши herdr префикс Ctrl+Space», секциями панели /
вкладки / воркспейсы / агенты / плагины и подписью `вся справка Ctrl+Space+?
закрыть Ctrl+Space+X` внизу — без `…`, то есть карта влезает целиком.
Слева в консоли — шпаргалка Omarchy. Полная карта (с codex / hermes / opencode и
шеллом) — попап `prefix+alt+k`. `bash herdr-keys/verify.sh` печатает то же самое
в терминал и проверяет обе ширины (64 знака) и обе высоты (60 и 26 строк).

**Снимок 7 — клавиши строки в bash.** Новый терминал, наберите
`echo hello world`, затем `Ctrl+Backspace` — слово исчезает; `Ctrl+Z` возвращает
его. `Alt+A` кладёт всю строку в буфер (`wl-paste` показывает её), `Alt+X`
вырезает строку целиком. `bash text-keys/verify.sh` печатает те же проверки.

**Снимок 8 — значки приложений в баре.** Открыть INCY и herdr (или любой
терминал herdr). Слева в баре рядом с номером воркспейса должны быть их значки,
а не ромбы-заглушки. Текстом то же печатает `ws-icon-check`: у строк этих окон
должно быть `OK`, а не `CLASS`.

**Снимок 9 — кнопка в Files.** Откройте Files (`SUPER+E` или из меню), включите
колонки (`Ctrl+1`), выберите файл. В колонке деталей над зелёной кнопкой
«Открыть с помощью …» должна быть тёмная кнопка «Копировать путь». Нажатие —
путь в буфере (`wl-paste` печатает его) и «Путь скопирован.» в строке состояния.
Тот же кадр лежит в репозитории: `folio-copy-path/panel.png`.

## Ограничения

- `lang-auto` не переключает раскладку для уже открытых окон: он реагирует
  только на события `openwindow`/`openlayer`. `--once` проверяет окружение
  (сокет, `hyprctl`, раскладки), а не текущий фокус.
- Слой с `omarchy` в имени — это не только меню, но и bar/dock/notifications.
  Так требует SPEC; на практике раскладка может переключиться и при открытии
  такого слоя.
- После префикса herdr раскладка остаётся английской: сигнала «prefix mode
  закончился» на Linux нет, обратное переключение — своей клавишей (у herdr
  восстановление есть только в macOS-хуке).
- DPI, подсветка и макросы Zelotes/DEXP на уровне прошивки не настраиваются
  из Linux: вендорные протоколы не документированы, libratbag эту мышь не
  поддерживает.
- У DEXP второй HID-интерфейс (consumer/vendor) может не подняться вовсе
  (`usbhid` -110/-71): клавиатура работает, вендорный канал/RGB недоступен,
  отдельного hidraw для него нет.
- `devices/zelotes-c18` — единственная часть, которой нужны сеть и компилятор:
  `--with-zelotes-c18` клонирует upstream, накладывает патч и собирает `c18ctl`.
  Запись в мышь установщик не делает — это отдельный `sudo`-шаг с dry-run.
- `apps-by-usage` считает только запуски из сетки «Приложения». Запуск с дока,
  из меню поиском или из терминала счётчик не увеличивает — так и задумано:
  сортировка отражает привычки именно в этом меню.
- Клон дока — снимок на момент установки: обновления Omarchy в него не
  приезжают, пока патчи не обновлены вручную.
- Карта клавиш herdr — это панель внутри вкладки, а не сайдбар: место она
  занимает в раскладке и стоит 30–32 колонки рабочей ширины. Настоящий правый
  сайдбар в TUI — только форк herdr с пересборкой (нужны rustup и zig 0.16),
  поэтому её не делаем.
- `text-keys` работает только в bash. Если появится zsh, нужен отдельный блок
  ZLE — там регион подсвечивается, и `Shift+←/→` можно сделать по-настоящему.
- `stty susp undef` в `text-keys` действует на терминал целиком: программы,
  которые полагались на susp-символ драйвера, больше не встают по `^Z`.
- `herdr-agent-detection` — локальный оверрайд: он перекрывает remote-манифест
  навсегда (`local_override_shadowing_remote`), новая версия правил upstream сама
  не приедет. После обновлений herdr запускайте `install.sh --check`: он печатает
  версию базы и правила, которых у нас нет, а сводить их надо руками.
- Правила читают текст TUI, а не заголовок окна: смена формулировок в Hermes
  (или переход CLI на другой язык) ломает распознавание, и панель снова покажет
  «простой». Симптом — `herdr agent explain <pane>` с `rule: none` во время хода.
  Состояние `done` для Hermes-панелей не выставляется: ход заканчивается в `idle`.
- Правила покрывают CLI-панели Hermes. Окно `herdr-app` (`hc`) статусы не отдаёт
  вовсе, а панели opencode/Codex в herdr считаются их собственными манифестами.

## Удаление

```bash
./install.sh --uninstall
./install.sh --uninstall --with-apps              # плюс вернуть штатный док
./install.sh --uninstall --with-telegram          # плюс убрать фикс мини-апок
./install.sh --uninstall --with-herdr-keys        # плюс убрать карту клавиш
./install.sh --uninstall --with-herdr-detection   # плюс вернуть remote-правила detection
./install.sh --uninstall --with-text-keys        # плюс вернуть ~/.bashrc как было
./install.sh --uninstall --with-terminal-keys    # плюс убрать сниппет и блоки клавиш терминала
./install.sh --uninstall --with-agent-terminals   # плюс убрать блок правила у агентов
./install.sh --uninstall --with-bar-icons        # плюс убрать записи значков бара
./install.sh --uninstall --with-folio            # плюс вернуть пакетный Files
./install.sh --uninstall --with-udev --with-zelotes-c18  # плюс системные файлы и c18ctl
```

`--uninstall` без флагов удаляет только `lang-auto`, user unit и
`~/.config/hypr/bindings.snippet.lua`. Ваш `bindings.lua` он не трогает.
`--with-herdr-keys` удаляет `~/.local/bin/herdr-keys`; строки в
`~/.config/herdr/config.toml` остаются — их нужно убрать руками, а висящую
панель закрыть через `herdr pane close <PANE_ID>`.
`--with-text-keys` убирает блок подключения из `~/.bashrc` (бэкап остаётся
рядом) и сам файл клавиш. `--with-terminal-keys` снимает блок подключения из
`~/.config/ghostty/config`, блок Menu из `~/.config/hypr/bindings.lua` и
`~/.config/ghostty/conf.d/terminal-keys.conf`; бэкапы `config.bak-*` остаются. `--with-bar-icons` удаляет только свои записи
`*.desktop` из `~/.local/share/applications` и `ws-icon-check`; чужие `.desktop`
не трогает.
