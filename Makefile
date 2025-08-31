all: hermes

ROOT=.
include mk/conf.mk

HARE_SOURCES != find . -name '*.ha'

hermes: $(HARE_SOURCES)
	$(HAREBUILD) -T+hermes -o $@ main.ha
