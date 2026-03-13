" test/test_jsonpath.vim — JSONPath 모듈 테스트

call TestSuite('JSONPath')

" ===================================================================
" jp_next_segment
" ===================================================================

call assert_equal([v:null, ''], g:jvim_test.jp_next_segment(''))
call TestCase('jp_next_segment: empty string')

call assert_equal(['name', ''], g:jvim_test.jp_next_segment('name'))
call TestCase('jp_next_segment: simple key')

call assert_equal(['name', '.age'], g:jvim_test.jp_next_segment('name.age'))
call TestCase('jp_next_segment: key before dot')

call assert_equal(['0', ''], g:jvim_test.jp_next_segment('[0]'))
call TestCase('jp_next_segment: bracket index')

call assert_equal([v:null, '.key'], g:jvim_test.jp_next_segment('.key'))
call TestCase('jp_next_segment: starts with dot')

call assert_equal(['key', '[0].next'], g:jvim_test.jp_next_segment('key[0].next'))
call TestCase('jp_next_segment: key before bracket')

" ===================================================================
" jp_parse_filter
" ===================================================================

call assert_equal(['$.name', '', v:null], g:jvim_test.jp_parse_filter('$.name'))
call TestCase('jp_parse_filter: no filter')

call assert_equal(['$.age', '>', 30], g:jvim_test.jp_parse_filter('$.age>30'))
call TestCase('jp_parse_filter: greater than')

call assert_equal(['$.name', '=', 'alice'], g:jvim_test.jp_parse_filter('$.name="alice"'))
call TestCase('jp_parse_filter: equals string')

call assert_equal(['$.score', '!=', 0], g:jvim_test.jp_parse_filter('$.score!=0'))
call TestCase('jp_parse_filter: not equal')

call assert_equal(['$.x', '>=', 10], g:jvim_test.jp_parse_filter('$.x>=10'))
call TestCase('jp_parse_filter: greater or equal')

call assert_equal(['$.x', '<=', 5], g:jvim_test.jp_parse_filter('$.x<=5'))
call TestCase('jp_parse_filter: less or equal')

" 브래킷 안의 연산자는 무시
call assert_equal(['$[0]', '>', 5], g:jvim_test.jp_parse_filter('$[0]>5'))
call TestCase('jp_parse_filter: bracket then operator')

" regex 매치
call assert_equal(['$.name', '~', '^a.*'], g:jvim_test.jp_parse_filter('$.name~^a.*'))
call TestCase('jp_parse_filter: regex operator')

" ===================================================================
" jp_parse_json_value
" ===================================================================

call assert_equal(42, g:jvim_test.jp_parse_json_value('42'))
call TestCase('jp_parse_json_value: number')

call assert_equal('hello', g:jvim_test.jp_parse_json_value('"hello"'))
call TestCase('jp_parse_json_value: quoted string')

call assert_equal(v:true, g:jvim_test.jp_parse_json_value('true'))
call TestCase('jp_parse_json_value: true')

call assert_equal(v:null, g:jvim_test.jp_parse_json_value('null'))
call TestCase('jp_parse_json_value: null')

" 싱글 쿼트 문자열
call assert_equal('world', g:jvim_test.jp_parse_json_value("'world'"))
call TestCase('jp_parse_json_value: single quoted string')

call assert_equal(v:null, g:jvim_test.jp_parse_json_value(''))
call TestCase('jp_parse_json_value: empty string')

" ===================================================================
" jp_find_value_end
" ===================================================================

" 문자열 값
call assert_equal(7, g:jvim_test.jp_find_value_end('"hello", next', 0))
call TestCase('jp_find_value_end: string')

" 숫자
call assert_equal(3, g:jvim_test.jp_find_value_end('123, next', 0))
call TestCase('jp_find_value_end: number')

" true
call assert_equal(4, g:jvim_test.jp_find_value_end('true, next', 0))
call TestCase('jp_find_value_end: true')

" false
call assert_equal(5, g:jvim_test.jp_find_value_end('false, next', 0))
call TestCase('jp_find_value_end: false')

" null
call assert_equal(4, g:jvim_test.jp_find_value_end('null, next', 0))
call TestCase('jp_find_value_end: null')

" 음수
call assert_equal(2, g:jvim_test.jp_find_value_end('-5, next', 0))
call TestCase('jp_find_value_end: negative number')

" 소수
call assert_equal(4, g:jvim_test.jp_find_value_end('3.14, x', 0))
call TestCase('jp_find_value_end: float')

" 오프셋에서 시작
call assert_equal(8, g:jvim_test.jp_find_value_end('    true, x', 4))
call TestCase('jp_find_value_end: offset start')

" 이중 백슬래시 뒤 따옴표 — 문자열 종료
call assert_equal(5, g:jvim_test.jp_find_value_end('"a\\" more', 0))
call TestCase('jp_find_value_end: double backslash before quote')

" 이스케이프된 따옴표 — 문자열 계속
call assert_equal(16, g:jvim_test.jp_find_value_end('"he said \"hi\"" x', 0))
call TestCase('jp_find_value_end: escaped quotes inside string')

" ===================================================================
" jp_value_matches
" ===================================================================

call assert_equal(1, g:jvim_test.jp_value_matches(42, '=', 42))
call TestCase('jp_value_matches: equal numbers')

call assert_equal(0, g:jvim_test.jp_value_matches(42, '=', 43))
call TestCase('jp_value_matches: unequal numbers')

call assert_equal(1, g:jvim_test.jp_value_matches('hello', '=', 'hello'))
call TestCase('jp_value_matches: equal strings')

call assert_equal(1, g:jvim_test.jp_value_matches(42, '!=', 43))
call TestCase('jp_value_matches: not equal')

call assert_equal(1, g:jvim_test.jp_value_matches(10, '>', 5))
call TestCase('jp_value_matches: greater than')

call assert_equal(1, g:jvim_test.jp_value_matches(5, '<', 10))
call TestCase('jp_value_matches: less than')

call assert_equal(1, g:jvim_test.jp_value_matches(5, '>=', 5))
call TestCase('jp_value_matches: greater or equal')

call assert_equal(1, g:jvim_test.jp_value_matches(5, '<=', 5))
call TestCase('jp_value_matches: less or equal')

" regex
call assert_equal(1, g:jvim_test.jp_value_matches('hello', '~', '^hel'))
call TestCase('jp_value_matches: regex match')

call assert_equal(0, g:jvim_test.jp_value_matches('hello', '~', '^world'))
call TestCase('jp_value_matches: regex no match')

" ===================================================================
" jp_find — JSONPath 탐색
" ===================================================================

let s:data = {'name': 'alice', 'age': 30, 'items': [1, 2, 3]}

" 루트
call assert_equal([[]], g:jvim_test.jp_find(s:data, '$'))
call TestCase('jp_find: root')

" 단순 키
call assert_equal([['name']], g:jvim_test.jp_find(s:data, '$.name'))
call TestCase('jp_find: simple key')

" 배열 인덱스
call assert_equal([['items', 0]], g:jvim_test.jp_find(s:data, '$.items[0]'))
call TestCase('jp_find: array index')

" 존재하지 않는 키
call assert_equal([], g:jvim_test.jp_find(s:data, '$.nonexistent'))
call TestCase('jp_find: nonexistent key')

" 와일드카드
let s:result = g:jvim_test.jp_find(s:data, '$.items[*]')
call assert_equal(3, len(s:result))
call TestCase('jp_find: array wildcard')

" 중첩 구조
let s:nested = {'a': {'b': {'c': 'deep'}}}
call assert_equal([['a', 'b', 'c']], g:jvim_test.jp_find(s:nested, '$.a.b.c'))
call TestCase('jp_find: deep nested')

" recursive descent
let s:rd = {'a': {'x': 1}, 'b': {'x': 2}}
let s:result = g:jvim_test.jp_find(s:rd, '$..x')
call assert_equal(2, len(s:result))
call TestCase('jp_find: recursive descent')

" 음수 인덱스
call assert_equal([['items', 2]], g:jvim_test.jp_find(s:data, '$.items[-1]'))
call TestCase('jp_find: negative index')

" 딕셔너리 와일드카드
let s:result = g:jvim_test.jp_find(s:data, '$.*')
call assert_true(len(s:result) >= 3)
call TestCase('jp_find: dict wildcard')

" 브래킷 스타일 키 접근
call assert_equal([['name']], g:jvim_test.jp_find(s:data, "$['name']"))
call TestCase('jp_find: bracket key access')

" 배열 안의 오브젝트
let s:arr_obj = {'users': [{'name': 'a'}, {'name': 'b'}]}
call assert_equal([['users', 0, 'name']], g:jvim_test.jp_find(s:arr_obj, '$.users[0].name'))
call TestCase('jp_find: array element property')

let s:result = g:jvim_test.jp_find(s:arr_obj, '$.users[*].name')
call assert_equal(2, len(s:result))
call TestCase('jp_find: wildcard array element property')

" recursive descent with wildcard
let s:deep = {'a': {'b': 1, 'c': {'b': 2}}}
let s:result = g:jvim_test.jp_find(s:deep, '$..b')
call assert_true(len(s:result) >= 2)
call TestCase('jp_find: recursive descent multiple matches')
