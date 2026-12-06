# MacroIDE: Forever

A code-editor-style macro builder for **WoW Forever**. Write, organize and fix your macros in a proper editor instead of the tiny default box. Everything you save goes into the game's real macro slots, so your action bars keep working.

Current version: **0.9.0**

## Features

- **Folder tree** for account macros, character macros, other characters' macros and a Library. Drag a macro between Account and Character lists to move it, or hold Ctrl to copy. Drag onto an action bar to place it.
- **Syntax highlighting** for slash commands, conditions, spell names and numbers.
- **Completion** for commands, conditions and spells, including the spell ranks you know, e.g. `Mend Pet (Rank 1)`. Accept with Tab or Enter.
- **Hover descriptions**: rest the mouse on a slash command, condition or `@target` to see what it does, with usage and an example. Also shown beside completion suggestions and in the reference list.
- **Syntax checking** with red underlines, a cursor-line message and a Problems list.
- **Library** of 200+ ready-made macros for General and all nine classes, with a search box that filters your macros and the Library.
- **Import and export** of single macros or whole lists as text.
- **Icon picker** with spell, item and full icon tabs.
- **Version history** for every macro, kept each time you save.
- **Duplicate**, Ctrl+S to save, window scaling and resizing, and several themes.
- **In-game Help** window: click Help in the top bar or type `/mide help`.

## Install

1. Download the latest `MacroIDE_Forever-<version>.zip` from the releases or CurseForge page.
2. Unzip it into `World of Warcraft/_retail_/Interface/AddOns/` (or the folder your WoW Forever client uses), so you end up with `Interface/AddOns/MacroIDE_Forever/MacroIDE_Forever.toc`.
3. If you used an older `MacroIDE` folder, delete it. Your saved macros, settings and history carry over.

The addon folder must be named `MacroIDE_Forever` to match the `.toc` file.

## Commands

`/mide` opens or closes the window. Other commands: `help`, `library`, `export`, `import`, `lint`, `hover`, `plain`, `complete`, `minimap`, `blizzard`, `reset` and `forget Name-Realm`.

## Building from source

The repository root is the addon. To build the release zip:

```
make zip
```

This reads the version from `VERSION`, checks it matches the `.toc`, and writes `MacroIDE_Forever-<version>.zip` with the files inside a `MacroIDE_Forever/` folder. Requires `make` and `zip`.

When releasing, update `VERSION` and the `## Version:` line in `MacroIDE_Forever.toc` together. `make check` fails if they differ.

## Status

Spell names in the Library were checked against Wowhead's Forever spell lists, but not every macro has been tested in the game. Please report any that misbehave.

## License

GNU General Public License v3.0. See `LICENSE`.
