" test/test_commands.vim — 커맨드 통합 테스트

call TestSuite('Commands')

" ===================================================================
" :JFmt
" ===================================================================

" 기본 포맷팅
call SetupBuffer(['{"b":2,"a":1}'])
JFmt
let s:lines = getline(1, '$')
call assert_true(len(s:lines) > 1, 'JFmt should expand to multiple lines')
" 키 정렬 확인 (a가 b보다 먼저)
let s:text = join(s:lines, "\n")
call assert_true(stridx(s:text, '"a"') < stridx(s:text, '"b"'), 'keys should be sorted')
call TestCase('JFmt: basic formatting')

" 커스텀 인덴트
call SetupBuffer(['{"x":1}'])
JFmt 2
let s:lines = getline(1, '$')
let s:text = join(s:lines, "\n")
call assert_true(stridx(s:text, '  "x"') >= 0, 'indent=2 should use 2 spaces')
call TestCase('JFmt: custom indent')

" 잘못된 JSON
call SetupBuffer(['{invalid}'])
JFmt
" 에러 시 버퍼 내용이 변경되지 않아야 함
call assert_equal(['{invalid}'], getline(1, '$'))
call TestCase('JFmt: invalid JSON unchanged')

" 배열 포맷팅
call SetupBuffer(['[1,2,3]'])
JFmt
let s:lines = getline(1, '$')
call assert_true(len(s:lines) >= 5, 'array should expand')
call TestCase('JFmt: array formatting')

" ===================================================================
" :JValidate
" ===================================================================

" 유효한 JSON
call SetupBuffer(['{"key": "value"}'])
JValidate
" quickfix 가 닫혀야 함 — 에러 없음
let s:qf = getqflist()
call assert_equal(0, len(s:qf), 'valid JSON should have empty quickfix')
call TestCase('JValidate: valid JSON')

" 유효하지 않은 JSON
call SetupBuffer(['{bad json}'])
JValidate
let s:qf = getqflist()
call assert_true(len(s:qf) > 0, 'invalid JSON should populate quickfix')
call TestCase('JValidate: invalid JSON')

" 빈 오브젝트
call setqflist([])
call SetupBuffer(['{}'])
JValidate
let s:qf = getqflist()
call assert_equal(0, len(s:qf))
call TestCase('JValidate: empty object')

" 중첩 JSON
call setqflist([])
call SetupBuffer(['{"a": {"b": [1, 2, 3]}}'])
JValidate
let s:qf = getqflist()
call assert_equal(0, len(s:qf))
call TestCase('JValidate: nested valid JSON')
