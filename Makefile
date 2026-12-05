# Build the addon zip for CurseForge or manual install.
#   make zip      build MacroIDE_Forever-<version>.zip
#   make check    confirm VERSION matches the .toc
#   make clean    remove build output
#
# Works on Linux/macOS (needs zip) and on Windows with GNU make
# (uses cmd.exe and the tar.exe that ships with Windows 10 and 11, called by
# full path so Git's tar on PATH is not used by mistake).

NAME  := MacroIDE_Forever
BUILD := build
HASH  := \#
FILES := $(NAME).toc $(wildcard *.lua)

ifeq ($(OS),Windows_NT)
SHELL    := cmd.exe
VERSION  := $(strip $(file < VERSION))
TOC      := $(file < $(NAME).toc)
else
VERSION  := $(strip $(shell cat VERSION))
TOC      := $(shell cat $(NAME).toc)
endif

ZIP := $(NAME)-$(VERSION).zip

.PHONY: zip check clean

check:
ifeq (,$(findstring $(HASH)$(HASH) Version: $(VERSION),$(TOC)))
	$(error VERSION ($(VERSION)) does not match the Version line in $(NAME).toc)
endif
	@echo Version $(VERSION) matches $(NAME).toc

ifeq ($(OS),Windows_NT)
zip: check
	@if exist $(BUILD) rmdir /s /q $(BUILD)
	@if exist $(ZIP) del /q $(ZIP)
	@mkdir $(BUILD)\$(NAME)
	@$(foreach f,$(FILES),copy /y $(f) $(BUILD)\$(NAME)\ >nul && )rem
	@rem Use Windows' own tar by full path: Git's GNU tar is often earlier on PATH and writes a plain tar, not a zip.
	@cd $(BUILD) && "%SystemRoot%\System32\tar.exe" -a -cf ../$(ZIP) $(NAME)
	@rmdir /s /q $(BUILD)
	@echo Built $(ZIP)

clean:
	@if exist $(BUILD) rmdir /s /q $(BUILD)
	@if exist $(NAME)-*.zip del /q $(NAME)-*.zip
else
zip: check
	@rm -rf $(BUILD) $(ZIP)
	@mkdir -p $(BUILD)/$(NAME)
	@cp $(FILES) $(BUILD)/$(NAME)/
	@cd $(BUILD) && zip -qr ../$(ZIP) $(NAME)
	@rm -rf $(BUILD)
	@echo Built $(ZIP)

clean:
	@rm -rf $(BUILD) $(NAME)-*.zip
endif
