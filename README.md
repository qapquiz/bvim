# `bvim`

A Neovim-inspired modal text editor written in **Blood (`v0.0.23`)**, built on a pure capability-free headless core (`bvim.text`, `bvim.core`) and a thin `pkg/terminal` host shell (`app`).

## Architecture

- **`pkg/text` (`bvim.text`, `caps: []`):** Two-level chunked B-tree rope with cached byte/line/char/UTF-16 summaries, branching undo/redo tree, and anchored extmarks. Property-tested against a string oracle using `std.Tape`.
- **`pkg/core` (`bvim.core`, `caps: []`):** Modal state machine (Normal, Insert, Visual, Visual-Line, Command, Search), composable counts/motions/operators/text-objects, registers, dot-repeat (`.`), regex search (`pkg/regex`), and Ex commands.
- **`app` (`bvim`, `bvim.main`):** Terminal shell using `pkg/terminal` (raw mode, alternate screen, Kitty/VT input decoding, bracketed paste, damaged-row diff rendering, mode cursor shapes) and `std.sys.Fs` file I/O (tested headlessly with `std.sys.MemFs`).

## Build & Run

```sh
blood test
blood check && blood lint
blood build bvim.main -o ./bvim
./bvim path/to/file.blood
```

## Implemented Keys (Phases 0–2)

- **Modes:** `i`, `a`, `I`, `A`, `o`, `O`, `v`, `V`, `:`, `/`, `?`, `<Esc>`
- **Motions (with counts):** `h/j/k/l`, arrows, `w/b/e`, `0/^/$`, `gg/G`, `f/F/t/T`, `;`/`,`, `{`/`}`, `%`, `<C-d>`/`<C-u>`, `PageUp`/`PageDown`
- **Operators & Text Objects:** `d`, `c`, `y`, `>`, `<`, `dd/cc/yy/>>/<<`, `D/C/Y/s/S/x/X/r/J`, `p/P`, `iw/aw`, `i"/a"`, `i'/a'`, `` i`/a` ``, `i(/a(`, `i[/a[`, `i{/a{`, `i</a<`
- **Registers, Undo & Repeat:** `"{reg}`, `u`, `<C-r>`, `.`
- **Search:** `/pattern`, `?pattern`, `n`, `N`, `*`, `:noh`
- **Commands:** `:w [file]`, `:q`, `:q!`, `:wq`, `:x`, `:e <file>`, `:<line>`, `:set nu|nonu|rnu|nornu`
