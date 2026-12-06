# Omarchy 4.6 and local tweaks

This is a read-only assessment. No tweak or live configuration has been changed. Paths beginning `~` refer to this user's home. Run the commands from `~/Work/omarchy-tweaks`; the reviewed copy is `ref/tweaks`. For live Hyprland checks first run:

```bash
export HYPRLAND_INSTANCE_SIGNATURE=$(ls /run/user/1000/hypr | head -1) WAYLAND_DISPLAY=wayland-1
```

The supplied session-less verification log is not evidence that session-dependent tweaks are broken. The supplied ground truth says the other module verifiers pass in the session, and the switcher verifier has already been corrected. The commands below are reproducible checks, not a claim that I ran them here. Checks that only establish configuration cannot prove interactive behavior.

## 1. Verdict table

“Surface” includes the user override and its stock dependency, not an assertion that the package file is edited. Migration titles in quotes are from `ref/migrations-46.txt`. A verifier can pass while functionality has changed outside its assertions.

| Module | Surfaces and 4.6 evidence | Verdict | One check on this machine |
|---|---|---|---|
| `apps-by-usage` | Clone `~/.config/omarchy/plugins/proto.dock/{AppGrid.qml,Dock.qml,manifest.json}` and `~/.config/omarchy/shell.json`; stock source `/usr/share/omarchy/shell/plugins/dock/` and `/usr/share/omarchy/config/omarchy/shell.json`. Dock changed: “Move the dock to the right when the bar is at the bottom” and “Hide the dock until the pointer reaches its edge, unless workspaces float by default”. The supplied ground truth says the 4.6 clone and both patches have already been ported and verify 10/10. | still fine | `bash apps-by-usage/verify.sh -v` |
| `devices` | `/etc/udev/rules.d/99-input-kit.rules`, `/etc/keyd/zelotes-c18.conf`; device/kernel interfaces, not an Omarchy application replacement. No matching 4.6 migration for these device IDs identified. | still fine | `bash devices/verify.sh --live` |
| `herdr-keys` | `~/.local/bin/herdr-keys`, `~/.config/herdr/config.toml`; depends on Herdr config/CLI. “Give the Herdr desktop app the same keybindings as the terminal herdr” changes desktop defaults, not this generated map. | still fine | `bash herdr-keys/verify.sh` |
| `keymap-window` | `~/.local/bin/herdr-keys-window`, `~/.config/hypr/{autostart.lua,bindings.lua}`; Hyprland and Herdr, not a replaced app. The 4.6 Herdr keybindings migration does not replace this separate window. There is no module verifier; Herdr's check only warns if the window is absent. | verifier stale | `bash herdr-keys/verify.sh` |
| `lang-auto` | `~/.local/bin/lang-auto`, `~/.config/systemd/user/lang-auto.service`, `~/.config/hypr/bindings.lua`; Hyprland socket and `hyprctl`, plus menu layer names. No listed replacement of these interfaces; menu matching remains a runtime dependency. | still fine | `bash lang-auto/verify.sh` |
| `scrolling` | `~/.config/hypr/{bindings.lua,looknfeel.lua}`; Hyprland `hl.config` and scrolling layout. No matching migration; no dedicated verifier or root check exists. | verifier stale | `hyprctl -j configerrors && hyprctl binds | rg -A 8 'SUPER.*ALT.*(W|V)'` |
| `switcher` | `~/.config/hypr/bindings.lua`, `~/.local/bin/text-conv`; stock binding framework `/usr/share/omarchy/default/hypr/`. Hyprland 0.56 changed `hyprctl binds` representation; the supplied corrected verifier reads `flags: release`. | still fine | `bash switcher/verify.sh` |
| `telegram-webview` | `~/.config/environment.d/90-webkit-dmabuf.conf`, `~/.config/systemd/user/dbus-:1.1-org.telegram.desktop@.service.d/telegram-webview.conf`; `/usr/share/glvnd/egl_vendor.d/50_mesa.json`. “Theme Qt apps through qtengine instead of the GTK platform theme” does not replace Telegram's WebKitGTK renderer workaround. | still fine | `bash telegram-webview/verify.sh` |
| `text-keys` | `~/.config/text-keys/readline-keys.bash`, `~/.bashrc`; Bash/Readline, not one of the replaced programs. No matching migration identified. | still fine | `bash text-keys/verify.sh` |
| `voice-duck` | `~/.local/bin/voice-duck`, `~/.config/systemd/user/voice-duck.service`, `~/.hermes/config.yaml`, Hermes `~/.hermes/hermes-agent/tools/voice_duck_hold.py`; Chrome MPRIS and Superwhisper. “Replace imv and mpv with Omaview” does not replace the Chrome target: the code explicitly filters `org.mpris.MediaPlayer2.chromium.instance`. | still fine | `bash voice-duck/verify.sh` |

`keymap-window` and `scrolling` are classified as **verifier stale** because coverage is missing, not because a functional failure is established. [unverified] Confirm the actual window with `hyprctl clients -j | jq '.[] | select(.class == "org.omarchy.herdrkeys")'` after opening the Quake console; test both scrolling bindings in a workspace using the scrolling layout. The latter command in the table shows bindings and config errors, not their effects.

## 2. Port plans

There are **no `needs port` rows on the evidence supplied**. The requested 4.6 dock port is already done; re-porting it would risk losing the new dock behavior. None of the ten modules claims a Nautilus, Evince, imv, mpv, Yaru or GTK-Qt-platform customization to transfer. In particular, Chrome-only voice ducking should not be silently broadened to all media players. A user's undocumented application-specific customization could exist outside this repository; [unverified] inspect `rg -ni 'nautilus|evince|imv|mpv|yaru' ~/.config --glob '!*.bak*'` and compare the results with actual active settings before deciding on a port.

The missing verification is worth fixing in the real tweaks repository, but is not an app port:

- `verify.sh`: after `run_part switcher`, add a scrolling check and a keymap-window check **only after creating those module verifiers**. For example, before `run_part switcher`; after `run_part switcher` followed by `run_part scrolling` and `run_part keymap-window`. The scrolling verifier should check the live two bindings and configured width, and report interactive layout behavior as a manual check. The window verifier should distinguish “not open” from a broken configuration, since this window need not always be running.
- `switcher/verify.sh`: the supplied copy already has the before/after fix: header-only `'r' in flags[1]` → `'r' in flags[1] or re.search(r'(?m)^\s*flags:.*\brelease\b', entry) is not None`. Preserve it in the real repository and verify in the session; no further port is required.

## 3. Seamless-update procedure

1. Before updating, keep a backup of `~/.config/omarchy/shell.json`, `shell.toml`, `~/.config/hypr/`, the dock clone and the tweaks repository. Record the stock dock baseline as below **while it is the stock version from which the current port was made**. If the baseline was not recorded before an update, do not call the current version the old baseline; review the port against current stock first.
2. Run `omarchy update` normally. Read migrations and check `hyprctl -j configerrors`, the shell configuration and the drift check **before** re-applying anything. Check the actual session environment above. An update can intentionally change defaults, so review changed stock files and migrations rather than overwriting them with old copies.
3. If stock dock changed, compare the whole new `/usr/share/omarchy/shell/plugins/dock/` to the saved stock baseline, then rebase the two patches and manifest changes onto a fresh stock clone in a temporary directory. Preserve all new stock files, dock placement/visibility, `PointerMoveGate`, launch counting, configuration readers and `kinds: [menu, service]`. Test both patches with `patch --dry-run` against fresh stock, inspect the result, back up the existing clone, then replace it and check shell enablement. Do not blindly run the existing apps installer: it skips an existing clone on marker strings and can report success on stale code. Patch application alone also does not prove semantic compatibility.
4. Check each surviving user configuration first. Reapply only missing entries: `lang-auto` and the non-consuming Herdr prefix bind; scrolling and switcher snippets manually; `herdr-keys` before `keymap-window`; then Telegram, voice-duck and text-keys if missing. The root installer installs only `lang-auto` by default, flags select the others, and it merely copies the switcher snippet; scrolling is manual. Do not reinstall udev/keyd unless their files actually need restoration. Review installer output and backups before applying it.
5. Reload Hyprland and check `hyprctl -j configerrors`; restart shell if required; run `bash verify.sh` and separately inspect scrolling and keymap-window as above. Open the Apps grid, test ordering, search, pointer behavior and dock placement, and exercise an actual dictation/video cycle. Root verification omits two modules and several checks emit warnings, so “OK” is not a complete behavior test. Once the reviewed new port works, update the baseline deliberately.

A minimal **manual** drift check, no daemon: store a sorted inventory of checksums of the *entire* stock dock, not just the two patched files. From the real tweaks repo, after confirming the port matches current stock:

```bash
mkdir -p .stock-baseline
(cd /usr/share/omarchy/shell/plugins/dock && find . -type f -print0 | sort -z | xargs -0 sha256sum) > .stock-baseline/dock.sha256
```

After an update, run:

```bash
(cd /usr/share/omarchy/shell/plugins/dock && find . -type f -print0 | sort -z | xargs -0 sha256sum) | diff -u .stock-baseline/dock.sha256 -
```

A diff detects added, removed and changed files; an empty diff only says those stock bytes match, not that the clone is correct. Keep this baseline alongside the port in version control. The baseline must not be overwritten until the changes are reviewed. For other modules there is no equivalent stock source clone to hash: use their configuration and behavior checks, and review migrations and external app upgrades.

## 4. What future updates can clobber

`~/.config` usually survives package replacement, but migrations, refresh commands and app installers can explicitly rewrite user files; survival is not a guarantee.

| Module | Persistent material and drift exposure |
|---|---|
| apps-by-usage | `~/.config/omarchy/plugins/proto.dock/` and `~/.config/omarchy/shell.json` survive normally; usage counts are in `~/.local/state/omarchy/app-launch-usage`. A refresh/migration can alter shell enablement, and an explicit re-clone or migration that copies stock can replace clone edits. Stock changes do not automatically update an existing clone, so even unchanged patch context can mask lost new behavior. Both `.patch` files and manifest API can drift. In the supplied `shell.json`, `cloneSourceRestores: ["proto.dock"]` is registry bookkeeping for restoring the source when disabling/removing a clone, **not** evidence that the clone is automatically recreated; see `/usr/share/omarchy/shell/services/PluginRegistry.qml`. |
| devices | `/etc/udev/rules.d/99-input-kit.rules` and `/etc/keyd/zelotes-c18.conf` are local, but kernel, device enumeration, permissions and keyd syntax can change. |
| herdr-keys | `~/.local/bin/herdr-keys` and `~/.config/herdr/config.toml` generally survive; Herdr's config schema, defaults and CLI may drift. Map content is derived from config, not proof of actual desktop bindings. |
| keymap-window | `~/.local/bin/herdr-keys-window`, `~/.config/hypr/autostart.lua` and `bindings.lua` survive normally; Hyprland dispatcher syntax, window class and Quake layout can drift. Installer prints manual lines rather than inserting them. |
| lang-auto | Binary and user unit survive; `bindings.lua` can be rewritten by migration or refresh, while socket events, layer names and `hyprctl` output can change. |
| scrolling | Manual snippets in `bindings.lua` and `looknfeel.lua` survive normally; refreshed config can drop them; Hyprland scrolling API and behavior can change. |
| switcher | Manual bindings and `~/.local/bin/text-conv` survive normally; a refresh can remove bindings, and `hyprctl` output may change again. Installer's copied snippet is not automatically sourced. |
| telegram-webview | Environment file and systemd drop-in survive normally; Telegram's service name, EGL vendor file, driver and WebKit behavior can change. Global environment setting affects other WebKitGTK apps. |
| text-keys | `~/.config/text-keys/readline-keys.bash` and `~/.bashrc` survive normally; a shell config reset or Bash/Readline behavior can change the bindings. |
| voice-duck | User unit, executable and Hermes config survive normally; Hermes source patches 0009/0010 can be overwritten by a Hermes update, and MPRIS identifiers or Superwhisper protocol can drift. Verifier warns about the Hermes shim and config; inspect warnings. |

## 5. New 4.6 surfaces worth adopting

- **Agents hotkey:** stock `/usr/share/omarchy/default/hypr/bindings/utilities.lua` binds Super+Ctrl+X to `omarchy.agents`; migration “Keep the legacy Super + Ctrl + X dictation toggle ahead of the new agents panel hotkey” preserves existing legacy users. [unverified] Which wins in this session: `hyprctl binds | rg -i -A 12 'agents|dictation|superwhisper'`. Keep the old binding if used, and add an explicit non-conflicting `o.bind` for the panel only after checking existing bindings. The stock panel does not replace the custom Herdr key map.
- **Herdr desktop:** the migration “Give the Herdr desktop app the same keybindings as the terminal herdr” improves parity; it does not provide the custom Russian, config-derived quick-reference window. [unverified] Compare with `herdr config check` and test the actual desktop app bindings; the verifier alone checks the terminal config.
- **Monitors:** “Move each monitor's workspace blocks and scaling log into ~/.local/state/omarchy/monitors” and “Move monitors.lua's defaults and saved monitor scales over to the monitor panel's settings”. Keep this state when restoring a setup; do not restore obsolete monitor defaults over it. Scrolling is a layout tweak and still applies, not monitor scale. [unverified] Inspect actual state and scales with `ls -la ~/.local/state/omarchy/monitors && hyprctl monitors`.
- **Bar scale:** `~/.local/bin/omarchy-bar-scale` sets `~/.config/omarchy/shell.toml` `[font] base-size` and enables bar/spacing scaling; current value is 18 (150% relative to its 12px baseline). `/usr/share/omarchy/shell/Commons/Style.qml` still reads these settings. The stock monitor panel calls the desktop text-size CLI, which writes the same base-size **and** GTK/terminal sizes (`/usr/share/omarchy/bin/omarchy-display-text-size`); last writer wins for the shared key. Stock is better for coordinated desktop-wide sizing, while the custom menu is useful for shell-only scaling. [unverified] Visual fit on both 1.25 and 1.0 monitors: run `omarchy-bar-scale` and inspect the monitor panel on each display.
- **Theme intros and loops:** “Use theme intros from the external package”, “Use theme loops from the external package”, and “Restage the current theme so it picks up its packaged background loops”. None of the ten modules replaces theme media, so keep the new package and normal theme staging. [unverified] Installed package and active assets: `pacman -Qs 'omarchy.*(theme|loop|intro)'` and inspect the current theme's assets. Stock provides the new media, not a replacement for the listed tweaks.
- **Chrome extension policy:** “Install Omarchy's browser extensions in Google Chrome, which ignores --load-extension” and “Point Google Chrome at the bundled extensions' current ids”. This does not replace voice-duck's MPRIS integration. Use the policy installation; do not restore old extension flags over it. [unverified] Check effective policies in `chrome://policy` and test video pause/resume during dictation.
- **qtengine:** “Theme Qt apps through qtengine instead of the GTK platform theme”. Telegram's WebKitGTK-specific Mesa/drop-in workaround remains a separate concern; don't reinstate the old Qt GTK platform setting merely to retain it. [unverified] Inspect the effective session with `systemctl --user show-environment | rg 'QT_QPA_PLATFORMTHEME|QT_STYLE_OVERRIDE'` and visually check a Qt app and Telegram mini-app. Stock qtengine handles Qt theming, not the WebKit workaround.
- **Folio, Papers, Omaview, icons:** migrations “Replace Nautilus with Files as the file manager”, “Use Files for other apps' Open and Save dialogs”, “Replace Evince with Papers as the document viewer”, “Replace imv and mpv with Omaview”, and “Drop the Yaru icon theme, now that Files draws its own icons” introduce new stock surfaces. No corresponding tweak was found in the repository. The commented Nautilus example in `~/.config/omarchy/extensions/omarchy-menu.jsonc` is not an active action. [unverified] Check effective defaults with `xdg-mime query default inode/directory; xdg-mime query default application/pdf; xdg-mime query default image/png; xdg-mime query default video/mp4`; actually open an application's file dialog to confirm the portal. Omaview playback is outside voice-duck's documented Chrome-only scope.
