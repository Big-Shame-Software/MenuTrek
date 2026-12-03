# MenuTrek privacy

MenuTrek contains no networking code, analytics or accounts. It sends nothing to Big Shame Software or anyone else. Everything happens on your Mac, using Apple's frameworks.

## What it reads

- **The menu bar of the app in front**, through macOS Accessibility, which you allow in System Settings ▸ Privacy & Security ▸ Accessibility. It reads the titles, menu paths, keyboard shortcuts, checkmarks and whether each item is available. It reads them when you switch to an app, when that app's focused window or field changes, and just after the palette closes. It doesn't read apps that aren't in front.
- Menu titles can include document names, recent files and browser history (Safari's History menu, for example). MenuTrek keeps the last read of each running app in memory only, drops it when that app quits, and never writes menu titles to disk or to a log.
- What you type into the palette stays in the palette. It isn't saved or logged.

## What it does with Accessibility

- It presses the one menu item you choose, once, the same way choosing it from the app's own menu would. It never opens menus, sends keystrokes, or presses anything you didn't choose.

## What it writes

- **History** (unless you turn off **Remember the commands I use**): `~/Library/Application Support/MenuTrek/usage.json`, readable only by your user account. For each command you run, it keeps a SHA-256 hash of a random code made on your Mac, the app's bundle ID, the menu path and the title, plus how many times and when you last ran it. No menu names are stored. At most 2,000 entries. **Clear History** in Settings empties it.
- **Settings**, in the app's preferences on your Mac: your shortcut, **Show unavailable commands**, **Include the Apple menu** and **Remember the commands I use**.
- **Open at login**, if you turn it on, is registered with macOS's own login items.

## Report an Issue…

**Report an Issue…** opens a new-issue page for MenuTrek on GitHub in your web browser, with MenuTrek's version and build and your macOS version filled in. Nothing is sent until you choose to submit it on GitHub, and that happens in your browser, under GitHub's own privacy policy.

## menutrek-probe

The `menutrek-probe` command-line tool, built from the same source, prints an app's menus to Terminal. Its output can include document names and recent files. It doesn't save anything; check its output before pasting it anywhere.
