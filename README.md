<p align="center"><img src=".github/big-shame-logo.png" alt="Big Shame Software" width="360"></p>

# MenuTrek: A Command Palette for Any App's Menus

<p><img src="docs/images/icon-512.png" alt="" width="96" align="right"></p>

*Filed under: Launchers and Menu Bar Utilities*

MenuTrek is a native macOS menu bar app that lists the menu commands of the app in front, lets you type to filter them, and runs the one you choose.

Every app keeps its commands a few menus deep, and nobody remembers more than a handful of them. MenuTrek lets you type what the command is called and press Return. It's an early version, published as source only with no prebuilt download, so you'll need macOS 27 and Xcode 27 to build it. The menus are still where they were. You just don't have to walk there.

<p align="center"><img src="docs/images/palette.png" alt="The MenuTrek palette over a sample editor: a search field containing te, and a list of matching menu commands, each with its menu path under the title and its keyboard shortcut on the right" width="640"></p>

## What it does

- Opens a palette when you press **⌥Space** (Option-Space). You can change the shortcut in Settings. The palette appears over the app in front, and that app stays in front.
- Lists the commands in that app's menu bar, each with its menu path under the title (for example **File ▸ Export**), a checkmark if the item is checked, its keyboard shortcut on the right, and **Unavailable** if the item is dimmed.
- Filters as you type. Search ignores case and accents, matches letters in order (so `sa` finds **Save As…**), and needs each word you type to match the title or the menu path. A title in another script can also be found by a Latin spelling: `fairu` finds ファイル.
- Runs the command you choose, with Return or a click, in the app that was in front.
- Remembers the commands you run, per app, and lists often and recently used ones first. This stays on your Mac, as scrambled codes with counts and dates, never menu names. You can turn it off or clear it in Settings.
- Reads the front app's menus while you work (when you switch apps, when the focused window changes, and after the palette closes), so the palette opens with the list ready and shows the app as it is with its own window in front.
- Closes the palette before running anything, then checks the item against the app's live menu. If it was renamed or removed, MenuTrek looks it up again by its exact menu path and refuses if there isn't exactly one match. It never runs a dimmed item and never presses twice.
- Makes no network connection. **Report an Issue…** only opens a GitHub new-issue page in your browser, with the app and macOS versions filled in. What it reads and stores is in [PRIVACY.md](PRIVACY.md).

## What it doesn't do yet

- It uses only the public Accessibility interface, so it lists only what an app shares in its menu bar. It doesn't list contextual (right-click) menus, toolbar buttons, commands inside web pages, or the menus of apps that draw their own.
- Some apps have very long menus. Safari's History menu holds about 1,100 items, and reading Safari's menus can take about 2 seconds. You only wait for that when MenuTrek hasn't read Safari yet.
- The Apple menu is left out unless you turn on **Include the Apple menu** in Settings.
- Menus often hold two items with the same name: an Option-key alternate, a repeated group, or two pages with the same title in Safari's History. MenuTrek tells them apart by shortcut, by the item above them, or by position, and shows the difference under the title. If the menu changes so that it can't be sure which one you chose, it refuses rather than guess.
- Its own windows can't be searched. If MenuTrek is in front, the palette asks you to switch apps.
- It has no scripts and no per-app shortcut rules.
- The default shortcut, ⌥Space, stops ⌥Space typing a non-breaking space in every app while MenuTrek runs. Choose another shortcut in Settings if you use that character, or if another app uses ⌥Space.
- Testing so far is limited. The palette has been used by hand on macOS 27, and **Text ▸ Change Case ▸ All Upper Case** and **View ▸ Text Display ▸ Soft Wrap Text** were run in BBEdit 16.1.1 through it. The engine also read and ran commands in BBEdit and read the menus of Finder 27.0, Safari 27.0.1, Xcode 27.2 and an Electron app. The full manual check list in `docs/manual-checks.md` has not been run yet.
- It runs menu commands, so what happens next depends on the command. MenuTrek changes none of your files itself, but **File ▸ Close Window**, **Delete** and **Quit** do what they do from the menu. It keeps no undo of its own.
- It has been built and tested on Apple silicon only.
- VoiceOver, Increase Contrast, Reduce Motion and keyboard-only use haven't been tested. The palette rows have spoken labels and the highlighted command is announced as it moves, but nobody has checked that with VoiceOver yet.
- It needs Accessibility permission, and because the app is ad hoc signed, you have to grant it again after every new build. See Use, step 2.

## Use

Press a key, type a few letters, and the command is run. Getting there takes one permission.

1. Build and open MenuTrek (see Build below).
   You should see: a menu bar icon, and no Dock icon or window. macOS asks to allow Accessibility.
2. Open **System Settings ▸ Privacy & Security ▸ Accessibility** and switch **MenuTrek** on. If you built MenuTrek before, macOS no longer honours the permission it gave the earlier build, even if the switch still looks on. Quit MenuTrek, run `tccutil reset Accessibility io.github.big-shame-software.MenuTrek` in Terminal, open the new build and allow it again. The user guide's Troubleshooting has the details.
   You should see: **Accessibility** in MenuTrek's Settings reading **Allowed** within a couple of seconds.
3. Switch to the app whose menus you want, for example a text editor.
4. Press **⌥Space**.
   You should see: the palette, with that app's icon and **Search TextEdit’s menus** (with that app's name) in the search field.
5. Type part of a command's name, for example `sa`.
   You should see: matching commands, best first, with the first one highlighted.
6. Press **↓** or **↑** to move the highlight (**Page Down** and **Page Up** move by eight).
   You should see: the highlight move.
7. Press **Return**, or click a row.
   You should see: the palette close, and the command run in the app.

Press **Escape**, click outside the palette, or press the shortcut again to close it without running anything. Settings, the shortcut and troubleshooting are covered in [docs/USER-GUIDE.md](docs/USER-GUIDE.md). The same guide is in the app under **MenuTrek Help** in the menu bar item's menu.

## Requirements

- macOS 27 or later
- Xcode 27 or later, and [XcodeGen](https://github.com/yonaskolb/XcodeGen)
- Built and tested on Apple silicon

## Build

```bash
xcodegen generate
```

Then open `MenuTrek.xcodeproj` in Xcode and build the **MenuTrek** scheme.

There is also `scripts/release-build.sh`, which builds a Release copy under `/Users/Shared/bss-release/MenuTrek` with source paths removed from the binary. The app ends up in `/Users/Shared/bss-release/MenuTrek/derived/Build/Products/Release/MenuTrek.app`. Its last step runs the maintainers' identity check if that script is installed, and skips it otherwise.

To run the engine tests:

```bash
cd MenuTrekKit && swift test
```

The repository also has `menutrek-probe`, a command-line tool that prints an app's menus the way MenuTrek reads them:

```bash
cd MenuTrekKit && swift run menutrek-probe <bundle id | app name | pid> [--apple] [--query <text>] [--press "<Menu ▸ Item>"]
```

The app running the probe (usually Terminal) needs Accessibility permission too. The output can contain document names and recent files from the app's menus. Look at it before pasting it into an issue. `--press` runs that one command, once.

The app is signed ad hoc, so no Apple developer account is needed. It also means every new build needs its Accessibility permission added again (Use, step 2). No prebuilt binaries are published.

## Versioning

MenuTrek uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html). Changes are listed in [CHANGELOG.md](CHANGELOG.md).

## How to help

Please open an issue on this repository. The most useful report is an app where MenuTrek lists the wrong commands, misses some, or runs the wrong one: tell us the app and its version, your macOS version, what you typed and what you expected. **Report an Issue…** in the menu bar item's menu starts one with the versions filled in. We don't take pull requests, so an issue is the way in.

Giving money is optional and unlocks nothing. If you'd like to anyway, the Bitcoin address is under **Support** on the [Big Shame Software profile](https://github.com/Big-Shame-Software).

## Credits and thanks

- No third-party code or dependencies. MenuTrek uses Apple's Accessibility, AppKit, SwiftUI and CryptoKit frameworks, and a small set of Big Shame Software helper code in `Packages/Gadgets`.
- MenuTrek was written mostly with Claude. We consulted ChatGPT for some of it, occasionally used Gemini or an on-device Qwen model, and never used Grok.

## Licence

N©! Big Shame Software 2026. Public domain, via [the Unlicense](LICENSE).

a Big Shame Software app
