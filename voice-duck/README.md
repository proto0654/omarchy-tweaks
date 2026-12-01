# voice-duck — пауза видео во время диктовки

Ставит на паузу видео в Chrome (YouTube, VK), пока идёт голосовой ввод, и снимает паузу, когда
текст уже вставлен. Работает для диктовки в Hermes (десктоп и CLI `Ctrl+O`) и для superwhisper
(глобальные хоткеи) в любом окне — opencode, T3, codex, foot.

## Как устроено

```
producers ──► общий flock на $XDG_RUNTIME_DIR/voice-duck.lock ──► voice-duck (systemd --user)
                                                                        │
                                                    busctl Pause/Play ──┴──► MPRIS в Chrome
```

* **Держатель** — `flock(LOCK_SH)` на `$XDG_RUNTIME_DIR/voice-duck.lock`, взят на время одной
  диктовки. Демон каждые 120 мс пробует `LOCK_EX|LOCK_NB`: не получилось — идёт запись. Ядро
  снимает лок при смерти процесса, поэтому упавший гейтвей или CLI не оставит видео на паузе.
  Держатели: STT-lease десктопа и push-to-talk в CLI — оба в `~/.hermes/hermes-agent`
  (`tools/voice_duck_hold.py`, патчи Hermes `0009`/`0010`). Путь файла — весь контракт.
* **superwhisper** читается из его control-сокета `$XDG_RUNTIME_DIR/superwhisper/control.sock`
  (без запуска процесса). Считаются только фазы диктовки: `recording, stopping, transcribing,
  vocabulary, cleaning, delivering`; `warming` продлевает удержание, но не начинает его, а
  `cancelled`/`failed` на этой сборке залипают, поэтому «всё, что не idle» использовать нельзя.
* **MPRIS**: только `org.mpris.MediaPlayer2.chromium.instance*` и только при `Playing` + `CanPause`.
  Пауза подтверждается повторным чтением `PlaybackStatus`; запоминается `mpris:trackid`, и `Play`
  отправляется только если тот же трек на месте и всё ещё на паузе. Видео, которое ты поставил на
  паузу сам, после диктовки не поедет.

## Установка

```bash
./install.sh                      # отсюда
bash ~/projects/omarchy-tweaks/install.sh --with-voice-duck   # или из корня репозитория
```

## Переключатель

`voice.media_pause` — вкладка **Voice** в настройках Hermes, «Пауза видео во время диктовки».
Демон сам читает `~/.hermes/config.yaml`, так что переключение срабатывает на следующем тике —
без `systemctl` и перезапусков:

```bash
hermes config set voice.media_pause false    # или галкой в настройках
voice-duck status                            # {"held": false, "enabled": false, ...}
```

Нет ключа — значит включено. Выключение снимает уже стоящую паузу.

## Команды

```bash
voice-duck status        # {"held": false, "enabled": true, "phase": "idle", "player": "org.mpris...instance5726"}
voice-duck hold 5        # подержать лок 5 секунд — проверка паузы без микрофона
journalctl --user -u voice-duck -f
./install.sh --uninstall # снять юнит и бинарь
```

## Тесты

```bash
/usr/bin/python3 -m unittest discover -s tests -v    # 19 тестов, pytest не нужен
```

## Ограничения

- Только Chrome. Другие плееры (mpv, музыкальные приложения) намеренно не трогаются: их нет в
  запросе, и мы бы воевали с ручным управлением.
- VK зависит от того, публикует ли Chrome MPRIS-сессию для VK-плеера; YouTube подтверждён.
- Долгая непрерывная голосовая беседа держит лок на всю беседу — видео стоит и между репликами,
  это и есть «во время голосового ввода».
- `VOICE_DUCK_MAX_HOLD` (по умолчанию 600 с) снимает паузу, если какой-то держатель протёк.
