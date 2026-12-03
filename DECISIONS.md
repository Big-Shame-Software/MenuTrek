# Decisions

Decisions that matter later for MenuTrek. Newest last. Numbers are never reused.

## D-0001 — 0.1.0 is the palette and nothing else
Date: 2026-12-03
Status: Implemented
Approval: User-approved
Made by: user; recorded by lead (Claude Opus 5.5)

**Decision:** The first version does one job: press a shortcut, see the menu commands of the app in front, type to filter, press Return and the command runs in that app. Its settings are the shortcut, showing unavailable commands, including the Apple menu, and opening at login. Out of 0.1.0: user scripts and extensions, a planned "modifier scan" that would send synthetic Option and Shift presses, selection-context discovery, per-app shortcut rules, the Services entry point, themes, and file search.
**Why:** The owner asked for "bring up the search interface and type out a menu command and execute it" when shown the 8 to 14 week planning proposal.
**Alternatives:** The proposal's whole first release (engine, app rules, Services, extensions, modifier and selection variants).
**Consequences:** Deferred items are in BACKLOG.md as ideas, not promises.
**Verified:** Scope confirmed by the owner in chat, 2026-12-03.

## D-0002 — Big Shame identity settings
Date: 2026-12-03
Status: Implemented
Approval: User-approved
Made by: lead (Claude Opus 5.5), from the bss-release identity rules

**Decision:** Bundle ID `io.github.big-shame-software.MenuTrek`; empty `DEVELOPMENT_TEAM`; ad hoc signing; the N©! copyright line; the Unlicense; version 0.1.0, build 1; macOS 27 minimum.
**Why:** Required by the Big Shame identity rules, and bundle IDs must be right before the first push.
**Alternatives:** None; the rules fix these values.
**Consequences:** Ad hoc signing changes the app's code signature with every build, and macOS ties the Accessibility permission to it. After building again, the old permission entry no longer matches and has to be removed and added again. The docs must say so.
**Verified:** `bss-check.sh --app` on the Release build is clean (2026-12-03).

## D-0003 — Public Accessibility API only
Date: 2026-12-03
Status: Implemented
Approval: Agent-selected, not user-approved
Made by: lead (Claude Opus 5.5)

**Decision:** Menus are read and pressed with the public `AXUIElement` API: the app's `AXMenuBar`, its children, and `AXPress`. No private Apple API, no code loaded into other apps, no synthetic key events, no screen capture.
**Why:** It covers native AppKit apps, Catalyst apps and Electron apps' native menus, which is the job. The owner's rules allow private APIs only when no public one does the job, and never code injection into other processes. Screen capture would add a second permission for little gain.
**Alternatives:** Private AX attributes; a bridge loaded into the target app; reading menus from screenshots with text recognition. All rejected for 0.1.0.
**Consequences:** Apps that draw their own menus, or that don't expose them to Accessibility, show nothing. Commands that exist only in contextual menus, toolbars or web pages are not listed.
**Verified:** `menutrek-probe` read Finder 27.0 (345 commands, 88 ms), Safari 27.0.1 (1,658 commands, 1.7 s), Xcode 27.2 (506, 0.7 s), BBEdit 16.1.1 (711, 0.2 to 0.4 s) and an Electron app (148, 54 ms), and pressed BBEdit's File ▸ New ▸ Text Window and File ▸ Close Window with the expected result (2026-12-03).

## D-0004 — Shelf, family and icon
Date: 2026-12-03
Status: Implemented
Approval: Shelf user-approved; icon agent-selected, not user-approved
Made by: user (shelf); lead (icon)

**Decision:** Filed under "Launchers and Menu Bar Utilities", brand family Library and Utilities (cobalt field). The icon is drawn by `scripts/make-icon.swift`: a beige menu bar strip with its first title lit in marquee yellow, and its cream menu hanging open below with one row lit, plum outlines, a cream highlight top left. Icon Composer document `Art/MenuTrek.icon` (light, dark, system-tinted).
**Why:** The shelf is the old "Menu Programs" shelf, the closest fit. A menu bar with an open menu says what the app works on without text.
**Alternatives:** Automation and Macros (Terminal and Developer family); Accessibility.
**Consequences:** The menu bar item uses the SF Symbol `filemenu.and.selection`, monochrome, per the brand rules.
**Verified:** Icon drawn at 512, 32 and 16 px and checked by eye; it builds into the app (2026-12-03).

## D-0005 — The palette doesn't take focus from the app in front
Date: 2026-12-03
Status: Implemented; reading and checking are moved out of the palette's open time by D-0014
Approval: Agent-selected, not user-approved
Made by: lead (Claude Opus 5.5)

**Decision:** The palette is a non-activating `NSPanel` that becomes key without making MenuTrek the active app. MenuTrek runs as a menu bar app (`LSUIElement`). The command is pressed with `AXPress` after the panel closes.
**Why:** The app in front keeps its window, selection and menu bar, so the command acts exactly as it would from its own menu, and nothing has to be reactivated afterwards.
**Alternatives:** Activating MenuTrek and then reactivating the target before pressing (more focus changes, more chances to act on the wrong window).
**Consequences:** If MenuTrek itself is in front (its Settings window), the palette says to switch apps first.
**Verified:** Panel shown and laid out (Debug build, screenshot of the panel only, 2026-12-03). Live use against real apps: see the 0.1.0 manual checks.

## D-0006 — Never run a stale or guessed command, never press twice
Date: 2026-12-03
Status: Implemented; identity extended for same-named items by D-0016
Approval: Agent-selected, not user-approved
Made by: lead (Claude Opus 5.5)

**Decision:** A command's identity is its menu path plus its title. Before pressing, MenuTrek re-reads the remembered item; if it is gone or renamed, it looks the path up again and accepts only exactly one match at every level, or it reports the problem. A disabled item is never pressed. A press is never retried, even when the app doesn't answer in time (often because the command opened a dialog).
**Why:** Menus change (Window lists, recent files, renamed items), and a palette that runs the wrong command is worse than one that says no.
**Alternatives:** Press by remembered position; fall back to the closest title.
**Consequences:** Two identical items in the same menu (seen in BBEdit's File ▸ New) can only be run while the remembered element is still valid; re-resolving them reports "more than one".
**Verified:** `snapshotRefusesAStaleCommand` test; probe presses in BBEdit (2026-12-03).

## D-0007 — Global shortcut through the Carbon hot key API, default ⇧⌘Space
Date: 2026-12-03
Status: Implemented; the default is superseded by D-0011
Approval: Agent-selected, not user-approved
Made by: lead (Claude Opus 5.5)

**Decision:** The shortcut is registered with `RegisterEventHotKey`. The default is ⇧⌘Space; the recorder accepts any key with ⌘, ⌥ or ⌃, or a function key.
**Why:** The Carbon hot key API needs no Input Monitoring permission and sees no other key press. ⇧⌘Space isn't a default macOS shortcut and is rarely used by apps; ⇧⌘P, the usual command palette key, is Page Setup in many apps.
**Alternatives:** An event tap (needs Input Monitoring and sees all typing); ⇧⌘P.
**Consequences:** While registered, the shortcut belongs to MenuTrek in every app. If another app holds it, Settings says so.
**Verified:** Registration code path runs at launch in the Debug build (2026-12-03). [Live press: 0.1.0 manual checks.]

## D-0008 — Menu titles stay in memory
Date: 2026-12-03
Status: Implemented; "nothing written to disk" is narrowed by D-0012
Approval: Agent-selected, not user-approved
Made by: lead (Claude Opus 5.5)

**Decision:** The last read of each running app's menus is kept in memory so the palette can show it at once while a fresh read runs. It is dropped when that app quits. Menu titles and queries are never logged or written to disk. MenuTrek makes no network requests (Report an Issue only opens a page in the browser).
**Why:** Menu titles include document names, recent files and browser history.
**Alternatives:** No cache (slower first frame in big menus like Safari's); a disk cache (privacy cost).
**Consequences:** The first opening in a large app shows "Reading … menus" for up to a couple of seconds.
**Verified:** Code reading; no logging calls in the app or engine (2026-12-03).

## D-0009 — Engine package and probe tool
Date: 2026-12-03
Status: Implemented
Approval: Agent-selected, not user-approved
Made by: lead (Claude Opus 5.5)

**Decision:** Menu reading, ranking and running live in `MenuTrekKit`, a local Swift package with its own tests. `menutrek-probe` (in the same package) prints one running app's menus as MenuTrek reads them, and can press one item.
**Why:** The engine can be tested without the app's UI, and the probe lets anyone check an app's menus from Terminal for a bug report.
**Alternatives:** Everything in the app target.
**Consequences:** The probe's output can include private titles; its help and the docs say to look before pasting it anywhere.
**Verified:** `swift test` (19 tests) and probe runs (2026-12-03).

## D-0010 — Source notes stay out of the repo
Date: 2026-12-03
Status: Implemented
Approval: Agent-selected, not user-approved
Made by: lead (Claude Opus 5.5)

**Decision:** The planning proposal behind MenuTrek, which was drawn from another product's support pages, is not in the repository, and the public docs name no other product.
**Why:** Original code and docs only; no comparisons with other products (bss-docs rule).
**Alternatives:** Committing the proposal.
**Consequences:** None for users.
**Verified:** `git ls-files` contains no proposal or support-page copies (2026-12-03).

## D-0011 — Default shortcut ⌃⌥⇧⌘P
Date: 2026-12-03
Status: Superseded by D-0015
Approval: User-approved
Made by: user; recorded by lead (Claude Opus 5.5)

**Decision:** The default shortcut is ⌃⌥⇧⌘P (all four modifiers and P). It can still be changed in Settings, and "Use ⌃⌥⇧⌘P" puts it back.
**Why:** In the live test, ⇧⌘Space never reached MenuTrek: another app on the test Mac already held it. With all four modifiers no macOS default or ordinary app shortcut collides, and P keeps the usual command-palette letter.
**Alternatives:** ⇧⌘Space (D-0007); ⌥⌘J; ⌃⌥⌘Space.
**Consequences:** Hard to press with one hand; people who want something shorter record their own.
**Verified:** ⌃⌥⇧⌘P (saved as the shortcut) opened the palette over TextEdit with TextEdit still frontmost, in the owner's live test (2026-12-03). The new built-in default itself is not yet checked live.

## D-0012 — Remember used commands, as salted hashes
Date: 2026-12-03
Status: Implemented
Approval: Feature user-approved; storage design agent-selected, not user-approved
Made by: user (feature); lead (storage)

**Decision:** Each command run from the palette is counted. Ranking adds a boost of 3 × log2(1 + uses) + 6 × 0.5^(days since last use / 7). With nothing typed, used commands come first, then the rest in menu order. Usage is kept per app (bundle ID) in `~/Library/Application Support/MenuTrek/usage.json` (format menutrek-usage/1, mode 600), as a SHA-256 of a random per-Mac salt, the app, the menu path and the title, with a count and a date. At most 2,000 entries; the least useful are dropped. Settings has "Remember the commands I use" (on by default) and "Clear History".
**Why:** The owner asked to sort by the most and most recently used commands. Menu titles can include document names and history, so the file holds no titles.
**Alternatives:** Storing titles in plain text (privacy cost); usage in memory only (lost at every quit).
**Consequences:** A command that is renamed, or moves to another menu, starts again at zero. Turning remembering off stops recording and ranking but keeps the file until Clear History.
**Verified:** 10 tests in `UsageTests` (ordering, recency against count, per-app, no non-matches added, keys hide titles and depend on the salt, encoding, clear, pruning); 46 engine tests pass; Debug build succeeds (2026-12-03). Not yet checked live.

## D-0013 — Stay ad hoc signed; re-granting Accessibility after a rebuild is documented, not automated
Date: 2026-12-03
Status: Implemented
Approval: User-approved
Made by: user; recorded by lead (Claude Opus 5.5)

**Decision:** MenuTrek stays ad hoc signed, like every Big Shame app. After a new build, people re-grant Accessibility by hand. The docs give one Terminal command (`tccutil reset Accessibility io.github.big-shame-software.MenuTrek`), then relaunch and allow, with the System Settings minus-and-plus route as the alternative. No local signing certificate and no signing tool for now.
**Why:** Ad hoc signing ties macOS's permission to each build's code hash, so a rebuild needs a new grant. A persistent self-signed certificate would keep the grant, but it conflicts with the Big Shame ad hoc rule and identity gate, needs care so no email lands in the certificate, and touches Ledger's install flow. The owner prefers handling it by hand, as already done for SaladBar, with clear instructions.
**Alternatives:** A persistent self-signed "local development" certificate used only for local builds; a public signing helper app.
**Consequences:** Anyone who rebuilds, the owner included, repeats the re-grant each time.
**Verified:** SaladBar's installed copy is ad hoc (designated requirement is a code hash). `tccutil reset Accessibility io.github.big-shame-software.MenuTrek` ran with exit 0 and printed its success line three times, one per earlier build (2026-12-03).

## D-0014 — Read menus while the palette is closed; check commands after it closes
Date: 2026-12-03
Status: Implemented
Approval: Agent-selected, not user-approved (fixes an owner-reported bug)
Made by: lead (Claude Opus 5.5)

**Decision:** MenuTrek reads the front app's menus while the palette is closed: when the app comes to the front, when its focused window, main window or focused control changes (Accessibility notifications, 0.6 s quiet spell), and 0.3 s after the palette closes. The palette opens on the last such read and doesn't read while it is open. If no such read exists yet, it reads then, and that list shows no checkmarks or "Unavailable" labels. On Return or click, the palette closes first; 0.15 s later MenuTrek checks the item against the live menu and presses it, and on a problem it beeps and reopens the palette over the same app with the reason.
**Why:** The owner found BBEdit's Change Case and Soft Wrap Text marked Unavailable while they worked from BBEdit's own menu. Measured: with BBEdit in front, 140 of 775 items report disabled; with MenuTrek's palette holding the keyboard (BBEdit still the active app), 459 do, and some titles change (File ▸ Open Selection becomes Open File by Name…). Finder and Safari don't change. Apps that validate menus against their key window describe a window-less state while the palette is key, so both the old read-on-open and the old check-before-close gave wrong answers for them.
**Alternatives:** Read synchronously before showing the palette (0.2 to 1.7 s delay); show the palette before taking the keyboard (keystrokes typed meanwhile would land in the document); drop availability from the palette entirely.
**Consequences:** MenuTrek reads the front app's menus on app and window switches (about 0.1 to 0.7 s of that app's attention, Safari up to about 2 s), never while typing and never for background apps. "Unavailable" labels reflect the last read, so a selection change since then can make them out of date; the check after closing decides. Supersedes the read and check timing in D-0005 and D-0006 (their rules on identity and never pressing twice stand).
**Verified:** With BBEdit in front and the palette open on the background read, "change case" listed no Unavailable rows; Text ▸ Change Case ▸ All Upper Case run through Return's steps turned a throwaway document's text upper case; View ▸ Text Display ▸ Soft Wrap Text run twice turned soft wrap on and off (Debug build, `-runOnLaunch` hook, 2026-12-03).

## D-0015 — Default shortcut ⌥Space; Option allowed with named keys
Date: 2026-12-03
Status: Implemented
Approval: User-approved
Made by: user; recorded by lead (Claude Opus 5.5)

**Decision:** The built-in default is ⌥Space. The recorder now accepts Option (with or without Shift) together with a named key (Space, Return, Tab, Delete, arrows, Home, End, Page Up, Page Down); Option with a letter, number or symbol is still refused. The owner's own copy keeps ⌃⌥⇧⌘P as a saved setting.
**Why:** The owner wants one easy chord for everyone else, and keeps the four-modifier chord for their own Mac, where something else answers simpler shortcuts.
**Alternatives:** ⌃⌥⇧⌘P (D-0011).
**Consequences:** While ⌥Space is the shortcut, it no longer types a non-breaking space in any app, and an app that uses ⌥Space itself loses it. The docs say so. Anyone upgrading keeps whatever shortcut they saved.
**Verified:** ShortcutRule tests (⌥Space, ⇧⌥Space, ⌥↩ and ⌥↓ accepted; ⌥E refused with the new message); the owner's saved shortcut reads back as ⌃⌥⇧⌘P (2026-12-03). ⌥Space as a live default is not yet tried.

## D-0016 — Tell same-named menu items apart by shortcut, anchor and position
Date: 2026-12-03
Status: Implemented
Approval: Agent-selected, not user-approved (owner asked for the identical-names problem to be solved)
Made by: lead (Claude Opus 5.5)

**Decision:** Each step of a command's route records its title, shortcut, how many siblings share the title, its position among siblings that share title and shortcut, the size of that group, and its anchor: the nearest item above whose title appears only once in the menu. A command whose title is unique keeps the plain path-and-title identity. Finding an item again: the same-named siblings must look as they did when read (as many with that title, and as many with that title and shortcut), else MenuTrek refuses ("changed"). Then a unique title is enough; among twins a unique shortcut decides; identical twins are chosen by position only when the chosen one has the same anchor as when read and the read is less than 2 minutes old. A twin is never run through the element remembered from the read, only after this lookup. A menu cut short by the time budget lists none of its items, so twins are never recorded as unique. The palette shows "after “Anchor”" when the anchor tells a twin apart, else "N of M", and the anchor's words are searchable.
**Why:** Duplicates are common, not rare: 4 in Finder, 6 in Xcode, about 165 in Safari (mostly History), measured 2026-12-03. Under D-0006 they shared one identity and one usage count, and couldn't be found again after the menu changed.
**Alternatives:** Refuse all twins (D-0006 as was); pick by position always (could run the wrong one after a change); add the anchor or position to every command's identity (would reset everyone's usage history).
**Consequences:** Twins get separate usage history; non-twins keep theirs. Accepted risk: two items identical in every way (Safari History pages or windows with the same title) whose targets swap places within 2 minutes of the read, with no change in count, shortcut or anchor, would run the one now in that position. Refusing them outright was the alternative; the owner asked for twins to work. Some apps hand out a new element object on every request (Safari), so identity can't be checked by element equality; the probe's check compares positions.
**Verified:** An independent review (Sonnet) found that a twin left alone after its sibling vanished was accepted by title, plus four lesser issues; all fixed and covered by hand-written tests. 64 engine tests, including Finder-, Xcode- and BBEdit-shaped twin cases and refusal when a group grows or its anchor changes. Live, read-only (`menutrek-probe --check-twins`, 2026-12-03): every twin found again at its recorded position in Finder (8), Xcode (12), Safari (524) and Claude (2). A full check of every Safari item found one non-twin (File ▸ Print…) at a different position once, while Safari was under load from the check itself; not reproduced.
