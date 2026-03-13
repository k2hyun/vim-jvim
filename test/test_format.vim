" test/test_format.vim — Format 모듈 (stringify) 테스트

call TestSuite('Format/Stringify')

" --- 기본 타입 ---

call assert_equal('null', g:jvim_test.stringify(v:null, 4, 0))
call TestCase('stringify: null')

call assert_equal('true', g:jvim_test.stringify(v:true, 4, 0))
call TestCase('stringify: true')

call assert_equal('false', g:jvim_test.stringify(v:false, 4, 0))
call TestCase('stringify: false')

call assert_equal('42', g:jvim_test.stringify(42, 4, 0))
call TestCase('stringify: integer')

call assert_equal('0', g:jvim_test.stringify(0, 4, 0))
call TestCase('stringify: zero')

call assert_equal('"hello"', g:jvim_test.stringify('hello', 4, 0))
call TestCase('stringify: string')

call assert_equal('""', g:jvim_test.stringify('', 4, 0))
call TestCase('stringify: empty string')

" --- 컬렉션 ---

call assert_equal('[]', g:jvim_test.stringify([], 4, 0))
call TestCase('stringify: empty list')

call assert_equal('{}', g:jvim_test.stringify({}, 4, 0))
call TestCase('stringify: empty dict')

" 리스트 포맷 확인
let s:result = g:jvim_test.stringify([1, 2, 3], 4, 0)
call assert_equal("[\n    1,\n    2,\n    3\n]", s:result)
call TestCase('stringify: simple list')

" 딕셔너리 (키 정렬 확인)
let s:result = g:jvim_test.stringify({'b': 2, 'a': 1}, 4, 0)
call assert_equal("{\n    \"a\": 1,\n    \"b\": 2\n}", s:result)
call TestCase('stringify: dict with sorted keys')

" indent=2 테스트
let s:result = g:jvim_test.stringify([1], 2, 0)
call assert_equal("[\n  1\n]", s:result)
call TestCase('stringify: indent=2')

" 중첩 구조
let s:nested = {'a': [1, {'b': 2}]}
let s:result = g:jvim_test.stringify(s:nested, 2, 0)
call assert_true(stridx(s:result, '"a"') >= 0)
call assert_true(stridx(s:result, '"b"') >= 0)
call TestCase('stringify: nested structure')

" 이스케이프 문자 포함 문자열
let s:result = g:jvim_test.stringify("line1\nline2", 4, 0)
call assert_equal(json_encode("line1\nline2"), s:result)
call TestCase('stringify: string with escape chars')
