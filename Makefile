# FPC on Linux
FPC        ?= fpc
PHP        ?= php
PHP_CONFIG ?= php-config
PHP_BIN    := $(shell $(PHP) -r 'echo PHP_BINARY;')

PHP_VERNUM := $(shell $(PHP_CONFIG) --vernum)
PHP_DEF    := PHP$(shell echo $(PHP_VERNUM) | awk '{printf "%d%d", $$1/10000, ($$1/100)%100}')
ZTS_DEF    := $(shell $(PHP) -r 'echo PHP_ZTS ? "-dPHPZTS" : "";')

OUT   := build/linux
EXT   := $(OUT)/pas_sample.so
PHP_LIB ?= $(firstword $(wildcard /usr/lib/libphp.so /usr/local/lib/libphp.so))
# Diagnostics no code change can remove: parameters fixed by events and
# interfaces (5024), and FPC 3.2 RTL generics (4046, 5062, 5071, 6058).
QUIET := -vm4046,5024,5062,5071,6058

FLAGS := -B -Cg -O2 -Cr -Co -vewnh $(QUIET) -d$(PHP_DEF) $(ZTS_DEF) -Fusrc/core -Fusrc/zend -Fusrc/embed -Fusrc/components -Fusrc/engine -Fusrc/web -Fisrc

.PHONY: all stubs test-stubs samples test-samples test test-all test-process test-unit test-integration test-engine test-thread test-host test-web test-script web cli library test-cli lazarus lazarus-objects clean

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

test: test-unit test-integration test-process test-web test-samples test-stubs

# PHP stubs for editors and analysers, see docs/stub-generator.md.
STUBS := $(OUT)/stubs

stubs: $(EXT) samples
	@mkdir -p $(STUBS)
	$(PHP) -n -d extension=$(abspath $(EXT)) tools/gen-stubs.php pas_sample $(STUBS)/pas_sample.stub.php
	@for name in $(SAMPLES)/*.so; do \
		ext=$$(basename $$name .so); \
		$(PHP) -n -d extension=$(abspath $(OUT))/samples/$$ext.so tools/gen-stubs.php $$ext $(STUBS)/$$ext.stub.php || exit 1; \
	done

test-stubs: $(EXT) samples
	$(PHP) tests/stubgen/run.php $(EXT) $(SAMPLES)/pas_invoice.so

# TPHPExtension and TPHPClass sample extensions.
SAMPLES := $(OUT)/samples

samples:
	@mkdir -p $(SAMPLES)/invoice $(SAMPLES)/metrics $(SAMPLES)/payments $(SAMPLES)/shipping $(SAMPLES)/journal $(SAMPLES)/report $(SAMPLES)/tickets
	$(FPC) $(FLAGS) -FU$(SAMPLES)/invoice -FE$(SAMPLES) -o$(abspath $(SAMPLES))/pas_invoice.so samples/phpclass/invoice/pas_invoice.dpr
	$(FPC) $(FLAGS) -FU$(SAMPLES)/metrics -FE$(SAMPLES) -o$(abspath $(SAMPLES))/pas_metrics.so samples/phpextension/request-metrics/pas_metrics.dpr
	$(FPC) $(FLAGS) -FU$(SAMPLES)/payments -FE$(SAMPLES) -o$(abspath $(SAMPLES))/pas_payments.so samples/phpclass/payments/pas_payments.dpr
	$(FPC) $(FLAGS) -FU$(SAMPLES)/shipping -FE$(SAMPLES) -o$(abspath $(SAMPLES))/pas_shipping.so samples/phpextension/shipping-settings/pas_shipping.dpr
	$(FPC) $(FLAGS) -FU$(SAMPLES)/journal -FE$(SAMPLES) -o$(abspath $(SAMPLES))/pas_journal.so samples/nativeobject/journal/pas_journal.dpr
	$(FPC) $(FLAGS) -FU$(SAMPLES)/report -FE$(SAMPLES) -o$(abspath $(SAMPLES))/pas_report.so samples/collections/order-report/pas_report.dpr
	$(FPC) $(FLAGS) -FU$(SAMPLES)/tickets -FE$(SAMPLES) -o$(abspath $(SAMPLES))/pas_tickets.so samples/phpclass/support-tickets/pas_tickets.dpr

test-samples: samples
	$(PHP) -n -d extension=$(abspath $(SAMPLES))/pas_payments.so samples/phpclass/payments/test.php
	$(PHP) -n -d extension=$(abspath $(SAMPLES))/pas_shipping.so -d pas_shipping.free_from_cents=20000 samples/phpextension/shipping-settings/test.php
	$(PHP) -n -d extension=$(abspath $(SAMPLES))/pas_invoice.so samples/phpclass/invoice/test.php
	$(PHP) -n -d extension=$(abspath $(SAMPLES))/pas_metrics.so samples/phpextension/request-metrics/test.php
	$(PHP) -n -d extension=$(abspath $(SAMPLES))/pas_journal.so samples/nativeobject/journal/test.php
	$(PHP) -n -d extension=$(abspath $(SAMPLES))/pas_report.so samples/collections/order-report/test.php
	$(PHP) -n -d extension=$(abspath $(SAMPLES))/pas_tickets.so samples/phpclass/support-tickets/test.php

# Web requests through the php executable and, when libphp is present, inside
# the engine (PHP 8.0+).
WEB_LIB := $(PHP_LIB)

test-web:
	@mkdir -p $(OUT)/webtests
	$(FPC) $(FLAGS) -gl -Futests/web -Futests/support -FU$(OUT)/webtests -FE$(OUT)/webtests tests/web/run_web_tests.dpr
	$(OUT)/webtests/run_web_tests $(PHP_BIN) $(WEB_LIB)

# Sample web server: make web && build/linux/web/webserver /usr/lib/libphp.so
web:
	@mkdir -p $(OUT)/web/units
	$(FPC) $(FLAGS) -FU$(OUT)/web/units -FE$(OUT)/web sample/web/webserver.dpr

# Every suite runs on PHP 8.0 and later.
ALL_TESTS := test test-engine test-thread test-host test-script

test-all: $(ALL_TESTS)

# Process backend: needs only the php executable.
test-process: cli
	@mkdir -p $(OUT)/process
	$(FPC) $(FLAGS) -gl -Futests/process -Futests/support -FU$(OUT)/process -FE$(OUT)/process tests/process/run_process_tests.dpr
	$(OUT)/process/run_process_tests $(PHP_BIN)
	$(PHP) tests/cli/run.php $(OUT)/cli/phprun $(PHP_BIN)

# In-process engines: needs libphp.so (Ubuntu: libphp-embed provides it).
test-engine:
	@mkdir -p $(OUT)/engine
	$(FPC) $(FLAGS) -gl -Futests/engine -Futests/support -FU$(OUT)/engine -FE$(OUT)/engine tests/engine/run_engine_tests.dpr
	$(OUT)/engine/run_engine_tests $(PHP_LIB)

# Background execution on the dedicated PHP thread (PHP 8.0+).
test-thread:
	@mkdir -p $(OUT)/thread
	$(FPC) $(FLAGS) -gl -Futests/thread -Futests/support -FU$(OUT)/thread -FE$(OUT)/thread tests/thread/run_thread_tests.dpr
	$(OUT)/thread/run_thread_tests $(PHP_LIB)

# Application functions and classes inside the embedded engine (PHP 8.0+).
test-host:
	@mkdir -p $(OUT)/host
	$(FPC) $(FLAGS) -gl -Futests/host -Futests/support -FU$(OUT)/host -FE$(OUT)/host tests/host/run_host_tests.dpr
	$(OUT)/host/run_host_tests $(PHP_LIB)

# TPhpScript settings, values and libraries (PHP 8.0+).
test-script:
	@mkdir -p $(OUT)/script
	$(FPC) $(FLAGS) -gl -Futests/script -Futests/support -FU$(OUT)/script -FE$(OUT)/script tests/script/run_script_tests.dpr
	$(OUT)/script/run_script_tests "$(PHP_LIB)" $(PHP_BIN)

# Sample: TPhpScript.AddLibrary (PHP 8.0+).
library:
	@mkdir -p $(OUT)/library/units
	$(FPC) $(FLAGS) -Fusample/library -FU$(OUT)/library/units -FE$(OUT)/library sample/library/librarydemo.dpr

# Console sample: TPhpScript without any GUI library.
cli:
	@mkdir -p $(OUT)/cli/units
	$(FPC) $(FLAGS) -FU$(OUT)/cli/units -FE$(OUT)/cli sample/cli/phprun.dpr

test-cli: cli
	$(PHP) tests/cli/run.php $(OUT)/cli/phprun $(PHP_LIB)

# Builds the component package and demo, then runs the demo headless.
# -B -r rebuilds the package too, because the defines differ between targets.
LAZBUILD := lazbuild -B -r

lazarus: export PHPEXT_OPTS :=
lazarus:
	lazbuild --add-package-link packages/phpext_lcl.lpk
	$(LAZBUILD) demo/phpdemo.lpi
	xvfb-run -a build/lazarus/phpdemo $(PHP_LIB) --selftest

# The same with DEMOOBJECTS: PHP scripts drive the form's buttons (PHP 8.0+).
lazarus-objects: export PHPEXT_OPTS := -d$(PHP_DEF) $(ZTS_DEF)
lazarus-objects:
	lazbuild --add-package-link packages/phpext_lcl.lpk
	$(LAZBUILD) demo/phpdemo.lpi
	xvfb-run -a build/lazarus/phpdemo $(PHP_LIB) --selftest --objects

clean:
	rm -rf build
