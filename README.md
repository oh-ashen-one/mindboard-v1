# Mindboard v1

A small focus timer for macOS 14 or later. Pick up to two priorities and work through them in a single 30, 60 or 90 minute session.

This repository contains the complete MIT-licensed version 1.0.0. Future versions are planned as proprietary software. The MIT license continues to apply to this release.

## Build from source

With the Swift compiler and macOS SDK available via Xcode or Command Line Tools, run these commands from the repository root.

```sh
./build.sh
ditto -x -k build/Mindboard.zip build
open build/Mindboard.app
```

The script signs locally with an ad hoc signature. It does not produce a notarized distribution.

## Using Mindboard

- In Dashboard, replace the example titles or use the disclosure buttons to pick recent tasks. Leave a field empty for a single task. Use the arrows to swap order.
- Start the timer and mark each priority done. Pausing freezes the clock. Ending early carries unfinished titles into the next plan.
- Floating opens a compact window above other apps. Drag its background to position it.
- Island sits just below the menu bar and shrinks after three seconds. Hover to reveal controls. Use the diagonal arrows to return to Dashboard.
- Hide the window with the eye or minus button. Reopen from the menu bar timer or Dock. The menu bar controls Dock visibility. Right-click the Dock icon to restore a hidden menu bar item. Quit with Command-Q from the dashboard.

Session state, up to six recent titles and display preferences stay in local app preferences. Running time continues across sleep and relaunch. There are no accounts, network services, analytics or AI connectors in v1.

## Test the session logic

```sh
mkdir -p build
xcrun swiftc Session.swift Tests.swift -o build/checks
build/checks
```
