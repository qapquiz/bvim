---
name: bvim-plugin
description: >-
  Develop, test, build, configure, and troubleshoot out-of-process plugins for the bvim modal text
  editor in Blood (via the bvim.plugin SDK) or any language over framed JSON-RPC 2.0 stdio. Use
  when the user asks to create a new bvim plugin, add custom :Commands or BufOpen/BufSave event
  handlers, configure [[plugins]] in config.toml, or debug plugin communication.
---

# Developing `bvim` Plugins

`bvim` plugins run **out-of-process** over `Content-Length`-framed JSON-RPC 2.0 on stdin/stdout (the same transport as LSP). Write plugins as native Blood executables using `bvim.plugin` (`pkg/plugin`), or in any language speaking the stdio protocol documented in [references/protocol.md](./references/protocol.md).

> If writing Blood code, also follow the `blood` skill (`v0.0.30` syntax, ownership, and lint rules).

## Workflow

### 1. Scaffold the plugin package

Create `plugins/<name>/` (using `plugins/wordcount/` as the canonical reference):

- **`plugins/<name>/package.blood`**
  ```blood
  Package {
      name: "bvim_<name>"
      version: "0.1.0"
      entry: "bvim_<name>.main"
      caps: [.Process, .Stdio]
      deps: [
          Dep { name: "bvim.plugin", caps: [.Process, .Stdio] }
      ]
  }
  ```
  Add extra caps (e.g. `.Fs`, `.Env`) only if the plugin itself needs them. Even though `package.blood` grants `[.Process, .Stdio]` to satisfy `bvim.plugin`'s capability ceiling, keep `pub fn main() -> u8 needs { std.sys.Stdio }` minimal unless your handlers need more effects.

- Register `"plugins/<name>"` in `workspace.blood` and ignore `/plugins/<name>/<name>` in `.gitignore`.

### 2. Implement pure handlers + thin `main()`

Keep command and event logic in pure `priv fn` handlers so they are unit-testable without spawning processes or pipes:

```blood
namespace bvim_example

priv fn manifest() -> bvim.plugin.Manifest {
    bvim.plugin.Manifest {
        name: "example",
        version: "0.1.0",
        commands: [
            bvim.plugin.CommandSpec {
                name: "MyCmd",
                description: "Short description shown in :Plugins",
            },
        ],
        events: ["BufSave"], // optional: "BufOpen", "BufSave"
    }
}

priv fn handle_command(name: str, args: str, ctx: bvim.plugin.Context) -> Vec<bvim.plugin.Action> {
    if name == "MyCmd" {
        return [
            .ShowPopup { title: "MyCmd", text: "Args: $args\nLine: ${ctx.line + 1}" },
            .Notify { message: "Ran MyCmd", is_error: false },
        ]
    }
    [.Notify { message: "example: unknown command '$name'", is_error: true }]
}

priv fn handle_event(kind: str, ctx: bvim.plugin.Context) -> Vec<bvim.plugin.Action> {
    if kind == "BufSave" {
        let label = ctx.path ?? "[No Name]"
        return [.Notify { message: "Saved $label", is_error: false }]
    }
    []
}

pub fn main() -> u8 needs { std.sys.Stdio } {
    bvim.plugin.run_stdio(
        manifest(),
        { name, args, ctx => handle_command(name, args, ctx) },
        { kind, ctx => handle_event(kind, ctx) },
    )
    0
}
```

### 3. `bvim.plugin` SDK Reference (v2)

Runners:
- `bvim.plugin.run_stdio(manifest, on_command, on_event)` — stateless plugins.
- `bvim.plugin.run_stdio_stateful<S>(manifest, mut state, on_init, on_command, on_event)` — stateful plugins receiving `InitParams { version, cwd, config }` (from `[[plugins]].config`) and able to emit startup actions.
- `bvim.plugin.run_stdio_ticked<S>(manifest, mut state, tick_ns, on_init, on_command, on_event, on_tick)` — stateful plugins with periodic background ticks emitting async `editor/apply` actions (see `plugins/agent/`).

| Type | Fields / Variants | Notes |
|---|---|---|
| `Manifest` | `name`, `version`, `commands: Vec<CommandSpec>`, `events: Vec<str>`, `keymaps: Vec<KeymapSpec> = []` | Returned automatically on `plugin/init` |
| `CommandSpec` | `name: str`, `description: str` | Invoked as `:<name> [args]` or `:'<,'>Name` |
| `KeymapSpec` | `mode: str`, `lhs: str`, `rhs: str`, `description: str = ""` | `mode`: `"normal"`, `"insert"`, or `"visual"`; `lhs` supports single-key and multi-key sequences (e.g. `"<Space>wc"`, `"<Leader>sl"`); user `config.toml` keymaps win |
| `InitParams` | `version: u64`, `cwd: str`, `config: Map<str, str>` | Passed to `on_init` on `plugin/init` |
| `Context` | `buf_id`, `path`, `line`, `col`, `text`, `cwd`, `filetype`, `mode`, `selection: Option<Selection>` | Helpers: `.lines()`, `.current_line()`, `.word_under_cursor()`, `.selected_text()` |
| `Action.Notify` | `{ message: str, is_error: bool }` | Status bar message |
| `Action.ShowPopup` | `{ title: str, text: str }` | Titled floating card near cursor (`<Esc>` dismisses) |
| `Action.InsertText` | `{ text: str }` | Single undoable insert at cursor |
| `Action.ReplaceBuffer` | `{ text: str }` | Single undoable full-buffer replacement (`u` reverts cleanly) |
| `Action.ReplaceRange` | `{ start_byte: u64, end_byte: u64, text: str }` | Single undoable UTF-8 byte-range replacement |
| `Action.Goto` | `{ line: u64, col: u64 }` | Jump to 0-based `(line, utf16_col)` and record jump list |
| `Action.OpenFile` | `{ path: str }` | Open or switch to file in `bvim` |
| `Action.OpenSplit` | `{ path: str, vertical: bool }` | Open file in a vertical or horizontal split |
| `Action.OpenPicker` | `{ title: str, items: Vec<PickerItem> }` | Open `bvim.picker` with custom candidates & live preview |
| `Action.SetExtmarks` | `{ ns: str, marks: Vec<ExtmarkSpec> }` | Highlight byte spans (`"search"\|"error"\|"warn"\|"selection"\|"user"`) in a plugin-isolated namespace |
| `Action.ClearExtmarks` | `{ ns: str }` | Clear plugin extmark namespace on active buffer |
| `Action.SetStatusBadge` | `{ text: str }` | Set or clear (`""`) a per-plugin badge in the statusline |
| `Action.SetClipboard` | `{ text: str }` | Write text to the OS / OSC 52 clipboard |
| `Action.ExecCommand` | `{ command: str }` | Run a built-in `:Ex` command |
| `Action.OpenTerminal` | `{ cmd: str, vertical: bool }` | Open an embedded vertical or horizontal terminal split |
| `Action.SendTerminal` | `{ text: str }` | Send raw input text to the running terminal split |
| `Action.FocusTerminal` | *(unit)* | Focus the running terminal split in Terminal-Insert mode |
| `Action.ReloadFile` | `{ path: str }` | Reload an open unmodified buffer from disk in-place |

Supported lifecycle events: `"BufOpen"`, `"BufSave"`, `"BufChanged"` (debounced), `"BufClose"`, `"CursorMoved"` (debounced).

### 4. Pitfalls to Avoid

- **Never write logs to stdout.** `stdout` carries `Content-Length`-framed JSON-RPC traffic; any stray print corrupts framing. Use `std.sys.Stdio.eprintln(...)` or return `Action.Notify` for diagnostics.
- **Avoid `unwired_export` and `unmarked_copy` lints.** Mark helper functions `priv fn` (tests in the same namespace can still call them) and add `@derive(Copy)` to small all-copy structs.
- **Preserve trailing newlines** when transforming whole-buffer text (`ReplaceBuffer`), and keep byte offsets on UTF-8 character boundaries when emitting `ReplaceRange`.
- **Command collisions:** Built-in Ex commands (`:w`, `:q`, `:e`, `:Files`, `:Ex`, `:Plugins`, etc.) always take precedence over plugin commands; use distinct CamelCase names (e.g., `:WordCount`, `:FormatJson`).

### 5. Test, Build, and Verify

1. **Unit-test handlers headlessly** in `plugins/<name>/<name>_tests.blood` by constructing `bvim.plugin.Context` and asserting returned `Vec<bvim.plugin.Action>` (cover empty buffer, UTF-8 text, and edge cases).
2. **Run the quality gate and build:**
   ```sh
   blood check plugins/<name>
   blood test plugins/<name>
   blood lint plugins/<name>
   blood build bvim_<name>.main -o ./plugins/<name>/<name>
   ```
3. **Configure in `config.toml`** (default `~/.config/bvim/config.toml`, or pass `--config <path>`):
   ```toml
   [[plugins]]
   name = "<name>"
   command = "./plugins/<name>/<name>"
   args = []
   enabled = true

   [keys.normal]
   "<Space>x" = ":MyCmd<CR>"
   ```
   Path resolution: `~/` expands `$HOME`; paths containing `/` resolve against `cwd`; bare names resolve via `$PATH`.
4. **Verify live inside `bvim` (or via a Python `pty` test):**
   - Run `:Plugins` and confirm `<name> v<version> [ready]` lists your `:Commands`.
   - Invoke `:<YourCommand>` and verify popup/status/buffer changes.
   - If your command edits the buffer, press `u` to confirm atomic undo works.
   - Quit with `:q` / `:wq` and confirm clean exit with no lingering plugin process.

## Wire Protocol (Non-Blood Plugins & Debugging)

For exact JSON-RPC 2.0 message shapes and framing rules (to debug pipe traffic or write a plugin in Python/Rust/Go/Node), see [references/protocol.md](./references/protocol.md).
