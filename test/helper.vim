" test/helper.vim — 테스트 유틸리티
"
" 사용법: source test/helper.vim

let s:test_count = 0
let s:pass_count = 0
let s:fail_count = 0
let s:current_suite = ''
let s:failures = []

function! TestSuite(name) abort
  let s:current_suite = a:name
  echomsg '=== ' . a:name . ' ==='
endfunction

" assert_*() 호출이 TestCase() 앞에 오는 패턴 지원:
"   call assert_equal(...)
"   call TestCase('name')
" 또는 함수 참조를 전달하는 패턴:
"   call TestCase('name', {-> assert_equal(...)})
function! TestCase(name, ...) abort
  let s:test_count += 1

  " 함수 참조가 전달된 경우 실행 (추가 assert 발생 가능)
  if a:0 >= 1
    try
      call a:1()
    catch
      call add(v:errors, 'Exception in ' . a:name . ': ' . v:exception)
    endtry
  endif

  " v:errors에 뭐가 있으면 실패 (이전 TestCase에서 초기화됨)
  if !empty(v:errors)
    let s:fail_count += 1
    for l:e in v:errors
      call add(s:failures, s:current_suite . '::' . a:name . ' — ' . l:e)
    endfor
    echomsg '  FAIL: ' . a:name
    for l:e in v:errors
      echomsg '        ' . l:e
    endfor
  else
    let s:pass_count += 1
    echomsg '  PASS: ' . a:name
  endif

  " 에러 목록 초기화 (다음 테스트에 영향 없도록)
  let v:errors = []
endfunction

function! TestSummary() abort
  echomsg ''
  echomsg printf('=== Results: %d passed, %d failed, %d total ===',
        \ s:pass_count, s:fail_count, s:test_count)
  if !empty(s:failures)
    echomsg ''
    echomsg 'Failures:'
    for l:f in s:failures
      echomsg '  - ' . l:f
    endfor
  endif
  echomsg ''
  return s:fail_count
endfunction

" 버퍼를 JSON 내용으로 설정
function! SetupBuffer(lines) abort
  enew!
  setlocal buftype=nofile bufhidden=wipe noswapfile filetype=json
  call setline(1, a:lines)
endfunction

" JSONL 버퍼 설정
function! SetupJsonlBuffer(lines) abort
  call SetupBuffer(a:lines)
  let b:jvim_jsonl = 1
endfunction
