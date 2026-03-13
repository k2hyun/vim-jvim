" test/run.vim — 테스트 러너
"
" 실행: vim -Nu test/run.vim --not-a-term
" 또는: make test

set nocompatible
filetype off

" 테스트 모드 활성화 (s: 함수 노출)
let g:jvim_testing = 1

" 플러그인 로드
let s:root = fnamemodify(resolve(expand('<sfile>:p')), ':h:h')
execute 'set runtimepath=' . s:root . ',' . &runtimepath
execute 'source ' . s:root . '/plugin/jvim.vim'

" 헬퍼 로드
execute 'source ' . s:root . '/test/helper.vim'

" 테스트 파일 실행
let s:test_files = [
      \ 'test_fold.vim',
      \ 'test_format.vim',
      \ 'test_jsonpath.vim',
      \ 'test_commands.vim',
      \ 'test_jsonl.vim',
      \ ]

for s:f in s:test_files
  let s:path = s:root . '/test/' . s:f
  if filereadable(s:path)
    execute 'source ' . s:path
  else
    echomsg 'WARN: test file not found: ' . s:f
  endif
endfor

" 결과 출력 & 종료
let s:fail_count = TestSummary()
execute 'cquit! ' . (s:fail_count > 0 ? 1 : 0)
