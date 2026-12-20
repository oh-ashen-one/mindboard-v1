# Dialed

**[Download Dialed for Mac ↓](https://github.com/oh-ashen-one/mindboard-v1/releases/latest/download/Dialed.zip)** · [Release notes](https://github.com/oh-ashen-one/mindboard-v1/releases/latest)

macOS 14 or later · Apple silicon and Intel · Free and open source

The ZIP contains Dialed.app. Expand it and move the app to Applications. The download is ad hoc signed and unnotarized. Gatekeeper rejected it in our distribution check, so macOS may block launch. You can also build from the source below.

![Snooze resting in the Dialed focus window](docs/focus.png)

## Pick one thing

Type what you want to finish and press Return. **Add next** gives you room for one more priority. Save other ideas in **Later**. Snooze puts on headphones while you work. Mark the task done when you finish, at your own pace.

![Dialed showing the current task and next priority](docs/active.png)

## Keep it nearby

Use the island or floating window to keep your task in sight. Click Snooze to return to the dashboard. Right-click the compact window to hide it or save a thought.

![Compact Dialed island](docs/island.png)

| Shortcut | Action |
| --- | --- |
| ⌘1 | Focus |
| ⌘2 | Later |
| ⌘Return | Finish the current task |
| ⌘, | Choose Dock, menu bar, motion and compact size |

Dialed saves your tasks and a previous save in local preferences. No sign-in, subscription or permissions are required. This edition has no AI connections, dictation, agent alerts or email integration. It keeps its own data separate from the private beta and the legacy v1 app.

## Build from source

Use a Mac with Xcode 16 or later or equivalent Command Line Tools. From the repository root run

```sh
./build.sh
ditto -x -k build/Dialed.zip build
open build/Dialed.app
```

Run the local tests with

```sh
mkdir -p build
xcrun swiftc Session.swift Tests.swift -o build/checks
build/checks
```

## License and contact

This edition is MIT licensed. The bundled DM Sans, Fraunces and Caprasimo fonts use the SIL Open Font License. See the notices in Assets. The sleeping turtle was supplied by the project owner. The headphone and star poses were generated from that reference. The menu bar turtle is drawn in Swift.

[Contact Ashen on X](https://x.com/ashen_one)
