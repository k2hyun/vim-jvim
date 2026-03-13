" test/test_jsonl.vim — JSONL 모듈 테스트

call TestSuite('JSONL')

" ===================================================================
" collect_jsonl_records
" ===================================================================

" 기본 JSONL 레코드 수집
call SetupJsonlBuffer(['{"a":1}', '{"b":2}', '{"c":3}'])
let s:records = g:jvim_test.collect_jsonl_records()
call assert_equal(3, len(s:records))
call assert_equal('{"a":1}', s:records[0])
call TestCase('collect_jsonl_records: basic')

" 빈 줄 포함
call SetupJsonlBuffer(['{"a":1}', '', '{"b":2}', '  ', '{"c":3}'])
let s:records = g:jvim_test.collect_jsonl_records()
call assert_equal(3, len(s:records))
call TestCase('collect_jsonl_records: skips empty lines')

" ===================================================================
" JvimJsonlTotalRecords / JvimJsonlCurrentRecord
" ===================================================================

" 표준 JSONL (빈 줄 없음) — 줄 기반 카운팅
call SetupJsonlBuffer(['{"a":1}', '{"b":2}', '{"c":3}'])
call assert_equal(3, JvimJsonlTotalRecords())
call TestCase('JvimJsonlTotalRecords: standard JSONL no blanks')

" 빈 줄로 분리된 레코드
call SetupJsonlBuffer(['{"a":1}', '', '{"b":2}', '', '{"c":3}'])
call assert_equal(3, JvimJsonlTotalRecords())
call TestCase('JvimJsonlTotalRecords: with blanks')

" 포맷된 JSONL (블록 기반)
call SetupJsonlBuffer(['{', '  "a": 1', '}', '', '{', '  "b": 2', '}'])
call assert_equal(2, JvimJsonlTotalRecords())
call TestCase('JvimJsonlTotalRecords: formatted JSONL')

" 현재 레코드 (빈 줄로 분리)
call SetupJsonlBuffer(['{"a":1}', '', '{"b":2}', '', '{"c":3}'])
call cursor(1, 1)
call assert_equal(1, JvimJsonlCurrentRecord())
call cursor(5, 1)
call assert_equal(3, JvimJsonlCurrentRecord())
call TestCase('JvimJsonlCurrentRecord: position tracking with blanks')

" 표준 JSONL (빈 줄 없음) — 줄 기반 카운팅
call SetupJsonlBuffer(['{"a":1}', '{"b":2}', '{"c":3}'])
call cursor(1, 1)
call assert_equal(1, JvimJsonlCurrentRecord())
call cursor(2, 1)
call assert_equal(2, JvimJsonlCurrentRecord())
call cursor(3, 1)
call assert_equal(3, JvimJsonlCurrentRecord())
call TestCase('JvimJsonlCurrentRecord: standard JSONL no blanks')

" collect_jsonl_records 와 TotalRecords 일치 확인
call SetupJsonlBuffer(['{"a":1}', '{"b":2}', '{"c":3}'])
let s:records = g:jvim_test.collect_jsonl_records()
call assert_equal(JvimJsonlTotalRecords(), len(s:records))
call TestCase('collect_jsonl_records: count matches TotalRecords')

" ===================================================================
" JvimJsonlStatusline
" ===================================================================

call SetupJsonlBuffer(['{"a":1}', '', '{"b":2}'])
call cursor(3, 1)
let s:status = JvimJsonlStatusline()
call assert_equal('JSONL [2/2]', s:status)
call TestCase('JvimJsonlStatusline: format')

" JSONL 아닌 버퍼
call SetupBuffer(['{"a":1}'])
let s:status = JvimJsonlStatusline()
call assert_equal('', s:status)
call TestCase('JvimJsonlStatusline: non-jsonl buffer')

" ===================================================================
" :JValidate (JSONL)
" ===================================================================

call setqflist([])
call SetupJsonlBuffer(['{"a":1}', '', '{"b":2}'])
JValidate
let s:qf = getqflist()
call assert_equal(0, len(s:qf))
call TestCase('JValidate: valid JSONL')

" 포맷된 JSONL 검증 (JFmt 후 상태)
call setqflist([])
call SetupJsonlBuffer(['{', '  "a": 1', '}', '', '{', '  "b": 2', '}'])
JValidate
let s:qf = getqflist()
call assert_equal(0, len(s:qf))
call TestCase('JValidate: formatted JSONL valid')
