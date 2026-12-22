---
name: interface-swiftui
description: "SwiftUI on Apple platforms 27+, beyond Apple's swiftui-specialist and swiftui-whats-new-27: Liquid Glass (glassEffect, GlassEffectContainer, glass buttons), toolbarMinimizationBehavior (not toolbarMinimizeBehavior), tabs, sheets, safeAreaBar, ConcentricRectangle, AnyShape, ShapeStyle, a Shape that 'crosses into main actor-isolated code', foldables (ArrangementView, reservedRegions), adaptive layout, platform gaps, off-switches for an if or .if around a view, localizing a screen. Use it whenever SwiftUI views are written, reviewed or refactored, even when the user only says screen, view or UI."
compatibility: Requires Xcode 27 or later, Swift 6.4 or later and the version 27 SDKs or later; covers iOS, iPadOS, macOS, watchOS, tvOS, visionOS and Mac Catalyst.
license: MIT
metadata:
  version: "1.1.0"
  author: Jorgemrht
---

# SwiftUI 27

This skill adds the SwiftUI rules that Apple's `swiftui-specialist` and `swiftui-whats-new-27` leave out, and fixes
one name the latter teaches; read it with them. **Baseline: Xcode 27 or later, Swift 6.4 or later, the version 27
SDKs or later, deployment target 27 on every platform** (iOS, iPadOS, macOS, watchOS, tvOS, visionOS, Mac
Catalyst). Nothing older is supported: give no advice, `#available` checks or fallbacks for systems before 27.
Apple's documentation and SDK win: on an SDK newer than 27.3, confirm an API in the SDK interface or Apple's
documentation ("Check a symbol" below) before relying on what this skill says about it: Apple renames and deprecates.

## Scope and the target's settings
- **Do what was asked.** Write the files the request names and nothing else: no String Catalog, extra file, build
  setting or feature nobody asked for. A screen that compiles on its own in the user's project is worth more than a
  richer one that needs setup; when something extra would help, offer it in the reply.
- **Read the target's settings**, because they decide what compiles: deployment target, `SWIFT_VERSION` and
  `SWIFT_DEFAULT_ACTOR_ISOLATION` (`xcodebuild -showBuildSettings -target <App> | grep -E
  'DEPLOYMENT_TARGET|SWIFT_VERSION|SWIFT_DEFAULT_ACTOR_ISOLATION'`). With no project to read, write for an app
  target from the Xcode 27 template moved to Swift 6: default isolation `MainActor`, Approachable Concurrency on.
- A deployment target below 27 is outside this skill: say so instead of adding `#available`.

## Sources of truth and Apple's skills
- When sources disagree, the higher one wins: (1) the SDK's `.swiftinterface` files and the compiler, since a
  symbol that type-checks for the target exists; (2) Apple's documentation pages and the Human Interface
  Guidelines; (3) Apple's skills `swiftui-specialist` and `swiftui-whats-new-27`; (4) this skill.
- When the topic is Apple's, Apple's skill has the rule and this skill only adds to it; look it up there when your
  code touches it, grepping the reference for the API name rather than reading it whole:

| If the code touches … | Use … |
|---|---|
| view structure (sections as `View` structs), data flow and `@Observable`, environment and `@Entry`, `ForEach` identity, `@Animatable`, the conditional-modifier rule and `AnyShapeStyle`, String Catalog basics, soft-deprecated APIs | `swiftui-specialist` |
| `@State` macro errors, `@ContentBuilder`, `reorderable()`, swipe actions outside `List`, `AsyncImage` caching, toolbar overflow and pinning, `alert`/`confirmationDialog(item:)` | `swiftui-whats-new-27` |

- Known disagreements today: `swiftui-whats-new-27` teaches `toolbarMinimizeBehavior`, which does not exist (see
  below), a `.topBarPinnedTrailing` item that never overflows (`references/system-chrome.md`), and a swipe
  example that forgets the open row (`references/scrolling.md`, "Swipe actions outside a list"); Xcode's own Liquid
  Glass and toolbar notes predate 27 (`references/liquid-glass.md`), and its `localization` and `translation` skills
  edit String Catalogs only through Xcode's tools (`references/localization.md`).
- **Check a symbol** you are not sure of before writing it. Grep both interfaces of the platform's SDK (glass,
  shapes and geometry live in SwiftUICore); the SDK names are `iphonesimulator`, `macosx`, `watchsimulator`,
  `appletvsimulator` and `xrsimulator`:
  ```sh
  grep -n 'func toolbarMinimizationBehavior' "$(xcrun --sdk iphonesimulator --show-sdk-path)"/System/Library/Frameworks/SwiftUI*.framework/Modules/*.swiftmodule/*.swiftinterface
  ```
  Or read the page as Markdown: `https://developer.apple.com/documentation/swiftui/<symbol>.md` (for example
  `.../view/toolbarminimizationbehavior(_:for:).md`). Without `.md` the page is an empty shell.
- **"Cannot find 'X' in scope" for a SwiftUI view usually means a missing second import**: `WebView` (WebKit),
  `Map` (MapKit) and others load only in a file importing both modules (`references/platforms.md`).

## Switching modifiers by state
- **Switch with the API, not with a branch.** The same view on both sides of an `if`, differing only in a
  modifier, is two views to SwiftUI: state inside the branch resets (child `@State`, a field's focus and editing,
  scroll position) and the change animates as a removal and an insertion. The `@State` of the view that holds the
  `if` survives. When someone says that text kept there is lost, do not blame the branch: it costs the field its focus
  and editing; the text goes only if the parent recreates the whole view (a new `id`, a branch higher up).
- **Say what the modifier means to people**: `opacity` only dims, so the control still edits and VoiceOver reads it as
  enabled; `disabled(_:)` stops editing and reads as dimmed.

| If the modifier … | Use … |
|---|---|
| has an overload that takes the switch | it: `isEnabled:`, `hidden(_:)`, `disabled(_:)` |
| has a neutral value | a ternary or the neutral value in one modifier: `opacity(isDimmed ? 0.5 : 1)`, `Glass.identity` |
| needs one of two shapes | `AnyShape` around each |

```swift
TextField(seat.label, text: $note)
    .disabled(isBooked)   // not `if isBooked { field.opacity(0.5) } else { field }`: one view keeps its focus
    .background(.fill, in: isCompact ? AnyShape(Circle()) : AnyShape(.rect(cornerRadius: 12)))
```

## System chrome and Liquid Glass (26)
- **Let the system draw its chrome.** Bars, tab bars, sidebars, sheets, menus and their glass adapt by themselves
  to each platform, Liquid Glass, Dynamic Type and accessibility settings. A custom background, blur, scrim or fixed
  height on them hides that work and goes stale with the next release.
- **Glass belongs to controls and navigation, not content.** The HIG keeps Liquid Glass in the layer that floats
  above content; rows, cards and glass on glass blur the hierarchy. Use the glass button styles.
- **Give every toolbar action a title and a symbol.** The bar shows the symbol; the overflow menu, VoiceOver, the Mac's
  customization sheet and narrow bars use the title. Place items semantically, put `.toolbar` on the view inside the
  stack, group related items with a `ToolbarSpacer(.fixed)` between groups, and keep text items apart (`references/system-chrome.md`).
- **Let the system place search.** `.searchable` goes on the `NavigationStack` or the split view; a tab app gets one
  `Tab(role: .search)` with it on the stack inside. No hand-built search bar (`references/search.md`).
- **Close keeps the person's work.** `ButtonRole.close` promises that nothing is lost; a sheet that holds unsaved
  edits saves them, or offers Cancel and Done, and asks before discarding (HIG Sheets). `dismissalConfirmationDialog`
  does not fire on a sheet (`references/system-chrome.md`).

## Minimizing bars on scroll (27)
- Write `toolbarMinimizationBehavior(_:for:)` with `ToolbarMinimizationBehavior`; its companions are
  `toolbarMinimizationSafeAreaAdjustment(_:for:)` and `toolbarMinimizationRestoration(_:for:)`. The
  `toolbarMinimizeBehavior(_:for:)` and `ToolbarMinimizeBehavior` that `swiftui-whats-new-27` teaches do not exist,
  and Apple's page for that name returns 404.
- The tab bar keeps its own, older `tabBarMinimizeBehavior(_:)`. `.onScrollDown` exists only on iOS, iPadOS and Mac
  Catalyst, so shared code wraps the modifier:

```swift
ScrollView { TripTimeline() }
    .navigationTitle("Trips")
    #if os(iOS)   // iPhone, iPad and Mac Catalyst
    .toolbarMinimizationBehavior(.onScrollDown, for: .navigationBar)
    #endif
```

## Layout and platforms
- **Work with the layout.** Omit `spacing` and `padding` values to get the platform's own; use the safe-area
  modifiers instead of measuring insets; switch stack axis with `AnyLayout`; reach for `GeometryReader` last.
- **Know the destinations.** Many chrome APIs exist on some platforms only (glass is not on visionOS). Before using
  one in shared code, look it up in `references/platforms.md` or type-check it for each destination.
- **Decide platform differences at compile time.** An API missing on a platform goes behind `#if os(...)` (or
  `#if targetEnvironment(macCatalyst)`); size and layout decisions read the environment, not the platform.
- **Start with a plain stack.** Put a `VStack` in a `ScrollView` first and go lazy when profiling shows a gain; in a
  lazy stack decide by the rows that are visible, not by offset thresholds (`references/scrolling.md`).

## Custom shapes and off-main closures (Swift 6.4)
- **Hand values, not state, to closures SwiftUI runs off the main actor.** The `onGeometryChange` transform,
  `visualEffect`, `Layout` and `Shape.path` are `@Sendable` or `nonisolated`: capture the values they need. Design
  tokens they read are a `nonisolated enum` of `static let` (`references/shapes-and-styles.md`).
- **Write `nonisolated struct` for a custom `Shape`.** `Shape` is a `nonisolated`, `Sendable` protocol, so under
  default isolation `MainActor` (every app target from the Xcode 26 and 27 templates) `struct Wedge: Shape` fails
  with "conformance of 'Wedge' to protocol 'Shape' crosses into main actor-isolated code".
- **Your own value and ID types handed to SwiftUI are `nonisolated` too** when the API requires `Sendable`:
  geometry values, scroll, reorder and drag IDs, `Transferable` types (the table is in `references/layout.md`).

## Text, localization, data flow and previews
- **Localize the way the project already does.** A string literal in a SwiftUI view is already localizable: Xcode
  extracts it into the String Catalog. Use semantic keys and symbols only when the user asks to localize or the
  project already uses them; then follow `references/localization.md`. Use `LocalizedStringResource` wherever text
  crosses a type boundary.
- **Use the current API.** `Text + Text` is deprecated (26) and so is `PreviewProvider` (27.0); interpolate and
  write `#Preview`. A bordered text field is `.textFieldStyle(.bordered)` with `textInputBorderShape(_:)`;
  `.roundedBorder` is soft-deprecated (27).
- **A `@State` model is built once only from its declaration**: `@State private var model = Model()`. A model
  assigned in `init` from a parent value is rebuilt on every parent update and only the first is kept; create it
  in `.task(id: input)` as an optional, or keep its `init` trivial (`references/modern-api.md`).

## Before you finish
- [ ] Only the files the request names were written.
- [ ] No `if`/`else` or `.if` that only toggles a modifier; an off-switch, ternary or neutral value instead.
- [ ] No `#available` and no fallback for systems before 27; platform gaps behind `#if os(...)`.
- [ ] Every API used compiles for every destination of the target (watch `toolbarMinimizationBehavior`).
- [ ] No custom background, blur or scrim on bars, tab bars or sheets; no glass on rows, cards or on glass.
- [ ] Glass shapes that sit together share one `GlassEffectContainer`; at most one prominent button per view.
- [ ] Toolbar items have title and symbol, a semantic placement, and `.toolbar` sits on the content view;
  `.searchable` sits on the stack or split view, never in a hand-built bar.
- [ ] Literal spacing and padding only from a central design scale; no fixed frames around text.
- [ ] Text follows the project's localization convention; no catalog, keys or symbols the task did not ask for.
- [ ] `navigationDestination` sits outside lazy containers, once per data type per stack.
- [ ] Custom `Shape` types, the token enums they read, and value or ID types passed to geometry, scroll, reorder
  and drag APIs, are `nonisolated`; Close never drops unsaved edits silently.
- [ ] **Compiled.** Build the project when there is one. Otherwise type-check the files for each destination with
  the target's settings ("Scope and the target's settings"), for example:

  ```sh
  xcrun --sdk iphonesimulator swiftc -emit-sil -wmo -o /dev/null -parse-as-library -target arm64-apple-ios27.0-simulator \
    -swift-version 6 -default-isolation MainActor -enable-upcoming-feature NonisolatedNonsendingByDefault \
    -enable-upcoming-feature InferIsolatedConformances SettingsView.swift
  ```

  Mac: `--sdk macosx -target arm64-apple-macos27.0`. `-emit-sil` also reports the data-race errors that `-typecheck`
  misses, and `-wmo` lets it take several files; flags for a test target are in `references/platforms.md`. In the
  reply, say which destinations and settings you checked and what you did not run.
- [ ] **Every symbol grounded, nothing invented.** Every type, API and setting you wrote exists in the SDK or Apple's
  documentation ("Check a symbol"). In a file the user showed only in part (a view, a manifest), keep what they
  showed and change only what the task needs. Ask for a value you cannot know, or leave a clearly named
  placeholder; never add what they did not show (platforms, products, deployment targets).

## References
Read only the one that matches the API or task in front of you; a typical view needs one or none, and each is self-contained.

- [references/off-switches.md](references/off-switches.md): Use when a modifier, effect, item or gesture turns on and off with state, or when reviewing an `if`/`.if` around a view. Covers the catalog of switches and neutral values, and an `if` in a toolbar item that leaves an empty capsule.
- [references/liquid-glass.md](references/liquid-glass.md): Use when writing `glassEffect`, `GlassEffectContainer`, morphing or glass buttons, or deciding where glass may go. Covers the glass APIs that do not exist and glass on visionOS.
- [references/system-chrome.md](references/system-chrome.md): Use when writing toolbars, titles, tab views, sheets, `safeAreaBar`, scroll edges, background extension or bars minimized on scroll. Covers toolbar groups and priority, an adapting sheet over `fullScreenCover` and Close with unsaved edits.
- [references/search.md](references/search.md): Use when a screen searches. Covers the search tab and a debounced, cancellation-safe query with `.task(id:)` (no `try?` on the sleep).
- [references/menus-and-commands.md](references/menus-and-commands.md): Use when writing a `Menu`, a context menu, menu bar commands or keyboard shortcuts. Covers menu icons hidden by default in 27 and commands that act on the front window through `@FocusedValue`.
- [references/platforms.md](references/platforms.md): Use when an API is missing on some destination, or for keyboard focus and keys on a custom view, visionOS depth and hover, or tvOS lockups. Covers which platform has what and the second import of `WebView` or `Map`.
- [references/mac.md](references/mac.md): Use when a Mac or visionOS app declares, opens, sizes or styles windows, or adds Settings, a menu bar extra or SwiftUI to an AppKit app. Covers `UtilityWindow` for palettes and a window minimum set on the columns, not on `NSWindow`.
- [references/shapes-and-styles.md](references/shapes-and-styles.md): Use when writing `ConcentricRectangle`, `containerShape`, `AnyShape`, a custom `ShapeStyle`, an asset catalog `Color` or design tokens. Covers concentric corners that resolve to radius zero and `nonisolated` token enums.
- [references/layout.md](references/layout.md): Use when the code sets spacing, sizes, alignment or safe areas, adapts to size, reads geometry or translates a design file. Covers `!= .compact` counting `nil` as regular and the `nonisolated` value and ID types geometry and scroll APIs need.
- [references/scrolling.md](references/scrolling.md): Use when the code reads or sets a scroll position, reacts to visible rows, pages, loads more, or picks a stack or lazy stack. Covers `ScrollPosition` with `scrollTargetLayout` and load-more that fires again.
- [references/graphics-effects.md](references/graphics-effects.md): Use when writing a shader effect, `geometryGroup`, `compositingGroup`, `drawingGroup`, `Canvas`, many moving elements or a 3D rotation shared with visionOS. Covers elapsed time for shaders and shaders missing on watchOS.
- [references/foldables.md](references/foldables.md): Use when laying out for iPhone Duo: a fold or hinge, a two-pane arrangement, reserved regions or container margins. Covers one layout per width class, `.split.axes` hiding the secondary, a zero-wide inactive fold and 27.1 APIs at a 27.0 target.
- [references/vertical-bar.md](references/vertical-bar.md): Use when toolbar or tab bar items may sit in iPhone Duo's vertical bar, or a screen turns it off. Covers a bar on the leading edge, an item that jumps between bars, a custom item that needs a narrow form and a pane's actions kept with it.
- [references/navigation.md](references/navigation.md): Use when writing `NavigationStack` per tab, destinations, sheets from an enum, dismissing, dialogs, error alerts, zoom or cross-fade transitions. Covers `navigationDestination` in a lazy container, `onDismiss` on a replaced sheet and lost drafts.
- [references/drag-and-drop.md](references/drag-and-drop.md): Use when several items or a selection are dragged out of a container, a drop is refused, a reorder is applied, or a `Transferable` type fails to compile. Covers Drag Containers (27) and the `apply(difference:)` that does not exist.
- [references/text.md](references/text.md): Use when writing text fields, selectable text, sentences or links in `Text`, line height, self-updating time, SF Symbol animation or a rich text editor. Covers `.bordered` text fields and interpolations that silently skip localization.
- [references/localization.md](references/localization.md): Use only when the task is to localize, or the project already uses semantic keys. Covers keys, generated symbols, plurals and locale overrides: only what `swiftui-specialist` and Xcode's localization skills do not say.
- [references/modern-api.md](references/modern-api.md): Use when reviewing or modernizing code, when a view owns a model or runs async work, or wraps UIKit or AppKit. Covers deprecations Apple's lists lack, when a `@State` model is built and who sizes a represented view.

See also `accessibility-swiftui` (labels, hints, traits, hit targets, Dynamic Type, Reduce Transparency and Motion),
`concurrency-swift` (actor isolation, `Sendable`, tasks), `testing-swift` (tests for views and models) and Apple's
`swiftui-specialist`, `swiftui-whats-new-27`, `app-resizability` (screen, orientation, scenes, multiple windows, iPhone
Duo; its SwiftUI 27.1 layout APIs are in `references/foldables.md`), `building-document-based-swiftui-applications`
(`DocumentGroup` apps), `macos-touch-gestures` (touch on a Mac: gesture recognizers, hover, long press),
`device-interaction` (check on the simulator) and `xctrace` (profiling, hangs).
