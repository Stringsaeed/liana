<img src="Previews/icon.png" width="96" alt="">

# Liana

A native macOS link router. Make it your default browser and every link you click either goes straight
to the browser or profile you chose for it, or opens a small picker at your pointer.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Previews/picker-dark.png">
  <img src="Previews/picker-light.png" width="372" alt="The picker, listing two Helium profiles, Google Chrome and Safari for a link">
</picture>

## Install

Needs macOS 14 or later, on Apple silicon or Intel.

```bash
brew tap stringsaeed/tap
brew trust --cask stringsaeed/tap/liana   # Homebrew asks for this with any cask outside its own
brew install --cask stringsaeed/tap/liana
```

Or [download the latest DMG](https://github.com/Stringsaeed/liana/releases/latest) and drag Liana onto
Applications. It's signed and notarized by Apple.

Then open Liana, click **Make Default…** and confirm. Liana can't see links until it's your default browser.

To update, run `brew upgrade --cask liana` or download the new DMG. Liana doesn't check for updates itself.

## Using it

**Picker.** Press `1`–`9` or a letter you assigned, use the arrow keys and Return, or click.

| Hold or press | Effect |
| --- | --- |
| `⌘` while choosing | Always open this site there (creates a rule) |
| `⌥` while choosing | Open in the background |
| `⌘C` | Copy the link |
| `esc` | Skip the link; it stays under Recent Links in the menu bar |
| `⇧` while clicking a link | Ignore the rules and show the picker |

**Rules.** One rule can combine any of these. The first rule that matches wins.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Previews/settings-dark.png">
  <img src="Previews/settings-light.png" width="720" alt="Rules in settings: GitHub and Slack links go to a work profile, YouTube to a personal one">
</picture>

- **Links**: `github.com` (with subdomains), `*.example.com` (subdomains only), `github.com/acme`,
  `localhost:3000`, `*` as a wildcard, or a regular expression.
- **Opened from**: the app the link was clicked in, such as Slack or Mail.
- **Schedule**: days and hours. A window like 22:00–06:00 runs into the next morning.

A rule opens a browser, one of its profiles, or always asks. Use the last one for exceptions.

**Profiles** work in Chrome, Chromium, Brave, Edge, Vivaldi, Helium, Firefox, Zen and LibreWolf. Safari
and Arc have no supported way to open a link in a given profile, so they are offered as whole browsers.

## macOS 27 and browser profiles

macOS 27 blocks apps from reading some browsers' data, including Chrome's profile list, and doesn't ask.
Under Settings › Browsers you can add profiles by hand, which needs no permission. If macOS lists
Liana under Privacy & Security › Files & Folders, you can allow access there instead.

macOS ties that permission to the app's signature. `Scripts/build.sh` signs with your Apple Development
certificate when you have one, so the permission survives rebuilds; ad-hoc builds lose it every time.

## Building

Needs Xcode 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
Scripts/build.sh                        # build/Liana.app
swift test --package-path Packages/LianaKit
```

Set `LIANA_DATA_DIR` to run a development build with separate settings.

## Releasing

Same flow as Kudzu. Merge Conventional Commits into `main`; release-please keeps a release PR open. Merging
it tags the version, and `.github/workflows/build-macos.yml` builds, signs and notarizes a universal DMG,
publishes it and updates the Homebrew cask. For a beta, run the Beta workflow. The signing secrets are set
once with `Scripts/release/set-github-secrets.sh`.

To make the same DMG on a Mac, into `dist/`:

```bash
xcrun notarytool store-credentials liana            # once; asks for your App Store Connect API key
NOTARY_PROFILE=liana Scripts/release/build.sh       # or SKIP_NOTARIZE=1 to only sign
```

The logo lives in `App/Appearance/LogoMark.swift`. After changing it, run `Scripts/make-artwork.sh` to redraw
the app icon and the DMG's window.

## How it's organized

```
Packages/LianaKit        Everything that can be decided without a screen, with tests
  Routing/                 Links, patterns, schedules, rules, and the engine that applies them
  Browsers/                Browser families, profile lists, launch arguments
  Picker/                  Order, shortcuts, key mapping, placement
  Storage/                 Settings and their file
App                      The macOS app
  Application/             Startup, wiring, menus
  Links/                   Receiving links, finding their source app, routing them
  Browsers/                Finding and launching browsers
  Picker/                  The panel and its view
  Settings/                The settings window
  Appearance/              The colors, surfaces, controls and logo shared by the picker and settings
```

A link travels `LinkReceiver` → `LinkRouter` → `BrowserLauncher`, or through `PickerController` when it's
your choice. Three things are easy to break:

- **Speed.** Nothing on that path touches the disk or another app. Browsers, icons and compiled rules are
  kept in memory and refreshed after the picker is on screen.
- **Profiles in a running browser.** macOS silently drops launch arguments for an app that's already open,
  so `BrowserLauncher` starts a second instance, which passes the link on and quits. That
  instance must stay in the background: if it comes forward, the previous app returns when it quits.
- **The picker over full-screen apps.** This needs the app to stay an accessory (`LSUIElement`), and the
  panel's level to be set after `isFloatingPanel`, which resets it.

Settings live in `~/Library/Application Support/Liana/config.json`. An unreadable file is renamed,
never overwritten. Recent links are kept in memory only.

Addresses are set in Paper Mono, included under the SIL Open Font License (`App/Resources/Fonts/PaperMono-OFL.txt`).
