# Localizing UI text

Read this only when the task is to localize, or the project already uses semantic keys or generated symbols.

## When the key convention applies
- Apple's `swiftui-specialist` (`localization.md`) already covers: String Catalogs and `tableName`,
  `bundle: #bundle`, string literals that localize themselves, `Text(verbatim:)`, `LocalizedStringResource` on
  non-view types, interpolation over concatenation, case transforms, format styles, `.leading`/`.trailing`,
  `@Environment(\.locale)`, `String(localized:)` and translator comments. This file adds a key convention and the
  gaps.
- **Known disagreement.** Inside Xcode's own agent, Xcode's `localization` and `translation` skills and its String
  Catalog tools (`StringCatalogWriteStrings`, `StringCatalogWriteTranslation`) apply, and they forbid editing an
  `.xcstrings` file by hand: when the session has those tools, add keys and translations through them, which also
  set the states. The JSON in this file is for sessions without them.
- Apple's workflow starts with string extraction, the literals Xcode pulls into the catalog when it builds, and
  then, optionally, generates symbols for manually managed keys; the two approaches can be used separately or mixed
  ([Using generated localizable symbols in your code](https://developer.apple.com/documentation/xcode/using-generated-localizable-symbols-in-your-code)).
  So:

| If … | Do … |
|---|---|
| you write or change a view, with no request to localize | keep the project's convention: if its views use literals, write literals, which are already localizable; do not create a catalog or turn a build setting on |
| the user asks to localize a screen, or the project already uses semantic keys or generated symbols | follow the convention below |

## Semantic keys (a convention, not Apple's rule)
Apple lets you pick any key convention. When a project localizes with manual keys, this one keeps copy and code
apart:

- **No user-facing literal in a localized view.** With `Text("Save changes")` the English text is the key; editing
  the copy changes the key and orphans every translation. A semantic key lets the copy change in the catalog alone,
  which is the point Apple's article on generated symbols makes.
- **Short keys by screen and element**: `settings.title`, `settings.notifications.toggle`,
  `settings.deleteAccount.confirm`. Reuse a key only when the meaning is the same, not just the words.
- **Keys are added to the catalog by hand** (`"extractionState": "manual"`), with the source-language value and the
  **comment in the catalog**. Apple allows the comment at the call site or in the catalog; with generated symbols
  the catalog is the one place, and the comment becomes the symbol's documentation.

## Generated symbols
With the build setting `STRING_CATALOG_GENERATE_SYMBOLS = YES` (Generate String Catalog Symbols; on in new projects,
older ones may need it), Xcode generates a `LocalizedStringResource` member for every manually managed key
([Using generated localizable symbols](https://developer.apple.com/documentation/xcode/using-generated-localizable-symbols-in-your-code)):

- A key without variables becomes a static property; one with format specifiers becomes a function whose parameters
  are the placeholders' names.
- In the default `Localizable` table the symbol starts with a dot (`.settingsTitle`); in another table it is
  prefixed by the table name (`.Discover.title`).
- A dotted key becomes camel case, `appUpdate.message` → `.appUpdateMessage`, and a named placeholder becomes a
  labelled parameter: the key `colors.freeCount` with the value `%(count)lld` becomes `.colorsFreeCount(count:)`.
- A typo is a compile error instead of an untranslated string at run time.
- SwiftUI accepts `LocalizedStringResource` wherever it takes text; outside SwiftUI, pass the symbol to
  `String(localized:)` or `AttributedString(localized:)`.

```swift
Form {
    Toggle(.settingsNotificationsToggle, isOn: $notificationsOn)
    Text(.settingsDevicesCount(count: devices.count))
    Label(.settingsAccount, systemImage: "person.crop.circle")
    Button(.settingsDeleteAccount, role: .destructive) { isConfirmingDelete = true }
}
.navigationTitle(.settingsTitle)
```

An entry in `Localizable.xcstrings` (JSON; the catalog editor writes the same). A translation you write gets the
state `machine_translated`, as Xcode marks its own agent's work, so people can find and review it; it builds and
ships like `translated`, which stays for text a person wrote or reviewed
([Localizing your app using agents](https://developer.apple.com/documentation/xcode/localizing-your-app-using-agents)).
A name that must not be translated (the product, a trademark) gets `"shouldTranslate" : false`:

```json
"settings.title" : {
  "comment" : "Title of the Settings screen, in the navigation bar.",
  "extractionState" : "manual",
  "localizations" : {
    "en" : { "stringUnit" : { "state" : "translated", "value" : "Settings" } },
    "es" : { "stringUnit" : { "state" : "machine_translated", "value" : "Ajustes" } }
  }
},
"Mailbox Pro" : {
  "comment" : "Product name.",
  "shouldTranslate" : false
}
```

## Plurals and variables
- Counts use the catalog's **Vary by Plural**, never `count == 1 ? … : …` in code: languages have between one and
  six plural forms. Each form is a `variations.plural` entry (`one`, `other`, and others where the language has
  them) for every language.
- Name each placeholder (`%(count)lld`, `%(name)@`) so the generated function has readable labels, and say in the
  comment what each one is: translators do not see the Swift code.
- Numbers, dates, measurements and lists inside the text are formatted before they are interpolated, with format
  styles (Apple's `localization.md`).
- **Wording that differs by device** ("Tap" on iPhone, "Click" on Mac) is one call site and one key with a device
  variation in the catalog (Vary by Device: `variations.device` with `iphone`, `mac`, … and `other`), not two
  literals behind `#if os(...)`: those make two keys to keep consistent, and each reaches the catalog only from its
  own platform's build ([Localizing and varying text with a string catalog](https://developer.apple.com/documentation/xcode/localizing-and-varying-text-with-a-string-catalog)).
- Interpolations that silently skip localization (`\(value, default:)`, a `Bool`, a modified `Image`) are in
  `text.md`.

```json
"photos.openHint" : {
  "comment" : "Hint under the photo grid: how to open a photo.",
  "extractionState" : "manual",
  "localizations" : {
    "en" : { "variations" : { "device" : {
      "mac" : { "stringUnit" : { "state" : "translated", "value" : "Click a photo to open it" } },
      "other" : { "stringUnit" : { "state" : "translated", "value" : "Tap a photo to open it" } }
    } } }
  }
}
```

## Libraries and packages
- A public API that shows text takes `LocalizedStringResource`: the value carries its key, table and bundle, so the
  caller's catalog resolves it at display time. A `String` parameter forces the caller to resolve it too early, in
  whatever locale is current then.
- A package's own strings live in its own catalog; its generated symbols already point at `Bundle.module`.

```swift
public struct Badge: View {
    private let title: LocalizedStringResource
    public init(_ title: LocalizedStringResource) { self.title = title }
    public var body: some View { Text(title) }
}
```

## Language lists
A list of languages or regions to pick from (a translation source, a content language) puts the person's own first:
order it from `Locale.preferredLocales` (26), not by parsing the strings of `Locale.preferredLanguages`, and match
with `Locale.Language.isEquivalent(to:)` or `hasCommonParent(with:)` so regional variants count.

```swift
func pickerOrder(_ available: [Locale]) -> [Locale] {
    let preferred = Locale.preferredLocales
    let matches = available.filter { candidate in
        preferred.contains { $0.language.isEquivalent(to: candidate.language) }
    }
    return matches + available.filter { !matches.contains($0) }
}
```

## Locale overrides
- `.environment(\.locale, …)` changes formatting and most `Text` below it, but not `.navigationTitle`: the title
  stays in the app's language.
- The documented route is to set the resource's own `locale` before resolving it
  ([LocalizedStringResource.locale](https://developer.apple.com/documentation/foundation/localizedstringresource/locale)).
- Prefer checking translations by running with the scheme's App Language, or the preview canvas's variants, over
  environment overrides.

```swift
@Environment(\.locale) private var locale

private var title: String {
    var resource = LocalizedStringResource.settingsTitle
    resource.locale = locale
    return String(localized: resource)
}
// .navigationTitle(title)
```

## Localizing a whole screen
Only when the user asked to localize (see "When the key convention applies").

1. **The catalog exists** (Xcode does not create it; creating it is part of what was asked) and the target language
   is in the project's localizations. Turn on Generate String Catalog Symbols if it is off. Read the project's
   translation guidance first, if any (a glossary, terms to keep, tone; often a `TRANSLATION.md` referenced from
   the project's agent instructions file, as Apple's article on localizing with agents suggests), and follow it.
2. **List every user-facing string** of the screen: titles, labels, buttons, placeholders, alerts, dialogs, empty
   states, accessibility labels and hints, and text built in models.
3. **Give each a semantic key** and add it to the catalog with the source value, the translation, a comment that
   says where it appears and what each placeholder is, and plural variations for counts.
4. **Replace the literals with the generated symbols**; types that carry text get `LocalizedStringResource`.
5. **Format values with format styles**, not string building.
6. **Build every destination** of the target: the compiler extracts strings only from the code it compiles, so a
   string behind `#if os(macOS)` reaches the catalog only from a Mac build. The symbols must compile, and no key may
   stay `new` or `needs_review` for the language; `machine_translated` counts as done.
7. **Check the layout in the language**, with long words and wrapping: no fixed frames, `ViewThatFits` where a row
   may not fit (Apple's `localization.md`); right-to-left too if the app ships one.

See also `layout.md` and Apple's `swiftui-specialist` (`localization.md`).
