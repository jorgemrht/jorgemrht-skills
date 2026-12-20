# Liquid Glass

Read this when using `glassEffect`, `GlassEffectContainer`, morphing or glass buttons, or when deciding where glass
may go.

## Where glass goes
The HIG ([Materials](https://developer.apple.com/design/human-interface-guidelines/materials)) makes Liquid Glass
the layer of controls and navigation that floats over content. From that:

- **Leave system components alone.** Toolbars, tab bars, sidebars, sheets, menus and standard controls take glass
  by themselves. Adding `glassEffect` or a background to them doubles the effect or hides it.
- **Keep glass out of the content layer.** List rows, cards, cells and text blocks use standard materials
  (`.regularMaterial` and friends) or plain backgrounds. Glass there flattens the hierarchy the material exists to
  create, and glass on glass loses legibility.
- **Use it sparingly on custom controls.** A floating action, a custom control strip, a media overlay: yes. Every
  container on screen: no.
- **Reserve `.clear` for controls over photos, video or other rich media**, with a dimming layer beneath when the
  media is bright. Apple's [Glass.clear](https://developer.apple.com/documentation/swiftui/glass/clear) page shows
  a black layer under the glass; the HIG suggests about 35 % opacity for bright content, and no layer when the media
  is dark enough or AVKit's standard playback controls bring their own.
- **`.regular` for anything that carries much text** (a custom panel like an alert, a sidebar or a popover) or sits
  over content that could hurt legibility.
- **Vibrant, semantic styles on glass**: `.primary`, `.secondary`, `.tint` for text and symbols, not fixed colours
  such as `.white`. The HIG asks for vibrant colours on top of materials because the system keeps them legible in
  every context, which a fixed colour does not promise.
- **There is no opting out with this baseline.** `UIDesignRequiresCompatibility` is ignored when building for iOS,
  iPadOS, Mac Catalyst, macOS or tvOS 27 or later
  ([UIDesignRequiresCompatibility](https://developer.apple.com/documentation/bundleresources/information-property-list/uidesignrequirescompatibility)),
  so an app on this baseline gets the current design; fix layouts instead of looking for a compatibility mode.

## The glassEffect modifier (26)
One modifier:

```swift
func glassEffect(_ glass: Glass = .regular, in shape: some Shape = DefaultGlassEffectShape()) -> some View
```

- `Glass` has three variants, `.regular`, `.clear` and `.identity` (no effect at all), and two methods that return
  a copy: `tint(_: Color?)` and `interactive(_: Bool = true)`.
- Switch glass with these values, never by wrapping the view in an `if` (see `off-switches.md`).
- Apply `glassEffect` after the modifiers that set the view's size and padding: the glass takes the shape of what
  it modifies.

```swift
Image(systemName: "pencil")
    .frame(width: 44, height: 44)
    .glassEffect(.regular.tint(isActive ? .accentColor : nil).interactive(), in: .circle)
```

## Grouping and morphing (26)
- **One `GlassEffectContainer` per group of glass shapes that sit together.** SwiftUI renders the shapes of a
  container together, which is faster and lets them blend and morph
  ([GlassEffectContainer](https://developer.apple.com/documentation/swiftui/glasseffectcontainer)). Separate groups
  get separate containers; nesting one inside another has no documented purpose, so avoid it.
- **Container `spacing` decides when shapes blend.** The documentation says the larger the spacing, the sooner
  shapes start to merge as they approach, and a container spacing larger than the inner stack's spacing blends them
  at rest ([Applying Liquid Glass to custom views](https://developer.apple.com/documentation/swiftui/applying-liquid-glass-to-custom-views)).
  Keep the container's `spacing` no larger than the gap in the stack inside it, unless the shapes are meant to look
  joined at rest.
- **Morphing needs three things**: the same container, a `glassEffectID(_:in:)` with a shared `@Namespace` on each
  shape, and the state change inside `withAnimation`.
- `glassEffectUnion(id:namespace:)` draws several views as one glass shape; `glassEffectTransition(_:)` picks
  `.matchedGeometry`, `.materialize` or `.identity` for shapes that appear and disappear.
- To merge buttons, give `.buttonStyle(.glass)` or `.glassProminent` buttons the same `glassEffectUnion` id inside a
  `GlassEffectContainer`; outside a container nothing merges. The buttons stay separate controls for VoiceOver, so a
  `.plain` button with `glassEffect()` is not needed for this.

```swift
@Namespace private var glass
@State private var isExpanded = false

var body: some View {
    GlassEffectContainer(spacing: 12) {
        HStack(spacing: 12) {
            Button("More", systemImage: "ellipsis") {
                withAnimation { isExpanded.toggle() }
            }
            .buttonStyle(.glass)
            .glassEffectID("more", in: glass)

            if isExpanded {   // a real insertion: the Edit button appears
                Button("Edit", systemImage: "pencil") { }
                    .buttonStyle(.glass)
                    .glassEffectID("edit", in: glass)
            }
        }
    }
}
```

## Glass buttons (26)
- Style buttons with `.buttonStyle(.glass)`, `.buttonStyle(.glassProminent)` or `.buttonStyle(.glass(.clear))`
  rather than `glassEffect` on a `Button`: the style brings the pressed state, the disabled look, tint and sizing
  for each platform.
- Shape them with `buttonBorderShape(_:)` (`.capsule`, `.circle`, `.roundedRectangle`), not by clipping the label.
- **Switch the glass, not the style type.** `.buttonStyle(.glass(isOverArtwork ? .clear : .regular))` keeps one style
  and changes its value. `.glass` and `.glassProminent` are different types with no eraser, so
  `.buttonStyle(isPrimary ? .glassProminent : .glass)` does not compile; keep one style and change `tint`, or branch
  around the button (see `off-switches.md`, "Real branches").
- Give a view at most one `.glassProminent` button, for its primary action; the HIG asks for one primary action in a
  toolbar, on its trailing side.
- Use symbols without a drawn border inside glass (`plus`, not `plus.circle`): the glass is already the outline
  ([HIG Toolbars](https://developer.apple.com/design/human-interface-guidelines/toolbars)).
- For a primary action floating at the bottom of a scrolling screen, use `safeAreaBar`: it insets the content and
  extends the scroll edge effect under the bar; an `overlay` or `ZStack` would cover the last rows instead (see
  `system-chrome.md`).

```swift
Form { /* settings */ }
    .safeAreaBar(edge: .bottom) {
        Button("Save Changes") { save() }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .padding()
    }
```

## Glass on each platform
- iOS, iPadOS, Mac Catalyst, macOS, watchOS, tvOS: `glassEffect`, `Glass`, `GlassEffectContainer`, `glassEffectID`,
  `glassEffectUnion`, `glassEffectTransition` and the glass button styles all compile.
- **visionOS has none of them.** Windows there are glass already; for a custom panel use `glassBackgroundEffect()`,
  which exists only on visionOS. Shared code branches at compile time:

```swift
#if os(visionOS)
panel.glassBackgroundEffect()
#else
panel.glassEffect(.regular, in: .rect(cornerRadius: 20))
#endif
```

## Glass under Reduce Transparency
The HIG Materials page says only that the `.regular` and `.clear` variants can look different when people reduce
transparency or increase contrast; it asks for no fallback for custom glass. Do not invent one, such as an opaque
fill; `accessibility-swiftui` covers Reduce Transparency.

## Glass APIs that do not exist
Agents still write these, and Xcode's own pre-27 documentation names them: the Liquid Glass and toolbar
notes Xcode ships in `IDEIntelligenceChat.framework/.../AdditionalDocumentation/` predate 27 and name APIs the SDK
no longer has. None of these compiles:

- `glassEffect(_:in:isEnabled:)`: use `Glass.identity` as the off value.
- `Glass.thin`, `Glass.thick`, `Glass.prominent`: the variants are `.regular`, `.clear`, `.identity`.
- `glassEffectUnion(_:in:)`: the signature is `glassEffectUnion(id:namespace:)`.
- `.rect(cornerRadius:style: .concentric)`, `.containerConcentric`: `RoundedCornerStyle` has only `.circular` and
  `.continuous`; concentric corners come from `ConcentricRectangle` (see `shapes-and-styles.md`).
- `scrollExtensionMode(_:)`: use `backgroundExtensionEffect()` (see `system-chrome.md`).

See also `off-switches.md`, `system-chrome.md`, `shapes-and-styles.md` and `accessibility-swiftui`.
