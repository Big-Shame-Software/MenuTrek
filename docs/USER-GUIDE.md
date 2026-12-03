---
title: MenuTrek User Guide
verified_version: 0.1.0
verified_commit: v0.1.0
macos: "27"
status: reviewed
---

# MenuTrek User Guide

MenuTrek puts a search box over the app you are using. Type part of a menu command's name, press Return, and the command runs.

*Written for MenuTrek 0.1.0 on macOS 27.*

## Before you start

**What you need**

- macOS 27 or later. MenuTrek has been built and tested on Apple silicon.
- Accessibility permission for MenuTrek. MenuTrek reads and uses other apps' menus through macOS Accessibility, and macOS lets it only after you allow it. There is more on this below.

**What MenuTrek can and can't list**

MenuTrek uses only the public Accessibility interface, so it lists only what an app shares in its menu bar.

- Not listed: contextual (right-click) menus, toolbar buttons, commands inside web pages, and the menus of apps that draw their own.
- Only commands are listed. An item that opens a submenu is not a row itself. Its commands are, with the submenu in their menu path.
- The Apple menu is left out unless you turn on **Include the Apple menu** in Settings.
- Some apps have very long menus. Safari's History menu holds about 1,100 items, and the first opening in Safari can take about 2 seconds.
- MenuTrek stops reading an app's menus after 8,000 items, 12 levels of submenus, or 4 seconds, and keeps what it has read so far. It doesn't tell you when that happens.
- The palette shows at most 200 matching commands at a time. Type more to narrow them.
- MenuTrek's own windows can't be searched. If MenuTrek is in front, the palette asks you to switch apps.
- There are no scripts and no per-app shortcut rules.

**What it does to your work**

MenuTrek runs the menu command you choose, once, as if you had chosen it from the app's own menu. Commands like **Close Window**, **Delete** or **Quit** do what they do from the menu, and MenuTrek has no undo of its own.

**Allowing Accessibility**

1. Open **System Settings ▸ Privacy & Security ▸ Accessibility**.
   You should see: a list of apps.
2. Switch **MenuTrek** on. If it isn't listed, click the plus button and add MenuTrek.
   You should see: **MenuTrek** switched on.
3. Open MenuTrek's Settings and look at the **Accessibility** line under **General**.
   You should see: **Allowed**. It can take up to two seconds to change.

macOS shows its own prompt the first time MenuTrek starts without permission. The menu bar item's menu also has **Allow Accessibility Access…** while permission is missing, and Settings has **Open Settings…** beside **Not allowed**.

If you build MenuTrek yourself, read "Accessibility stopped working after I built MenuTrek again" under Troubleshooting. Every new build needs this step again.

## Quick start

MenuTrek lives in the menu bar. It has no Dock icon and no main window.

1. Open MenuTrek.
   You should see: the MenuTrek icon in the menu bar.
2. Allow Accessibility, as described above.
   You should see: **Allowed** next to **Accessibility** in Settings.
3. Switch to the app whose menus you want to search.
   You should see: that app's menu bar.
4. Press **⌥Space** (Option-Space).
   You should see: the palette, showing that app's icon and **Search TextEdit’s menus** (with that app's name) in the search field. The app you were using stays in front.
5. Type part of a command's name, for example `sa`.
   You should see: the matching commands, best first, with the first one highlighted.
6. Press **Return**.
   You should see: the palette close and the command run in the app.

You can also open the palette from the menu bar icon: click it and choose **Open Command Palette**. The shortcut is shown in parentheses after the name.

## Searching

The palette opens with the search field ready. Type, and the list narrows.

- Case and accents are ignored. `resume` finds **Résumé**.
- Letters need to appear in order, but not together. `sa` finds **Save As…**, and `exp pdf` finds **File ▸ Export ▸ PDF…**.
- Each word you type must match the command's title or its menu path. Matches in the title count for more than matches in the path.
- Words and letters at the start of a word score higher, and so do letters next to each other.
- A title in another script can be found by a Latin spelling. Typing `fairu` finds ファイル. Typing the original script works too.
- An ellipsis in a title (… or three dots) is ignored when matching.

Each row shows:

- A checkmark on the left, if the menu item is checked.
- The command's title, with its menu path under it, for example **File ▸ Export**.
- **Unavailable** on the right, if the item is dimmed in the app's menu.
- The item's keyboard shortcut at the far right, if it has one.

To move through the list:

| Key | What it does |
| --- | --- |
| ↓ and ↑ | Move the highlight one row |
| Page Down and Page Up | Move the highlight eight rows |
| Return | Run the highlighted command |
| Escape | Close the palette |

You can also click a row to run it, click anywhere outside the palette to close it, or press the shortcut again to close it. MenuTrek reads the app's menus while you work, not while the palette is open: when you switch to the app, when its focused window or field changes (after a short pause), and just after the palette closes. So the palette normally opens with the list ready. If MenuTrek hasn't read the app yet, for example right after MenuTrek starts, the palette shows "Reading *App*’s menus…" first, and that list has no checkmarks or **Unavailable** labels, because an app can describe its menus wrongly while the palette has the keyboard.

When nothing is typed, the commands you use most are listed first (see History), then the rest in menu order.

### Items with the same name

Menus often hold two items with the same name. MenuTrek shows what tells them apart:

- **A different shortcut.** Option-key alternates, such as Finder's **Go ▸ Enclosing Folder** (⌘↑ and ⌥⌘↑), already differ by the shortcut on the right.
- **The item above them.** Repeated groups, such as Xcode's two **Writing Direction ▸ Default** items, show "after “Paragraph”" or "after “Selection”" after the menu path. You can type that word too: `default selection` finds the second.
- **Their position.** Identical neighbours, such as two copies of a page title in Safari's **History**, show "1 of 2", "2 of 2" and so on.

## Running a command

Press **Return** on the highlighted row, or click a row.

First the palette closes, so the app's own window has the keyboard again. Then MenuTrek checks the item against the app's live menu:

- If the item is still there with the same name, MenuTrek runs it.
- If it was renamed or removed, MenuTrek looks it up again by its exact menu path. If several items share that name, it tells them apart by shortcut, by the item above them, or by position, and only when the menu still looks the way it did. It never picks the closest name.
- If the item is dimmed now, MenuTrek doesn't run it and says so. This is decided after the palette closes, so a row that looked available can still turn out not to be, and the other way round.
- It presses the item once and never retries. An app that opens a dialog may not reply at once. MenuTrek treats that as run and does not press again.

The command works in the app's own window, with its selection untouched. If MenuTrek can't run it, it beeps and reopens the palette over the same app, only if that app is still in front, with a message under the list. The message goes away when you change the search. See Troubleshooting for each message.

## History

MenuTrek remembers which commands you run from the palette, for each app. Commands you run often or recently are listed first, and are listed first of all when nothing is typed. When you type, the history raises a command's rank but a command that matches better can still come first.

- It is stored on this Mac only, in `~/Library/Application Support/MenuTrek/usage.json`. Only you can read the file.
- It holds a salted hash of each command (a scrambled code, not its name), how many times you ran it and when you last ran it. It never holds menu names, so document names and recent files in menus are not kept.
- It keeps up to 2,000 commands and drops the least useful ones beyond that.
- A command is counted when MenuTrek ran it, including when an app didn't reply in time.

To stop remembering, switch off **Remember the commands I use** in Settings. To erase what is there, click **Clear History**.

## Settings reference

Open Settings from the menu bar item's menu: click the MenuTrek icon, then **Settings…**.

### Shortcut

#### Open the palette

Where: Settings ▸ Shortcut
What it does: shows the shortcut that opens the palette, as a button. Click it, then press the new keys. The button reads **Type a shortcut…** while it listens, with the note "Press the new shortcut. Escape cancels." Press Escape to keep the old shortcut.
Default: **⌥Space**. While it's the shortcut, ⌥Space no longer types a non-breaking space in any app; choose another shortcut if you need that character.

MenuTrek refuses combinations that would break typing or common shortcuts. It beeps and shows why under the button, and keeps listening so you can try again. Function keys F1 to F19 can be used on their own. Otherwise:

| Combination | Message |
| --- | --- |
| A key with no usable name | That key can't be used. |
| No modifier, or ⇧ alone, with a key other than F1 to F19 | Include ⌘ or ⌃, or use a function key. |
| ⌥ (with or without ⇧) and a letter, number or symbol, without ⌘ or ⌃ | Option with a letter types special characters. Add ⌘ or ⌃, or use Option with Space. |
| ⌘Tab or ⌘\` | macOS uses that shortcut to switch apps and windows. |
| ⌘Space | macOS uses ⌘Space for Spotlight. |
| ⌃⌘Space | macOS uses ⌃⌘Space for the Character Viewer. |
| ⌃Space | macOS uses ⌃Space to change input source. |
| ⌘ or ⇧⌘ with a letter, number or symbol | Apps use ⌘ and ⇧⌘ with a letter for their own commands. Add ⌥ or ⌃. |

If another app already holds the shortcut you chose, MenuTrek keeps the old one and says so under the button, for example "Another app already uses ⌃⌥P. MenuTrek kept ⌥Space."

#### Use ⌥Space

Where: Settings ▸ Shortcut
What it does: puts the default shortcut back. This button appears only when the shortcut is not the default.

### Commands

#### Show unavailable commands

Where: Settings ▸ Commands
What it does: lists dimmed menu items in the palette, marked **Unavailable**. They can't be run. Switch it off to hide them.
Default: on

#### Include the Apple menu

Where: Settings ▸ Commands
What it does: adds the Apple menu's commands, such as About This Mac, Sleep, Restart and Shut Down, to the palette.
Default: off

### History

#### Remember the commands I use

Where: Settings ▸ History
What it does: keeps count of the commands you run, so the ones you use often or recently are listed first. Switched off, MenuTrek stops recording and stops using the history to order the list. It does not delete what is already stored.
Default: on

#### Clear History

Where: Settings ▸ History
What it does: erases the stored history. The button then reads **History Cleared** and is dimmed.

### General

#### Open at login

Where: Settings ▸ General
What it does: starts MenuTrek when you log in to your Mac. If macOS refuses the change, a message beneath it begins "macOS didn't accept the change:".
Default: off

#### Accessibility

Where: Settings ▸ General
What it does: shows **Allowed**, or **Not allowed** with an **Open Settings…** button that opens the Accessibility list in System Settings. It updates by itself, within about two seconds.

### The menu bar item

Click the MenuTrek icon in the menu bar.

| Item | What it does |
| --- | --- |
| **Open Command Palette** (followed by your shortcut) | Opens the palette on the app that is in front |
| **Allow Accessibility Access…** | Opens the Accessibility list in System Settings. Shown only while permission is missing |
| **Settings…** | Opens Settings |
| **About MenuTrek** | Shows the version, build and licence |
| **MenuTrek Help** | Opens this guide in a window |
| **Report an Issue…** | Opens a GitHub new-issue page in your browser, with the app and macOS versions filled in |
| **Quit MenuTrek** | Quits MenuTrek |

If the shortcut couldn't be set up, the reason is also shown as a line in this menu.

## Troubleshooting

### The palette says MenuTrek needs Accessibility access

Why it happens: macOS hasn't allowed MenuTrek to use Accessibility.
Try this:
1. Click **Open Accessibility Settings** in the palette, or choose **Allow Accessibility Access…** from the menu bar item's menu.
   You should see: the Accessibility list in System Settings.
2. Switch **MenuTrek** on.
   You should see: **Allowed** next to **Accessibility** in MenuTrek's Settings.

Still stuck: see the next entry if you built MenuTrek yourself.

### Accessibility stopped working after I built MenuTrek again

Why it happens: MenuTrek is signed ad hoc, so every new build has a new signature, and macOS stops honouring the permission given to an earlier build. The old entry can still appear switched on. This is expected after every build, not a fault in your setup.

Try this:
1. Quit MenuTrek: choose **Quit MenuTrek** from the menu bar item's menu.
   You should see: the MenuTrek icon gone from the menu bar.
2. In Terminal, run this to forget the old permission:

   ```bash
   tccutil reset Accessibility io.github.big-shame-software.MenuTrek
   ```

   You should see: "Successfully reset Accessibility approval status for io.github.big-shame-software.MenuTrek", once for each MenuTrek build macOS remembered, so it may appear several times.
3. Open the new MenuTrek build.
   You should see: macOS asking to allow Accessibility for MenuTrek.
4. Click **Open System Settings** in that prompt and switch **MenuTrek** on.
   You should see: **Allowed** next to **Accessibility** in MenuTrek's Settings.

If you'd rather not use Terminal: in **System Settings ▸ Privacy & Security ▸ Accessibility**, select **MenuTrek**, click the minus button, then click the plus button and add the new build.

Still stuck: restart the Mac, then repeat the steps. The reset only removes MenuTrek's own entry; it never grants anything.

### The shortcut does nothing

Why it happens: another app may hold the shortcut, MenuTrek may not be running, or Accessibility may not be allowed.
Try this:
1. Look for the MenuTrek icon in the menu bar. If it isn't there, open MenuTrek.
   You should see: the icon.
2. Click the icon.
   You should see: a line about the shortcut if it couldn't be set up, for example "Another app already uses ⌥Space. Choose another shortcut."
3. Open **Settings…** and click the button beside **Open the palette**, then press a different combination.
   You should see: the new shortcut on the button.

Still stuck: choose **Open Command Palette** from the menu bar item's menu. If that works and the shortcut doesn't, another app is probably answering the shortcut first. macOS doesn't always tell MenuTrek when that happens, so no message appears. Choose a different shortcut.

### Another app already uses the shortcut

Why it happens: macOS gives a shortcut to one app at a time.
Try this:
1. Open **Settings…** and click the button beside **Open the palette**.
   You should see: **Type a shortcut…**.
2. Press a different combination.
   You should see: the new shortcut on the button, or a message saying why it can't be used.

MenuTrek keeps the old shortcut until a new one is accepted.

### The palette shows only a few commands, or none

Why it happens: the app may share little of its menu, or **Show unavailable commands** may be off.
Try this:
1. Check the message in the palette against the list below.
2. Switch to the app and open its menus by hand. Items you can see there should be in the palette.
   You should see: the same commands in the palette, if the app shares its menus.

Still stuck: report an issue with the app's name and version.

### Messages in the palette

| Message | What it means | What to do |
| --- | --- | --- |
| MenuTrek needs Accessibility access to read and use other apps’ menus. | Permission is missing | Click **Open Accessibility Settings** and switch **MenuTrek** on |
| MenuTrek isn't allowed to use Accessibility. | Permission was taken away or doesn't apply to this build | Switch **MenuTrek** off and on, or remove and add it again, in the Accessibility list |
| Switch to another app first. MenuTrek searches the menus of the app in front. | MenuTrek was in front | Close the palette, switch to the app you want, and open it again |
| Reading *App*’s menus… | The app's menus are being read | Wait a moment. Large menus take longer, up to four seconds |
| *App* didn't answer in time. Try again when it's less busy. | The app didn't reply to MenuTrek | Try again in a few seconds |
| *App* doesn't share its menus with Accessibility, so MenuTrek can't list them. | The app draws its own menus or hides them | MenuTrek can't help with this app |
| *App* has no menu commands MenuTrek can see. | The app has a menu bar but no commands MenuTrek can list | Check **Show unavailable commands** in Settings |
| No menu command matches “*text*”. | Nothing matches what you typed | Try fewer or different letters |
| *App* has quit. | The app closed after the palette opened | Open the app again and reopen the palette |
| “*Command*” isn't available right now. | The menu item is dimmed | Make the command available in the app (for example, select something), then try again |
| “*Menu ▸ Item*” is no longer in the menu. | The item was renamed or removed, and no item has that exact path | Close and reopen the palette to read the menu again |
| The items called “*Menu ▸ Item*” changed since MenuTrek read the menu, so it didn't guess. Open the palette and try again. | The same-named items in that menu changed (one appeared or went, a shortcut changed), or the palette was open for more than 2 minutes before you chose one of two identical items | Open the palette again: MenuTrek reads the menu when the palette closes, so the next try has a fresh list |
| “*Command*” didn't run (Accessibility error *number*). | The app refused the press | Try again. If it repeats, report an issue with the app's name, version and the error number |

### The command ran the wrong thing, or did nothing

Why it happens: the app may have changed its menu while the palette was open, or may not respond to the press.
Try this:
1. Close the palette and open it again.
   You should see: the current menu.
2. Run the command again.

Still stuck: report an issue with the app's name and version, the command and what happened.

### The first opening in an app is slow

Why it happens: MenuTrek hadn't read the app yet, so it reads the whole menu bar while you wait. Safari's History menu holds about 1,100 items, and that read can take about 2 seconds.
Try this: wait for the list. After that, MenuTrek keeps the app's menus read in the background, and the palette opens with them ready.

## Privacy

- MenuTrek makes no network connection. **Report an Issue…** opens a GitHub new-issue page in your browser with the app's name, version, build and macOS version filled in. Nothing else from your Mac goes into it. You read and edit the page, and GitHub sends it when you choose.
- Menu names and what you type in the search field are never logged or written to disk.
- The only file MenuTrek writes about your use is the history, in `~/Library/Application Support/MenuTrek/usage.json`. It holds salted hashes, counts and dates, not names. See History.
- The shortcut is registered with macOS in a way that doesn't need Input Monitoring permission, and MenuTrek sees no other key presses.
- MenuTrek needs Accessibility to read other apps' menus and to press the item you choose. It reads the front app's menus when you switch to that app, when its focused window or field changes, and after the palette closes. It never reads apps in the background, never opens a menu, and never sends keystrokes to an app.

## Limitations

- **Public Accessibility only.** Only what an app shares in its menu bar is listed. Not listed: contextual (right-click) menus, toolbar buttons, commands inside web pages, and apps that draw their own menus.
- **Long menus.** Some apps list hundreds of dynamic items, and Safari's History menu is about 1,100. Reading Safari's menus can take about 2 seconds, which you only wait for when MenuTrek hasn't read Safari yet. Reading stops at 8,000 items, 12 levels or 4 seconds, with no message.
- **Result limit.** At most 200 matching commands are shown at once.
- **Apple menu.** Left out unless **Include the Apple menu** is on.
- **Identical names.** When the menu changes so that MenuTrek can't be sure which of two same-named items you chose (more or fewer of them, a different shortcut or a different item above), it refuses rather than guess. Two items that are identical in every way (two pages with the same title in Safari's History, two windows with the same name) are told apart only by position, and only within 2 minutes of the menu being read. If the entries behind them swapped places inside that time without anything else changing, MenuTrek would run the one now in that position.
- **MenuTrek's own windows** can't be searched. The palette asks you to switch apps.
- **Submenu items** are not rows themselves. Only commands are.
- **No scripts and no per-app shortcut rules.**
- **Each new build needs Accessibility again** when you build from source, because the app is signed ad hoc.
- **Testing so far is limited.** The palette has been used by hand on macOS 27, and **Text ▸ Change Case ▸ All Upper Case** and **View ▸ Text Display ▸ Soft Wrap Text** were run in BBEdit 16.1.1 through it. The engine also read the menus of Finder 27.0, Safari 27.0.1, Xcode 27.2 and an Electron app. The full manual check list has not been run yet.
- **Accessibility features untested.** VoiceOver, Increase Contrast, Reduce Motion and keyboard-only use haven't been tested. The palette rows have spoken labels and the highlighted command is announced as it moves, but nobody has checked that with VoiceOver yet.
- **Built and tested on Apple silicon.**
