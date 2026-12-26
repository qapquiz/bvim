# `bvim`

A Neovim-inspired, batteries-included modal text editor written in **Blood (`v0.0.23`)**, built on a pure capability-free headless core (`bvim.text`, `bvim.core`, `bvim.highlight`, `bvim.config`) and a thin `pkg/terminal` host shell (`app`).

## Architecture

- **`pkg/text` (`bvim.text`, `caps: []`):** Two-level chunked B-tree rope with cached byte/line/char/UTF-16 summaries, branching undo/redo tree, and anchored extmarks. Property-tested against a string oracle using `std.Tape`.
- **`pkg/core` (`bvim.core`, `caps: []`):** Modal state machine (Normal, Insert, Visual, Visual-Line, Command, Search), composable counts/motions/operators/text-objects, registers, dot-repeat (`.`), regex search (`pkg/regex`), multi-buffer management, jump list (`<C-o>`/`<C-i>`), buffer-local marks (`m{a-z}`/`` `{a-z} ``/`'{a-z}`), and binary split-window layouts.
- **`pkg/picker` (`bvim.picker`, `caps: [.Env, .Fs]`):** Built-in fuzzy file finder (`pkg/walk` honoring `.gitignore` + `pkg/fuzzy`), buffer switcher, and live regex grep picker.
- **`pkg/highlight` (`bvim.highlight`, `caps: []`):** 13-language syntax highlighting built on Blood's zero-allocation `pkg/syntax` line lexer (Blood, Rust, C/C++, Python, TS/JS, JSON, YAML/TOML, SQL, Shell, Diff, Swift, Kotlin).
- **`pkg/git_gutter` (`bvim.git_gutter`, `caps: [.Env, .Fs]`):** Pure-Blood read-only Git branch detection and live per-line diff gutter signs (`+`, `~`, `_`) via `pkg/git` + `pkg/diff` with zero shell-outs.
- **`pkg/lsp` (`bvim.lsp`, `caps: [.Process, .Fs, .Env]`):** Async Language Server Protocol client on `pkg/jsonrpc` + `std.sys.PipeChild` (auto-starts `blood lsp` for `.blood` files, diagnostics with undercurl + gutter signs, hover popup, go-to-definition, and insert completion).
- **`pkg/config` (`bvim.config`, `caps: []`):** Declarative TOML configuration (`config.toml` via `pkg/toml`) for editor options, dark/light themes, custom `[lsp.<lang>]` servers, and declarative keymaps with safe live hot-reload.
- **`pkg/term_pane` (`bvim.term_pane`, `caps: [.Env, .Process]`):** Embedded `:terminal` split pane combining `pkg/pty` (POSIX PTY / Windows ConPTY) and pure-Blood `pkg/vt` VT500/xterm emulation.
- **`app` (`bvim`, `bvim.main`):** Terminal shell using `pkg/terminal` (raw mode, alternate screen, Kitty/VT input decoding, bracketed paste, multi-pane diff rendering, floating overlays, mode cursor shapes) and `std.sys.Fs` file I/O.

## Build & Run

```sh
blood test
blood check && blood lint
blood build bvim.main -o ./bvim
./bvim [--config path/to/config.toml] [--clean] [files...]
```

## Implemented Keys (Phases 0–7)

- **Modes:** `i`, `a`, `I`, `A`, `o`, `O`, `v`, `V`, `:`, `/`, `?`, `<Esc>`
- **Motions (with counts):** `h/j/k/l`, arrows, `w/b/e`, `0/^/$`, `gg/G`, `f/F/t/T`, `;`/`,`, `{`/`}`, `%`, `<C-d>`/`<C-u>`, `PageUp`/`PageDown`
- **Operators & Text Objects:** `d`, `c`, `y`, `>`, `<`, `dd/cc/yy/>>/<<`, `D/C/Y/s/S/x/X/r/J`, `p/P`, `iw/aw`, `i"/a"`, `i'/a'`, `` i`/a` ``, `i(/a(`, `i[/a[`, `i{/a{`, `i</a<`
- **Registers, Undo, Marks & Jumps:** `"{reg}`, `u`, `<C-r>`, `.`, `m{a-z}`, `` `{a-z} ``, `'{a-z}`, `<C-o>`, `<C-i>`
- **Buffers & Splits:** `:e <file>`, `:enew`, `:bn`, `:bp`, `:b <n>`, `:bd[!]`, `:ls`, `:vsplit [file]`, `:split [file]`, `<C-w>v/s/h/j/k/l/w/q/=`
- **Fuzzy Picker:** `<C-p>` / `<Space>f` / `:Files`, `<Space>b` / `:Buffers`, `<Space>g` / `:Grep`
- **LSP:** `K` / `:Hover` (hover popup), `gd` / `:Def` (go to definition), `<C-n>` / `<C-Space>` in Insert (completion menu), `]d` / `[d` (next/prev diagnostic)
- **Config & Themes:** `~/.config/bvim/config.toml` (auto-reloaded), `:reload`, `:set theme=light|dark`, `--config <path>`, `--clean`
- **Embedded Terminal:** `:term [cmd]` / `:terminal [cmd]`, `<C-\><C-n>` or `<C-q>` (Terminal-Normal), `i`/`a` (Terminal-Insert), `q` (close pane), `<Esc>` (return focus to editor)
- **Search & Commands:** `/pattern`, `?pattern`, `n`, `N`, `*`, `:noh`, `:w [file]`, `:q`, `:q!`, `:wq`, `:qa[!]`, `:<line>`, `:set nu|nonu|rnu|nornu`
