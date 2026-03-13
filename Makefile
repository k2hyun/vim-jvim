.PHONY: test

test:
	@vim -Nu test/run.vim --not-a-term 2>&1 | grep -v '^$$'
