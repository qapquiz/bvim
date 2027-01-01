# `bvim`

[![CI & Release](https://github.com/qapquiz/bvim/actions/workflows/ci-release.yml/badge.svg)](https://github.com/qapquiz/bvim/actions/workflows/ci-release.yml)

A fast, batteries-included, Neovim-inspired modal text editor written in **[Blood](https://github.com/anomalyco/blood)** (`v0.0.28`).

`bvim` pairs Vim modal editing, split windows, fuzzy picking, 13-language syntax highlighting, native Git diff signs, an async LSP client, declarative TOML configuration with live hot-reload, and an embedded `:terminal` emulator — built on a pure, capability-free headless core (`caps: []`) with zero garbage collector and no embedded scripting VM.

## Highlights

- **Verified Text Engine (`bvim.text`, `caps: []`):** Two-level chunked B-tree rope over UTF-8 with cached byte, line, char, and UTF-16 summaries, a branching undo/redo tree, and anchored extmarks — property-tested against a string oracle using `std.Tape`.
- **Vim Modal Core (`bvim.core`, `caps: []`):** Normal, Insert, Visual, Visual-Line, Visual-Block (`<C-v>`), Command, Search, and Substitute-Confirm modes; composable counts, motions, operators, built-in commenting (`gc`/`gcc`/`<Space>/`), text objects, registers (including `"+`/`"*` system clipboard and `"_` black-hole), dot-repeat (`.`), macros (`q{a-zA-Z}`, `@{a-z}`, `@@`), jump list (`<C-o>`/`<C-i>`), buffer-local marks (`m{a-z}`/`` `{a-z} ``/`'{a-z}`), regex search & live-preview Ex substitute (`:[range]s/pat/repl/[g][i][c][n]`), multi-buffer management, and binary split-window layouts.
- **Built-In Fuzzy Picker (`bvim.picker`):** `fzf-lua`-style `.gitignore`-aware file finder (`pkg/walk` + `pkg/fuzzy`), buffer switcher, live regex grep, and LSP references overlay with a side-by-side syntax-highlighted preview pane (auto-centering & highlighting matched lines, live unsaved-buffer previews, preview scrolling, and split opening).
- **Miller-Column File Explorer (`bvim.explorer`):** `mini.files`-inspired floating 3-column explorer (`[ Parent | Active | Live Preview ]`) with syntax-highlighted file previews, directory drill-down (`h`/`l`), split opening (`v`/`s`), and inline create/rename/delete (`a`/`r`/`d`).
- **Buffer Tabline (`mini.tabline`-style):** Minimal top buffer bar with automatic parent-path disambiguation on colliding filenames, 6 distinct buffer highlight states (current/visible/hidden × clean/modified), smart active-tab centering with `<`/`>` overflow truncation, mouse click switching, and `[tabline]` configuration (`show = "auto"|"always"|"never"`, `show_numbers`).
- **Instant Syntax Highlighting (`bvim.highlight`, `caps: []`):** Zero-allocation line lexer (`pkg/syntax`) covering Blood, Rust, C/C++, Python, TypeScript/JavaScript, JSON, YAML/TOML, SQL, Shell, Diff, Swift, and Kotlin, with built-in Dark (Catppuccin Mocha) and Light (Catppuccin Latte) themes.
- **Native Git Integration (`bvim.git_gutter`):** Read-only local Git branch detection and live per-line `+`/`~`/`_` gutter diff signs via `pkg/git` + `pkg/diff` — zero shell-outs.
- **Async LSP Client (`bvim.lsp`):** Stdio Language Server Protocol client on `pkg/jsonrpc` + `std.sys.PipeChild` with automatic `blood lsp` startup (plus Rust, Python, TypeScript, and C/C++ defaults), live diagnostics (`E`/`W` gutter signs + SGR undercurl + active-line messages + diagnostics picker & float), floating Hover cards, go-to-definition, references, document/workspace symbols, multi-file Rename, interactive Code Actions menu, rich completion (kinds, docs, snippets, `textEdit`), and Signature Help popups.
- **Built-In Completion Engine (`bvim.complete`):** `blink.cmp`-style auto-triggered completion combining LSP (`LSP`), filesystem paths (`PATH`), and open-buffer words (`BUF`) with smart-case fuzzy ranking (`pkg/fuzzy`), inline ghost text, snippet tabstop expansion (`$1`/`$0`/`${1:default}`), side documentation cards, Insert-mode Signature Help on `(` / `,`, and `:` command-line Tab completion (Ex commands, plugins, file paths, buffers, and `:set` options).
- **Declarative TOML Config (`bvim.config`, `caps: []`):** Schema-validated `config.toml` (`pkg/toml`) with live hot-reload and safe fallback to the last valid configuration on syntax/validation errors.
- **Embedded `:terminal` / `:vterm` (`bvim.term_pane`):** Interactive horizontal or right-hand vertical split terminal powered by `pkg/pty` and pure-Blood `pkg/vt` VT500/xterm emulation with Terminal-Insert and Terminal-Normal modes, mouse click focus, and `<C-w>t` refocusing.
- **Code Formatter (`bvim.format`):** `conform.nvim`-style external stdin/stdout formatter runner (`<Space>fm`, `:Format`, `:fmt`, `:FormatToggle`) with per-filetype `[format.<lang>]` config, built-in presets (`rustfmt`, `ruff`, `prettier`, `gofmt`, `clang-format`, `shfmt`, `taplo`), zero-dependency built-in JSON pretty-printer, optional `format_on_save`, and atomic undoable edits.
- **Blood Plugin System (`bvim.plugin`):** Write native Blood plugins compiled with `blood build` and running out-of-process over `Content-Length`-framed JSON-RPC 2.0 stdio — crash-isolated, non-blocking, and declared via `[[plugins]]` in `config.toml`. Includes example plugins under `plugins/wordcount/` (`:WordCount`, `:SortLines`, `:FindTodos`) and `plugins/agent/` (`:Agent`, `:AgentSend`, `:AgentWatch`, `:AgentChanges`, `:AgentDiff`).

## Quick Start

### Prebuilt Binaries

Install the latest release for **Linux (`x86_64`, `arm64`)** or **macOS (`arm64`)** into `~/.local/bin` (SHA-256 verified):

```sh
curl -fsSL https://raw.githubusercontent.com/qapquiz/bvim/main/install.sh | sh
```

Update an existing install in place (SHA-256 verified, replaces `bvim` and bundled plugins atomically):

```sh
bvim --update                # update to the latest GitHub release
bvim --update --check        # check latest available release tag
bvim --update --version v0.0.21
```

Customize with flags (`--version v0.1.0`, `--dir /usr/local/bin`, `--no-plugins`) or environment variables (`BVIM_VERSION`, `BVIM_INSTALL_DIR`, `BVIM_WITH_PLUGINS=0`). Archives (including `bvim`, `bvim-wordcount`, `bvim-agent`, and `SHA256SUMS.txt`) are published automatically on every push to `main` and every `v*` tag on the [GitHub Releases](https://github.com/qapquiz/bvim/releases) page.

### Prerequisites (Build from Source)

- **Blood `0.0.28`** (`blood --version`)
- **Clang 16+** (for native builds)

### Build & Run

```sh
blood pkg fetch
blood check
blood test
blood lint
blood build bvim.main -o ./bvim

./bvim path/to/file.blood
./bvim --config ./config.toml file1.blood file2.blood
./bvim --clean file.blood
```

## Configuration (`config.toml`)

By default `bvim` loads `$XDG_CONFIG_HOME/bvim/config.toml` (or `~/.config/bvim/config.toml`) and reloads it live whenever it changes on disk. Pass `--config <path>` to use a custom file or `--clean` to skip loading config.

```toml
[editor]
number = true
relativenumber = false
tabstop = 4
expandtab = true
scrolloff = 3
eob = "~"      # end-of-buffer marker ("~" by default; " " or "" to hide)
clipboard = "" # "" (default) or "unnamedplus" (sync unnamed register with OS/OSC 52 clipboard)
theme = "dark" # "dark", "light", or "ansi"
message_timeout_ms = 8000 # auto-clear status messages after N ms (0 disables; max 600000)

[lsp.blood]
command = "blood"
args = ["lsp"]

[keys.normal]
"<C-s>" = ":w<CR>"

[keys.insert]
"<C-s>" = "<Esc>:w<CR>"

[keys.visual]
"<Space>sl" = ":SortLines<CR>"

[[plugins]]
name = "wordcount"
command = "./plugins/wordcount/wordcount"

[format]
format_on_save = false
timeout_ms = 2000

[format.rs]
command = "rustfmt"
args = ["--edition", "2021"]

[format.py]
command = "ruff"
args = ["format", "--stdin-filename", "$FILENAME", "-"]

[tabline]
show = "auto"         # "auto" (2+ buffers), "always", or "never"
show_numbers = false  # prepend 1-based buffer index ("1: main.blood")

[complete]
auto_show = true       # auto-open completion menu while typing in Insert mode
min_keyword_len = 1    # minimum identifier length (1..=8) before auto-showing
ghost_text = true      # show dimmed inline ghost text preview of selected candidate
signature_help = true  # show LSP signature help popup on '(' and ','
cmdline = true         # enable Tab / Shift-Tab completion popup on ':' command line
```

## Formatting

`bvim` includes a built-in, `conform.nvim`-style formatter runner (`bvim.format`) that pipes the active buffer to an external CLI formatter over stdin/stdout (or uses the built-in JSON pretty-printer) and applies the result as a single undoable edit while preserving cursor position.

### Commands & Keybindings

- `<Space>fm` / `:Format` / `:fmt` — format the active buffer on demand.
- `:FormatToggle` — toggle `format_on_save` on or off for the current session.
- `:w!` — save the active buffer without running `format_on_save`.
- `u` — undo an entire formatting pass in one step (no undo entry is recorded if the buffer was already formatted).

### Built-In Language Presets

Out of the box, `bvim` automatically matches common file extensions to standard CLI formatters on your `$PATH`:

| Extension(s) | Formatter | Default Arguments |
|---|---|---|
| `rs` | `rustfmt` | `[]` |
| `py` | `ruff` | `["format", "--stdin-filename", "$FILENAME", "-"]` |
| `js`, `jsx`, `ts`, `tsx`, `css`, `html`, `md`, `yaml`, `yml` | `prettier` | `["--stdin-filepath", "$FILENAME"]` |
| `go` | `gofmt` | `[]` |
| `c`, `h`, `cc`, `cpp`, `hpp` | `clang-format` | `["--assume-filename=$FILENAME"]` |
| `sh`, `bash` | `shfmt` | `[]` |
| `toml` | `taplo` | `["fmt", "-"]` |
| `json` | *(built-in)* | Pure-Blood `std.json.format_pretty` (zero external dependencies) |

### Customizing & Disabling Formatters

Configure global formatting behavior under `[format]` and override or add any file extension under `[format.<ext>]` in `config.toml`:

```toml
[format]
format_on_save = true   # format automatically before :w / :wq (default: false)
timeout_ms = 2000       # kill runaway formatters after 100..=30000 ms (default: 2000)

[format.ts]
command = "biome"
args = ["format", "--stdin-file-path", "$FILENAME"]

[format.json]
enabled = false         # disable a built-in preset for a specific filetype
```

Supported placeholders inside `args`:
- `$FILENAME` — active buffer's absolute file path (or `untitled.<ext>` if unnamed)
- `$DIRNAME` — parent directory of the active file (or `cwd`)
- `$CWD` — editor working directory

If a formatter is missing, times out, or exits non-zero (e.g. due to a syntax error), the buffer is left untouched, the first line of `stderr` is shown in the status bar, and `:w` still saves your file cleanly so work is never lost.

## Plugins

`bvim` runs plugins **out-of-process** over `Content-Length`-framed JSON-RPC 2.0 on stdin/stdout (just like LSP). Plugins are compiled native Blood binaries using the `bvim.plugin` SDK — so they are fast, crash-isolated, non-blocking, and can be unit-tested headlessly with `blood test`.

### Using Plugins

1. **Build or install the plugin binary.** To try the bundled example plugin (`plugins/wordcount/`):

   ```sh
   blood build bvim_wordcount.main -o ./plugins/wordcount/wordcount
   ```

2. **Declare it in `config.toml`** under `[[plugins]]`:

   ```toml
   [[plugins]]
   name = "wordcount"
   command = "./plugins/wordcount/wordcount" # supports ~/, relative paths, absolute paths, or $PATH lookup
   args = []                                 # optional CLI arguments passed to the plugin
   enabled = true                            # optional (defaults to true)
   config = { status_badge = true }          # optional per-plugin key/value config passed in plugin/init
   ```

3. **Bind plugin commands to keys (optional):**

   ```toml
   [keys.normal]
   "<Space>wc" = ":WordCount<CR>"
   "<Space>sl" = ":SortLines<CR>"
   ```

4. **Use inside `bvim`:**
   - `:Plugins` — open a floating popup showing every configured plugin, its status (`ready` / `starting` / `crashed`), its `:Commands`, and any default keymaps it exports.
   - `:WordCount` (or `:'<,'>WordCount` on a selection) — display line, word, character, and byte counts in a floating popup (press `<Esc>` to dismiss).
   - `:SortLines` (or `:'<,'>SortLines` on a selection) — sort the buffer or selected lines lexicographically as a single undoable edit (`u` to undo).
   - `:FindTodos` — open a fuzzy picker with live syntax-highlighted preview for every `TODO`/`FIXME` in the active buffer.
   - With `config = { status_badge = true }`, `wordcount` also maintains a live `[NW]` word-count badge in the statusline on `BufOpen`/`BufChanged`/`BufSave`.
   - Any plugin command can take arguments (`:MyCommand foo bar`), which are passed to the plugin as `args`.

### Bundled Agent Split Plugin (`plugins/agent`)

`plugins/agent` is a full example plugin using `bvim.plugin.run_stdio_ticked` that runs an interactive coding agent (default: `agy`) in a right-hand vertical split seeded with the active buffer's file/selection context, plus a live workspace watch mode:

```sh
blood build bvim_agent.main -o ./plugins/agent/agent
```

```toml
[[plugins]]
name = "agent"
command = "./plugins/agent/agent"
config = { cmd = "agy", layout = "vertical", auto_watch = "true", auto_reload = "true", auto_follow = "false" }
```

- `:Agent [prompt]` / `:'<,'>Agent [prompt]` (`<Space>aa`) — open the configured agent in a vertical split with the current file (or a temp snapshot if unnamed/dirty) + visual line range as initial context, and capture a watch baseline.
- `:AgentSend [note]` / `:'<,'>AgentSend [note]` (`<Space>as`) — send the active file/selection into the running agent split.
- `:AgentChanges` (`<Space>ac`) — open `bvim.picker` listing every Created (`[A]`), Modified (`[M]`), and Deleted (`[D]`) file since the baseline with `+added -deleted` counts and jump-to-hunk preview.
- `:AgentDiff [path]` (`<Space>ad`) — open a syntax-highlighted `.diff` split showing exact agent edits against the baseline.
- `:AgentWatch` (`<Space>aw`) — toggle live watch mode on/off (updates the statusline badge `Agent: N files (+A -D)` and reloads clean open buffers automatically).
- `:AgentReset` — snapshot current disk state as the new baseline between turns.
- `:AgentFocus` (`<Space>at`) — refocus the running agent terminal split.

### Developing a Plugin in Blood

#### 1. Create a Blood package

Create a folder (for example `plugins/hello/`) and add it to `workspace.blood` (or depend on `bvim.plugin` from your own workspace):

**`plugins/hello/package.blood`**
```blood
Package {
    name: "bvim_hello"
    version: "0.1.0"
    entry: "bvim_hello.main"
    caps: [.Process, .Stdio]
    deps: [
        Dep { name: "bvim.plugin", caps: [.Process, .Stdio] }
    ]
}
```

#### 2. Implement commands and events with `bvim.plugin.run_stdio`

Keep your command/event handlers as pure functions (`(name, args, ctx) -> Vec<Action>`) so they are trivial to unit-test, and wire them to stdio in `main()`:

**`plugins/hello/main.blood`**
```blood
namespace bvim_hello

priv fn manifest() -> bvim.plugin.Manifest {
    bvim.plugin.Manifest {
        name: "hello",
        version: "0.1.0",
        commands: [
            bvim.plugin.CommandSpec {
                name: "Hello",
                description: "Greet the user or insert a banner",
            },
        ],
        events: ["BufSave"], // optional: subscribe to "BufOpen" and/or "BufSave"
    }
}

priv fn handle_command(name: str, args: str, ctx: bvim.plugin.Context) -> Vec<bvim.plugin.Action> {
    if name == "Hello" {
        let who = if args.is_empty() { "world" } else { args }
        let file = ctx.path ?? "[No Name]"
        return [
            .ShowPopup { title: "Hello", text: "Hello, $who!\nFile: $file (line ${ctx.line + 1})" },
            .Notify { message: "Greeted $who", is_error: false },
        ]
    }
    [.Notify { message: "Unknown command: $name", is_error: true }]
}

priv fn handle_event(kind: str, ctx: bvim.plugin.Context) -> Vec<bvim.plugin.Action> {
    if kind == "BufSave" {
        let file = ctx.path ?? "[No Name]"
        return [.Notify { message: "hello plugin saw save: $file", is_error: false }]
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

#### 3. Test, build, and enable

Write pure tests in `plugins/hello/hello_tests.blood` calling `handle_command` directly with a synthetic `bvim.plugin.Context`, then build and add the binary to `config.toml`:

```sh
blood check plugins/hello
blood test plugins/hello
blood lint plugins/hello
blood build bvim_hello.main -o ./plugins/hello/hello
```

```toml
[[plugins]]
name = "hello"
command = "./plugins/hello/hello"
```

#### Plugin SDK Reference (`bvim.plugin` v2)

- **Runners:**
  - `bvim.plugin.run_stdio(manifest, on_command, on_event)` — stateless plugins.
  - `bvim.plugin.run_stdio_stateful<S>(manifest, mut state, on_init, on_command, on_event)` — stateful plugins receiving `InitParams { version, cwd, config }` (from `[[plugins]].config`) and able to emit startup actions.
  - `bvim.plugin.run_stdio_ticked<S>(manifest, mut state, tick_ns, on_init, on_command, on_event, on_tick)` — stateful plugins with a periodic `on_tick` loop for background watchers pushing async `editor/apply` actions.
- **`Manifest` fields:** `name`, `version`, `commands: Vec<CommandSpec>`, `events: Vec<str>`, and optional `keymaps: Vec<KeymapSpec>` (`mode`: `"normal"|"insert"|"visual"`, `lhs` supporting single-key and multi-key sequences such as `"<Space>wc"` or `"<Leader>sl"`, `rhs`, `description`; user `[keys.*]` entries in `config.toml` always take precedence).
- **`Context` fields** passed to command and event handlers (with helpers `ctx.lines()`, `ctx.current_line()`, `ctx.word_under_cursor()`, `ctx.selected_text()`):
  - `buf_id: u64`, `path: Option<str>`, `line: u64`, `col: u64`, `text: str`
  - `cwd: str`, `filetype: str`, `mode: str`, `selection: Option<Selection>` (`{ start_byte, end_byte, text }`, populated automatically for visual selections and `:'<,'>Command`)
- **Supported `Action` variants** (applied atomically; buffer edits are undoable with `u`):
  - `.Notify { message, is_error }` — show a status bar message
  - `.ShowPopup { title, text }` — show a titled floating popup anchored near the cursor
  - `.InsertText { text }` — insert text at the current cursor offset
  - `.ReplaceBuffer { text }` — replace the entire active buffer
  - `.ReplaceRange { start_byte, end_byte, text }` — replace a byte range in the active buffer
  - `.Goto { line, col }` — move cursor to a 0-based `(line, utf16_col)` position
  - `.OpenFile { path }` / `.OpenSplit { path, vertical }` — open a file in the current pane or a vertical/horizontal split
  - `.OpenPicker { title, items }` — open `bvim.picker` with custom `PickerItem { label, path, line, col }` candidates and live preview
  - `.SetExtmarks { ns, marks }` / `.ClearExtmarks { ns }` — highlight byte ranges (`"search"|"error"|"warn"|"selection"|"user"`) in a plugin-isolated namespace
  - `.SetStatusBadge { text }` — show or clear (`""`) a per-plugin badge in the statusline
  - `.SetClipboard { text }` — write text to the OS / OSC 52 clipboard
  - `.ExecCommand { command }` — invoke a built-in `:Ex` command
  - `.OpenTerminal { cmd, vertical }` / `.SendTerminal { text }` / `.FocusTerminal` — launch, send input to, and focus an embedded vertical or horizontal terminal split
  - `.ReloadFile { path }` — reload an open unmodified buffer from disk in-place
- **Lifecycle events:** `"BufOpen"`, `"BufSave"`, `"BufChanged"` (debounced), `"BufClose"`, `"CursorMoved"` (debounced).

See [plugins/wordcount/main.blood](plugins/wordcount/main.blood) and [plugins/agent/main.blood](plugins/agent/main.blood) for complete working examples, [docs/plugin-plan.md](docs/plugin-plan.md) for the wire-level JSON-RPC 2.0 specification (any executable speaking this protocol over stdio can also act as a `bvim` plugin), and the bundled AI agent skill at [.agents/skills/bvim-plugin/SKILL.md](.agents/skills/bvim-plugin/SKILL.md) for guided plugin scaffolding and verification.

## Keybindings & Commands

| Area | Keys / Commands |
|---|---|
| **Modes** | `i`, `a`, `I`, `A`, `o`, `O`, `v`, `V`, `<C-v>` (Visual-Block), `:`, `/`, `?`, `<Esc>` |
| **Motions** | `h/j/k/l`, arrows, `w/b/e`, `0/^/$`, `gg/G`, `f/F/t/T`, `;`/`,`, `{`/`}`, `%`, `<C-d>`/`<C-u>`, `PageUp`/`PageDown`, `zz`/`zt`/`zb` (all with counts) |
| **Operators, Comments & Objects** | `d`, `c`, `y`, `>`, `<`, `gc`/`gcc`/`<Space>/` (toggle comments), `dd/cc/yy/>>/<<`, `D/C/Y/s/S/x/X/r/J`, `p/P`, Visual-Block `d/y/p/r/I/A/c`, `iw/aw`, `i"/a"`, `i'/a'`, `` i`/a` ``, `i(/a(`, `i[/a[`, `i{/a{`, `i</a<` |
| **Undo, Repeat, Macros & Registers** | `u`, `<C-r>`, `.`, `q{a-zA-Z}` / `q` (record/append/stop), `[count]@{a-z}` / `@@` (replay), `"{reg}`, `"+`/`"*` (OSC 52 + native/WSL clipboard), `"_` (black-hole) |
| **Agent & Clipboard Copy** | `<Space>af` (copy `relpath#L<n>`), `<Space>aF` (copy `/abspath#L<n>`), Visual `<Space>ac` (copy fenced markdown code block with dynamic backticks), Visual `<Space>ay` (yank selection to clipboard & notify), Visual `<Space>y` (silent yank selection to clipboard) |
| **Marks & Jump List** | `m{a-z}`, `` `{a-z} ``, `'{a-z}`, `<C-o>`, `<C-i>` |
| **Buffers & Splits** | `:e <file>`, `:enew`, `<Tab>` / `:bn` / `]b`, `<S-Tab>` / `:bp` / `[b`, `:b <n>`, `:bd[!]`, `:ls`, `:wa`/`:wall`, `:set tabline=auto\|always\|never`, clickable tabline, `:vsplit`/`:vsp`/`:vs [file]`, `:split`/`:sp [file]`, `<C-h/j/k/l>`, `<C-w>v/s/h/j/k/l/w/q/=/d` |
| **Fuzzy Picker** | `<Space>ff` / `<C-p>` / `:Files`, `<Space>fb` / `:Buffers`, `<Space>fw` / `:Grep`, `<Space>fs` / `gO` / `:Symbols`, `<Space>fS` / `:WSymbols`, `<Space>fd` / `:Diagnostics`, `<C-d>`/`<C-u>` or `PageDown`/`PageUp` (scroll preview), `<Alt-p>` (toggle preview), `<C-v>`/`<C-s>` (open in vsplit/split) |
| **File Explorer (`mini.files`)** | `<Space>ee` (from cwd), `<Space>ef` / `-` / `:Ex` (from current file), `j/k` move, `l`/`Enter` open/drill, `h`/`-` parent, `v`/`s` split, `a` create, `r` rename, `d` delete, `H` hidden, `q`/`<Esc>` close |
| **Completion & Signature Help** | Auto-shown in Insert mode (`LSP` + `PATH` + `BUF` + inline ghost text + side doc card), `<C-n>` / `<C-Space>` (manual trigger), `<Down>`/`<C-n>` & `<Up>`/`<C-p>` (wrap navigate), `<Enter>`/`<Tab>`/`<C-y>` (accept & expand snippet), `<C-e>` (cancel menu), `(` / `,` (LSP signature help), `:` `<Tab>` / `<S-Tab>` (Ex command / plugin / path / buffer / `:set` completion) |
| **LSP** | `K` / `:Hover`, `gd` / `:Def`, `gr` / `:Refs`, `<Space>rn` / `:Rename <name>`, `<Space>ca` / `:CodeAction`, `gO` / `<Space>fs` / `:Symbols`, `<Space>fS` / `:WSymbols`, `<Space>fd` / `:Diagnostics`, `:LspInfo`, `<Space>d` / `<C-w>d` (line diagnostic float), `]d` / `[d` (next/prev diagnostic) |
| **Formatter** | `<Space>fm` / `:Format` / `:fmt` (format active buffer), `:FormatToggle` (toggle format-on-save), `:w!` (save without formatting) |
| **Search, Substitute & Ex** | `/pattern`, `?pattern`, `n`, `N`, `*`, `:noh`, `:[range]s/pat/repl/[g][i][c][n]` (with live preview & `:'<,'>s`), `:w [file]`, `:wa`, `:q`, `:q!`, `:wq`, `:qa[!]`, `:<line>`, `:set nu\|nonu\|rnu\|nornu`, `:set clipboard=unnamedplus\|off`, `:set theme=light\|dark\|ansi`, `:reload` |
| **Embedded Terminal** | `:term [cmd]` / `:terminal [cmd]` (bottom split), `:vterm [cmd]` / `:vterminal [cmd]` (right vertical split), `<C-w>t` / `:termfocus` (refocus terminal), `<C-\><C-n>` or `<C-q>` (Terminal-Normal), `i`/`a` (Terminal-Insert), `q` (close), `<Esc>` / `h` (focus editor) |
| **Plugins** | `:Plugins` (list loaded plugins & commands), plus any plugin-registered `:Command [args]` (e.g. `:WordCount`, `:SortLines`, `:Agent`, `:AgentChanges`, `:AgentDiff`, `:AgentWatch`) |

## Workspace Layout

```text
bvim/
├── workspace.blood          # Workspace members & toolchain pin (0.0.28)
├── app/                     # Thin pkg/terminal host shell, renderer, I/O, overlays
├── pkg/
    ├── text/                # bvim.text (caps: []) — Rope, UndoTree, Extmarks, Buffer
    ├── core/                # bvim.core (caps: []) — Modal state machine, motions, buffers, splits
    ├── highlight/           # bvim.highlight (caps: []) — pkg/syntax 13-language highlighting
    ├── config/              # bvim.config (caps: []) — pkg/toml config schema & validator
    ├── picker/              # bvim.picker — pkg/walk + pkg/fuzzy + pkg/regex picker
    ├── explorer/            # bvim.explorer — mini.files-style Miller-column explorer
    ├── git_gutter/          # bvim.git_gutter — pkg/git + pkg/diff branch & gutter signs
    ├── lsp/                 # bvim.lsp — pkg/jsonrpc + PipeChild stdio LSP client
    ├── term_pane/           # bvim.term_pane — pkg/pty + pkg/vt embedded terminal
    ├── format/              # bvim.format — external stdin/stdout formatter runner & presets
    ├── complete/            # bvim.complete — blink.cmp-style multi-source completion engine
    └── plugin/              # bvim.plugin — JSON-RPC 2.0 plugin protocol, SDK & host manager
├── plugins/
│   ├── wordcount/           # Example Blood plugin (:WordCount, :SortLines, :FindTodos)
│   └── agent/               # Example Blood plugin (:Agent split with agy + live watch mode)
├── .agents/skills/
│   └── bvim-plugin/         # Agent skill for developing & testing bvim plugins
└── docs/
    └── plugin-plan.md       # Out-of-process Blood plugin architecture & protocol
```

## Development

```sh
blood test        # Run all unit, property, MemFs, LSP, PTY, and headless grid tests
blood check       # Type-check and verify capability/ownership rules across all packages
blood lint        # Check Blood style and idioms (0 findings target)
```

## License

MIT — see [LICENSE](LICENSE).
