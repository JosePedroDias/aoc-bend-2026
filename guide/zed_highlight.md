# Bend highlighting in Zed

How "Bend 2" support gets into Zed on this machine — written after installing it
for real (Zed 1.30.2, Bend 2.0.40, November 2026), including the step that cost
a restart. Nothing here is official: bend-lang.com ships no editor grammar at
all, and the bend repo only has `bend-fmt-lsp`, a formatting-only language
server.

## The one trap to remember

**Dropping a folder into `~/Library/Application Support/Zed/extensions/dev/`
does nothing.** Zed does not scan that directory on startup; dev extensions
are registered through the `zed: install dev extension` action, which compiles
the extension in place and records it in Zed's internal database. A manually
placed folder is silently ignored (verified: the log showed Zed loading exactly
its 12 registered extensions and nothing about the folder).

Also: the Zed extension store's extension named just **"Bend"** is the old
**Bend 1** grammar (wrong language; its repository URL is a template:
`github.com/your-name/my-zed-extension`). Do not install it — if it is ever
installed, `.bend` files light up with the wrong syntax. The working extension
is the community **`bend2-zed`** (id `bend2`), which is *not* in the store: it
only installs as a dev extension.

## What is installed here

| Thing | Where |
| --- | --- |
| Extension source (dev extension) | `~/Personal/bend2-zed` |
| Compiled extension (built in place) | `~/Personal/bend2-zed/extension.wasm` |
| Tree-sitter grammar checkout | `~/Personal/bend2-zed/grammars/bend2` |
| Grammar + extension runtime dir | `~/Library/Application Support/Zed/extensions/work/bend2/` (`bend2.wasm`, `launch.log`) |
| Zed log | `~/Library/Logs/Zed/Zed.log` (not under Application Support) |
| Zed settings | `~/.config/zed/settings.json` |

The extension pins its pieces: the grammar is `Soulthym/tree-sitter-bend2` at
rev `997ec08…`, and the language server is `bend2-lsp` **v0.7.0** from
`IlyaGulya/bend2-lsp-rs` GitHub releases (an `aarch64-apple-darwin` binary
exists; both pins verified reachable). Zed compiles the extension with the
`wasm32-wasip2` Rust target and the grammar with `wasm32-unknown-unknown`.

## Installing from scratch

1. **Requirements.** Zed, and rustup-managed Rust (this Mac has Homebrew's
   `rustup` formula, which counts; a plain `brew install rust` does not —
   Zed's docs say non-rustup builds must provide the wasm target yourself).
   With rustup, Zed installs the `wasm32-wasip2` target automatically; to do
   it by hand:

   ```sh
   rustup target add wasm32-wasip2        # the extension crate
   # wasm32-unknown-unknown is already installed for the grammar
   ```

2. **Clone the extension:**

   ```sh
   git clone https://github.com/IlyaGulya/bend2-zed ~/Personal/bend2-zed
   ```

3. **Optional pre-flight** — catch compile errors before the click and warm
   the cargo cache (~20 s):

   ```sh
   cd ~/Personal/bend2-zed
   cargo build --target wasm32-wasip2 --release
   ```

4. **Register it (the step that matters):** `cmd-shift-p` →
   **`zed: install dev extension`** → pick `~/Personal/bend2-zed`. Zed
   compiles the crate in place, fetches and compiles the pinned grammar, and
   registers the "Bend 2" language. The success trail in `Zed.log` reads:

   ```
   [extension::extension_builder] checking out bend2 parser
   [extension::extension_builder] compiling bend2 parser
   [extension::extension_builder] compiled Rust extension ".../bend2-zed"
   [extension::extension_builder] compiled grammar bend2 for extension "..."
   [extension::extension_builder] finished compiling extension "..." in 27.93s
   ```

5. **Open any `.bend` file** — on first open Zed downloads the language
   server binary. Highlighting works even if that download fails.

### Verifying it took

- The language selector (bottom-right of an open `.bend` buffer) shows
  **Bend 2**.
- `cmd-shift-x` (extensions page) lists it under **dev extensions**.
- `~/Library/Application Support/Zed/extensions/work/bend2/` exists, with
  `launch.log`.

## What you get

- **Highlighting** from the pinned tree-sitter grammar: `#` comments, dotted
  names (`IO.print`), law templates, typed lets, the `?` unsafe suffix and the
  GPU `!` as separate tokens — plus bracket matching and an outline view.
  The extension's language config matches the real lexer: `#` line comments,
  indentation after a trailing `:`, 2-space soft tabs.
- **Language server** (`bend2-lsp`): hover, completion, go-to-definition,
  references, rename, formatting, and **compiler diagnostics** — but it does
  not bundle the compiler: `bend` must be findable for diagnostics. This
  machine's `bend` lives at `~/.bend/bin/bend`, which a Dock-launched Zed may
  not see in its PATH (it was added via fish). If diagnostics do not appear,
  point the server at it in `~/.config/zed/settings.json`, inside the
  existing `"lsp"` object:

  ```json
  "bend2": {
    "settings": {
      "bend2-lsp": {
        "compilerPath": "/Users/jdi14/.bend/bin/bend",
        "compilerArguments": []
      }
    }
  }
  ```

## Updating

```sh
cd ~/Personal/bend2-zed && git pull
```

then `cmd-shift-p` → **`zed: rebuild dev extension`** (dev extensions build in
place, so this re-reads the pulled source; restart the language server if it
was running). Zed caches the grammar clone in `~/Personal/bend2-zed/grammars/`:
if a rebuild reports *"already exists, but is not a git clone"*, the cached
checkout's origin no longer matches the pin — move `grammars/bend2` aside and
rebuild.

## Removing it

`cmd-shift-x` → **Bend 2** → uninstall (it is a dev extension), then optionally
delete `~/Personal/bend2-zed`.

## Troubleshooting

- **No highlighting, no "Bend 2" in the language selector** — the extension
  was never registered. Redo step 4 above. (If you manually copied the folder
  into `extensions/dev/`, remove it first.)
- **`.bend` files highlight with the wrong syntax** — the legacy store
  extension "Bend" (Bend 1) is installed; uninstall it from the extensions
  page.
- **Extension compiles but the LSP never starts** — check
  `~/Library/Application Support/Zed/extensions/work/bend2/launch.log`, and
  confirm the download isn't blocked (the binary comes from
  `IlyaGulya/bend2-lsp-rs` releases).
- **Logs** — `zed: open log`, or run Zed from a terminal with `zed --foreground`
  for verbose output while debugging the extension.

## Alternatives, if this one rots

`ericfode/zed-bend2` (Zed, tree-sitter + compiler-backed server) and
`chhoumann/zed-bend` (Zed, id `bend`, highlighting plus the `bolt` language
server) are the other maintained Zed options; for VS Code there are
`kbrianps/bend-vscode` and `Giulio2002/bend-vscode`. The `awesome-bend` list
(777genius/awesome-bend, updated November 2026) tracks all of these, along
with the standalone `bend2-lsp` and the official `bend-fmt-lsp`. Beware
anything that predates Bend 2 (`def` without `:` bodies, `main =` style): it
highlights the old language.
