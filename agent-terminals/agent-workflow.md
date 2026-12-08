# Terminals: never hide long-running processes

The user watches terminals in **Herdr** (`herdr`, the tab strip). Anything that keeps running — dev servers, watchers, log tails, seed/deploy jobs, long test runs — must be visible there, never inside an invisible background process.

## Start it in Herdr

```sh
herdr tab create --workspace "$HERDR_WORKSPACE_ID" --cwd "$PWD" --label "dev server" --no-focus
herdr pane run <pane_id> "npm run dev"
herdr pane wait-output <pane_id> --match "Local:" --timeout 40000
herdr pane read <pane_id> --source recent-unwrapped --lines 120
```

- Server → its own labeled tab, `--no-focus` so the user keeps their focus.
- Short job → `herdr pane split --current --direction right --cwd "$PWD" --no-focus`.
- Say where it lives: tab label, pane id, URL/port.
- Close your own tab or split when the process is no longer needed.

## Never

- No `&`, `nohup`, `setsid`, detached `tmux`/`screen`, or a harness background shell for anything the user may need to watch. If Herdr is unavailable, say so instead of silently hiding the process.
- Herdr is the only multiplexer in use: do not park processes in another session.
- Check the port first (`ss -ltnp | grep <port>`). A listener means the service is already up — reuse it. Ask before killing a process you did not start.
- Writing the output to a log and calling it done does not count: the terminal itself must be visible.
