# X for Mac

Native macOS client for [X](https://x.com). SwiftUI shell, one signed-in web session, and the same Sparkle channel that already updates Grok for Mac.

This app is unofficial. It is not affiliated with, endorsed by, or sponsored by X Corp. or xAI.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![macOS 14+](https://img.shields.io/badge/macOS-14%2B-black.svg)](https://www.apple.com/macos/)

## What it is

X does not ship a Mac app. This one is a Mac window around your X account:

- Native sidebar for Home, Explore, Notifications, Messages, Bookmarks, Lists, Communities, Profile, and Money
- Toolbar search, back/forward, reload, and Post
- Menu bar extra and a global hotkey (Command–Shift–X on a new install; a Grok for Mac shortcut is kept)
- Private web session. The same bundle id keeps the login from an in-place update
- X Money passkeys open in Safari, because WebAuthn does not run inside the embedded view
- Sparkle updates on `https://www.topoffunnel.com/downloads/appcast.xml`

The timeline, posts, and messages are the X website. A from-scratch client of X’s private API would break on every site change and would not cover the product. The native code is the window, the session, and the places the website cannot reach (hotkey, menu bar, passkeys).

Grok chat and Grok Build are not in this app. Use the official Grok app. Settings has a link to [grok.com](https://grok.com).

## Replacing Grok for Mac

Build **2.0.0 (61)** is the next build after the live feed’s **1.0.93 (60)**. The bundle id stays `com.xai.Grok`, and the Sparkle public key stays the key already inside installed copies. When 2.0.0 is published to that feed, Sparkle replaces the installed app.

People who installed Grok for Mac see a short welcome the first time this version launches. The release steps are in [docs/SPARKLE.md](docs/SPARKLE.md). Publishing that feed item is what moves existing users. Cloning this repo does not.

## Build

- macOS 14 or later
- Xcode 15 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)

```bash
git clone https://github.com/bcharleson/x-macos.git
cd x-macos
xcodegen generate
open X.xcodeproj
```

Run the **X** scheme. In Xcode: Product, Destination My Mac, then Run.

```bash
xcodebuild -project X.xcodeproj -scheme X -destination 'platform=macOS' -configuration Debug CODE_SIGNING_ALLOWED=NO build test
```

The first build fetches Sparkle 2.6 or later.

## First launch

Sign in on x.com inside the window. The session is stored for this app only. External links open in your browser. A click that starts Google or Apple sign-in stays in the window.

Settings (Command–,) has the menu bar item, the hotkey, launch at login, and a switch that puts x.com’s own sidebar back if a site change hides the wrong column.

## Project layout

```
X/Sources        SwiftUI shell, web session, Sparkle, hotkey
X/Tests          URL, link, upgrade, and Money checks
X/Info.plist     Bundle id, feed, and Sparkle public key
docs/SPARKLE.md  How an installed copy gets replaced
project.yml      XcodeGen project
```

## License

[MIT](LICENSE). Copyright © 2026 Brandon Charleson.
