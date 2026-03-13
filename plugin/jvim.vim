" jvim.vim — JSON editing utilities for Vim (single-file plugin)
" Maintainer: k2hyun <https://github.com/k2hyun>
" License:    Same terms as Vim itself

if exists('g:loaded_jvim')
  finish
endif
let g:loaded_jvim = 1

let s:save_cpo = &cpo
set cpo&vim

" Script ID for dynamic mappings
let s:sid = expand('<SID>')

" ===========================================================================
" Configuration
" ===========================================================================

let g:jvim_fold_enabled           = get(g:, 'jvim_fold_enabled', 1)
let g:jvim_fold_string_threshold  = get(g:, 'jvim_fold_string_threshold', 60)
let g:jvim_format_indent          = get(g:, 'jvim_format_indent', 4)
let g:jvim_validate_on_save       = get(g:, 'jvim_validate_on_save', 0)
let g:jvim_jsonl_auto_detect      = get(g:, 'jvim_jsonl_auto_detect', 1)
let g:jvim_jsonpath_override_slash = get(g:, 'jvim_jsonpath_override_slash', 0)

" ===========================================================================
" Commands
" ===========================================================================

command! -nargs=? JFmt      call <SID>format_fmt(<f-args>)
command! -nargs=0 JValidate call <SID>format_validate()
command! -nargs=1 JPath     call <SID>jsonpath_search(<f-args>)
command! -nargs=1 JRecord   call <SID>jsonl_goto_record(<f-args>)
command! -nargs=0 JNext     call <SID>jsonl_next_record()
command! -nargs=0 JPrev     call <SID>jsonl_prev_record()
command! -nargs=0 JEmbed    call <SID>embed_edit()

" ===========================================================================
" Autocommands
" ===========================================================================

augroup jvim
  autocmd!
  autocmd FileType json call s:setup_json_buffer()
  autocmd BufRead,BufNewFile *.jsonl
        \ if g:jvim_jsonl_auto_detect |
        \   call <SID>jsonl_detect() |
        \ endif
  autocmd BufWritePre *.json,*.jsonl
        \ if get(g:, 'jvim_validate_on_save', 0) |
        \   call <SID>format_validate() |
        \ endif
augroup END

function! s:setup_json_buffer() abort
  if exists('b:did_jvim_ftplugin')
    return
  endif
  let b:did_jvim_ftplugin = 1

  call s:fold_setup()

  " JSONL: conceal 비활성화 (따옴표 숨김 + 줄 폭 계산 오류 방지)
  if !get(b:, 'jvim_jsonl', 0)
    call s:fold_conceal_setup()
    setlocal conceallevel=2 concealcursor=nc
  endif

  execute 'nnoremap <buffer> <silent> ej :call ' . s:sid . 'embed_edit()<CR>'

  let b:undo_ftplugin = 'setlocal conceallevel< concealcursor< foldmethod< foldexpr< foldtext< fillchars<'
        \ . '| silent! nunmap <buffer> ej'
endfunction

" ===========================================================================
" Fold — JSON 구조 폴딩
" ===========================================================================

function! s:fold_setup() abort
  if !g:jvim_fold_enabled
    return
  endif
  setlocal foldmethod=expr
  setlocal foldexpr=JvimFoldExpr(v:lnum)
  setlocal foldtext=JvimFoldText()
  setlocal fillchars+=fold:\
endfunction

" 전역 함수: foldexpr/foldtext 옵션에서 참조
function! JvimFoldExpr(lnum) abort
  let l:line = getline(a:lnum)
  let l:stripped = substitute(l:line, '[[:space:],]*$', '', '')
  if l:stripped =~# '[{\[]$'
    return 'a1'
  endif
  let l:trimmed = substitute(l:line, '^[[:space:]]*', '', '')
  if l:trimmed =~# '^[}\]]'
    return 's1'
  endif
  return '='
endfunction

function! JvimFoldText() abort
  let l:start = v:foldstart
  let l:end = v:foldend
  let l:line = getline(l:start)
  let l:total = l:end - l:start + 1
  let l:stripped = substitute(l:line, '[[:space:],]*$', '', '')
  let l:last_ch = l:stripped[-1:]
  let l:is_object = (l:last_ch ==# '{')
  let l:close_ch = l:is_object ? '}' : ']'

  if l:is_object
    let l:count = s:count_keys(l:start, l:end)
    let l:label = l:count . ' keys'
  else
    let l:count = s:count_items(l:start, l:end)
    let l:label = l:count . ' items'
  endif

  let l:summary = printf(' ... (%s, %d lines) %s', l:label, l:total, l:close_ch)
  let l:text = l:stripped . l:summary
  let l:width = winwidth(0)
  if len(l:text) < l:width
    let l:text .= repeat(' ', l:width - len(l:text))
  endif
  return l:text
endfunction

function! s:fold_conceal_setup() abort
  let l:threshold = g:jvim_fold_string_threshold
  if l:threshold <= 0
    return
  endif
  setlocal conceallevel=2
  setlocal concealcursor=nvic
  let l:atom = '\\%(' . '\\\\.' . '\\|' . '[^"\\\\]' . '\\)'
  let l:pat = printf('\("\%%(%s\)\{%d,}"\)', l:atom, l:threshold)
  if exists('w:jvim_conceal_match')
    silent! call matchdelete(w:jvim_conceal_match)
  endif
  execute printf(
        \ 'syntax match jvimLongString '
        \ . '/%s/ '
        \ . 'contained containedin=jsonString '
        \ . 'conceal cchar=…',
        \ l:pat)
endfunction

function! s:count_keys(start, end) abort
  let l:count = 0
  let l:lnum = a:start + 1
  let l:depth = 0
  while l:lnum <= a:end
    let l:line = getline(l:lnum)
    let l:trimmed = substitute(l:line, '^[[:space:]]*', '', '')
    if l:depth == 0 && l:trimmed =~# '^"[^"]*"\s*:'
      let l:count += 1
    endif
    let l:depth += s:bracket_delta(l:trimmed)
    let l:lnum += 1
  endwhile
  return l:count
endfunction

function! s:count_items(start, end) abort
  let l:count = 0
  let l:lnum = a:start + 1
  let l:depth = 0
  while l:lnum <= a:end
    let l:line = getline(l:lnum)
    let l:trimmed = substitute(l:line, '^[[:space:]]*', '', '')
    if l:depth == 0 && l:trimmed !=# '' && l:trimmed !~# '^[}\]]'
      let l:count += 1
    endif
    let l:depth += s:bracket_delta(l:trimmed)
    let l:lnum += 1
  endwhile
  return l:count
endfunction

" 이중 백슬래시 판별: 연속 백슬래시 개수가 홀수면 이스케이프
function! s:is_escaped(line, i) abort
  let l:n = 0
  let l:j = a:i - 1
  while l:j >= 0 && a:line[l:j] ==# '\'
    let l:n += 1
    let l:j -= 1
  endwhile
  return l:n % 2 == 1
endfunction

function! s:bracket_delta(line) abort
  let l:delta = 0
  let l:in_string = 0
  let l:i = 0
  let l:len = len(a:line)
  while l:i < l:len
    let l:ch = a:line[l:i]
    if l:in_string
      if l:ch ==# '"' && !s:is_escaped(a:line, l:i)
        let l:in_string = 0
      endif
    else
      if l:ch ==# '"'
        let l:in_string = 1
      elseif l:ch ==# '{' || l:ch ==# '['
        let l:delta += 1
      elseif l:ch ==# '}' || l:ch ==# ']'
        let l:delta -= 1
      endif
    endif
    let l:i += 1
  endwhile
  return l:delta
endfunction

" ===========================================================================
" Format — JSON 포맷팅 & 검증
" ===========================================================================

function! s:format_fmt(...) abort
  let l:indent = a:0 >= 1 ? str2nr(a:1) : g:jvim_format_indent
  if l:indent < 0
    let l:indent = g:jvim_format_indent
  endif
  if get(b:, 'jvim_jsonl', 0)
    call s:fmt_jsonl(l:indent)
  else
    call s:fmt_json(l:indent)
  endif
endfunction

function! s:format_validate() abort
  if get(b:, 'jvim_jsonl', 0)
    call s:validate_jsonl()
  else
    call s:validate_json()
  endif
endfunction

" 재귀 pretty-printer (embed에서도 재사용)
function! s:stringify(value, indent, level) abort
  let l:pad = repeat(' ', a:indent * a:level)
  let l:inner = repeat(' ', a:indent * (a:level + 1))

  if type(a:value) == v:t_none
    return 'null'
  endif
  if type(a:value) == v:t_bool
    return a:value is v:true ? 'true' : 'false'
  endif
  if type(a:value) == v:t_number
    return string(a:value)
  endif
  if type(a:value) == v:t_float
    return printf('%g', a:value)
  endif
  if type(a:value) == v:t_string
    return json_encode(a:value)
  endif
  if type(a:value) == v:t_list
    if empty(a:value)
      return '[]'
    endif
    let l:items = []
    for l:item in a:value
      call add(l:items, l:inner . s:stringify(l:item, a:indent, a:level + 1))
    endfor
    return "[\n" . join(l:items, ",\n") . "\n" . l:pad . ']'
  endif
  if type(a:value) == v:t_dict
    if empty(a:value)
      return '{}'
    endif
    let l:entries = []
    let l:keys = sort(keys(a:value))
    for l:k in l:keys
      let l:v = s:stringify(a:value[l:k], a:indent, a:level + 1)
      call add(l:entries, l:inner . json_encode(l:k) . ': ' . l:v)
    endfor
    return "{\n" . join(l:entries, ",\n") . "\n" . l:pad . '}'
  endif
  return string(a:value)
endfunction

function! s:fmt_json(indent) abort
  let l:text = join(getline(1, '$'), "\n")
  try
    let l:data = json_decode(l:text)
  catch
    echohl ErrorMsg | echomsg 'JFmt: invalid JSON — ' . v:exception | echohl None
    return
  endtry
  let l:formatted = s:stringify(l:data, a:indent, 0)
  let l:lines = split(l:formatted, "\n", 1)
  let l:view = winsaveview()
  silent %delete _
  call setline(1, l:lines)
  call winrestview(l:view)
  echomsg printf('JFmt: formatted (%d lines, indent=%d)', len(l:lines), a:indent)
endfunction

function! s:fmt_jsonl(indent) abort
  let l:records = s:collect_jsonl_records()
  if type(l:records) != v:t_list
    return
  endif
  let l:output = []
  let l:idx = 0
  for l:raw in l:records
    let l:idx += 1
    try
      let l:data = json_decode(l:raw)
    catch
      echohl ErrorMsg
      echomsg printf('JFmt: invalid JSON at record %d — %s', l:idx, v:exception)
      echohl None
      return
    endtry
    let l:formatted = s:stringify(l:data, a:indent, 0)
    call extend(l:output, split(l:formatted, "\n", 1))
    call add(l:output, '')
  endfor
  if !empty(l:output) && l:output[-1] ==# ''
    call remove(l:output, -1)
  endif
  let l:view = winsaveview()
  silent %delete _
  call setline(1, l:output)
  call winrestview(l:view)
  echomsg printf('JFmt: formatted %d JSONL records', len(l:records))
endfunction

function! s:validate_json() abort
  let l:text = join(getline(1, '$'), "\n")
  try
    call json_decode(l:text)
    cclose
    echomsg 'JValidate: valid JSON'
  catch
    let l:msg = substitute(v:exception, '^Vim(.*):.\{-}:', '', '')
    call setqflist([{'bufnr': bufnr('%'), 'lnum': 1, 'text': 'Invalid JSON: ' . l:msg}])
    copen
    echohl ErrorMsg | echomsg 'JValidate: invalid JSON — ' . l:msg | echohl None
  endtry
endfunction

function! s:validate_jsonl() abort
  let l:ranges = s:jsonl_record_ranges()
  let l:valid_count = 0
  for [l:start, l:end] in l:ranges
    let l:lines = []
    let l:ln = l:start
    while l:ln <= l:end
      let l:stripped = trim(getline(l:ln))
      if l:stripped !=# ''
        call add(l:lines, l:stripped)
      endif
      let l:ln += 1
    endwhile
    let l:text = join(l:lines, '')
    try
      call json_decode(l:text)
      let l:valid_count += 1
    catch
      let l:msg = substitute(v:exception, '^Vim(.*):.\{-}:', '', '')
      call setqflist([{
            \ 'bufnr': bufnr('%'), 'lnum': l:start,
            \ 'text': printf('Invalid JSON at record %d (line %d): %s',
            \   l:valid_count + 1, l:start, l:msg)}])
      copen
      echohl ErrorMsg
      echomsg printf('JValidate: error at record %d (line %d) — %s',
            \ l:valid_count + 1, l:start, l:msg)
      echohl None
      return
    endtry
  endfor
  cclose
  echomsg printf('JValidate: all %d records valid', l:valid_count)
endfunction

" JSONL 레코드 범위 통합: 모든 JSONL 함수의 소스 오브 트루스
function! s:jsonl_record_ranges() abort
  let l:blocks = []
  let l:start = 0
  let l:in_block = 0
  let l:lnum = 0
  for l:line in getline(1, '$')
    let l:lnum += 1
    if trim(l:line) !=# ''
      if !l:in_block
        let l:start = l:lnum
        let l:in_block = 1
      endif
    else
      if l:in_block
        call add(l:blocks, [l:start, l:lnum - 1])
        let l:in_block = 0
      endif
    endif
  endfor
  if l:in_block
    call add(l:blocks, [l:start, l:lnum])
  endif

  " 블록이 1개뿐이면 줄 기반인지 판별
  if len(l:blocks) == 1
    let l:first_line = trim(getline(l:blocks[0][0]))
    try
      call json_decode(l:first_line)
      " 유효 → 줄 기반 (표준 JSONL)
      let l:ranges = []
      let l:ln = l:blocks[0][0]
      while l:ln <= l:blocks[0][1]
        if trim(getline(l:ln)) !=# ''
          call add(l:ranges, [l:ln, l:ln])
        endif
        let l:ln += 1
      endwhile
      return l:ranges
    catch
      " 실패 → 블록 기반 (포맷된 JSONL)
      return l:blocks
    endtry
  endif

  return l:blocks
endfunction

" 현재 위치의 레코드 인덱스 (0-based) 반환
function! s:jsonl_current_index(ranges, lnum) abort
  let l:rec = 0
  for [l:start, l:end] in a:ranges
    if a:lnum < l:start
      break
    endif
    let l:rec += 1
    if a:lnum <= l:end
      break
    endif
  endfor
  return l:rec
endfunction

function! s:collect_jsonl_records() abort
  let l:ranges = s:jsonl_record_ranges()
  let l:records = []
  for [l:start, l:end] in l:ranges
    let l:lines = []
    let l:ln = l:start
    while l:ln <= l:end
      let l:stripped = trim(getline(l:ln))
      if l:stripped !=# ''
        call add(l:lines, l:stripped)
      endif
      let l:ln += 1
    endwhile
    call add(l:records, join(l:lines, ''))
  endfor
  return l:records
endfunction

" ===========================================================================
" Embed — 임베디드 JSON 편집 (ej)
" ===========================================================================

function! s:embed_edit() abort
  let l:result = s:embed_find_string_at_cursor()
  if empty(l:result)
    echohl WarningMsg | echomsg 'ej: cursor not on a string value' | echohl None
    return
  endif
  let [l:col_start, l:col_end, l:content] = l:result

  try
    let l:parsed = json_decode(l:content)
  catch
    echohl WarningMsg | echomsg 'ej: string is not valid JSON' | echohl None
    return
  endtry
  if type(l:parsed) != v:t_dict && type(l:parsed) != v:t_list
    echohl WarningMsg | echomsg 'ej: string is not a dict or list' | echohl None
    return
  endif

  let l:parent_bufnr = bufnr('%')
  let l:source_row = line('.')
  let l:indent = get(g:, 'jvim_format_indent', 4)
  let l:level = get(b:, 'jvim_ej_level', 0) + 1
  let l:formatted = s:stringify(l:parsed, l:indent, 0)

  belowright new
  setlocal buftype=acwrite bufhidden=wipe noswapfile filetype=json

  let b:jvim_ej_parent = l:parent_bufnr
  let b:jvim_ej_row = l:source_row
  let b:jvim_ej_col_start = l:col_start
  let b:jvim_ej_col_end = l:col_end
  let b:jvim_ej_level = l:level
  let b:jvim_ej_original = l:formatted

  let l:lines = split(l:formatted, "\n", 1)
  call setline(1, l:lines)
  setlocal nomodified

  " BufWriteCmd: 전역 함수를 사용해야 함 (동적 autocmd)
  let l:bufnr = bufnr('%')
  execute printf('autocmd BufWriteCmd <buffer=%d> call JvimEmbedWrite(%d)', l:bufnr, l:bufnr)
  silent! execute 'file [ej:level-' . l:level . ']'
endfunction

" 전역 함수: BufWriteCmd에서 참조
function! JvimEmbedWrite(bufnr) abort
  let l:cur_bufnr = a:bufnr
  if !bufexists(l:cur_bufnr)
    echohl ErrorMsg | echomsg 'ej: scratch buffer no longer exists' | echohl None
    return
  endif

  let l:parent = getbufvar(l:cur_bufnr, 'jvim_ej_parent')
  let l:row = getbufvar(l:cur_bufnr, 'jvim_ej_row')
  let l:col_start = getbufvar(l:cur_bufnr, 'jvim_ej_col_start')
  let l:col_end = getbufvar(l:cur_bufnr, 'jvim_ej_col_end')

  if empty(l:parent) || empty(l:row)
    echohl ErrorMsg | echomsg 'ej: missing parent buffer info' | echohl None
    return
  endif
  if !bufexists(l:parent)
    echohl ErrorMsg | echomsg 'ej: parent buffer no longer exists' | echohl None
    return
  endif

  let l:text = join(getbufline(l:cur_bufnr, 1, '$'), "\n")
  try
    let l:parsed = json_decode(l:text)
  catch
    echohl ErrorMsg | echomsg 'ej: invalid JSON — ' . v:exception | echohl None
    return
  endtry

  let l:minified = json_encode(l:parsed)
  let l:escaped = json_encode(l:minified)

  let l:parent_line = getbufline(l:parent, l:row)[0]
  let l:before = strpart(l:parent_line, 0, l:col_start)
  let l:after = strpart(l:parent_line, l:col_end)
  call setbufline(l:parent, l:row, l:before . l:escaped . l:after)

  call setbufvar(l:cur_bufnr, 'jvim_ej_col_end', l:col_start + len(l:escaped))
  let l:current_content = join(getbufline(l:cur_bufnr, 1, '$'), "\n")
  call setbufvar(l:cur_bufnr, 'jvim_ej_original', l:current_content)
  call setbufvar(l:cur_bufnr, '&modified', 0)
  echomsg 'ej: embedded JSON saved'
endfunction

function! s:embed_find_string_at_cursor() abort
  let l:line = getline('.')
  let l:len = len(l:line)
  let l:strings = []
  let l:i = 0
  while l:i < l:len
    if l:line[l:i] ==# '"'
      let l:start = l:i
      let l:i += 1
      while l:i < l:len
        if l:line[l:i] ==# '"' && !s:is_escaped(l:line, l:i)
          let l:raw = strpart(l:line, l:start + 1, l:i - l:start - 1)
          try
            let l:content = json_decode('"' . l:raw . '"')
            call add(l:strings, [l:start, l:i + 1, l:content])
          catch
          endtry
          break
        endif
        let l:i += 1
      endwhile
    endif
    let l:i += 1
  endwhile

  if empty(l:strings)
    return []
  endif
  for [l:start, l:end, l:content] in l:strings
    let l:before = substitute(strpart(l:line, 0, l:start), '\s\+$', '', '')
    if l:before[-1:] ==# ':'
      return [l:start, l:end, l:content]
    endif
  endfor
  return []
endfunction

function! s:close_ej_buffer() abort
  let l:parent = b:jvim_ej_parent
  if bufexists(l:parent)
    let l:ej_bufnr = bufnr('%')
    let l:parent_winnr = bufwinnr(l:parent)
    if l:parent_winnr != -1
      execute l:parent_winnr . 'wincmd w'
    else
      execute 'buffer ' . l:parent
    endif
    if bufexists(l:ej_bufnr)
      execute 'silent! bwipeout! ' . l:ej_bufnr
    endif
  else
    silent! bwipeout!
  endif
endfunction

" ===========================================================================
" JSONPath — JSONPath 검색
" ===========================================================================

let s:jp_matches   = []
let s:jp_match_idx = 0
let s:jp_match_id  = 0
let s:jp_saved_n   = ''
let s:jp_saved_N   = ''

function! s:jsonpath_search(pattern) abort
  call s:jp_clear_highlights()

  let [l:path, l:op, l:value] = s:jp_parse_filter(a:pattern)

  let l:buf_text = join(getline(1, '$'), "\n")
  try
    let l:data = json_decode(l:buf_text)
  catch
    echohl ErrorMsg | echo 'jvim: invalid JSON in buffer' | echohl None
    return
  endtry

  let l:paths = s:jp_find(l:data, l:path)
  if empty(l:paths)
    echohl WarningMsg | echo 'jvim: no matches for ' . a:pattern | echohl None
    return
  endif

  let l:lines = getline(1, '$')
  let l:key_index = s:jp_build_key_index(l:lines)

  let s:jp_matches = []
  for l:p in l:paths
    let l:pos = s:jp_find_position(l:lines, l:data, l:p, l:key_index)
    if l:pos is v:null
      continue
    endif
    if l:op !=# ''
      let l:actual = s:jp_get_value_at_path(l:data, l:p)
      if !s:jp_value_matches(l:actual, l:op, l:value)
        continue
      endif
    endif
    call add(s:jp_matches, l:pos)
  endfor

  if empty(s:jp_matches)
    echohl WarningMsg | echo 'jvim: no matches for ' . a:pattern | echohl None
    return
  endif

  let s:jp_match_idx = 0
  let s:jp_saved_n = maparg('n', 'n')
  let s:jp_saved_N = maparg('N', 'n')
  execute 'nnoremap <silent> n :call ' . s:sid . 'jsonpath_next()<CR>'
  execute 'nnoremap <silent> N :call ' . s:sid . 'jsonpath_prev()<CR>'

  call s:jp_jump_to_current()
  echo printf('jvim: [%d/%d] matches', s:jp_match_idx + 1, len(s:jp_matches))
endfunction

function! s:jsonpath_next() abort
  if empty(s:jp_matches) | return | endif
  let s:jp_match_idx = (s:jp_match_idx + 1) % len(s:jp_matches)
  call s:jp_jump_to_current()
  echo printf('jvim: [%d/%d] matches', s:jp_match_idx + 1, len(s:jp_matches))
endfunction

function! s:jsonpath_prev() abort
  if empty(s:jp_matches) | return | endif
  let s:jp_match_idx = (s:jp_match_idx - 1 + len(s:jp_matches)) % len(s:jp_matches)
  call s:jp_jump_to_current()
  echo printf('jvim: [%d/%d] matches', s:jp_match_idx + 1, len(s:jp_matches))
endfunction

function! s:jsonpath_restore_search() abort
  call s:jp_clear_highlights()
  let s:jp_matches = []
  let s:jp_match_idx = 0
  silent! nunmap n
  silent! nunmap N
  if s:jp_saved_n !=# ''
    execute 'nnoremap <silent> n ' . s:jp_saved_n
  endif
  if s:jp_saved_N !=# ''
    execute 'nnoremap <silent> N ' . s:jp_saved_N
  endif
  let s:jp_saved_n = ''
  let s:jp_saved_N = ''
endfunction

" --- JSONPath 탐색 (jsonpath.py 포팅) ---

function! s:jp_find(data, path) abort
  if a:path[0] !=# '$'
    echoerr 'jvim: JSONPath must start with $'
    return []
  endif
  let l:results = []
  call s:jp_traverse(a:data, a:path[1:], [], l:results)
  return l:results
endfunction

function! s:jp_traverse(data, remaining, current_path, results) abort
  if a:remaining ==# ''
    call add(a:results, copy(a:current_path))
    return
  endif

  " .. (recursive descent)
  if a:remaining[:1] ==# '..'
    let l:rest = a:remaining[2:]
    let [l:next_key, l:after] = s:jp_next_segment(l:rest)
    if l:next_key isnot v:null
      call s:jp_recursive_descent(a:data, l:next_key, l:after, a:current_path, a:results)
    endif
    return
  endif

  " .key
  if a:remaining[0] ==# '.'
    let l:rest = a:remaining[1:]
    let [l:key, l:after] = s:jp_next_segment(l:rest)
    if l:key is v:null
      return
    endif
    if l:key ==# '*'
      if type(a:data) == v:t_dict
        for [l:k, l:v] in items(a:data)
          call s:jp_traverse(l:v, l:after, a:current_path + [l:k], a:results)
        endfor
      elseif type(a:data) == v:t_list
        let l:i = 0
        for l:v in a:data
          call s:jp_traverse(l:v, l:after, a:current_path + [l:i], a:results)
          let l:i += 1
        endfor
      endif
    elseif type(a:data) == v:t_dict && has_key(a:data, l:key)
      call s:jp_traverse(a:data[l:key], l:after, a:current_path + [l:key], a:results)
    endif
    return
  endif

  " [n], [*], ['key']
  if a:remaining[0] ==# '['
    let l:end = stridx(a:remaining, ']')
    if l:end == -1
      echoerr 'jvim: unclosed bracket in JSONPath'
      return
    endif
    let l:index_str = a:remaining[1:l:end - 1]
    let l:after = a:remaining[l:end + 1:]

    if l:index_str ==# '*'
      if type(a:data) == v:t_list
        let l:i = 0
        for l:v in a:data
          call s:jp_traverse(l:v, l:after, a:current_path + [l:i], a:results)
          let l:i += 1
        endfor
      elseif type(a:data) == v:t_dict
        for [l:k, l:v] in items(a:data)
          call s:jp_traverse(l:v, l:after, a:current_path + [l:k], a:results)
        endfor
      endif
    elseif l:index_str =~# '^-\?\d\+$'
      let l:idx = str2nr(l:index_str)
      if type(a:data) == v:t_list
        if l:idx < 0
          let l:idx = len(a:data) + l:idx
        endif
        if l:idx >= 0 && l:idx < len(a:data)
          call s:jp_traverse(a:data[l:idx], l:after, a:current_path + [l:idx], a:results)
        endif
      endif
    else
      let l:key = substitute(l:index_str, '^[''"]\|[''"]$', '', 'g')
      if type(a:data) == v:t_dict && has_key(a:data, l:key)
        call s:jp_traverse(a:data[l:key], l:after, a:current_path + [l:key], a:results)
      endif
    endif
    return
  endif
endfunction

function! s:jp_next_segment(path) abort
  if a:path ==# ''
    return [v:null, '']
  endif
  if a:path[0] ==# '['
    let l:end = stridx(a:path, ']')
    if l:end == -1
      return [v:null, a:path]
    endif
    return [a:path[1:l:end - 1], a:path[l:end + 1:]]
  endif
  if a:path[0] ==# '.'
    return [v:null, a:path]
  endif
  let l:end = len(a:path)
  let l:i = 0
  while l:i < len(a:path)
    let l:ch = a:path[l:i]
    if l:ch ==# '.' || l:ch ==# '[' || l:ch ==# ']'
      let l:end = l:i
      break
    endif
    let l:i += 1
  endwhile
  return [a:path[:l:end - 1], a:path[l:end:]]
endfunction

function! s:jp_recursive_descent(data, target, remaining, current_path, results) abort
  if type(a:data) == v:t_dict
    for [l:k, l:v] in items(a:data)
      if a:target ==# '*' || l:k ==# a:target
        call s:jp_traverse(l:v, a:remaining, a:current_path + [l:k], a:results)
      endif
      call s:jp_recursive_descent(l:v, a:target, a:remaining, a:current_path + [l:k], a:results)
    endfor
  elseif type(a:data) == v:t_list
    let l:i = 0
    for l:v in a:data
      call s:jp_recursive_descent(l:v, a:target, a:remaining, a:current_path + [l:i], a:results)
      let l:i += 1
    endfor
  endif
endfunction

" --- 텍스트 위치 검색 (jsonpath_locator.py 포팅) ---

function! s:jp_build_key_index(lines) abort
  let l:index = {}
  let l:row = 0
  for l:line in a:lines
    let l:col = 0
    while l:col < len(l:line)
      let l:qpos = stridx(l:line, '"', l:col)
      if l:qpos == -1
        break
      endif
      let l:epos = l:qpos + 1
      while l:epos < len(l:line)
        if l:line[l:epos] ==# '"' && !s:is_escaped(l:line, l:epos)
          break
        endif
        let l:epos += 1
      endwhile
      if l:epos >= len(l:line)
        break
      endif
      let l:after = l:epos + 1
      while l:after < len(l:line) && (l:line[l:after] ==# ' ' || l:line[l:after] ==# "\t")
        let l:after += 1
      endwhile
      if l:after < len(l:line) && l:line[l:after] ==# ':'
        let l:key = l:line[l:qpos : l:epos]
        if !has_key(l:index, l:key)
          let l:index[l:key] = []
        endif
        call add(l:index[l:key], [l:row, l:qpos])
      endif
      let l:col = l:epos + 1
    endwhile
    let l:row += 1
  endfor
  return l:index
endfunction

function! s:jp_find_position(lines, data, path, key_index) abort
  if empty(a:path)
    return v:null
  endif

  let l:current = a:data
  for l:key in a:path
    if type(l:current) == v:t_dict
      if !has_key(l:current, l:key)
        return v:null
      endif
      let l:current = l:current[l:key]
    elseif type(l:current) == v:t_list && type(l:key) == v:t_number
      if l:key >= 0 && l:key < len(l:current)
        let l:current = l:current[l:key]
      else
        return v:null
      endif
    else
      return v:null
    endif
  endfor
  let l:is_complex = type(l:current) == v:t_dict || type(l:current) == v:t_list

  let l:search_line = 0
  let l:search_col  = 0
  let l:i = 0
  while l:i < len(a:path)
    let l:key = a:path[l:i]
    let l:is_last = l:i == len(a:path) - 1

    if type(l:key) == v:t_string
      let l:key_pat = json_encode(l:key)
      let l:positions = get(a:key_index, l:key_pat, [])
      let l:found = v:null
      for l:pos in l:positions
        if l:pos[0] > l:search_line || (l:pos[0] == l:search_line && l:pos[1] >= l:search_col)
          let l:found = l:pos
          break
        endif
      endfor
      if l:found is v:null
        return v:null
      endif
      let l:row = l:found[0]
      let l:col = l:found[1]

      if l:is_last
        if l:is_complex
          return {'lnum': l:row + 1, 'col': l:col + 1, 'end_col': l:col + len(l:key_pat) + 1}
        endif
        let l:line = a:lines[l:row]
        let l:vstart = l:col + len(l:key_pat)
        while l:vstart < len(l:line)
              \ && (l:line[l:vstart] ==# ':' || l:line[l:vstart] ==# ' ' || l:line[l:vstart] ==# "\t")
          let l:vstart += 1
        endwhile
        let l:vend = s:jp_find_value_end(l:line, l:vstart)
        if l:vend > l:vstart
          return {'lnum': l:row + 1, 'col': l:vstart + 1, 'end_col': l:vend + 1}
        endif
        return v:null
      endif
      let l:search_line = l:row
      let l:search_col = l:col + len(l:key_pat)

    elseif type(l:key) == v:t_number
      let l:bracket = s:jp_find_char_from(a:lines, l:search_line, l:search_col, '[')
      if l:bracket is v:null
        return v:null
      endif
      let l:elem = s:jp_find_array_element(a:lines, l:bracket[0], l:bracket[1] + 1, l:key)
      if l:elem is v:null
        return v:null
      endif
      let l:search_line = l:elem[0]
      let l:search_col  = l:elem[1]

      if l:is_last
        if l:is_complex
          return {'lnum': l:search_line + 1, 'col': l:search_col + 1, 'end_col': l:search_col + 2}
        endif
        let l:line = a:lines[l:search_line]
        let l:vend = s:jp_find_value_end(l:line, l:search_col)
        if l:vend > l:search_col
          return {'lnum': l:search_line + 1, 'col': l:search_col + 1, 'end_col': l:vend + 1}
        endif
        return v:null
      endif
    endif
    let l:i += 1
  endwhile
  return v:null
endfunction

function! s:jp_parse_filter(pattern) abort
  let l:operators = ['!=', '>=', '<=', '~', '=', '>', '<']
  for l:op in l:operators
    let l:idx = 0
    let l:bracket_depth = 0
    while l:idx < len(a:pattern)
      let l:ch = a:pattern[l:idx]
      if l:ch ==# '['
        let l:bracket_depth += 1
      elseif l:ch ==# ']'
        let l:bracket_depth -= 1
      elseif l:bracket_depth == 0 && a:pattern[l:idx :] =~# '^\V' . escape(l:op, '\')
        let l:path = a:pattern[:l:idx - 1]
        let l:val_str = a:pattern[l:idx + len(l:op) :]
        let l:value = s:jp_parse_json_value(l:val_str)
        return [l:path, l:op, l:value]
      endif
      let l:idx += 1
    endwhile
  endfor
  return [a:pattern, '', v:null]
endfunction

" / 오버라이드
function! s:jsonpath_setup_slash_override() abort
  if !get(g:, 'jvim_jsonpath_override_slash', 0)
    return
  endif
  execute 'nnoremap <silent> / :call ' . s:sid . 'jp_slash_handler()<CR>'
endfunction

function! s:jp_slash_handler() abort
  call inputsave()
  let l:pattern = input('/')
  call inputrestore()
  if l:pattern ==# ''
    return
  endif
  if l:pattern[0] ==# '$'
    call s:jsonpath_restore_search()
    call s:jsonpath_search(l:pattern)
  else
    call s:jsonpath_restore_search()
    execute 'normal! /' . l:pattern . "\<CR>"
  endif
endfunction

" --- JSONPath 내부 헬퍼 ---

function! s:jp_clear_highlights() abort
  if s:jp_match_id > 0
    silent! call matchdelete(s:jp_match_id)
    let s:jp_match_id = 0
  endif
endfunction

function! s:jp_jump_to_current() abort
  call s:jp_clear_highlights()
  if empty(s:jp_matches) | return | endif
  let l:m = s:jp_matches[s:jp_match_idx]
  call cursor(l:m.lnum, l:m.col)
  normal! zz
  let l:len = l:m.end_col - l:m.col
  if l:len > 0
    let s:jp_match_id = matchadd('Search',
          \ '\%' . l:m.lnum . 'l\%' . l:m.col . 'c.\{' . l:len . '}')
  endif
endfunction

function! s:jp_find_char_from(lines, row, col, target) abort
  let l:r = a:row
  while l:r < len(a:lines)
    let l:start = l:r == a:row ? a:col : 0
    let l:idx = stridx(a:lines[l:r], a:target, l:start)
    if l:idx >= 0
      return [l:r, l:idx]
    endif
    let l:r += 1
  endwhile
  return v:null
endfunction

function! s:jp_find_array_element(lines, row, col, index) abort
  let l:depth = 0
  let l:count = 0
  let l:in_string = 0
  let l:r = a:row
  let l:c = a:col
  while l:r < len(a:lines)
    let l:line = a:lines[l:r]
    while l:c < len(l:line)
      let l:ch = l:line[l:c]
      if l:in_string
        if l:ch ==# '"' && !s:is_escaped(l:line, l:c)
          let l:in_string = 0
        endif
        let l:c += 1
        continue
      endif
      if l:ch ==# '"'
        if l:depth == 0 && l:count == a:index | return [l:r, l:c] | endif
        let l:in_string = 1
        let l:c += 1
        continue
      endif
      if l:ch ==# ' ' || l:ch ==# "\t" || l:ch ==# "\n" || l:ch ==# "\r"
        let l:c += 1
        continue
      endif
      if l:ch ==# ','
        if l:depth == 0 | let l:count += 1 | endif
        let l:c += 1
        continue
      endif
      if l:ch ==# '{' || l:ch ==# '['
        if l:depth == 0 && l:count == a:index | return [l:r, l:c] | endif
        let l:depth += 1
        let l:c += 1
        continue
      endif
      if l:ch ==# '}' || l:ch ==# ']'
        let l:depth -= 1
        if l:depth < 0 | return v:null | endif
        let l:c += 1
        continue
      endif
      if l:depth == 0 && l:count == a:index | return [l:r, l:c] | endif
      let l:c += 1
    endwhile
    let l:r += 1
    let l:c = 0
  endwhile
  return v:null
endfunction

function! s:jp_find_value_end(line, start) abort
  if a:start >= len(a:line) | return a:start | endif
  let l:ch = a:line[a:start]
  if l:ch ==# '"'
    let l:i = a:start + 1
    while l:i < len(a:line)
      if a:line[l:i] ==# '"' && !s:is_escaped(a:line, l:i) | return l:i + 1 | endif
      let l:i += 1
    endwhile
    return len(a:line)
  endif
  if l:ch =~# '[-0-9]'
    let l:i = a:start + 1
    while l:i < len(a:line) && a:line[l:i] =~# '[0-9.eE+\-]'
      let l:i += 1
    endwhile
    return l:i
  endif
  if a:line[a:start : a:start + 3] ==# 'true'  | return a:start + 4 | endif
  if a:line[a:start : a:start + 4] ==# 'false' | return a:start + 5 | endif
  if a:line[a:start : a:start + 3] ==# 'null'  | return a:start + 4 | endif
  return a:start
endfunction

function! s:jp_parse_json_value(val_str) abort
  let l:s = trim(a:val_str)
  if l:s ==# '' | return v:null | endif
  try | return json_decode(l:s) | catch | endtry
  if len(l:s) >= 2 && l:s[0] ==# "'" && l:s[len(l:s) - 1] ==# "'"
    return l:s[1:len(l:s) - 2]
  endif
  return l:s
endfunction

function! s:jp_get_value_at_path(data, path) abort
  let l:current = a:data
  for l:key in a:path
    if type(l:current) == v:t_dict && has_key(l:current, l:key)
      let l:current = l:current[l:key]
    elseif type(l:current) == v:t_list && type(l:key) == v:t_number
      if l:key >= 0 && l:key < len(l:current)
        let l:current = l:current[l:key]
      else
        return v:null
      endif
    else
      return v:null
    endif
  endfor
  return l:current
endfunction

function! s:jp_value_matches(actual, op, expected) abort
  if a:op ==# '=' || a:op ==# '=='
    return a:actual ==# a:expected
  elseif a:op ==# '!='
    return a:actual !=# a:expected
  elseif a:op ==# '>'
    try | return a:actual ># a:expected | catch | return 0 | endtry
  elseif a:op ==# '<'
    try | return a:actual <# a:expected | catch | return 0 | endtry
  elseif a:op ==# '>='
    try | return a:actual >=# a:expected | catch | return 0 | endtry
  elseif a:op ==# '<='
    try | return a:actual <=# a:expected | catch | return 0 | endtry
  elseif a:op ==# '~'
    let l:str = type(a:actual) == v:t_string ? a:actual : string(a:actual)
    let l:pat = type(a:expected) == v:t_string ? a:expected : string(a:expected)
    try | return l:str =~# l:pat | catch | return 0 | endtry
  endif
  return 0
endfunction

" ===========================================================================
" JSONL — JSONL 감지 및 레코드 네비게이션
" ===========================================================================

function! s:jsonl_detect() abort
  let l:path = expand('%:p')
  if l:path =~? '\.jsonl$'
    call s:jsonl_activate()
    return
  endif

  let l:lines = []
  for l:line in getline(1, '$')
    let l:stripped = trim(l:line)
    if l:stripped !=# ''
      call add(l:lines, l:stripped)
    endif
    if len(l:lines) >= 10
      break
    endif
  endfor
  if len(l:lines) < 2
    return
  endif

  let l:text = join(getline(1, '$'), "\n")
  try
    call json_decode(l:text)
    return
  catch
  endtry

  let l:valid = 0
  for l:line in l:lines
    try
      call json_decode(l:line)
      let l:valid += 1
    catch
    endtry
  endfor
  if l:valid >= 2
    call s:jsonl_activate()
  endif
endfunction

function! s:jsonl_goto_record(n) abort
  let l:target = str2nr(a:n)
  if l:target < 1
    echohl WarningMsg | echomsg 'JRecord: record number must be >= 1' | echohl None
    return
  endif
  let l:ranges = s:jsonl_record_ranges()
  let l:total = len(l:ranges)
  if l:target > l:total
    echohl WarningMsg
    echomsg printf('JRecord: record %d out of range (total: %d)', l:target, l:total)
    echohl None
    return
  endif
  call cursor(l:ranges[l:target - 1][0], 1)
  normal! zz
endfunction

function! s:jsonl_next_record() abort
  let l:ranges = s:jsonl_record_ranges()
  let l:cur = line('.')
  let l:current_rec = -1
  let l:i = 0
  while l:i < len(l:ranges)
    if l:cur >= l:ranges[l:i][0] && l:cur <= l:ranges[l:i][1]
      let l:current_rec = l:i
      break
    elseif l:cur < l:ranges[l:i][0]
      break
    endif
    let l:i += 1
  endwhile

  let l:next = l:current_rec >= 0 ? l:current_rec + 1 : l:i
  if l:next < len(l:ranges)
    call cursor(l:ranges[l:next][0], 1)
    normal! zz
  else
    echohl WarningMsg | echomsg 'JNext: already at last record' | echohl None
  endif
endfunction

function! s:jsonl_prev_record() abort
  let l:ranges = s:jsonl_record_ranges()
  let l:idx = s:jsonl_current_index(l:ranges, line('.'))
  if l:idx > 1
    call cursor(l:ranges[l:idx - 2][0], 1)
    normal! zz
  else
    if !empty(l:ranges)
      call cursor(l:ranges[0][0], 1)
      normal! zz
    endif
    echohl WarningMsg | echomsg 'JPrev: already at first record' | echohl None
  endif
endfunction

" 전역 함수: statusline 옵션에서 참조
function! JvimJsonlCurrentRecord() abort
  return s:jsonl_current_index(s:jsonl_record_ranges(), line('.'))
endfunction

function! JvimJsonlTotalRecords() abort
  return len(s:jsonl_record_ranges())
endfunction

function! JvimJsonlStatusline() abort
  if !get(b:, 'jvim_jsonl', 0)
    return ''
  endif
  return printf('JSONL [%d/%d]', JvimJsonlCurrentRecord(), JvimJsonlTotalRecords())
endfunction

function! s:jsonl_activate() abort
  let b:jvim_jsonl = 1
  setlocal filetype=json
  if &statusline !~# 'JvimJsonlStatusline'
    setlocal statusline=%f\ %h%m%r\ %{JvimJsonlStatusline()}%=%-14.(%l,%c%V%)\ %P
  endif
endfunction

" ===========================================================================
" Testing — g:jvim_testing 활성화 시 s: 함수를 전역으로 노출
" ===========================================================================

if get(g:, 'jvim_testing', 0)
  let g:jvim_test = {}
  let g:jvim_test.bracket_delta     = function('s:bracket_delta')
  let g:jvim_test.stringify          = function('s:stringify')
  let g:jvim_test.jp_parse_filter    = function('s:jp_parse_filter')
  let g:jvim_test.jp_find            = function('s:jp_find')
  let g:jvim_test.jp_value_matches   = function('s:jp_value_matches')
  let g:jvim_test.jp_next_segment    = function('s:jp_next_segment')
  let g:jvim_test.jp_parse_json_value = function('s:jp_parse_json_value')
  let g:jvim_test.jp_find_value_end  = function('s:jp_find_value_end')
  let g:jvim_test.count_keys         = function('s:count_keys')
  let g:jvim_test.count_items        = function('s:count_items')
  let g:jvim_test.fmt_json           = function('s:fmt_json')
  let g:jvim_test.validate_json      = function('s:validate_json')
  let g:jvim_test.validate_jsonl     = function('s:validate_jsonl')
  let g:jvim_test.collect_jsonl_records = function('s:collect_jsonl_records')
  let g:jvim_test.jsonl_record_ranges = function('s:jsonl_record_ranges')
  let g:jvim_test.is_escaped         = function('s:is_escaped')
  let g:jvim_test.jsonl_detect       = function('s:jsonl_detect')
endif

let &cpo = s:save_cpo
unlet s:save_cpo
