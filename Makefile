# FPC on Linux
FPC        ?= fpc
PHP        ?= php
PHP_CONFIG ?= php-config

PHP_VERNUM := $(shell $(PHP_CONFIG) --vernum)
PHP_DEF    := PHP$(shell echo $(PHP_VERNUM) | awk '{printf "%d%d", $$1/10000, ($$1/100)%100}')
ZTS_DEF    := $(shell $(PHP) -r 'echo PHP_ZTS ? "-dPHPZTS" : "";')

OUT   := build/linux
EXT   := $(OUT)/pas_sample.so
FLAGS := -B -Cg -O2 -Cr -Co -vewn -d$(PHP_DEF) $(ZTS_DEF) -Fusrc/core -Fusrc/zend -Fisrc

.PHONY: all test test-unit test-integration clean

all: $(EXT)

$(EXT): $(wildcard src/*.inc src/*/*.pas sample/*)
	@mkdir -p $(OUT)/units
	$(FPC) $(FLAGS) -Fusample -FU$(OUT)/units -FE$(OUT) -o$(abspath $(EXT)) sample/pas_sample.dpr

test-unit:
	@mkdir -p $(OUT)/tests
	$(FPC) $(FLAGS) -gl -Futests/unit -Futests/support -Fusample -FU$(OUT)/tests -FE$(OUT)/tests tests/unit/run_unit_tests.dpr
	$(OUT)/tests/run_unit_tests

test-integration: $(EXT)
	$(PHP) tests/integration/run.php $(EXT)

test: test-unit test-integration

clean:
	rm -rf build
