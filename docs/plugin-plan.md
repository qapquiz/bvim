# Plan: Out-of-Process Blood Plugin System (`bvim.plugin`)

## 1. Goal & Design Principles

Give `bvim` a first-class place for plugins written in **Blood** (under `plugins/` or any external repo) without embedding a scripting VM and without recompiling `bvim` to install or toggle plugins.

- **Native Blood speed & isolation:** Each plugin is a standalone native Blood binary built with `blood build`, declaring its own `caps` in its own `package.blood`. A crash in a plugin unloads cleanly with a status notification without taking down `bvim`.
- **Deadlock-free action protocol:** Instead of re-entrant synchronous host↔plugin RPC callbacks, commands and events pass buffer context to the plugin and the plugin returns a declarative list of `Action`s (or emits async `editor/apply` notifications). The main loop validates and applies actions atomically on the authoritative `EditorState` with full undo integration.
- **Zero-boilerplate SDK:** Writing a new Blood plugin takes ~25 lines using `bvim.plugin.run_stdio(...)`, and handler logic stays pure and unit-testable (`caps: []`).
- **Proven transport:** Reuses `pkg/jsonrpc` + `Content-Length` stdio framing + `std.sys.PipeChild` (identical to `bvim.lsp`).

---

## 2. Architecture & Wire Protocol (`bvim-plugin/v1`)

```mermaid
sequenceDiagram
    participant Host as bvim (app / PluginManager)
    participant Plugin as Blood Plugin Binary (bvim.plugin SDK)

    Host->>Plugin: Request plugin/init { version: 1, cwd }
    Plugin-->>Host: Result { name, version, commands: [...], events: [...] }

    Note over Host: User runs :WordCount or :SortLines
    Host->>Plugin: Request plugin/command { name, args, context: { buf_id, path, line, col, text } }
    Plugin-->>Host: Result { actions: [ReplaceBuffer/ShowPopup/Notify/...] }
    Host->>Host: Apply actions atomically (with undo group)

    Note over Host: User opens or saves a buffer
    Host-->>Plugin: Notification plugin/event { kind: "BufSave", context }
    Plugin-->>Host: Notification editor/apply { actions: [...] } (optional)

    Note over Host: User quits bvim
    Host-->>Plugin: Notification plugin/shutdown
```

### Core Types (`pkg/plugin/protocol.blood`, `caps: []`)
- **`CommandSpec`:** `{ name: str, description: str }` (registered as `:Name` Ex commands)
- **`Manifest`:** `{ name: str, version: str, commands: Vec<CommandSpec>, events: Vec<str> }`
- **`Context`:** `{ buf_id: u64, path: Option<str>, line: u64, col: u64, text: str }`
- **`Action` enum:**
  - `Notify { message: str, is_error: bool }`
  - `ShowPopup { title: str, text: str }` (renders via the existing floating popup renderer)
  - `InsertText { text: str }` (inserts at cursor inside an undo group)
  - `ReplaceBuffer { text: str }` (replaces full buffer contents as a single undoable edit — ideal for formatters/sorters)
  - `ReplaceRange { start_byte: u64, end_byte: u64, text: str }`
  - `Goto { line: u64, col: u64 }`
  - `OpenFile { path: str }`

---

## 3. Configuration (`config.toml`)

Extend `bvim.config` (`pkg/config/config.blood`) to parse `[[plugins]]` array-of-tables entries:

```toml
[[plugins]]
name = "wordcount"
command = "./plugins/wordcount/wordcount"
args = []
enabled = true
```

- `enabled` defaults to `true`.
- `args` defaults to `[]`.
- Relative `command` paths resolve against the current working directory (or expand leading `~/` via `$HOME`).
- Missing or unexecutable plugin binaries report a non-fatal status warning and never block startup.

---

## 4. Workspace Layout

```text
bvim/
├── pkg/
│   ├── plugin/                 # bvim.plugin — Protocol, JSON-RPC framing, Host Manager, Blood Plugin SDK
│   │   ├── package.blood
│   │   ├── protocol.blood      # Pure types + JSON encoders/decoders (caps-free)
│   │   ├── framing.blood       # Content-Length stdio framing
│   │   ├── host.blood          # Linear PluginProcess + PluginManager (needs std.sys.Process)
│   │   ├── sdk.blood           # run_stdio(...) main-loop helper for Blood plugin authors
│   │   └── plugin_tests.blood  # Protocol unit tests + live stdio plugin integration test
│   └── config/                 # Add [[plugins]] parsing & validation
└── plugins/
    └── wordcount/              # First-party example Blood plugin binary
        ├── package.blood
        ├── main.blood          # Registers :WordCount (popup) and :SortLines (undoable buffer edit)
        └── wordcount_tests.blood
```

### Example Blood Plugin Authoring Experience (`plugins/wordcount/main.blood`)
```blood
namespace bvim_wordcount

pub fn main() -> u8 needs { std.sys.Stdio } {
    let manifest = bvim.plugin.Manifest {
        name: "wordcount",
        version: "0.1.0",
        commands: [
            bvim.plugin.CommandSpec { name: "WordCount", description: "Show line/word/byte stats" },
            bvim.plugin.CommandSpec { name: "SortLines", description: "Sort buffer lines ascending" },
        ],
        events: [],
    }
    bvim.plugin.run_stdio(manifest, { cmd, args, ctx => handle_command(cmd, args, ctx) }, { _ev, _ctx => [] })
    0
}
```

---

## 5. Incremental Commit Breakdown

1. **Commit 1 — `feat(plugin): add JSON-RPC plugin protocol, SDK, and host manager`**
   - Create `pkg/plugin` (`protocol.blood`, `framing.blood`, `host.blood`, `sdk.blood`, `plugin_tests.blood`) and add to `workspace.blood`.
   - Unit-test protocol encode/decode, framing, and `PluginManager` command dispatch.
2. **Commit 2 — `feat(config): support [[plugins]] entries in config.toml`**
   - Extend `bvim.config.Settings` with `plugins: Vec<PluginConfig>` and validate `[[plugins]]` in `pkg/config/config.blood` + tests.
3. **Commit 3 — `feat(plugins): add example Blood plugin (wordcount and sort-lines)`**
   - Create `plugins/wordcount` using `bvim.plugin.run_stdio`, implementing `:WordCount` (`ShowPopup` + `Notify`) and `:SortLines` (`ReplaceBuffer`), with unit tests and a buildable binary.
4. **Commit 4 — `feat(core,app): wire plugin host, custom commands, events, and popup actions`**
   - In `pkg/core/editor.blood`: emit `IoRequest.PluginCommand { name, args }` for unrecognized Ex commands (plus `:Plugins` command to list loaded plugins and their registered commands).
   - In `app/`: spawn configured plugins via `PluginManager`, route `:Commands` & `BufOpen`/`BufSave` events, poll non-blocking in the main loop, apply returned `Action`s (including undoable buffer edits and titled floating popups), and shut down cleanly on exit.
   - Update `README.md` with a "Writing Plugins in Blood" guide and verify everything end-to-end in a real PTY session (`./bvim --config ...` running `:WordCount`, `:SortLines`, `u` to undo, and `:Plugins`) before pushing to `origin/main`.

---

## 6. Verification Plan

- `blood check && blood test && blood lint` (`0` lint findings across all packages including `pkg/plugin` and `plugins/wordcount`).
- Build both `./bvim` and `./plugins/wordcount/wordcount`.
- Real PTY integration test: launch `./bvim --config tmp_config.toml demo.txt`, run `:WordCount` (verify popup shows exact counts), run `:SortLines` (verify buffer lines sorted), press `u` (verify undo restores original order), run `:Plugins` (verify `wordcount` listed), and `:q!` cleanly with `exit=0`.
