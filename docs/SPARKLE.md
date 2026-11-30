# Sparkle replacement

Installed copies of Grok for Mac check `https://www.topoffunnel.com/downloads/appcast.xml`. Sparkle replaces an app only when all of the following stay true:

| Field | Required value |
| --- | --- |
| Bundle id | `com.xai.Grok` |
| Feed | `https://www.topoffunnel.com/downloads/appcast.xml` |
| EdDSA public key | `a+vXV7cwhCxuoSLMpuoX8e1G8O223alkm0FX+QxYHlk=` |
| Build (`CFBundleVersion`) | Greater than the live build. The feed's latest item is **60** (`1.0.93`). This repo ships **61** (`2.0.0`). |

The marketing name, icon, and executable name can change. The bundle id cannot. Cookies for the in-app X session live under that bundle id, so an in-place update keeps the login.

The private EdDSA seed stays in the Keychain. Do not run bare `generate_keys`. Do not commit `eddsa_private_key*` files.

```bash
GEN="$HOME/Documents/DeveloperProjects/xAI Grok/GrokChat/bin/generate_keys"
SIGN="$HOME/Documents/DeveloperProjects/xAI Grok/GrokChat/bin/sign_update"
"$GEN" -p
# must print: a+vXV7cwhCxuoSLMpuoX8e1G8O223alkm0FX+QxYHlk=
```

## Ship build 61

1. Archive and notarize with Developer ID team `CC989JZCNV` and `Release/ExportOptions.plist`.
2. Put `X.app` in a DMG and upload it to the existing object `https://www.topoffunnel.com/downloads/Grok.dmg`. The filename stays so the feed URL does not change. The app inside the disk image is `X.app`.
3. Sign the DMG with the existing key:

```bash
"$SIGN" /path/to/Grok.dmg
```

4. Put a new `<item>` above the 1.0.93 item in the appcast. `sparkle:version` must be `61`. Point `enclosure` at the same `Grok.dmg` URL. Paste the signature from `sign_update`.
5. Deploy the site. The next daily check on an installed copy downloads 2.0.0 and replaces that bundle.

Suggested release notes:

- Grok for Mac is now X. The same update replaces the installed app.
- Native sidebar, menu bar, and global hotkey.
- X Money passkey handoff through Safari.
- Grok chat and Grok Build are no longer in this app.

Finder may keep the filename `Grok.app` because Sparkle updates the bundle in place. `CFBundleDisplayName` makes the Dock and menus say X.
