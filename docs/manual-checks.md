# MenuTrek manual checks

Checks that need a person, real apps and Accessibility permission. Run them on each release build before tagging. Record the macOS build, the app versions and the result of each check in the release's notes. Use throwaway documents only.

Before starting: **System Settings ▸ Privacy & Security ▸ Accessibility** lists MenuTrek, switched on, for the build being tested. A rebuilt app needs its entry removed and added again.

## Palette basics

1. **Shortcut opens the palette over the app in front.** In TextEdit with an untitled document, press ⌥Space. Pass: the palette appears with TextEdit's icon and "Search TextEdit's menus"; the caret is in the search field; TextEdit's window still looks active.
2. **Typing filters.** Type `wrap`. Pass: Format ▸ Make Plain Text / Wrap to Page (or similar) appear; the first row is highlighted.
3. **Arrow keys move the highlight.** Press ↓ twice, then ↑ once. Pass: the highlight moves; no text cursor movement in the search field; nothing is typed into TextEdit.
4. **Escape closes without running anything.** Press Escape. Pass: the palette closes; TextEdit's text and selection are unchanged.
5. **Return runs the command.** Open the palette, type `new`, choose File ▸ New, press Return. Pass: a second untitled TextEdit window opens; the palette is gone.
6. **Click runs the command.** Open the palette, type `close`, click File ▸ Close. Pass: the front window closes (no save prompt for an empty document).
7. **Clicking elsewhere closes the palette.** Open it, click on the desktop. Pass: it closes and nothing runs.
8. **Shortcut toggles.** Press ⌥Space twice. Pass: open, then closed.

## Context and safety

9. **Selection is kept.** In TextEdit, type a line and select one word. Open the palette, type `bold`, press Return. Pass: only the selected word becomes bold; Edit ▸ Undo undoes it.
10. **Unavailable commands don't run.** With nothing selected in TextEdit, find Edit ▸ Copy in the palette. Pass: it shows "Unavailable"; Return closes the palette, beeps, and reopens it with "“Copy” isn't available right now."
11. **Switching apps.** Open the palette in TextEdit, press Escape, switch to Finder, open it again. Pass: it shows Finder's menus, not TextEdit's.
12. **Target quits.** Open the palette on TextEdit, quit TextEdit from the Dock while the palette is open, then press Return on any command. Pass: no crash; a message says TextEdit has quit, or the palette closes; nothing runs elsewhere.
13. **Menu bar item.** Click MenuTrek's menu bar item ▸ Open Command Palette while Finder is in front. Pass: the palette shows Finder's menus and stays open.

## App coverage (record version and result)

14. **Finder:** select a file, open the palette, run View ▸ as List. Pass: the window switches to list view.
15. **Safari:** run View ▸ Show Tab Overview (or another harmless view command). Quit and reopen MenuTrek with Safari in front, wait 3 seconds, then open the palette. Pass: the list is ready at once.
16. **Xcode:** with a project open, find Product ▸ Build in the palette (don't need to run it). Pass: listed with ⌘B.
17. **BBEdit:** with a throwaway document, select text and run Text ▸ Change Case… Pass: the Change Case sheet opens for the selection; Cancel leaves the text unchanged.
18. **An Electron app** (for example Claude): run View ▸ Reload or another harmless command. Pass: it runs.

## Settings

19. **Record a shortcut.** Settings ▸ Open the palette ▸ click the button, press ⌥⌘P. Pass: the button shows ⌥⌘P and ⌥⌘P opens the palette; ⌥Space no longer does.
20. **Refused shortcuts.** Record ⌘C, then ⌥E. Pass: each is refused with a reason (⌥Space and ⌥↩ are accepted); the recorder keeps listening; Escape keeps the old shortcut.
21. **Use ⌥Space** button restores the default.
22. **Show unavailable commands** off: unavailable rows disappear from the palette.
23. **Include the Apple menu** on: About This Mac appears in the palette.
24. **Open at login:** turn on, log out and in. Pass: MenuTrek is running. Turn off again.

## Apps that change their menus with the front window

31. **BBEdit states.** In a throwaway BBEdit document, open the palette and type `change case`. Pass: no row says Unavailable. Run Text ▸ Change Case ▸ All Upper Case. Pass: the text becomes upper case. Run View ▸ Text Display ▸ Soft Wrap Text twice. Pass: soft wrap turns on, then off.

## History

27. **Used commands come first.** In TextEdit, run Format ▸ Make Plain Text (or another harmless command) twice from the palette. Open the palette again with nothing typed. Pass: that command is at the top.
28. **History is per app.** Open the palette in Finder. Pass: TextEdit's command isn't affecting Finder's list.
29. **Clear History.** Settings ▸ History ▸ Clear History, then open the palette in TextEdit. Pass: menu order again.
30. **No titles on disk.** Open `~/Library/Application Support/MenuTrek/usage.json` in a text editor. Pass: only long hex codes, counts and dates; no menu names.

## Accessibility

25. **VoiceOver:** with VoiceOver on, open the palette and press ↓. Pass: each highlighted command is spoken with its menu path.
26. **Dark mode and Increase Contrast:** the palette, About and Settings stay readable.
