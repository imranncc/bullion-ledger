# Bullion Ledger

Review two fictional half-ounce gold pieces at CAD 3,000 per fine troy ounce. The initial value is CAD 3,000. Add one half-ounce silver piece at CAD 32. The total becomes CAD 3,016. Set the silver scenario to +50% and look for CAD 3,024. The scenario leaves the holdings untouched.

## Run locally

Use Xcode with Swift 6 and macOS 14 or newer. Work in a disposable copy of this folder. The desktop and phone share one SwiftUI view. The desktop command opens a window. Closing the process discards the example.

    swift test --jobs 4 --no-parallel
    swift run ReviewApp

To check the unsigned phone application and embedded widget with XcodeGen installed, run these commands from the same copy.

    xcodegen generate
    xcodebuild -project ExampleLedger.xcodeproj -scheme ExampleLedger -destination 'generic/platform=iOS' -jobs 4 -parallel-testing-enabled NO -derivedDataPath DerivedData CODE_SIGNING_ALLOWED=NO build

There is no provisioning profile or distribution configuration. This build does not install an app. The widget displays a fixed fictional ratio as of 15 November 2026 at 17:00 UTC. Its refresh request cannot obtain a newer quote.

## Try a conflict

In the separate sync exercise choose Edit remote, Preview pull, Edit local and Confirm pull. The preview is now stale even if both quantities happen to agree. Expect a conflict. Edit remote once more, preview and confirm. Both counts should now be four. Repeat confirmation without previewing and expect a prompt. Restart the process to reset this exercise.

## How it works

BullionCore validates whole pieces, gross and fine weights, dated quotes and optional cost coverage. Only gold and silver form the rotation pair. The catalog contains manufacturer reference links. No network client runs. The local quote adapter rejects a fetch without an injected provider. The file store takes an explicit URL and is exercised in temporary directories. The demo keeps all edits in memory. Use invented inputs only.

The [design](docs/design.md) describes storage and review boundaries. The [evidence index](docs/checks.md) links individual cases. Use [diagnosis and recovery](docs/recovery.md) before investigating a discrepancy.

The iOS chart shows sample ranges, with selectable closing values. These are extrema of the supplied observations. The underlying market might have moved between samples. The CAD figures, policy assumptions and hypothetical exchanges provide no trading recommendation.
