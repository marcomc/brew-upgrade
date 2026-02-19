PREFIX ?= $(HOME)/.local
BINDIR ?= $(PREFIX)/bin
TARGET ?= brew-upgrade
SRC ?= brew-upgrade.sh

.PHONY: install uninstall

install:
	mkdir -p "$(BINDIR)"
	install -m 700 "$(SRC)" "$(BINDIR)/$(TARGET)"
	@echo "Installed $(TARGET) to $(BINDIR)/$(TARGET)"

uninstall:
	rm -f "$(BINDIR)/$(TARGET)"
	@echo "Removed $(BINDIR)/$(TARGET)"
