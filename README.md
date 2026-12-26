# `bvim`

A fast, batteries-included, Neovim-inspired modal text editor written in **[Blood](https://github.com/anomalyco/blood)** (`v0.0.23`).

`bvim` pairs Vim modal editing, split windows, fuzzy picking, 13-language syntax highlighting, native Git diff signs, an async LSP client, declarative TOML configuration with live hot-reload, and an embedded `:terminal` emulator — built on a pure, capability-free headless core (`caps: []`) with zero garbage collector and no embedded scripting VM.

## Highlights

- **Verified Text Engine (`bvim.text`, `caps: []`):** Two-level chunked B-tree rope over UTF-8 with cached byte, line, char, and UTF-16 summaries, a branching undo/redo tree, and anchored extmarks — property-tested against a string oracle using `std.Tape`.
- **Vim Modal Core (`bvim.core`, `caps: []`):** Normal, Insert, Visual, Visual-Line, Command, and Search modes; composable counts, motions, operators, text objects, registers, dot-repeat (`.`), jump list (`<C-o>`/`<C-i>`), buffer-local marks (`m{a-z}`/`` `{a-z} ``/`'{a-z}`), regex search (`pkg/regex`), multi-buffer management, and binary split-window layouts.
- **Built-In Fuzzy Picker (`bvim.picker`):** `.gitignore`-aware file finder (`pkg/walk` + `pkg/fuzzy`), buffer switcher, and live regex grep overlay.
- **Miller-Column File Explorer (`bvim.explorer`):** `mini.files`-inspired floating 3-column explorer (`[ Parent | Active | Live Preview ]`) with syntax-highlighted file previews, directory drill-down (`h`/`l`), split opening (`v`/`s`), and inline create/rename/delete (`a`/`r`/`d`).
- **Instant Syntax Highlighting (`bvim.highlight`, `caps: []`):** Zero-allocation line lexer (`pkg/syntax`) covering Blood, Rust, C/C++, Python, TypeScript/JavaScript, JSON, YAML/TOML, SQL, Shell, Diff, Swift, and Kotlin, with built-in Dark (Catppuccin Mocha) and Light (Catppuccin Latte) themes.
- **Native Git Integration (`bvim.git_gutter`):** Read-only local Git branch detection and live per-line `+`/`~`/`_` gutter diff signs via `pkg/git` + `pkg/diff` — zero shell-outs.
- **Async LSP Client (`bvim.lsp`):** Stdio Language Server Protocol client on `pkg/jsonrpc` + `std.sys.PipeChild` with automatic `blood lsp` startup (plus Rust, Python, TypeScript, and C/C++ defaults), live diagnostics (`E`/`W` gutter signs + SGR undercurl + active-line messages), floating Hover cards, go-to-definition, and Insert completion popups.
- **Declarative TOML Config (`bvim.config`, `caps: []`):** Schema-validated `config.toml` (`pkg/toml`) with live hot-reload and safe fallback to the last valid configuration on syntax/validation errors.
- **Embedded `:terminal` (`bvim.term_pane`):** Interactive bottom split terminal powered by `pkg/pty` and pure-Blood `pkg/vt` VT500/xterm emulation with Terminal-Insert and Terminal-Normal modes.
- **Blood Plugin System (`bvim.plugin`):** Write native Blood plugins compiled with `blood build` and running out-of-process over `Content-Length`-framed JSON-RPC 2.0 stdio — crash-isolated, non-blocking, and declared via `[[plugins]]` in `config.toml`. Includes an example plugin under `plugins/wordcount/` (`:WordCount`, `:SortLines`).

## Quick Start

### Prerequisites

- **Blood `0.0.23`** (`blood --version`)
- **Clang 16+** (for native builds)

### Build & Run

```sh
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
theme = "dark" # "dark" or "light"

[lsp.blood]
command = "blood"
args = ["lsp"]

[keys.normal]
"<C-s>" = ":w<CR>"

[keys.insert]
"<C-s>" = "<Esc>:w<CR>"

[[plugins]]
name = "wordcount"
command = "./plugins/wordcount/wordcount"
```

## Writing Plugins in Blood

`bvim` supports out-of-process plugins written in Blood via the `bvim.plugin` SDK (`pkg/plugin`). Plugins communicate over framed JSON-RPC 2.0 on stdio, register custom `:Commands` and buffer lifecycle events (`BufOpen`, `BufSave`), and return atomic editor actions (`Notify`, `ShowPopup`, `InsertText`, `ReplaceBuffer`, `ReplaceRange`, `Goto`, `OpenFile`).

Build the bundled example plugin (`plugins/wordcount/`) and enable it in `config.toml`:

```sh
blood build bvim_wordcount.main -o ./plugins/wordcount/wordcount
```

Then run `:Plugins`, `:WordCount`, or `:SortLines` inside `bvim`. See [docs/plugin-plan.md](docs/plugin-plan.md) for the full protocol and SDK design.

## Keybindings & Commands

| Area | Keys / Commands |
|---|---|
| **Modes** | `i`, `a`, `I`, `A`, `o`, `O`, `v`, `V`, `:`, `/`, `?`, `<Esc>` |
| **Motions** | `h/j/k/l`, arrows, `w/b/e`, `0/^/$`, `gg/G`, `f/F/t/T`, `;`/`,`, `{`/`}`, `%`, `<C-d>`/`<C-u>`, `PageUp`/`PageDown` (all with counts) |
| **Operators & Objects** | `d`, `c`, `y`, `>`, `<`, `dd/cc/yy/>>/<<`, `D/C/Y/s/S/x/X/r/J`, `p/P`, `iw/aw`, `i"/a"`, `i'/a'`, `` i`/a` ``, `i(/a(`, `i[/a[`, `i{/a{`, `i</a<` |
| **Undo, Repeat & Registers** | `u`, `<C-r>`, `.`, `"{reg}` |
| **Marks & Jump List** | `m{a-z}`, `` `{a-z} ``, `'{a-z}`, `<C-o>`, `<C-i>` |
| **Buffers & Splits** | `:e <file>`, `:enew`, `:bn`, `:bp`, `:b <n>`, `:bd[!]`, `:ls`, `:vsplit [file]`, `:split [file]`, `<C-w>v/s/h/j/k/l/w/q/=` |
| **Fuzzy Picker** | `<Space>ff` / `<C-p>` / `:Files`, `<Space>fb` / `:Buffers`, `<Space>fw` / `:Grep` |
| **File Explorer (`mini.files`)** | `<Space>ee` (from cwd), `<Space>ef` / `-` / `:Ex` (from current file), `j/k` move, `l`/`Enter` open/drill, `h`/`-` parent, `v`/`s` split, `a` create, `r` rename, `d` delete, `H` hidden, `q`/`<Esc>` close |
| **LSP** | `K` / `:Hover`, `gd` / `:Def`, `<C-n>` / `<C-Space>` (Insert completion), `]d` / `[d` (next/prev diagnostic) |
| **Search & Ex** | `/pattern`, `?pattern`, `n`, `N`, `*`, `:noh`, `:w [file]`, `:q`, `:q!`, `:wq`, `:qa[!]`, `:<line>`, `:set nu\|nonu\|rnu\|nornu`, `:set theme=light\|dark`, `:reload` |
| **Embedded Terminal** | `:term [cmd]` / `:terminal [cmd]`, `<C-\><C-n>` or `<C-q>` (Terminal-Normal), `i`/`a` (Terminal-Insert), `q` (close), `<Esc>` (focus editor) |
| **Plugins** | `:Plugins` (list loaded plugins & commands), plus any plugin-registered `:Command [args]` (e.g. `:WordCount`, `:SortLines`) |

## Workspace Layout

```text
bvim/
├── workspace.blood          # Workspace members & toolchain pin (0.0.23)
├── app/                     # Thin pkg/terminal host shell, renderer, I/O, overlays
└── pkg/
    ├── text/                # bvim.text (caps: []) — Rope, UndoTree, Extmarks, Buffer
    ├── core/                # bvim.core (caps: []) — Modal state machine, motions, buffers, splits
    ├── highlight/           # bvim.highlight (caps: []) — pkg/syntax 13-language highlighting
    ├── config/              # bvim.config (caps: []) — pkg/toml config schema & validator
    ├── picker/              # bvim.picker — pkg/walk + pkg/fuzzy + pkg/regex picker
    ├── explorer/            # bvim.explorer — mini.files-style Miller-column explorer
    ├── git_gutter/          # bvim.git_gutter — pkg/git + pkg/diff branch & gutter signs
    ├── lsp/                 # bvim.lsp — pkg/jsonrpc + PipeChild stdio LSP client
    ├── term_pane/           # bvim.term_pane — pkg/pty + pkg/vt embedded terminal
    └── plugin/              # bvim.plugin — JSON-RPC 2.0 plugin protocol, SDK & host manager
├── plugins/
│   └── wordcount/           # Example Blood plugin (:WordCount, :SortLines)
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
