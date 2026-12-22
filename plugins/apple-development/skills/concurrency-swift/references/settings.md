# Concurrency settings in Xcode 27 and SwiftPM

Read it for any settings question, and whenever a target's language mode, default isolation or upcoming features are
not obvious from the one-line check in SKILL.md. The sources are Xcode 27's project templates, the build-setting spec
(`Swift.xcspec` inside `SwiftBuild.framework`), `swiftc -print-supported-features`, the `PackageDescription` interface
and the compile commands of real builds.

## Upcoming features and the Swift 6 mode (Swift 6.4)

`swiftc -print-supported-features` lists each upcoming feature with the language mode that turns it on by itself
(`enabled_in`; `"7"` for both Approachable Concurrency features, which become the default only in Swift 7). The
concurrency ones in Swift 6.4:

| Feature | On by itself in | What it does |
|---|---|---|
| StrictConcurrency, RegionBasedIsolation, GlobalConcurrency, IsolatedDefaultValues, DynamicActorIsolation | Swift 6 | Complete checking, `sending` and regions (SE-0414, SE-0430), global variables (SE-0412), runtime isolation checks (SE-0423). |
| DisableOutwardActorInference, GlobalActorIsolatedTypesUsability, InferSendableFromCaptures | Swift 6 | Part of the Swift 6 mode already; listed because Approachable Concurrency also names them. |
| NonisolatedNonsendingByDefault | Swift 7 | `nonisolated async` functions run on the caller's actor (SE-0461). |
| InferIsolatedConformances | Swift 7, and default isolation `MainActor` | Conformances of global-actor types inherit that actor (SE-0470). |
| ImmutableWeakCaptures | Swift 7 | `weak` captures become immutable. |

So in the Swift 6 mode, only the Swift 7 rows change anything when you enable them. Default `MainActor` isolation
(SE-0466) is not an upcoming feature at all: it is a per-module setting that no language mode turns on.

Default isolation `MainActor` turns on InferIsolatedConformances by itself, as SE-0470 asks for modules that infer
`@MainActor`; it does not turn on NonisolatedNonsendingByDefault. With only `-default-isolation MainActor`,
`hasFeature(InferIsolatedConformances)` is true and `hasFeature(NonisolatedNonsendingByDefault)` false, and the same
holds for `.defaultIsolation(MainActor.self)` in a package. Opting the feature out
(`SWIFT_UPCOMING_FEATURE_INFER_ISOLATED_CONFORMANCES = NO`, which passes nothing, or
`-disable-upcoming-feature InferIsolatedConformances`) does not turn it off in such a target. So in a
`MainActor`-default target the feature settings decide only NonisolatedNonsendingByDefault.

`ApproachableConcurrency` is also accepted as a feature name, although `-print-supported-features` does not list it:
`-enable-upcoming-feature ApproachableConcurrency` turns on both Swift 7 rows above, the same as
`SWIFT_APPROACHABLE_CONCURRENCY = YES`.

`SWIFT_STRICT_CONCURRENCY` (Minimal/Targeted/Complete) is redundant in Swift 6 mode: the spec says checking is always
complete there and reports errors.

## Xcode project settings (Xcode 27)

**What a new Xcode 27 project writes** (`Templates/Project Templates/Base/` in Xcode):

- Every Swift target the template creates, not the project (`Base_ProjectSettings`, the Swift unit's target
  `SharedSettings`): `SWIFT_VERSION = 5.0`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`,
  `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY = YES`. The project level sets no Swift language or concurrency
  setting, so read each target. A new project is therefore still in the **Swift 5 language mode**; set
  `SWIFT_VERSION = 6` on each target before anything else. The one exception: the SwiftUI Document App templates (iOS,
  macOS, Multiplatform; Storage: None, the default) set `SWIFT_VERSION = 6.0` on the app target
  (`SwiftUI Document App Base`).
- App targets (`App Base`): `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`. No other template sets it, so framework and
  test targets added later are `nonisolated` by default. Check each target.

**What the settings themselves default to** when a project does not write them (`Swift.xcspec`):
`SWIFT_APPROACHABLE_CONCURRENCY = NO`, `SWIFT_DEFAULT_ACTOR_ISOLATION = nonisolated`. `MainActor` becomes
`-default-isolation=MainActor` on the compile command.

**Approachable Concurrency.** The spec says it enables DisableOutwardActorInference, GlobalActorIsolatedTypesUsability,
InferIsolatedConformances, InferSendableFromCaptures and NonisolatedNonsendingByDefault, and attaches a condition for
Swift 4, 4.2 and 5 to the setting. Built with `SWIFT_VERSION = 6` and `SWIFT_APPROACHABLE_CONCURRENCY = YES`, the
compile command still carried exactly `-enable-upcoming-feature InferIsolatedConformances` and
`-enable-upcoming-feature NonisolatedNonsendingByDefault`; the other three are part of Swift 6. With
`SWIFT_VERSION = 6` and the setting absent, neither was passed. Judge by the compile command, not the editor.

Each upcoming feature also has its own setting, with values `YES`, `MIGRATE` and `NO`:
`SWIFT_UPCOMING_FEATURE_NONISOLATED_NONSENDING_BY_DEFAULT` and `SWIFT_UPCOMING_FEATURE_INFER_ISOLATED_CONFORMANCES`.
Both default to the value of `SWIFT_APPROACHABLE_CONCURRENCY`, so one target can opt out of one feature, except
InferIsolatedConformances in a `MainActor`-default target, which keeps it (previous section).

To read a target's values:

```sh
xcodebuild -project App.xcodeproj -target App -showBuildSettings \
  | grep -E 'SWIFT_(VERSION|DEFAULT_ACTOR_ISOLATION|APPROACHABLE_CONCURRENCY|UPCOMING_FEATURE_)'
```

Or search the project file inside `App.xcodeproj`: `project.pbxproj`, or the JSON `.xcproj` file that Xcode 27.2 and later
create by default ([format](https://developer.apple.com/documentation/xcode/updating-your-xcode-project-configuration-file-format)).
Finding no `.pbxproj` does not mean that the settings are missing. A value missing from a target falls back to the
project level and then to the spec default above.

## Swift package settings (tools 6.4)

A package with `// swift-tools-version: 6.0` or later builds its targets in the Swift 6 mode unless
`swiftLanguageModes:` (package) or `.swiftLanguageMode(_:)` (target) says otherwise: the compile command carries
`-swift-version 6` for every target. Older manifests spell them `swiftLanguageVersions:` and
`.swiftLanguageVersion(_:)`: deprecated names of the same settings, so `swiftLanguageVersions: [.v5]` in a tools 6.4
manifest still builds every target in the Swift 5 mode. When you edit such a manifest, rename them.

`SwiftSetting` offers, per target (`PackageDescription` interface): `.enableUpcomingFeature(_:)`,
`.enableExperimentalFeature(_:)`, `.defaultIsolation(_:)`, `.swiftLanguageMode(_:)`, `.treatWarning(_:as:)`,
`.treatAllWarnings(as:)`, `.strictMemorySafety()`. There is no dedicated Approachable Concurrency setting, but
`.enableUpcomingFeature("ApproachableConcurrency")` reaches `swiftc` as that flag and turns on both features. Nothing
is inherited between targets: a manifest that enables a feature on one target leaves the others (tests included)
without it.

To turn the features on, edit the user's manifest in place: add `swiftSettings` to each target that needs them, test
targets included, and change nothing else. Keep the `platforms`, products, targets and dependencies the user showed,
and add none they did not show. A package with no `platforms:` builds for older systems, where an `anyAppleOS 27.0`
API fails with "only available in macOS 27.0 or newer": when the code needs one and the manifest you were shown has no
`platforms:`, ask for the deployment targets instead of writing them.

```swift
let concurrency: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .treatWarning("ExplicitSendable", as: .warning), // audit public types (library targets)
]

// In the existing `targets:` list, each target gains the settings:
.target(name: "Kit", swiftSettings: concurrency),
.testTarget(name: "KitTests", dependencies: ["Kit"], swiftSettings: concurrency),
```

The two features by name are what `swift package migrate` writes and what `-print-supported-features` lists;
`.enableUpcomingFeature("ApproachableConcurrency")` in their place does the same. When you read a manifest, count
either spelling as both features on.

Leave `.defaultIsolation(MainActor.self)` off library targets: their API must be usable from any isolation, and SE-0466
gives that as the reason it is not a language default. It fits an executable target. On test targets it costs
parallelism ([testing.md](testing.md)).

## Flags in the compile command

A setting that exists in a file but never reaches `swiftc` changes nothing. Look at the compile command:

```sh
# Xcode project or package through xcodebuild
xcodebuild -scheme App build 2>&1 \
  | grep -oE 'enable-upcoming-feature [A-Za-z]+|default-isolation=[A-Za-z]+|-swift-version [0-9]+' | sort | uniq -c

# SwiftPM
swift build -v 2>&1 \
  | grep -oE 'enable-upcoming-feature [A-Za-z]+|default-isolation[= ][A-Za-z]+|-swift-version [0-9]+|Wwarning [A-Za-z]+' | sort | uniq -c
```

## Moving a target to the Swift 6 language mode

1. Turn the two upcoming features on in `MIGRATE` mode (Xcode setting value `MIGRATE`, or
   `-enable-upcoming-feature NonisolatedNonsendingByDefault:migrate`): the compiler then offers fix-its that keep
   today's behaviour; for NonisolatedNonsendingByDefault they add `@concurrent` to every existing nonisolated async
   function and closure (the toolchain's `nonisolated-nonsending-by-default` note). Apply them, then remove
   `@concurrent` from the functions that have no reason to leave the caller's actor. In a package, one command does
   both steps: `swift package migrate --to-feature NonisolatedNonsendingByDefault,InferIsolatedConformances`
   (add `--target A,B` to limit it) builds the package, applies the fix-its and adds both
   `.enableUpcomingFeature(…)` settings to each migrated target, test targets included. Review the manifest it
   rewrites and the `@concurrent` it adds, as above.
2. Set the language mode to 6, one target at a time, leaves of the dependency graph first.
3. Fix the errors with [diagnostics.md](diagnostics.md); each group links to its toolchain note.
4. Decide default isolation per target: `MainActor` for app and executable targets, `nonisolated` for libraries and
   tests.

The Swift project's migration guide: <https://www.swift.org/migration/>.

See also `diagnostics.md`, `isolation.md`, `testing.md` and the `testing-swift` skill.
