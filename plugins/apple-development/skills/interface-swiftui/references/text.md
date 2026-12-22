# Text, text input and symbols

Read this when writing text fields, selectable text, sentences built in `Text`, links inside text, line height, time
that updates itself, SF Symbol animation or a rich text editor. Localization keys and catalogs are in
`localization.md`; Apple's `swiftui-specialist` (`localization.md`) covers interpolation over concatenation and
format styles.

## Text fields
- **A bordered field is `.textFieldStyle(.bordered)`** with `.textInputBorderShape(.roundedRectangle)` or
  `.capsule` (27, every platform). `.roundedBorder` and `.squareBorder` are soft-deprecated with the 27 SDKs and
  missing from Apple's soft-deprecation list
  ([iOS & iPadOS 27 release notes](https://developer.apple.com/documentation/ios-ipados-release-notes/ios-ipados-27-release-notes)).
  Write the new style in new code; in unrelated work, point the old one out instead of rewriting it, as Apple's
  rule for soft deprecations says.
- **Edit numbers, money and percentages with `TextField(_:value:format:)`**, not by parsing a `String` yourself. Know
  its limit: text the format cannot parse leaves the binding unchanged, and when editing ends the field shows the
  last valid value again, with no message
  ([page](https://developer.apple.com/documentation/swiftui/textfield/init(_:value:format:prompt:)-3fh51)). When
  people must learn why input was refused (a range, a required field), bind a `String`, validate it and show why.
- `TextField(_:text:axis: .vertical)` grows to several lines.

```swift
TextField("Name", text: $name)
    .textFieldStyle(.bordered)
    .textInputBorderShape(.capsule)
TextField("VAT", value: $rate, format: .percent.precision(.fractionLength(0...2)))
```

## Selectable text
- **`.textSelection(.enabled)`** on a `Text` or a container lets people copy text such as an error message or a
  serial number. With the iOS 27 SDK it uses the system selection interaction: touch and hold brings up the handles,
  so a range can be selected as on macOS
  ([page](https://developer.apple.com/documentation/swiftui/view/textselection(_:))). Not on watchOS or tvOS.
- That interaction brings gestures of its own. A custom gesture on selectable text that must win (a double tap that
  likes, a tap that expands) goes in `.highPriorityGesture(…)`, or that text stays unselectable (iOS & iPadOS 27
  release notes).

## Sentences in `Text`
A string literal in `Text` is a `LocalizedStringKey`, and only some values interpolate into it as localizable
pieces. Three ways to break that without an error:

- **A styled symbol inside a sentence**: wrap the image in `Text` and style that `Text`,
  `\(Text(Image(systemName: "star.fill")).foregroundStyle(.yellow))`. A modifier on the `Image` returns a view, and
  interpolating a view inserts its debug description; the compiler only warns that this interpolation is deprecated.
- **A `Bool`, or any type the key has no interpolation for**, inserts an unlocalized debug description ("true"); the
  27 SDK deprecates that catch-all interpolation. Choose between two complete literals instead:
  `Text(isOnline ? "Status: online" : "Status: offline")`.
- **`\(value, default: "…")`** (Swift 6.2) has no `LocalizedStringKey` overload, so the compiler silently builds a
  plain `String` and picks `Text`'s `StringProtocol` initializer: the text is shown verbatim, never looked up and never
  extracted, with no warning. Unwrap before the literal: `\(owner ?? String(localized: "someone"))`.

```swift
Text("Tap \(Text(Image(systemName: "star.fill")).foregroundStyle(.yellow)) to save a place.")
Text(isOnline ? "Status: online" : "Status: offline")
Text("Shared by \(owner ?? String(localized: "someone"))")
```

## Links inside text
- **Route in-app links with `OpenURLAction`.** Give the link an app-specific URL and install a custom action in the
  environment of the text: it handles `Link`, Markdown links in a `Text` literal and links in an `AttributedString`
  ([OpenURLAction](https://developer.apple.com/documentation/swiftui/openurlaction)). Map known URLs to a closed type
  and return `.handled`, `.systemAction` for `https`, and `.discarded` for anything else, because Markdown from a
  server is untrusted input. A tapped link goes through `openURL`, not `onOpenURL`, which receives URLs from outside
  the app.
- **Markdown in a `String` variable is shown as typed**: `Text(_:)` with a `String` neither localizes nor parses it.
  Build an `AttributedString(markdown:options:)` with `.inlineOnlyPreservingWhitespace` and pass that.

```swift
VStack {
    Text("Backup failed. [Try again](myapp-help://retry) or [free up space](myapp-help://storage).")
    Text((try? AttributedString(markdown: serverMessage,
                                options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
         ?? AttributedString(serverMessage))
}
.environment(\.openURL, OpenURLAction { url in
    if let action = HelpAction(url) { perform(action); return .handled }
    return url.scheme == "https" ? .systemAction : .discarded
})
```

## Line height, units and time
- **Line height follows the text size** with `lineHeight(_:)` (26) and a value based on the point size:
  `.multiple(factor:)`, `.leading(increase:)`, or `.tight`, `.normal`, `.loose`. `.exact(points:)` is a fixed total
  ([AttributedString.LineHeight](https://developer.apple.com/documentation/foundation/attributedstring/lineheight)),
  so keep it off text that scales with Dynamic Type; `.variable` uses the font's own metrics.
- **A unit in its own font** (a large value, a small "km"): format with the style's `attributed` variant and change
  the font only where the `measurement` attribute is `.unit`. The formatter decides the order of value and unit and
  the space between them for each locale, so never split the formatted string yourself.
- **Time that passes updates itself.** A countdown, elapsed time or "updated 5 min ago" is
  `Text(.currentDate, format: .timer(countingDownIn:))`, `.stopwatch(startingAt:)`, `.reference(to:)` (also inside
  an interpolation), `Text(timerInterval:countsDown:)` or `ProgressView(timerInterval:)`. They stay live in apps,
  widgets, Live Activities and complications ([TimeDataSource](https://developer.apple.com/documentation/swiftui/timedatasource)).
  No `Timer` writing "now" into `@State` and no `TimelineView` around a label: both rerun `body` on every tick.

```swift
Text(article.body)
    .lineHeight(.multiple(factor: 1.4))   // grows with the text size

extension Text {
    init<U: Dimension>(_ value: Measurement<U>, format: Measurement<U>.FormatStyle, unitFont: Font) {
        var string = format.attributed.format(value)
        string = string.transformingAttributes(\.measurement, \.font) { measurement, font in
            if measurement.value == .unit { font.value = unitFont }
        }
        self.init(string)
    }
}
// Text(run.distance, format: .measurement(width: .abbreviated), unitFont: .caption).font(.headline)

VStack(alignment: .leading) {
    Text(.currentDate, format: .timer(countingDownIn: Date.now..<boarding))
        .monospacedDigit()
    Text("Updated \(.currentDate, format: .reference(to: lastSync))")
    ProgressView(timerInterval: opened...boarding)
}
```

## SF Symbols
- **Swap two symbols with a transition**: `.contentTransition(.symbolEffect(.replace))` on the `Image`, `Label` or
  `Button`, and change the name with state. `.symbolEffect(.replace)` does not compile: that modifier takes only
  indefinite and discrete effects such as `.pulse` and `.bounce`.
- **A number that rolls**: `.contentTransition(.numericText(value:))` on the `Text`, with the change animated
  (`withAnimation` or `.animation(_:value:)`); without an animation in the transaction the digits change at once
  ([ContentTransition](https://developer.apple.com/documentation/swiftui/contenttransition)). The symbol replace
  above animates even when the change is not.
- **Draw a symbol in or out** along its strokes (26): `.symbolEffect(.drawOff, isActive:)` on a symbol that stays,
  `.transition(.symbolEffect(.drawOn))` on one that is inserted; `.individually` plays one part after another.
- **Show progress along the symbol's path** (download, temperature): `Image(systemName:variableValue:)` with
  `.symbolVariableValueMode(.draw)`; `.color` is the older opacity style. `.symbolColorRenderingMode(.gradient)`
  fills a single colour as a gradient.
- Effects under Reduce Motion are in `accessibility-swiftui`.

```swift
Button("Favorite", systemImage: isFavorite ? "star.fill" : "star") { isFavorite.toggle() }
    .contentTransition(.symbolEffect(.replace))

Image(systemName: "thermometer.high", variableValue: progress)
    .symbolVariableValueMode(.draw)
    .symbolColorRenderingMode(.gradient)
```

## Rich text editing
- **A styled editor is `TextEditor(text:selection:)`** bound to an `AttributedString` and an
  `AttributedTextSelection` (26; iOS, iPadOS, Mac Catalyst, macOS and visionOS). It brings the system's formatting
  controls (`textInputFormattingControlVisibility(_:for:)` hides them), and runs with no font or colour take the
  environment's, as in `Text` ([init(text:selection:)](https://developer.apple.com/documentation/swiftui/texteditor/init(text:selection:)-11r0a)).
- **Read the selection with `text[selection]`.** One visual selection can be several ranges in the storage
  ([AttributedTextSelection](https://developer.apple.com/documentation/swiftui/attributedtextselection)), so a single
  `Range` built from it is wrong.
- **Change the text through the selection-aware calls**: `transformAttributes(in: &selection)` to format,
  `replaceSelection(&selection, withCharacters:)` to insert, `transform(updating: &selection) { … }` for anything
  else. The selection must be updated whenever the text changes, or the editor moves it to the end of the text.
  To change many ranges, build one `RangeSet` and assign through it inside `transform(updating:)`.
- **An old index or range does not survive a change to the characters.** It reads the wrong text without an error, or
  stops the app when it is past the end. Search again, or carry the range through `transform(updating:)`; attribute
  changes keep it valid.
- **Limit what the editor may format** with an `AttributedTextFormattingDefinition`: its `Scope` lists the allowed
  attributes, and `ValueConstraint(for:values:default:)` or your own `AttributedTextValueConstraint` limits their
  values. Other attributes are ignored, and the system hides the formatting controls that do not fit
  ([AttributedTextFormattingDefinition](https://developer.apple.com/documentation/swiftui/attributedtextformattingdefinition)).
  Unlike a custom `Shape`, these types compile without `nonisolated` under default isolation `MainActor`.
- A custom attribute key can stop typing from extending it (`inheritedByAddedText = false`), disappear when its
  text is edited (`invalidationConditions = [.textChanged]`) or cover whole paragraphs (`runBoundaries =
  .paragraph`).

```swift
struct NoteEditor: View {
    @Binding var text: AttributedString
    @State private var selection = AttributedTextSelection()

    var body: some View {
        TextEditor(text: $text, selection: $selection)
            .attributedTextFormattingDefinition(NoteFormatting())
            .toolbar {
                Button("Underline", systemImage: "underline") {
                    text.transformAttributes(in: &selection) { $0.underlineStyle = .single }
                }
                Button("Insert Date", systemImage: "calendar") {
                    text.replaceSelection(&selection,
                                          withCharacters: Date.now.formatted(date: .abbreviated, time: .omitted))
                }
            }
    }
}

/// Notes allow colour and a single solid underline; other attributes are ignored.
struct NoteFormatting: AttributedTextFormattingDefinition {
    struct Scope: AttributeScope {
        let foregroundColor: AttributeScopes.SwiftUIAttributes.ForegroundColorAttribute
        let underlineStyle: AttributeScopes.SwiftUIAttributes.UnderlineStyleAttribute
    }

    var body: some AttributedTextFormattingDefinition<Scope> {
        ValueConstraint(for: \.underlineStyle, values: [nil, .single], default: .single)
    }
}
```

See also `localization.md`, `modern-api.md`, `accessibility-swiftui` (Dynamic Type, Reduce Motion) and Apple's
`swiftui-specialist` (`localization.md`).
