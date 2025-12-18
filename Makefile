all: target/hermes

ROOT=.
include mk/conf.mk
include mk/$(ARCH).mk

HARE_SOURCES != find . -name '*.ha' && find . -name '*.s' && find . -name '*.sc'

.SUFFIXES:

fb/alt-8x16.o: fb/alt-8x16
	$(OBJCOPY) -I binary -O elf64-x86-64 $< $@

target/hermes: $(HARE_SOURCES) fb/alt-8x16.o
	@mkdir -p target
	$(HAREBUILD) -T+hermes -o $@ main.ha

target/hermes-test: $(HARE_SOURCES)
	@mkdir -p target
	$(HARETEST) -o $@ tests

clean-hermes:
	rm -f target fb/alt-8x16.o

clean: clean-hermes
.PHONY: clean-hermes
