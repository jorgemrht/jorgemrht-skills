# Shapes and styles

Read this for `ConcentricRectangle`, concentric radii as values, `containerShape`, `AnyShape`, a custom `ShapeStyle`
with `resolve(in:)`, an inner shadow, a `Color` from a style, or design tokens. Shaders, groups and `Canvas` are in
`graphics-effects.md`.

## Concentric corners (26)
`ConcentricRectangle` (26 and later, every platform) draws a rectangle whose corners share a centre with the corners
of its container: the screen, a sheet, a window, or any view that declares a container shape
([page](https://developer.apple.com/documentation/swiftui/concentricrectangle)). Use it for custom views near the
edge of such a container, so their curves follow the device instead of a hard-coded radius. The HIG asks the same of
custom components placed in a bar.

What the documentation says, and what follows from it:

- **A corner far from the container's corner can resolve to radius zero**, so it draws square. That is the
  documented behaviour, not a bug. When the corner must stay round, give it a floor with `.concentric(minimum:)`.
- **A custom container must declare its shape** with `containerShape(_:)`. With a `RoundedRectangularShape`
  (`Rectangle`, `RoundedRectangle`, `UnevenRoundedRectangle`, `Capsule`, `Circle`, or `.rect(cornerRadius:)`)
  ([page](https://developer.apple.com/documentation/swiftui/roundedrectangularshape)) the corners resolve
  concentrically; with another shape, `ConcentricRectangle` falls back to an inset of it, like
  `ContainerRelativeShape`.
- Corner styles are `Edge.Corner.Style`: `.concentric`, `.concentric(minimum:)` and `.fixed(_:)`; a number literal
  is a fixed radius. Initializers set all corners, the top and bottom pairs, the leading and trailing pairs, or each
  corner. `.rect(corners:isUniform:)` is the shorthand for `ConcentricRectangle(corners:isUniform:)`.
- `isUniform: true` computes each corner, then applies the largest radius to all four for a symmetric look; with
  `false` each corner may differ when the view is off-centre in its container.

```swift
VStack {
    ConcentricRectangle(corners: .concentric(minimum: 12), isUniform: true)
        .fill(.tint)
        .frame(height: 80)
}
.padding(8)
.containerShape(.rect(cornerRadius: 28))   // the container this view's corners follow
```

- A sheet-like panel with a fixed top and a device-following bottom:
  `ConcentricRectangle(uniformTopCorners: .fixed(16), uniformBottomCorners: .concentric)`.
- `RoundedCornerStyle` has only `.circular` and `.continuous`. There is no `.concentric` corner style for
  `RoundedRectangle`, and no `.containerConcentric` shape.
- For a button, shape it with `buttonBorderShape(_:)` rather than a `ConcentricRectangle` in its label. Inside a
  `Button` label `.concentric(minimum:)` is ignored and the corners can draw square, although
  [ConcentricRectangle](https://developer.apple.com/documentation/swiftui/concentricrectangle) offers `minimum:`
  precisely to keep them round.
- **Radii as values (27).** When the corners are for something other than a filled rectangle (a `Path`, a `Canvas`
  drawing, an `UnevenRoundedRectangle`, an animated value), read `GeometryProxy.concentricCornerRadii` for the
  view's bounds, or `concentricCornerRadii(in:)` for a rectangle in the proxy's local space, instead of a fixed
  radius. Both return `nil` without a container shape or enough corner information, so fall back to square corners;
  corners far from the container's resolve to zero
  ([concentricCornerRadii](https://developer.apple.com/documentation/swiftui/geometryproxy/concentriccornerradii)).

```swift
GeometryReader { proxy in
    UnevenRoundedRectangle(cornerRadii: proxy.concentricCornerRadii ?? RectangleCornerRadii())
        .fill(.tint)
}
.containerShape(.rect(cornerRadius: 32))
```

## Switching shapes by state
When a shape changes with state, erase it with [`AnyShape`](https://developer.apple.com/documentation/swiftui/anyshape)
and keep a single modifier; branching the view loses its identity (see `off-switches.md`):

```swift
Avatar(image: image)
    .clipShape(isCompact ? AnyShape(Circle()) : AnyShape(.rect(cornerRadius: 12)))
```

## Custom shape styles
A brand colour that must react to the environment (light or dark, increased contrast, the platform) is a
`ShapeStyle` with `resolve(in:)`, not a stored `Color` picked in `body`
([resolve(in:)](https://developer.apple.com/documentation/swiftui/shapestyle/resolve(in:))). SwiftUI calls it with
the environment of the place it draws, so one value works in every context.

```swift
struct AccentFill: ShapeStyle, Hashable {
    func resolve(in environment: EnvironmentValues) -> Color.Resolved {
        let base = environment.colorScheme == .dark
            ? Color.Resolved(red: 0.45, green: 0.62, blue: 1.0)
            : Color.Resolved(red: 0.0, green: 0.33, blue: 0.82)
        return environment.colorSchemeContrast == .increased
            ? Color.Resolved(red: base.red * 0.8, green: base.green * 0.8, blue: base.blue * 0.8)
            : base
    }
}

extension ShapeStyle where Self == AccentFill {
    static var accentFill: AccentFill { AccentFill() }   // enables .foregroundStyle(.accentFill)
}
```

- Where an API wants a `Color` (for example `Glass.tint(_:)` or `.tint(_:)`), wrap the style:
  `Color(AccentFill())`. That initializer needs the style to be `Hashable` and `ShapeStyle` with
  `Resolved == Color.Resolved` (a second overload, from 26, accepts `Color.ResolvedHDR`). Without `Hashable` it does
  not compile.
- When two styles of different types meet in a ternary, wrap each in `AnyShapeStyle` (Apple's `modifiers.md`).
- For a recessed or pressed look, shade the style itself: `.foregroundStyle(.tint.shadow(.inner(radius: 2)))`, on
  `fill` or any other `ShapeStyle`, gradients included. An inner shadow draws inside the fill
  ([inner(color:radius:x:y:)](https://developer.apple.com/documentation/swiftui/shadowstyle/inner(color:radius:x:y:)));
  the `shadow` view modifier draws outside the view. No stack of overlays, blurs and masks is needed.

## Design tokens and colours
- **Declare tokens once.** Colours, styles, radii and spacing scales live as `static let` or static members in one
  place, not as values built inside `body`. `body` runs often and Apple asks for cheap view initializers
  (`swiftui-specialist`, `structure.md`); a theme rebuilt on each pass is waste and a source of drift. Where tokens
  travel through the environment, `@Entry` defaults follow Apple's `environment.md` (stable, no closures, no class
  instances). Xcode 27 warns ("Storing a class type in '@Entry var …' may invalidate dependents on every update")
  only when the default creates a class instance; `UUID()`, `Date()` or a struct that creates a class compile
  without a warning and are just as unstable.
- **Geometry tokens are a `nonisolated enum` of `static let`.** In a target whose default isolation is `MainActor`,
  a plain `enum Radius { static let card: CGFloat = 12 }` is main-actor state, so `Shape.path(in:)`, a `Layout` or
  `ShapeStyle.resolve(in:)` cannot read it ("main actor-isolated static property 'card' can not be referenced from a
  nonisolated context"; inside `visualEffect` it is a warning). `nonisolated enum` fixes it for `Sendable` values
  (`CGFloat`, `Color.Resolved`, a shape); a `static var` there is rejected as global mutable state, so tokens stay
  `let`.
- **Start from semantic styles**: `.primary`, `.secondary`, `.tertiary`, `.tint`, `.background`, `.separator`,
  `.fill` and the materials. They adapt to dark mode, increased contrast, vibrancy and each platform. `Color.white`
  or `.gray.opacity(0.1)` as a background does not.
- **Images and colours from the asset catalog through generated symbols**: `Image(.heroBanner)`,
  `Color(.textPrimary)`. Xcode generates an `ImageResource` or `ColorResource` for every set (Generate Asset
  Symbols, on by default), so a renamed or deleted set is a compile error, while `Color("textPrimary")` compiles
  whatever the name ([build settings](https://developer.apple.com/documentation/xcode/build-settings-reference)).
  - Projects from Xcode's template also turn on Generate Swift Asset Symbol Extensions, which adds
    `Color.textPrimary` itself: never hand-write `extension Color { static var textPrimary … }` for a catalog colour
    (it is an "invalid redeclaration" there). An alias gets a name of its own.
  - In a `MainActor` target the generated symbols are main-actor isolated (Xcode 27.3 writes them without
    `nonisolated`): read them in `body`, not in a `nonisolated` token enum ("main actor-isolated default value in a
    nonisolated context"), `Shape.path` or `ShapeStyle.resolve(in:)`. A colour that must resolve off the main actor
    is built in code, as `AccentFill` above.

```swift
nonisolated enum Radius {                              // Shape.path, Layout and visualEffect can read it
    static let card: CGFloat = 12
}

nonisolated struct CardShape: Shape {
    func path(in rect: CGRect) -> Path { Path(roundedRect: rect, cornerRadius: Radius.card) }
}

extension Color {
    static let cardBackground = Color(.neutral100)    // alias of a catalog colour: main actor, its own name
}

Text(title)
    .foregroundStyle(Color(.textPrimary))             // checked at compile time; Color("textPrimary") is not
    .background(Color.cardBackground, in: CardShape())
```

See also `graphics-effects.md`, `off-switches.md`, `liquid-glass.md`, `layout.md` and Apple's `swiftui-specialist`.
