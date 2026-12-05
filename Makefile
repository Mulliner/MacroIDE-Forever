# Build the addon zip for CurseForge or manual install.
# Usage: make zip      (needs `make` and `zip`)
#        make check    (confirms VERSION matches the .toc)
#        make clean

NAME     := MacroIDE_Forever
VERSION  := $(shell cat VERSION)
ZIP      := $(NAME)-$(VERSION).zip
BUILD    := build
FILES    := $(NAME).toc $(wildcard *.lua)

.PHONY: zip check clean

zip: check
	@rm -rf $(BUILD) $(ZIP)
	@mkdir -p $(BUILD)/$(NAME)
	@cp $(FILES) $(BUILD)/$(NAME)/
	@cd $(BUILD) && zip -qr ../$(ZIP) $(NAME)
	@rm -rf $(BUILD)
	@echo "Built $(ZIP)"

check:
	@grep -q "^## Version: $(VERSION)$$" $(NAME).toc || \
		{ echo "VERSION ($(VERSION)) does not match the Version line in $(NAME).toc"; exit 1; }

clean:
	@rm -rf $(BUILD) $(NAME)-*.zip
