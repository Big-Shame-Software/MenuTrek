# Changelog

All notable changes to MenuTrek are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and MenuTrek uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.2.0] - 2026-12-03

Menus turned out to be full of items with the same name. This version tells them apart instead of refusing them.

### Changed
- Menu items with the same name in one menu are told apart: by their shortcut, by the item above them ("after “Selection”"), or by position ("2 of 2"). The difference is shown under the title, can be searched for, and is used to find the right item again before it runs. MenuTrek refuses when the same-named items have changed since the menu was read, and tells identical ones apart by position only within 2 minutes of the read.
- History counts same-named items separately. Other commands keep the history they had.
- `menutrek-probe --check-twins` looks every same-named item up again, the way MenuTrek does before running one, and reports whether each lands where it was. It presses nothing.

### Known issues
- The "after …" and "N of M" notes under same-named items have been checked in the engine and from Terminal, not yet looked at in the palette itself.
- Two items identical in every way (two Safari History pages or two windows with the same title) are told apart only by position. If they swap places within 2 minutes of MenuTrek reading the menu, with nothing else changing, MenuTrek runs the one now in that position.
- Everything listed under 0.1.0 below still applies, apart from same-named items: VoiceOver and the other accessibility features are untested, and the full manual check list hasn't been run.

## [0.1.0] - 2026-12-03

The first version, source only. The known issues are listed so you don't have to find them yourself.

### Added
- A menu bar app with a command palette. Press **⌥Space** and the palette lists the menu commands of the app in front, filters them as you type, and runs the one you choose with Return or a click.
- A shortcut recorder in Settings. It refuses combinations that would break typing or common shortcuts and says why, and it keeps the old shortcut if another app already uses the new one.
- Search that ignores case and accents, matches letters in order, needs each typed word to match the title or the menu path, and finds non-Latin titles by a Latin spelling.
- Checkmarks, menu paths, keyboard shortcuts and **Unavailable** labels on each row. **Show unavailable commands** and **Include the Apple menu** settings.
- History of the commands you run, per app, so often and recently used commands are listed first. It is kept on your Mac as salted hashes with counts and dates, never menu names. **Remember the commands I use** and **Clear History** in Settings.
- Menus read in the background when you switch apps or windows and after the palette closes, so the palette opens with the list ready and with each app's own window in front. Apps such as BBEdit describe their menus differently while another window has the keyboard.
- A re-check against the app's live menu, after the palette closes, before each command runs, a fresh lookup by exact menu path if the item changed, and a refusal if there isn't exactly one match. Dimmed items are never run and nothing is pressed twice.
- **Open at login** in Settings, and an **Accessibility** status with **Open Settings…**.
- A menu bar item with **Open Command Palette**, **Settings…**, **About MenuTrek**, **MenuTrek Help**, **Report an Issue…** and **Quit MenuTrek**.
- `menutrek-probe`, a command-line tool that prints an app's menus the way MenuTrek reads them.

### Known issues
- Testing is limited. The palette has been used by hand on macOS 27, and Change Case and Soft Wrap Text were run in BBEdit 16.1.1 through it. The engine also read the menus of Finder 27.0, Safari 27.0.1, Xcode 27.2 and an Electron app. The full manual check list has not been run.
- Only what an app shares through the public Accessibility interface is listed. Contextual (right-click) menus, toolbar buttons, commands inside web pages and apps that draw their own menus are not.
- Very long menus are slow to read. Safari's History menu holds about 1,100 items, and reading Safari's menus can take about 2 seconds when MenuTrek hasn't read Safari yet.
- Two items with identical names in one menu can't be found again if the menu changes, so MenuTrek won't run them in that case.
- MenuTrek's own windows can't be searched.
- No scripts and no per-app shortcut rules.
- The default shortcut, ⌥Space, stops ⌥Space typing a non-breaking space in every app while MenuTrek runs. Choose another shortcut in Settings if you use that character, or if another app uses ⌥Space.
- The app is ad hoc signed, so each new build needs its Accessibility permission removed and added again.
- Built and tested on Apple silicon only.
- VoiceOver, Increase Contrast, Reduce Motion and keyboard-only use haven't been tested. The palette rows have spoken labels and the highlighted command is announced as it moves, but nobody has checked that with VoiceOver yet.
