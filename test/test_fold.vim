" test/test_fold.vim — Fold 모듈 테스트

call TestSuite('Fold')

" --- bracket_delta ---

call assert_equal(0, g:jvim_test.bracket_delta(''))
call TestCase('bracket_delta: empty string')

call assert_equal(1, g:jvim_test.bracket_delta('{'))
call TestCase('bracket_delta: single open brace')

call assert_equal(-1, g:jvim_test.bracket_delta('}'))
call TestCase('bracket_delta: single close brace')

call assert_equal(0, g:jvim_test.bracket_delta('{}'))
call TestCase('bracket_delta: balanced braces')

call assert_equal(1, g:jvim_test.bracket_delta('['))
call TestCase('bracket_delta: single open bracket')

call assert_equal(0, g:jvim_test.bracket_delta('"key": "value",'))
call TestCase('bracket_delta: key-value line')

" 문자열 안의 브래킷은 무시
call assert_equal(0, g:jvim_test.bracket_delta('"contains {braces}"'))
call TestCase('bracket_delta: braces inside string ignored')

call assert_equal(1, g:jvim_test.bracket_delta('"key": {'))
call TestCase('bracket_delta: key with open brace')

call assert_equal(2, g:jvim_test.bracket_delta('"a": [{"b":'))
call TestCase('bracket_delta: mixed open brackets')

call assert_equal(-2, g:jvim_test.bracket_delta('}]'))
call TestCase('bracket_delta: double close')

" 이중 백슬래시 뒤 따옴표 — 문자열 종료, { 은 문자열 밖
call assert_equal(1, g:jvim_test.bracket_delta('"a\\\\" {'))
call TestCase('bracket_delta: double backslash before quote closes string')

" 이스케이프 따옴표 포함 문자열 — 문자열 안의 모든 것 무시
call assert_equal(0, g:jvim_test.bracket_delta('"say \"hello\"" '))
call TestCase('bracket_delta: escaped quotes inside string')

" --- is_escaped ---

call assert_equal(0, g:jvim_test.is_escaped('abc"', 3))
call TestCase('is_escaped: no backslash')

call assert_equal(1, g:jvim_test.is_escaped('ab\"', 3))
call TestCase('is_escaped: single backslash')

call assert_equal(0, g:jvim_test.is_escaped('a\\"', 3))
call TestCase('is_escaped: double backslash')

call assert_equal(1, g:jvim_test.is_escaped('\\\"', 3))
call TestCase('is_escaped: triple backslash')

" --- JvimFoldExpr (버퍼 기반) ---

call SetupBuffer(['{', '  "a": 1,', '  "b": {', '    "c": 2', '  }', '}'])

call assert_equal('a1', JvimFoldExpr(1))
call TestCase('FoldExpr: opening brace')

call assert_equal('=', JvimFoldExpr(2))
call TestCase('FoldExpr: key-value line')

call assert_equal('a1', JvimFoldExpr(3))
call TestCase('FoldExpr: nested opening brace')

call assert_equal('s1', JvimFoldExpr(5))
call TestCase('FoldExpr: closing brace')

" 배열 테스트
call SetupBuffer(['[', '  1,', '  2', ']'])

call assert_equal('a1', JvimFoldExpr(1))
call TestCase('FoldExpr: opening bracket array')

call assert_equal('s1', JvimFoldExpr(4))
call TestCase('FoldExpr: closing bracket array')
