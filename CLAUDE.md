# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

vim-jvim is a structure-aware JSON editing plugin for Vim. Pure VimScript, no external dependencies. Licensed under the Vim License.

## Architecture

Single-file plugin (`plugin/jvim.vim`, ~1270 lines) with 5 logical modules:

1. **Folding** (lines ~73-202) — `JvimFoldExpr()`/`JvimFoldText()` for structure-aware folding with key/item count summaries
2. **Format/Validate** (lines ~204-370) — `s:fmt_json()`/`s:validate_json()` with recursive `s:stringify()` pretty-printer
3. **Embedded JSON** (lines ~372-520) — `s:embed_edit()` opens escaped JSON strings in scratch buffers (`buftype=acwrite`), supports nested levels via `JvimEmbedWrite()`
4. **JSONPath** (lines ~522-1093) — `s:jp_find()` with recursive descent, value filtering, text position indexing for buffer navigation. Temporarily overrides `n`/`N` mappings and restores originals on exit
5. **JSONL** (lines ~1095-1266) — auto-detection, record navigation, statusline functions (`JvimJsonlStatusline()`)

### Function naming convention

- Global functions (`JvimFoldExpr`, `JvimFoldText`, `JvimEmbedWrite`, `JvimJsonl*`) — used by Vim options (`foldexpr`, `foldtext`, `BufWriteCmd`) or statusline
- Script-local functions (`s:` prefix) — all internal logic (~40 functions)

## Commands

`:JFmt [indent]`, `:JValidate`, `:JPath {expr}`, `:JRecord {n}`, `:JNext`, `:JPrev`, `:JEmbed`

## Configuration variables

`g:jvim_fold_enabled` (1), `g:jvim_fold_string_threshold` (60), `g:jvim_format_indent` (4), `g:jvim_validate_on_save` (0), `g:jvim_jsonl_auto_detect` (1), `g:jvim_jsonpath_override_slash` (0)

## Development

- No build system, test framework, or CI — manual testing in Vim
- Help documentation in `doc/jvim.txt` — update when adding/changing commands or options
- Comments in Korean for complex logic
