# Changelog

## 0.10.0

### New
- **Hover descriptions.** Rest the mouse on a slash command, a condition or a target in the editor and a tooltip explains what it does, with how to write it and an example. Works for commands like `/cast` and `/castsequence`, conditions like `[mod:shift]` and `[nocombat]`, targets like `@mouseover` and the older `target=focus`, and `#showtooltip`.
- Descriptions also appear beside the selected suggestion while you type, and when you hover an entry in the reference list.
- Covers about 90 commands and their short forms (`/s`, `/inv`, `/tar` and others), every condition and every target. Emotes and commands from other add-ons get a short note too.
- `/mide hover` turns the editor tooltips off or on.

### Fixed
- Building the release zip on Windows could produce a file that would not open.

### Notes
- As with the red underlines, editor tooltips only show above the first line that wraps.
