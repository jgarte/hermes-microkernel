all: hermes

ROOT=.
include mk/conf.mk
include mk/$(ARCH).mk

HARE_SOURCES != find . -name '*.ha' && find . -name '*.s' && find . -name '*.sc'

hermes: $(HARE_SOURCES)
	$(HAREBUILD) -T+hermes -o $@ main.ha

hermes-test: $(HARE_SOURCES)
	$(HARETEST) -o hermes-test tests

clean-hermes:
	rm -f hermes hermes-test

clean: clean-hermes
.PHONY: clean-hermes
