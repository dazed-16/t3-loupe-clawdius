# T3 Loupe with Clawdius

A live [T3 Code](https://t3.codes) monitor for the [Omarchy](https://omarchy.org) bar, with Clawdius’s animated crab, drop-down island, live subagents, and Spotify now playing.

- **Hover over the clock or crab** to see the thread that needs you, other active threads, and provider limits. Click the crab to pin the island.
- **Open Threads** for Loupe’s list of chats across your paired machines, with live activity, approvals, subagents, plans, and pull requests.
- **Click T3 beside the crab** to start or focus the T3 Code desktop app.
- **Open Agents** for running subagents, their tasks, providers, and current tools. Choose their artwork under **Pets**.
- **Open Music** for Spotify’s album cover, track, artist, elapsed time, and four Clawd performances on turntables, vinyl, guitar, and drums.

## Quick start

You need Omarchy with the Quattro bar, Node.js 22.18 or newer, and T3 Code with orchestration protocol 2. This edition was tested on Omarchy 4.5.0-3 with Quickshell 0.3.2 and Qt 6.12. Local pairing also uses Python 3.

```sh
omarchy plugin add https://github.com/dazed-16/t3-loupe-clawdius.git --enable
```

Choose **centerEnd** to put the crab beside the clock. If the original Loupe is already enabled, disable it with `omarchy plugin disable ambitiousrealism.t3-loupe` to avoid duplicate widgets and notifications. Existing Loupe pairings are picked up automatically.

For a new pairing, use the bundled CLI:

```sh
~/.config/omarchy/plugins/dazed-16.t3-loupe-clawdius/bin/t3-loupe pair-local
```

To use `t3-loupe` from your shell, add it to your PATH if you do not already have the command:

```sh
mkdir -p ~/.local/bin
ln -s ~/.config/omarchy/plugins/dazed-16.t3-loupe-clawdius/bin/t3-loupe ~/.local/bin/t3-loupe
```

Want to try it with sample threads? Set `"demo": true` in `~/.config/t3-loupe/settings.json`. If you create that directory, use `mkdir -p -m 700 ~/.config/t3-loupe`. Set `"demo": false` to return to your paired machines.

## Animation packs

Classic Clawdius sprites come with the plugin. MyClawd and Clawd 400 are optional upstream downloads. The installer checks each GIF against its pinned SHA-256 checksum.

```sh
~/.config/omarchy/plugins/dazed-16.t3-loupe-clawdius/bin/install-animation-pack myclawd
omarchy bar set dazed-16.t3-loupe-clawdius animationPack myclawd
```

Use `clawd-400` in both commands for Clawd 400, or set `animationPack classic` to return to the original sprites. Both optional packs cover working, thinking, resting, sleeping, and input alerts. Success and failure use the classic sprites, and Reduce Motion holds a still frame.

MyClawd is offered for non-commercial use. The Clawd 400 artwork is CC BY 4.0 with the author’s attribution. [Third-party notices](THIRD_PARTY.md) has the original terms and source links.

## Agent pets

Open **Agents → Pets** to download the Merle Border Collie and choose which installed pets appear beside agents. Use **P** to open the picker in the keyboard island. Each agent keeps a consistent pet while the selection stays the same. Clawd is available by default and fills in whenever the selection has no installed pets.

To add a pet, paste a public HTTPS GitHub link into **GitHub pet link** and select **Install**. A repository URL such as `https://github.com/owner/my-pet.git` uses `spritesheet.webp` or `spritesheet.png` from the repository root. If the pet is inside a folder, paste the GitHub link to that folder or to the sprite sheet itself. For a local sprite sheet, use the bundled installer. Downloads and imports require ImageMagick and `file`.

```sh
~/.config/omarchy/plugins/dazed-16.t3-loupe-clawdius/bin/install-pet import my-pet /path/to/spritesheet.png
```

The installer accepts PNG or WebP sprite sheets. A prepared atlas has six 64 × 70 frames per row, with rows for waiting, working, and review. The installer can also extract those states from the 1536 × 1872 and 1536 × 2288 pet formats. Installed pets live in `~/.config/t3-loupe/pets/`.

## Pair your T3 machines

T3 Loupe uses one session per T3 machine. The panel, `doctor` and this README write commands as `t3-loupe …`. The [quick start](#quick-start) puts that command on your `PATH`.

```sh
t3-loupe pair-local                                                      # the T3 running on this machine
t3-loupe pair-ssh --ssh-host my-server                                   # a remote T3 you reach with  ssh -L PORT:127.0.0.1:3773 my-server
t3-loupe pair-ssh --ssh-host my-server --url https://my-server.example.ts.net   # a remote T3 at an HTTPS address, such as Tailscale Serve
t3-loupe pair --url https://t3.example.com                               # a pairing link, pasted at the prompt
t3-loupe doctor                                                          # check every machine: reachability, identity, scope, expiry
```

- **`pair-local`** asks your own T3 installation for a five-minute, single-use pairing grant, then exchanges it.
- **`pair-ssh`** does the same on a remote Linux machine. It runs one fixed command there, once, whether T3 runs as the desktop app or as `t3 serve`. Without `--url` it uses an SSH forward you already have; T3 Loupe never opens tunnels itself. With an HTTPS `--url`, SSH is only used to pair, and T3 Loupe connects to that address directly.
- **`pair`** is for any other machine, including macOS. `--url` is the server's address; copy a pairing link from that T3's **Settings → Connections** and paste it when asked. Input is hidden; don't paste tokens into command arguments or chat.
- Every pairing command takes `--label NAME` for the name shown in the panel. Up to 12 machines can be paired.

To decide command requests in the widget, add `--allow-command-approvals` to the pairing command for that machine. This requests T3’s `orchestration:operate` scope in addition to read access. T3 uses this scope for other operations too, including sending messages. Click Clawd or a command alert to open the approval line. Press **Y** to approve once or **N** to decline. If the command spans multiple lines or is shortened, **Y** opens its full text first. Use **←/→** to switch between pending requests. The same decisions are available in **Needs you**. Requests whose full command cannot be displayed can be reviewed in T3.

Sessions last 30 days, and T3 doesn't issue refresh tokens. T3 Loupe warns you three days before a session expires; re-pair the same way. To drop a machine, run `t3-loupe forget --id <prefix>`, then revoke its session in that machine's T3 → Settings → Connections.

## Using it

| | |
|---|---|
| **Hover** the clock or crab | preview the island |
| **Click** the crab | pin or close the island |
| **Click** the name or ring in a ring display | open or close the full Loupe panel |
| **Click T3** beside the widget | start or focus the T3 Code desktop app |
| **Middle-click** | reconnect now |
| `j` / `k`, `↑` / `↓` | select a thread; the two-pane detail follows |
| `Enter` or `Space` | show all of a thread's subagents (two-pane) or expand its card (dropdown); on a folded group, fold or unfold |
| `1` `2` `3` `4`, `h` / `l` | **Needs you** · **Active** (needs you plus working) · **Done** (finished, newest first) · **All** (grouped by machine and project) |
| `g` | jump to the first thread that needs you |
| `/` | filter by text: `Backspace` deletes, `Ctrl+W` and `Ctrl+U` clear a word or the line, `Enter` keeps the filter, `Esc` clears it. Pasting isn't supported |
| `d` / `u` | page the two-pane detail down / up |
| `f` | switch between the two-pane window and the dropdown until the shell restarts; set `presentation` to keep a layout |
| `+` / `-` | step the text size up / down (also the **A↓ ▁▂▃▅ A↑** control in the footer); the choice is saved |
| `o` | open or focus the full T3 desktop app |
| `p` | open the selected thread's pull request |
| `c` | open AI Hub Quick Chat for the selected thread |
| `t` | copy the selected thread's title |
| `r` | reconnect |
| `Shift+R` | retry the selected failed thread: a usage-limit stop resumes where it left off, any other failure starts a new turn told the last one was cut short. Needs a pairing with operate access, like command approvals |
| `Tab` / `Shift+Tab` | next / previous bar panel |
| `Esc` | close |

The same actions are available over IPC, for keybindings or scripts:

```sh
omarchy-shell dazed-16.t3-loupe-clawdius open
omarchy-shell dazed-16.t3-loupe-clawdius focus <environmentId>:<threadId>
omarchy-shell dazed-16.t3-loupe-clawdius refresh
omarchy-shell dazed-16.t3-loupe-clawdius status
omarchy-shell dazed-16.t3-loupe-clawdius island
omarchy-shell dazed-16.t3-loupe-clawdius keyboard agents
omarchy-shell dazed-16.t3-loupe-clawdius keyboard music
omarchy-shell dazed-16.t3-loupe-clawdius launchT3
omarchy-shell dazed-16.t3-loupe-clawdius testNotification
```

## Configuration

### Bar widget

Set these with `omarchy bar set dazed-16.t3-loupe-clawdius <key> <value>`. Move the widget beside the clock with `omarchy bar move dazed-16.t3-loupe-clawdius --section centerEnd --index 0`.

| Key | Values | Default |
|---|---|---|
| `display` | `crab` for the island, `label` for Loupe’s original label and ring, `ring` for the ring alone, or `ring-count` for the ring and active count | `crab` |
| `animationPack` | `classic`, `myclawd`, or `clawd-400`. Download the optional packs before selecting them | `classic` |
| `barCompanions` | `playing` shows DJ Clawd, the song and artist during Spotify playback. `always` includes paused tracks, and `off` hides the item. Select it to open Music | `off` |
| `reduceMotion` | `true` stops the spin, pulse and crab poses | `false` |
| `presentation` | `centered`: two-pane floating window · `dropdown`: compact panel under the bar | `centered` |
| `panelWidth` | `420` – `900` (dropdown width) | `540` |

The `crab` display uses Clawdius's pixel crab and island. Hover over the crab or the clock to open the island. Move off the bar and island to dismiss it, or click the crab to pin it. Home shows the most pressing T3 thread, a rail of other threads, and the current provider's usage limits. The crab types during tool work, thinks between steps, waves for input, celebrates finished runs, and sleeps when a provider is out of usage. The island's thread and stats views cover your paired machines. The arrow in the header opens the full Loupe panel.

See [Animation packs](#animation-packs) for setup and artwork terms.

### Separate Clawd Music widget

Clawd Music puts a larger DJ and the current Spotify track in their own bar slot. Drag the body to move it, drag the edge grip to resize it, and scroll to adjust Spotify volume. Right-click to show just the DJ or restore the track. Click to open Music. Collapse and width are saved in the bar configuration.

The equalizer uses CAVA to follow the default PipeWire playback output while Spotify is playing. It uses the active Omarchy theme's accent and rests when playback pauses or Reduce Motion is enabled.

```sh
~/.config/omarchy/plugins/dazed-16.t3-loupe-clawdius/bin/install-music-widget
omarchy-shell shell rescanPlugins
omarchy bar put dazed-16.clawd-music --section centerEnd --after dazed-16.t3-loupe-clawdius
omarchy bar set dazed-16.t3-loupe-clawdius barCompanions off
```

Clawd Music shares its artwork and Music panel with the T3 Loupe with Clawdius plugin. Its bar settings include **Track label width**, **Show only DJ Clawd**, and **Show Clawd Music**, which can show the widget only during playback.

Alerts slide out of the bar or appear at the top of the open island. A needs-you alert opens AI Hub Quick Chat by default; set `notificationOpens` to `loupe` to open the Loupe view instead. Click × to dismiss an alert. The same notification preferences apply in every display. If the bar can't show an alert, Loupe sends a desktop notification.

Quick Chat is provided by AI Hub. Loupe runs `aihub --quick-chat <threadId> --server <url> --environment <environmentId>` for the selected thread. If `aihub` is not on `PATH` or at `~/.local/bin/aihub`, Loupe falls back to `bin/focus-t3 <environmentId> <threadId>`, which opens the thread in the full T3 desktop app.

Click the **T3** button next to Loupe to focus T3 Code or start it through its desktop launcher. The crab still opens the Loupe island, including the Threads view. In the keyboard island, use **A** for Agents and **M** for Music, or click their icons. Use **←/→** to switch island views, **↑/↓** to move the selection, **Enter** to activate it, and **Esc** to go back or close. Music reads playback from Sonora or Spotify through MPRIS. If both are playing, it uses Sonora.

### `settings.json`

These settings live in `~/.config/t3-loupe/settings.json`. The file is optional and reloads live; leave out anything you don't want to change. If you create the folder yourself, make it private (`mkdir -p -m 700 ~/.config/t3-loupe`), or pairing will refuse to store a session there.

```json
{
  "notifications": { "milestone": false, "kinds": { "pr_merged": true } },
  "notificationOpens": "quick-chat"
}
```

| Key | Default | What it does |
|---|---|---|
| `notifications.enabled` | `true` | Master switch |
| `notifications.attention` / `milestone` / `info` | `true` / `true` / `false` | Switch a whole group (below) |
| `notifications.kinds` | `{}` | Switch one kind, overriding its group |
| `notifications.whenPanelOpen` | `false` | Also show non-attention notifications while the panel is open |
| `notifications.details` | `false` | Put titles and errors in notifications (see [Security and privacy](#security-and-privacy)) |
| `notificationOpens` | `quick-chat` | Open needs-you notices in AI Hub Quick Chat, or use `loupe` for the Loupe view |
| `timerSound` | `true` | Play a chime when a countdown or alarm ends |
| `node` | `node` on the shell's `PATH` | Full path to a Node binary, from `which node` |
| `presentation` | unset | `centered` or `dropdown`. If set, it wins over the bar setting |
| `agentPets` | installed pets | Pet IDs selected in **Agents → Pets** |
| `providerPets` | `{}` | Set Codex and Claude pets in **Agents → Pets**. Each provider accepts `auto`, `clawd`, or an installed pet ID. |
| `musicArtwork` | `true` | Fetch the current cover from Spotify’s image CDN when Music is open |
| `textSize` | `0` | `0`, `2`, `4` or `6` pixels on top of the shell's type scale |
| `demo` | `false` | `true` for the demo feed, `"offline"` for expired pairings and no threads |

| Group | Kinds |
|---|---|
| `attention` | `needs_input` · `plan_ready` · `run_failed` · `usage_limit` · `checks_failed` · `session_expiring` |
| `milestone` | `run_completed` (runs of a minute or more that you haven't opened yet) · `subagents_done` · `pr_opened` · `pr_merged` · `checks_passed` |
| `info` | `environment_offline` · `environment_restored` |

Each kind fires at most once per thread every two minutes. Startup and reconnects are silent, and clicking a notification opens the panel on that thread.

## Update and remove

```sh
omarchy plugin update dazed-16.t3-loupe-clawdius
```

Omarchy shows the incoming changes, fast-forwards, and re-validates the plugin.

```sh
omarchy plugin remove dazed-16.t3-loupe-clawdius
# Remove the CLI symlink if you created it for this installation.
```

If retiring Loupe entirely, revoke its sessions in each machine’s T3 → Settings → Connections. The original Loupe and this edition share the pairing settings in `~/.config/t3-loupe/`.

## Troubleshooting

| You see | What to do |
|---|---|
| `+` in the ring | Nothing is paired, or the collector isn't running. Open the panel: if the header says COLLECTOR STOPPED, see that row; otherwise pair. |
| A dash in the ring | No paired machine is reachable. Run `t3-loupe doctor`. |
| COLLECTOR STOPPED | The shell can't find Node 22.18 or newer. `omarchy-shell dazed-16.t3-loupe-clawdius status` shows the last error. Set `"node"` in `settings.json` to the full path from `which node`. |
| PAIRINGS UNREADABLE, or `private_config_required` | `chmod 700 ~/.config/t3-loupe && chmod 600 ~/.config/t3-loupe/connections.json` |
| `t3-loupe: command not found` | Run the [quick start](#quick-start). |
| "No SSH tunnel", or `tunnel_missing` | Start `ssh -L PORT:127.0.0.1:3773 host` with the same host name you paired, and `-L` on the command line; a `LocalForward` in `~/.ssh/config` isn't found. If you reach the machine over HTTPS instead, re-pair with `--url`. |
| "Pairing required" / "Pairing expired" | Re-pair that machine; the panel shows the command. |
| "Server changed" | A different T3 now answers at that address. Pair it again. |
| "Unsupported T3" | Update T3 on that machine. |
| "Port owned by another user" | Another user account is listening on that machine's T3 port, so T3 Loupe won't send it your session. Check with `ss -ltnp`, and run T3 (or your SSH forward) as your own user. |
| `server_not_found` | T3 isn't running on that machine, or not on port 3773. |
| `endpoint_invalid` | `--url` takes the server address only, such as `https://host`, with no path. Plain HTTP works only on `127.0.0.1`, not `localhost`. |
| Changes to the plugin don't show | Some nested QML components don't hot-reload; run `omarchy restart shell`. |

Still stuck? [Open an issue](https://github.com/dazed-16/t3-loupe-clawdius/issues) with the plugin version and the output of `omarchy-shell dazed-16.t3-loupe-clawdius status`, which contains no thread titles.

## Security and privacy

- **Read-only by default.** Pairing with `--allow-command-approvals` adds T3's `orchestration:operate` scope. The widget uses it for one-time decisions on pending command requests.
- **Sessions stay in one file,** `~/.config/t3-loupe/connections.json`, owner-only inside a private folder. They never reach the shell's QML or IPC, and the one-time pairing credential is never stored.
- **HTTPS or loopback only.** Plain HTTP is accepted only on `127.x.x.x` and `[::1]` (your local T3 or an SSH forward). Redirects are never followed, and each machine's identity is pinned and checked before its session is sent.
- **Generic notifications by default.** Omarchy's notification service passes notification text to a command as an argument, which other accounts on the machine can see, so titles stay in the panel unless you turn on `"details"`.
- **Know what read scope reaches.** In T3, `orchestration:read` can also read any file the server's account can read. Loupe uses the descriptor, session, socket-ticket, shell and thread-stream endpoints for monitoring.

[`SECURITY.md`](SECURITY.md) has the full model and how to report a vulnerability.

## Limitations

- **No deep link into a thread.** T3 can't yet be told to open a specific thread from outside. `o` brings the T3 window forward through Hyprland by its window class, and only for T3 on this machine.
- **Command approvals.** Approve once and Decline require a live websocket connection. Questions, non-command requests, and standing approvals can be handled in T3.
- **Usage gauges only where T3 has data.** Providers that don't report usage windows show only a status dot.

## For developers

```
Omarchy shell (Quickshell)                         T3 server(s)
┌──────────────────────────────────────┐          ┌─────────────────────────────┐
│ Service.qml ─ Process ─► t3-loupe    │  ws/RPC  │ /ws  orchestration.         │
│   stdout NDJSON (state/notice/detail)│◄────────►│      subscribeShell         │
│   stdin  {"cmd":"detail",…}          │          │      subscribeThread (busy) │
│ BarWidget.qml ─ ThreadsPanel.qml     │          │      subscribeServerConfig  │
│ Theme.qml (palette) · Notifier.qml   │          │ /api/auth/session · ticket  │
└──────────────────────────────────────┘          └─────────────────────────────┘
```

- **The collector, `daemon/`,** keeps one connection per paired machine, speaks T3's Effect-RPC protocol, resumes from the last sequence it applied, and falls back to HTTP polling when the socket is down. Busy threads, and threads waiting on you, get their own live subscription.
- **The QML plugin** runs one shared service for the collector, the theme palette and notifications. The two-pane window is a layer-shell overlay; the dropdown is a standard Omarchy `KeyboardPanel`.
- `lib/` holds pure JavaScript shared by QML and the tests. `tests/lib/fake-t3.mjs` is a dependency-free fake T3 server.

```sh
npm test                                              # daemon, fake-T3 end-to-end, view logic, palette × every installed theme
node daemon/main.ts demo [offline]                    # synthetic feed
node tools/extract-icons.mjs <path-to-lucide-react>   # regenerate lib/Icons.js
```

[`docs/DESIGN.md`](docs/DESIGN.md) records the original design. [`VALIDATION.md`](VALIDATION.md) records what each release was verified against.

## Credits and license

| Project | Author and contribution |
|---|---|
| [T3 Loupe](https://github.com/AmbitiousRealism2025/t3-loupe) | ambitiousrealism and contributors. The T3 collector, pairing, thread views, and usage reporting are based on upstream 2.6.1. |
| [Clawdius](https://github.com/cybercivizen/omarchy-clawdius) and [vinelt76’s fork](https://github.com/vinelt76/omarchy-clawdius) | cybercivizen and contributors. The island design and classic crab were adapted from the vinelt76 fork. |
| [MyClawd](https://github.com/CodeChrisB/MyClawd) | CodeChrisB. Optional GIFs for working, thinking, resting, sleeping, and asking for input. |
| [Clawd 400](https://github.com/khiqwq/clawd-400) | 风花叶 (khiqwq). Optional GIFs under CC BY 4.0. |
| [Lucide](https://lucide.dev) | Lucide and Feather contributors. Icons. |
| [dazed-16](https://github.com/dazed-16) | T3 Loupe and Clawdius integration. |

The source code is MIT-licensed. See [LICENSE](LICENSE) and [third-party notices](THIRD_PARTY.md). The optional artwork follows the terms of each pack. Clawd is Anthropic’s Claude Code mascot. This project is independent of T3 Tools, Omarchy, and Anthropic.

[CHANGELOG.md](CHANGELOG.md) and [VALIDATION.md](VALIDATION.md) preserve the upstream release history.
