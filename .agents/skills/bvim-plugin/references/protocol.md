# `bvim` Plugin Wire Protocol Reference

Plugins communicate with `bvim` over **stdin** (host -> plugin) and **stdout** (plugin -> host) using `Content-Length`-framed JSON-RPC 2.0 messages, identical to LSP framing.

## Framing

Every message on stdin and stdout has the format:

```text
Content-Length: <byte_length>\r\n
\r\n
<utf8_json_payload>
```

`<byte_length>` is the exact UTF-8 byte length of `<utf8_json_payload>`. Do not write non-protocol output to `stdout`; use `stderr` for debug logging.

## Handshake (`plugin/init`)

Immediately after spawning the plugin, `bvim` sends:

```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "method": "plugin/init",
  "params": { "version": 1, "cwd": "/path/to/workspace" }
}
```

The plugin responds with its `Manifest`:

```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "result": {
    "name": "wordcount",
    "version": "0.1.0",
    "commands": [
      { "name": "WordCount", "description": "Show buffer stats" }
    ],
    "events": ["BufSave"]
  }
}
```

`bvim` marks the plugin `ready` once this response arrives.

## Commands (`plugin/command`)

When the user runs `:<Name> [args]`, `bvim` dispatches to the first ready plugin that registered `<Name>`:

```json
{
  "jsonrpc": "2.0",
  "id": 2,
  "method": "plugin/command",
  "params": {
    "name": "WordCount",
    "args": "",
    "context": {
      "buf_id": 1,
      "path": "notes.txt",
      "line": 0,
      "col": 0,
      "text": "hello world\n"
    }
  }
}
```

The plugin responds with `{ "actions": [...] }`:

```json
{
  "jsonrpc": "2.0",
  "id": 2,
  "result": {
    "actions": [
      { "kind": "show_popup", "title": "WordCount", "text": "Lines: 1\nWords: 2" },
      { "kind": "notify", "message": "WordCount: 1L 2W", "is_error": false }
    ]
  }
}
```

## Events (`plugin/event`) and Push Actions (`editor/apply`)

When a subscribed lifecycle event fires (`"BufOpen"`, `"BufSave"`), `bvim` sends a notification:

```json
{
  "jsonrpc": "2.0",
  "method": "plugin/event",
  "params": {
    "kind": "BufSave",
    "context": { "buf_id": 1, "path": "notes.txt", "line": 0, "col": 0, "text": "..." }
  }
}
```

To react asynchronously to an event (or push actions at any time), the plugin sends an `editor/apply` notification:

```json
{
  "jsonrpc": "2.0",
  "method": "editor/apply",
  "params": {
    "actions": [
      { "kind": "notify", "message": "Linted notes.txt", "is_error": false }
    ]
  }
}
```

## Action Object Schemas

| `kind` | Fields |
|---|---|
| `"notify"` | `"message": string`, `"is_error": bool` |
| `"show_popup"` | `"title": string`, `"text": string` |
| `"insert_text"` | `"text": string` |
| `"replace_buffer"` | `"text": string` |
| `"replace_range"` | `"start_byte": u64`, `"end_byte": u64`, `"text": string` |
| `"goto"` | `"line": u64`, `"col": u64` (0-based line, UTF-16 column) |
| `"open_file"` | `"path": string` |
| `"open_split"` | `"path": string`, `"vertical": bool` |
| `"open_picker"` | `"title": string`, `"items": [{ "label", "path", "line", "col" }]` |
| `"set_extmarks"` | `"ns": string`, `"marks": [{ "start_byte", "end_byte", "kind" }]` |
| `"clear_extmarks"` | `"ns": string` |
| `"set_status_badge"` | `"text": string` |
| `"set_clipboard"` | `"text": string` |
| `"exec_command"` | `"command": string` |
| `"open_terminal"` | `"cmd": string`, `"vertical": bool` |
| `"send_terminal"` | `"text": string` |
| `"focus_terminal"` | *(none)* |
| `"reload_file"` | `"path": string` |

## Shutdown (`plugin/shutdown`)

On editor exit, `bvim` sends a notification and closes the plugin's stdin:

```json
{ "jsonrpc": "2.0", "method": "plugin/shutdown" }
```

The plugin should exit cleanly on `plugin/shutdown` or stdin EOF.
