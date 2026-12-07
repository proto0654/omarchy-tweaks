# bar-icons — значки приложений в баре

Плагин `lucasjr76.workspace-icons` (левая секция бара) рисует рядом с номером
воркспейса значки открытых приложений. Значок он ищет так: берёт **класс окна**
из Hyprland, находит `.desktop`, у которого `StartupWMClass` равен этому классу
(или чей id совпадает с классом), и берёт из него `Icon=`. Ничего не нашлось —
рисуется заглушка `application-x-executable` (в этой теме — ромб: синий у
активного воркспейса, серый у остальных).

Эта часть ставит «свои» записи `.desktop` там, где такого совпадения нет, и
скрипт `ws-icon-check` для диагностики.

## Как понять, что сломалось

```bash
ws-icon-check              # по всем открытым окнам
ws-icon-check herdr        # по одному классу
```

- `OK` — класс → `.desktop` → иконка, всё сходится.
- `ICON` — запись есть, а иконки с таким именем нет в теме (ошибка в `Icon=`).
- `CLASS` — `.desktop` с таким классом нет: в баре будет заглушка.

## Правило: чужой `.desktop` не править

Соблазн — дописать `StartupWMClass=` в `.desktop` самого приложения. Так
делать нельзя по двум причинам:

1. **Приложение перезаписывает свой файл при каждом запуске.** INCY пишет
   `~/.local/share/applications/incy.desktop` через секунду после старта и
   возвращает туда `StartupWMClass=incy`, хотя класс окна — `java-lang-Thread`
   (XWayland-приложение на Java, AWT сам даёт такое имя). Правка живёт до
   следующего запуска, а после ребута значок снова ромб — выглядит как «настройки
   сбились».
2. Пакетный `.desktop` в `/usr/share/applications` перезапишет обновление
   пакета.

Проверка, кто виноват, — по времени: `stat -c '%y %n' файл` рядом с
`ps -o lstart -p <pid>` приложения. Если mtime файла = момент старта, файл
генерируется приложением.

## Рецепт для нового приложения

1. Взять настоящий класс окна:

   ```bash
   hyprctl clients -j | python3 -c 'import json,sys
for c in json.load(sys.stdin): print((c.get("workspace") or {}).get("name"), c["class"], "|", c["title"][:40])'
   ```

2. Положить в `bar-icons/entries/` файл `<что-угодно>.desktop`:

   ```ini
   [Desktop Entry]
   Type=Application
   Name=INCY (icon)
   Exec="/opt/incy/bin/incy" %u
   Icon=incy
   Terminal=false
   NoDisplay=true
   StartupWMClass=java-lang-Thread
   ```

   - `NoDisplay=true` — запись не появится в меню приложений и её не увидит
     док, но Quickshell её индексирует, и плагин находит её по классу.
   - `Icon=` — имя иконки из темы (`fc-list`, `find /usr/share/icons -name
     'имя.*'`); можно и полный путь.

3. Поставить и проверить:

   ```bash
   bash bar-icons/install.sh
   bash bar-icons/verify.sh
   ws-icon-check <класс>
   ```

   Плагин следит за каталогом `.desktop`, значок перерисовывается сам; если
   нет — `omarchy restart shell`.

4. Убедиться глазами: `grim -o <монитор>` и кроп верхней полосы (26 px).

## Что уже есть

| Запись | Класс окна | Почему |
|---|---|---|
| `incy-bar-icon.desktop` | `java-lang-Thread` | INCY перезаписывает свой `incy.desktop` при каждом запуске |
| `herdr.desktop` | `org.omarchy.herdr` | пакет `herdr` своего `.desktop` не ставит, а окно поднимает со своим app-id |

Окна спецворкспейсов (`org.omarchy.cheatsheet`, `org.omarchy.herdrkeys`,
`org.omarchy.agent`) записей не требуют: в баре показываются только обычные
воркспейсы, `ws-icon-check` печатает их как `CLASS` просто потому, что видит
все окна.

## Удаление

```bash
bash bar-icons/install.sh --uninstall
```
