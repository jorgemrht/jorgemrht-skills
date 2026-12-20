# Interface SwiftUI

![Interface SwiftUI](images/interface-swiftui.jpg)

`interface-swiftui`, part of [Apple Development](README.md).

```bash
npx skills add jorgemrht/jorgemrht-skills --skill interface-swiftui
```

## What it does

It adds the SwiftUI rules that Apple's `swiftui-specialist` and `swiftui-whats-new-27` leave out, and corrects the
one API name the latter gets wrong. Before writing a view it reads the target's settings; it writes only the files
the request names, puts platform differences behind `#if os(...)`, and type-checks the view for each destination
before answering.

## When it loads

Whenever a SwiftUI view is written, reviewed or refactored, even when you only say screen, view or UI. To call it
by name: `$interface-swiftui` in Codex, `/apple-development:interface-swiftui` in Claude Code.

| You ask for … | The skill makes sure … |
|---|---|
| A screen whose toolbar hides on scroll | it writes `toolbarMinimizationBehavior(_:for:)`, the name in the SDK, behind `#if os(iOS)` in shared code |
| A bar of glass buttons | glass stays on controls, shapes that sit together share one `GlassEffectContainer`, and the view has at most one prominent button |
| A field or row that dims or locks with state | the modifier switches through its own API (`disabled(_:)`, `opacity(isDimmed ? 0.5 : 1)`, `AnyShape`), not an `if` that resets focus and state |
| A custom `Shape` in an app target | it is a `nonisolated struct`, so it compiles under the template's `MainActor` default isolation |
| A sheet with a Close button | Close never drops unsaved edits silently |
| A two-pane layout for iPhone Duo | it uses the SwiftUI 27.1 foldable APIs (`ArrangementView`, reserved regions) |
| A screen in Spanish | it follows the project's localization convention and adds no catalog, keys or symbols nobody asked for |

## Key ideas

**Switch with the API, not with a branch.** The same view on both sides of an `if`, differing only in a modifier,
is two views to SwiftUI: state inside resets and the change animates as a removal and an insertion. The skill uses
the modifier's own switch, a neutral value or `AnyShape` instead.

**Let the system draw its chrome.** Bars, tab bars, sheets and menus adapt to each platform, Liquid Glass, Dynamic
Type and accessibility settings by themselves. A custom background, blur or fixed height on them hides that work.
Glass belongs to controls and navigation, not to rows or cards.

**Know the destinations.** Many chrome APIs exist on some platforms only: glass is not on visionOS; top-bar
placements, minimizing on scroll and the bottom accessory are not on macOS. The skill checks each API against every
platform the target ships on.

## What it covers

The skill reads only the reference that matches the task; a typical view needs one or none.

| Reference | Read when |
|---|---|
| [off-switches](../../plugins/apple-development/skills/interface-swiftui/references/off-switches.md) | A modifier, effect, item or gesture turns on and off with state |
| [liquid-glass](../../plugins/apple-development/skills/interface-swiftui/references/liquid-glass.md) | Writing `glassEffect`, `GlassEffectContainer`, morphing or glass buttons |
| [system-chrome](../../plugins/apple-development/skills/interface-swiftui/references/system-chrome.md) | Toolbars, minimizing bars, tab views, sheets, `safeAreaBar`, scroll edge effects |
| [platforms](../../plugins/apple-development/skills/interface-swiftui/references/platforms.md) | An API some destination of the target lacks; Mac Catalyst |
| [mac](../../plugins/apple-development/skills/interface-swiftui/references/mac.md) | Mac and visionOS windows: opening, sizing, utility windows, Settings, menu bar extras, SwiftUI in an AppKit app |
| [shapes-and-styles](../../plugins/apple-development/skills/interface-swiftui/references/shapes-and-styles.md) | `ConcentricRectangle`, `AnyShape`, custom `ShapeStyle`, design tokens |
| [layout](../../plugins/apple-development/skills/interface-swiftui/references/layout.md) | Spacing, sizes, alignment guides, safe areas and content margins, adaptive layout, custom containers |
| [scrolling](../../plugins/apple-development/skills/interface-swiftui/references/scrolling.md) | Scroll position, visible rows, paging, carousels, load more, stack or lazy stack |
| [graphics-effects](../../plugins/apple-development/skills/interface-swiftui/references/graphics-effects.md) | Shaders, `geometryGroup`, `compositingGroup`, `drawingGroup`, `Canvas`, 3D rotation |
| [foldables](../../plugins/apple-development/skills/interface-swiftui/references/foldables.md) | iPhone Duo layout: one layout per width, poses, ArrangementView, reserved regions, the fold's direction, container margins, the hinge |
| [vertical-bar](../../plugins/apple-development/skills/interface-swiftui/references/vertical-bar.md) | iPhone Duo's vertical bar: which toolbar items move there, its side, visibility priority, two-state items |
| [search](../../plugins/apple-development/skills/interface-swiftui/references/search.md) | Where `.searchable` goes, the search tab, search in a bottom bar, debounced search |
| [menus-and-commands](../../plugins/apple-development/skills/interface-swiftui/references/menus-and-commands.md) | Menus, context menus on selectable lists, menu bar commands, keyboard shortcuts |
| [text](../../plugins/apple-development/skills/interface-swiftui/references/text.md) | Text fields, selectable text, links, line height, self-updating time, SF Symbol animation, rich text editing |
| [navigation](../../plugins/apple-development/skills/interface-swiftui/references/navigation.md) | `NavigationStack`, destinations, sheets, dialogs, error alerts, transitions |
| [drag-and-drop](../../plugins/apple-development/skills/interface-swiftui/references/drag-and-drop.md) | Dragging several items out of a list, stack or grid; applying a reorder |
| [localization](../../plugins/apple-development/skills/interface-swiftui/references/localization.md) | Localizing a screen, or a project that already uses semantic keys |
| [modern-api](../../plugins/apple-development/skills/interface-swiftui/references/modern-api.md) | Reviewing or modernizing code: deprecations, previews, `@Observable` and `@State` details |

## With Apple's skills

Apple's skill has the rule when the topic is Apple's; this skill only adds to it.

| If the code touches … | Apple's skill |
|---|---|
| View structure, data flow and `@Observable`, environment and `@Entry`, `ForEach` identity, `@Animatable`, String Catalog basics, soft-deprecated APIs | `swiftui-specialist` |
| `@State` macro errors, `@ContentBuilder`, `reorderable()`, swipe actions outside `List`, `AsyncImage` caching, toolbar overflow and pinning | `swiftui-whats-new-27` |
| Windows, scenes, resizing and iPhone Duo beyond the SwiftUI layout APIs | `app-resizability` |
| `DocumentGroup` apps | `building-document-based-swiftui-applications` |

## Common questions

**Apple's `swiftui-whats-new-27` writes `toolbarMinimizeBehavior`. Why does this skill not?**
That name is not in the SDK, and Apple's documentation page for it does not exist. The SDK has
`toolbarMinimizationBehavior(_:for:)` with `ToolbarMinimizationBehavior`. If Apple's skill and SDK change, follow
Apple.

**Does it write code for iOS 26 or earlier?**
No. It writes for a deployment target of 27 with no `#available` checks; for an older target it says the target is
out of its scope.

**Does it make views accessible too?**
That is [Accessibility SwiftUI](accessibility-swiftui.md), which loads with it whenever a view is written.

**Why does it compile the view?**
A modifier that exists on iOS but not on macOS, or a closure SwiftUI runs off the main actor, only shows up when
the code is compiled for each destination. The skill says in its answer which destinations and settings it checked.
