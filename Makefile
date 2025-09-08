all: hermes

ROOT=.
include mk/conf.mk
include mk/$(ARCH).mk

HARE_SOURCES != find . -name '*.ha' && find . -name '*.s' && find . -name '*.sc'

hermes: $(HARE_SOURCES)
	$(HAREBUILD) -T+hermes -o $@ main.ha

TEST_SOURCES != find test/ -name '*.ha' && find test/ -name '*.s'

hermes-test: $(TEST_SOURCES)
	cd test && $(TESTHARE) -o ../hermes-test main.ha

clean-hermes:
	rm -f hermes

clean: clean-hermes
.PHONY: clean-hermes
