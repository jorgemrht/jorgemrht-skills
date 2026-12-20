# Dynamic Type and text size

Read this when text must scale: fonts, custom fonts, `@ScaledMetric`, layouts that change at large sizes, line
limits and line height, shrinking text, caps on growth and the Large Content Viewer.

## Enlargement per platform

- Give people at least 200 % text enlargement (140 % on watchOS) (HIG Accessibility,
  https://developer.apple.com/design/human-interface-guidelines/accessibility).
- macOS has no Dynamic Type (HIG Typography); the rest of this file is for iOS, iPadOS, tvOS, visionOS and
  watchOS.

## Fonts

| If the text … | Use … |
|---|---|
| Has a role in the hierarchy | A text style: `.font(.body)`, `.font(.headline)`, `.font(.caption)` |
| Uses a custom font | `.font(.custom("Brand-Bold", size: 28, relativeTo: .title))`, naming the style it grows like |
| Must not grow | `.font(.system(size: 24))` or `Font.custom(_:fixedSize:)`, with the Large Content Viewer |

- Text styles scale and follow Bold Text (HIG Typography › *Consider using the built-in text styles*,
  https://developer.apple.com/design/human-interface-guidelines/typography).
- `Font.custom(_:size:)` already scales, at the rate of the body style; add `relativeTo:` so text in another role
  grows like its style, for example a heading like `.title`. `.font(.system(size: 24))` and
  `Font.custom(_:fixedSize:)` do not scale; keep them for text that must not grow, and add the Large Content
  Viewer there (Apple's pages for
  [custom(_:size:)](https://developer.apple.com/documentation/swiftui/font/custom(_:size:)),
  `custom(_:size:relativeTo:)` and `custom(_:fixedSize:)`).
- Pass `Font.custom` the font's PostScript name (Font Book, Font Info), not the file name, and list the file
  under `UIAppFonts` in Info.plist (`ATSApplicationFontsPath`, a folder, on macOS). When SwiftUI cannot load the
  font it draws the default system font instead, with no error, so look at the text in a preview (Apple,
  [Applying custom fonts to text](https://developer.apple.com/documentation/swiftui/applying-custom-fonts-to-text)).
- SF Symbols in a `Label`, `Image(systemName:)` beside text, or with `.font(...)` scale with the text (HIG
  Typography › *Increase the size of meaningful interface icons as font size increases*).

## Sizes that follow text: `@ScaledMetric`

```swift
@ScaledMetric(relativeTo: .body) private var avatarSize = 40.0
@ScaledMetric(relativeTo: .body) private var rowSpacing = 8.0

Image(.avatar)
    .resizable()
    .frame(width: avatarSize, height: avatarSize)
```

- Use it for icons drawn as images, spacing, paddings and minimum heights that sit next to text
  (https://developer.apple.com/documentation/swiftui/scaledmetric).
- Name the text style it tracks, so it grows with the text it belongs to.

## Layout

- No fixed heights on anything that holds text: `.frame(height: 44)` on a row clips its text at large sizes. Use
  `minHeight` and let it grow. The Clipped text audit finds the cases you miss.
- Let text wrap: avoid `.lineLimit(1)` on content; when you must limit lines, make the full text reachable in a
  detail view (HIG Typography › *Keep text truncation to a minimum as font size increases*). Put no `lineLimit` on
  a detail view people open to read. A list preview may stop at a line or two
  ([Larger Text evaluation criteria](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/larger-text-evaluation-criteria)),
  but give it a line or two more at accessibility sizes, where fewer words fit per line and two lines no longer
  tell rows apart:

```swift
@Environment(\.dynamicTypeSize) private var dynamicTypeSize

Text(note.body)
    .lineLimit(dynamicTypeSize.isAccessibilitySize ? 4 : 2)   // a list preview; the detail view shows it all
```

- Set line spacing that grows with the text: `lineHeight(_:)` with `.multiple(factor:)`, `.leading(increase:)`
  or the `.tight`, `.normal` and `.loose` presets, which follow the font's point size. `.exact(points:)` is a fixed
  total that does not grow with the text
  ([AttributedString.LineHeight](https://developer.apple.com/documentation/foundation/attributedstring/lineheight));
  keep it off text that scales.
- Text that must show every line inside a container that limits its height (a note in a card):
  `.fixedSize(horizontal: false, vertical: true)` takes the width from the parent and the full wrapped height. Use
  it only where the container can grow: a fixed view can overflow its parent
  ([fixedSize(horizontal:vertical:)](https://developer.apple.com/documentation/swiftui/view/fixedsize(horizontal:vertical:))).
  Plain `.fixedSize()` keeps the text on one line past the edges.
- Wrap or stack rather than shrink with `minimumScaleFactor(_:)`: it draws text smaller than the size the person
  chose. Apple's [page](https://developer.apple.com/documentation/swiftui/view/minimumscalefactor(_:)) offers it
  for text that may shrink to fit, such as a one-line label; keep it to that, and above the HIG Typography minimum
  size (11 pt on iOS and iPadOS).
- Switch to a stacked layout at accessibility sizes, keeping the primary element on top (HIG Typography ›
  *Consider adjusting your layout at large font sizes* and *Maintain a consistent information hierarchy
  regardless of the current font size*):

```swift
@Environment(\.dynamicTypeSize) private var dynamicTypeSize

var body: some View {
    let layout = dynamicTypeSize.isAccessibilitySize
        ? AnyLayout(VStackLayout(alignment: .leading))
        : AnyLayout(HStackLayout())
    layout {
        Text(item.title).font(.headline)
        Text(item.date, style: .date).font(.subheadline)
    }
}
```

| If the layout depends on … | Use … |
|---|---|
| Text size | `AnyLayout`, which keeps the children's identity when the layout changes |
| Available width rather than text size | `ViewThatFits` |

- Put scrollable content in a `ScrollView` or `List`, so content that grows can still be reached.

## Limiting sizes

- `.dynamicTypeSize(...DynamicTypeSize.accessibility2)` caps growth for a view that truly cannot grow, such as a
  fixed bar. Cap only there, and give those items the Large Content Viewer.

## Large Content Viewer

- `.accessibilityShowsLargeContentViewer()` shows an enlarged item when people touch and hold it at large text
  sizes. Use it only where items must stay small, such as tab bar buttons, or views whose Dynamic Type you capped;
  never as a replacement for Dynamic Type
  (https://developer.apple.com/documentation/swiftui/view/accessibilityshowslargecontentviewer()).
- System bars already provide it.

## Previews, Simulator and audits for text size

- Previews: `.environment(\.dynamicTypeSize, .accessibility5)`, or the canvas Variants for Dynamic Type.
- Simulator: `xcrun simctl ui booted content_size accessibility-extra-extra-extra-large`; `increment` and
  `decrement` step through sizes.
- UI tests: the Dynamic Type and Clipped text audit types (iOS, watchOS, tvOS).
- By eye at the largest size: nothing truncated that matters, nothing overlaps, the primary element still first.
  Repeat it in the app's longest-word language, a right-to-left language, and a script with tall ascenders,
  descenders or diacritics, which layout constraints clip first (Larger Text evaluation criteria).

See also `visual-settings.md`, `platforms.md` and `testing.md`.
