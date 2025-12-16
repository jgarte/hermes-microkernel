all: target/hermes

ROOT=.
include mk/conf.mk
include mk/$(ARCH).mk

HARE_SOURCES != find . -name '*.ha' && find . -name '*.s' && find . -name '*.sc'

target/hermes: $(HARE_SOURCES)
	@mkdir -p target
	$(HAREBUILD) -T+hermes -o $@ main.ha

target/hermes-test: $(HARE_SOURCES)
	@mkdir -p target
	$(HARETEST) -o $@ tests

clean-hermes:
	rm -f target

clean: clean-hermes
.PHONY: clean-hermes
