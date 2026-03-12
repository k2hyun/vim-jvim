# vim-jvim

Structure-aware JSON editing in Vim — folding, JSONPath search, embedded JSON editing, JSONL support. No jq required.

<!-- TODO: Add demo GIF -->
<!-- ![vim-jvim demo](demo.gif) -->

## Features

- **Structure-aware folding** — Objects and arrays fold with summaries like `{ ... (3 keys, 8 lines) }`
- **Pretty formatting** — `:JFmt` reformats JSON with configurable indentation
- **Validation** — `:JValidate` checks JSON/JSONL syntax with quickfix integration
- **JSONPath search** — `:JPath $.store.book[*].author` with value filters (`=`, `!=`, `>`, `<`, `~`)
- **Embedded JSON editing** — Press `ej` to open escaped JSON strings in a scratch buffer for comfortable editing
- **JSONL support** — Auto-detection, record navigation (`:JNext`, `:JPrev`, `:JRecord`), and statusline indicator
- **Long string concealing** — Strings exceeding a threshold are concealed with `…`

## Installation

### [vim-plug](https://github.com/junegunn/vim-plug)

```vim
Plug 'k2hyun/vim-jvim'
```

### [lazy.nvim](https://github.com/folke/lazy.nvim)

```lua
{ 'k2hyun/vim-jvim' }
```

### [packer.nvim](https://github.com/wbthomason/packer.nvim)

```lua
use 'k2hyun/vim-jvim'
```

### Manual

```bash
git clone https://github.com/k2hyun/vim-jvim ~/.vim/pack/plugins/start/vim-jvim
vim -c 'helptags ~/.vim/pack/plugins/start/vim-jvim/doc | q'
```

## Configuration

All options are set via `g:` variables in your vimrc. Defaults shown in parentheses.

| Variable | Description | Default |
|----------|-------------|---------|
| `g:jvim_fold_enabled` | Enable structure-aware folding | `1` |
| `g:jvim_fold_string_threshold` | Min string length for conceal (0 = off) | `60` |
| `g:jvim_format_indent` | Spaces per indent level for `:JFmt` | `4` |
| `g:jvim_validate_on_save` | Auto-validate before saving | `0` |
| `g:jvim_jsonl_auto_detect` | Auto-detect JSONL files | `1` |
| `g:jvim_jsonpath_override_slash` | Override `/` for JSONPath (`$`-prefixed) | `0` |

## Commands

| Command | Description |
|---------|-------------|
| `:JFmt [indent]` | Pretty-print JSON/JSONL buffer |
| `:JValidate` | Validate JSON/JSONL syntax |
| `:JPath {expr}` | Search with JSONPath expression |
| `:JEmbed` | Open embedded JSON string in scratch buffer |
| `:JRecord {n}` | Jump to JSONL record (1-based) |
| `:JNext` | Jump to next JSONL record |
| `:JPrev` | Jump to previous JSONL record |

## Mappings

| Key | Mode | Description |
|-----|------|-------------|
| `ej` | Normal | Open embedded JSON in scratch split (JSON buffers) |
| `n` / `N` | Normal | Navigate JSONPath matches (after `:JPath`) |

## JSONPath Search

```vim
:JPath $.name              " Find the "name" field
:JPath $..email            " Find all "email" fields (recursive)
:JPath $.users[*].name     " All user names
:JPath $..price>9.99       " Filter by value
:JPath $..status!=active   " Not equal filter
:JPath $..email~@example   " Regex match filter
```

After searching, use `n`/`N` to cycle through matches (highlighted with `Search`).

## Embedded JSON Editing

1. Place cursor on a line with an escaped JSON string value
2. Press `ej` (or `:JEmbed`)
3. Edit the pretty-printed JSON in the scratch split
4. `:w` to save back (minified), `:q` to close

Supports nested levels — you can `ej` inside an embedded buffer.

## JSONL Support

- `.jsonl` files are auto-detected
- `:JFmt` formats each record independently
- `:JNext` / `:JPrev` / `:JRecord {n}` for record navigation
- Statusline shows `JSONL [3/10]` with current position

Use `JvimJsonlStatusline()` in a custom statusline:

```vim
set statusline+=%{JvimJsonlStatusline()}
```

## Documentation

Full documentation is available via `:help jvim` after installation.

## Related

This plugin is part of the [jvim](https://github.com/k2hyun/jvim) project — a standalone TUI JSON editor built with Python and Textual.

```bash
pip install jvim
```

## License

Same terms as Vim itself. See `:help license`.
