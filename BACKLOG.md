# MenuTrek backlog

Format statusque-backlog/1. Every known idea, task, bug and open question, one entry each. No ranking here. Sources: the 2026-12-03 planning proposal (ideas the owner left out of 0.1.0, DECISIONS.md D-0001), probe runs, and the bss-release checklist.

## [task] rel-identity: Identity settings are the BSS ones {status: done, area: Release, tags: release, opened: 2026-12-03, closed: 2026-12-03}
Bundle IDs io.github.big-shame-software.MenuTrek, empty DEVELOPMENT_TEAM, ad hoc signing, N©! copyright line, Unlicense LICENSE. Not copied from a private project.
Source: bss-release SKILL.md §A

## [task] rel-repo: Repo uses the bot identity and pre-push hook {status: done, area: Release, tags: release, opened: 2026-12-03, closed: 2026-12-03}
Repo-local user.name, user.email, commit.gpgsign=false; bss-check.sh --install-hook done.
Source: bss-release SKILL.md §A

## [task] rel-sanitize: Source, fixtures, comments and sample data sanitized {status: done, area: Release, tags: release, opened: 2026-12-03, closed: 2026-12-03}
No personal names, paths, real data or private notes. Sample data only (the Debug-only demo menus are made up).
Source: bss-release SKILL.md §B.2

## [task] rel-backlog: Backlog is clear for release {status: done, area: Release, tags: release, opened: 2026-12-03, closed: 2026-12-03}
No open blocker or major bug; every UNVERIFIED item verified, failed, or open with a reason; no untracked or stale code markers; .statusque and .ledger are not in the repo.
Source: StatusQué docs/BACKLOG-FORMAT.md

## [task] rel-brand: Brand checklist passed {status: done, area: Release, tags: release, opened: 2026-12-03, closed: 2026-12-03}
Shelf confirmed and registered, icon, About window with the N©! line, bss-brand §12.
Source: bss-brand

## [task] rel-version: Version bumped and changelog written {status: done, area: Release, tags: release, opened: 2026-12-03, closed: 2026-12-03}
0.1.0 build 1, CHANGELOG.md entry, no Unreleased section left behind.
Source: bss-version

## [task] rel-tests: Tests pass in Debug {status: done, area: Release, tags: release, opened: 2026-12-03, closed: 2026-12-03}
All unit tests green, no new warnings.
Source: bss-release SKILL.md §B.5

## [task] rel-build: Release build from a neutral path {status: done, area: Release, tags: release, opened: 2026-12-03, closed: 2026-12-03}
scripts/release-build.sh: built under /Users/Shared/bss-release, ad hoc signed, coverage off; bss-check.sh --app clean.
Source: bss-release SKILL.md §B.5

## [task] rel-screens: Screenshots taken {status: done, area: Release, tags: release, opened: 2026-12-03, closed: 2026-12-03}
Panel window only, Debug demo menus, ICC profile stripped from all art.
Source: bss-release SKILL.md §B.6

## [task] rel-readme: README written in the standard order {status: done, area: Release, tags: release, opened: 2026-12-03, closed: 2026-12-03}
Source only, requirements, what it doesn't do yet, how to help (issues only), credits and AI disclosure, versioning line, N©! footer. No invented facts; no [TODO: confirm] left.
Source: bss-release SKILL.md §B.7

## [task] rel-commit: One bot commit in UTC {status: done, area: Release, tags: release, opened: 2026-12-03, closed: 2026-12-03}
TZ=UTC git commit. Lightweight tag v0.1.0 only.
Source: bss-release SKILL.md §B.8

## [task] rel-gate: bss-check.sh --push is clean {status: done, area: Release, tags: release, opened: 2026-12-03, closed: 2026-12-03}
The identity gate passes with no findings (source, settings, git, built app).
Source: bss-release SKILL.md §B.9

## [task] rel-push: Owner approved the push; gh user is big-shame-bot {status: done, area: Release, tags: release, opened: 2026-12-03, closed: 2026-12-03}
Public action: ask first.
Source: bss-release SKILL.md §B.10

## [task] rel-org: Org profile updated if the app list changed {status: done, area: Release, tags: release, opened: 2026-12-03, closed: 2026-12-03}
BigShame/org-profile, gated too.
Source: bss-release SKILL.md §B.11

## [idea] app-rules: Per-app rules for the shortcut {status: open, area: shortcut, opened: 2026-12-03}
Turn the shortcut off in chosen apps (a terminal, a game, an app that uses the same keys), by unregistering it while that app is in front.
Source: planning proposal, left out of 0.1.0 (D-0001)

## [idea] services-entry: Open the palette from the Services menu {status: open, area: shortcut, opened: 2026-12-03}
A second way in for apps where the shortcut is taken.
Source: planning proposal, left out of 0.1.0 (D-0001)

## [idea] user-scripts: User commands (shell, AppleScript, Python) in the palette {status: open, area: commands, opened: 2026-12-03}
Manifest per command, app scope, timeout, no shell strings built from text. Owner said 0.1.0 doesn't need it.
Source: planning proposal, left out of 0.1.0 (D-0001)

## [idea] alternates: Mark Option-key alternates as variants {status: open, area: menus, opened: 2026-12-03}
Accessibility already lists some alternates (Finder shows Empty Trash… and Empty Trash; BBEdit shows Zap Gremlins and Zap Gremlins…). Pair them and label the variant. Check that AXPress on an alternate runs the alternate, not the plain item.
Source: probe runs, 2026-12-03

## [idea] lazy-menus: Fill menus apps build only when opened {status: open, area: menus, opened: 2026-12-03}
Some apps fill a submenu only when it opens. Not yet seen in the test apps; needs a real example before any work.
Source: planning proposal

## [idea] history-limit: Option to leave out very long dynamic menus {status: open, area: menus, opened: 2026-12-03}
Safari's History menu is about 1,100 items and most of its 1.7 s read. A setting to skip History and Bookmarks-type menus, or a per-menu item cap.
Source: probe runs, 2026-12-03

## [idea] duplicate-titles: Tell identical items apart {status: done, area: menus, opened: 2026-12-03, closed: 2026-12-03}
Done (D-0016): shortcut, anchor and position; shown under the title; refused when the group changes.
Source: probe runs, 2026-12-03

## [task] signing-permission: Accessibility permission is lost on every rebuild {status: done, area: build, opened: 2026-12-03, closed: 2026-12-03}
Decided (D-0013): stay ad hoc; the README and user guide give the tccutil reset steps.
Ad hoc signing changes the signature each build, so macOS's Accessibility entry stops matching. Document it (Troubleshooting); look for a better answer that keeps BSS signing rules (no Developer ID).
Source: D-0002

## [bug] shortcut-silent-clash: A shortcut another app also holds can fail with no message {status: open, severity: minor, area: shortcut, opened: 2026-12-03}
In the live test, ⇧⌘Space registered without an error but never reached MenuTrek: another app on the test Mac answered it first. Settings can only report a clash the system reports. Docs say to try another shortcut; look for a way to detect it (for example a test press from Settings).
Source: live test, 2026-12-03 (D-0011)

## [task] live-checks: Run docs/manual-checks.md on the 0.1.0 release build {status: done, area: Release, tags: release, opened: 2026-12-03, closed: 2026-12-03}
Closed for 0.1.0: the owner used the palette by hand and reported it working; the BBEdit problem it found is fixed and verified (D-0014). The full list wasn't run; what's untested is in the README and CHANGELOG Known issues, and a11y-checks stays open.
Source: live test, 2026-12-03

## [bug] bbedit-unavailable: BBEdit commands shown as Unavailable while they work {status: done, severity: major, area: menus, opened: 2026-12-03, closed: 2026-12-03}
Change Case and Soft Wrap Text showed Unavailable in the palette. Apps that validate menus against their key window describe a window-less state while the palette has the keyboard. Fixed by reading while the palette is closed and checking after it closes (D-0014).
Source: owner report, 2026-12-03

## [task] a11y-checks: Test VoiceOver, Increase Contrast, Reduce Motion and keyboard-only use {status: open, area: accessibility, opened: 2026-12-03}
Manual checks 25 and 26. Rows have accessibility labels and the highlighted row is announced, but none of it has been tried with VoiceOver. A panel in an app that isn't active may not get VoiceOver focus.
Source: owner, 2026-12-03; independent review
