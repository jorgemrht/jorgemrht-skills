# Graphics effects

Read this for a shader effect (`colorEffect`, `distortionEffect`, `layerEffect`), `geometryGroup`,
`compositingGroup`, `drawingGroup`, `Canvas`, many elements moving at once, or a 3D rotation in code shared with
visionOS. Shapes and shape styles are in `shapes-and-styles.md`; turning an effect on and off is in `off-switches.md`.

## Shader effects
- `ShaderLibrary` and the shader effect modifiers exist on every platform except watchOS: shared code puts them
  behind `#if !os(watchOS)`.
- **Animate with elapsed time.** Pass the seconds since a start date kept in `@State`, read inside
  `TimelineView(.animation)`. Shader arguments are 32-bit `Float` (`.float(_:)` converts), and the time since the
  reference date, about 8 × 10⁸ s, moves in steps of 64 s at that precision, so the effect freezes or jumps.
- **Declare how far it samples.** When a `distortionEffect` or `layerEffect` shader reads pixels away from the one it
  writes, `maxSampleOffset` must give the largest distance on each axis; `.zero` only fits a shader that reads in
  place ([layerEffect(_:maxSampleOffset:isEnabled:)](https://developer.apple.com/documentation/swiftui/view/layereffect(_:maxsampleoffset:isenabled:))).
- **Size from the view, not a reader.** `.boundingRect` passes the view's rect as `float4(x, y, width, height)`, so
  no `GeometryReader` is needed
  ([boundingRect](https://developer.apple.com/documentation/swiftui/shader/argument/boundingrect)).
- Switch the effect with `isEnabled:`, not an `if`. Under Reduce Motion, pause the timeline as well.
- Views backed by UIKit or AppKit (a map, a web view, some controls) may not render into a distortion or layer
  effect: they log a warning and show a placeholder.

```swift
@Environment(\.accessibilityReduceMotion) private var reduceMotion
@State private var start = Date.now

var body: some View {
    TimelineView(.animation(paused: reduceMotion)) { context in
        CoverArt()
            .layerEffect(
                ShaderLibrary.warp(.boundingRect, .float(context.date.timeIntervalSince(start))),
                maxSampleOffset: CGSize(width: 24, height: 24),   // the farthest the shader samples
                isEnabled: !reduceMotion
            )
    }
}
```

## Groups and drawing many shapes

| If … | Use … |
|---|---|
| a view's parts (icon, text, background) drift apart while an ancestor animates its position or size | `geometryGroup()` on that view |
| `opacity`, `blendMode` or a shadow must apply to overlapping children as one image | `compositingGroup()` before the effect |
| a drawing of hundreds of shapes stutters while it scrolls or animates, and profiling shows the gain | `drawingGroup()` |
| a dynamic drawing whose elements need no hit testing or accessibility of their own | `Canvas` |
| many elements moving at once (confetti, particles, falling dots) | one `TimelineView` around one `Canvas` that draws them all |
| a drawing that only moves or turns as a whole | a `Canvas` that draws it once, with `offset` or `rotationEffect` animated on it |

- SwiftUI pushes position and size changes down to the views that draw, and each animates its own frame. A geometry
  group resolves them at that view and passes them down as one, so parts added mid-animation stay with the rest
  ([geometryGroup()](https://developer.apple.com/documentation/swiftui/view/geometrygroup())).
- A compositing group makes the opacity or blend mode of its ancestors apply to the flattened group
  ([compositingGroup()](https://developer.apple.com/documentation/swiftui/view/compositinggroup())), so it goes
  before the effect in the chain. It is not a performance tool. A blend result depends on what lies behind it:
  never rely on blending for the contrast of text or controls.
- **To cut a hole**, give the shape `.blendMode(.destinationOut)` and put `.compositingGroup()` on the container that
  holds it. Without the group the hole is black.
- **Opacity from a design file.** A layer's (group's) opacity dims the group as one flattened image, while `opacity`
  on a container dims each child, so overlapping children show through each other: translate it as
  `.compositingGroup().opacity(x)`. A fill's opacity belongs to that fill alone,
  `.background(.tint.opacity(0.2), in: .capsule)`, which leaves the text and icons on it opaque.
- **An endless animation does not always stop when it cannot be seen** (iOS 27.3). `repeatForever` stops under a pushed screen, in
  another tab and in a `List` row scrolled away. It keeps running off screen in a `VStack` inside a `ScrollView`, after a
  jump in a `LazyVStack`, and under a sheet or a full-screen cover: stop it there with your own state.
- An empty area that takes taps is `Color.clear.contentShape(.rect)`, never a colour at 0.001 opacity, which is
  still a full-size layer drawn for nothing (`accessibility-swiftui`, `references/input.md`).
- `drawingGroup()` renders the subtree into one offscreen image. It holds only what SwiftUI draws itself (text,
  images, shapes); controls, containers composited by Core Animation, web views, media players and most UIKit and
  AppKit views show a placeholder
  ([drawingGroup(opaque:colorMode:)](https://developer.apple.com/documentation/swiftui/view/drawinggroup(opaque:colormode:))).
  Profile first (`xctrace`).
- A `Canvas` has no interactivity or accessibility per element ([Canvas](https://developer.apple.com/documentation/swiftui/canvas)):
  give it one gesture with your own hit testing and an accessibility representation (`accessibility-swiftui`).
- **Many moving elements: one timeline, one canvas.** A `TimelineView` redraws its content at every scheduled point
  ([TimelineView](https://developer.apple.com/documentation/swiftui/timelineview)), so a timeline per element, or a
  timeline and a canvas per element, multiplies each frame's work by the number of elements. Keep the elements as
  plain values (start, speed, colour), compute each from the seconds since a start date (as for shaders above), and
  pause the timeline under Reduce Motion. If profiling still shows the app busy every frame with hundreds of them,
  measure a `CAEmitterLayer` in a representable next: Core Animation then emits, animates and renders the particles
  ([CAEmitterLayer](https://developer.apple.com/documentation/quartzcore/caemitterlayer)).
- **Move the drawing, not what it draws.** The renderer runs whenever the canvas needs to redraw, so an angle or
  position it reads from a timeline redraws it every frame. When the drawing only moves or turns as a whole, draw it
  once and animate `offset` or `rotationEffect` on the `Canvas`, which act on its rendered output
  ([rotationEffect(_:anchor:)](https://developer.apple.com/documentation/swiftui/view/rotationeffect(_:anchor:))).
- **`rendersAsynchronously` is not a speed switch.** It only lets the canvas present its contents to its parent
  asynchronously ([init](https://developer.apple.com/documentation/swiftui/canvas/init(opaque:colormode:rendersasynchronously:renderer:)));
  the drawing costs the same. Leave the default `false`, and turn it on, after profiling, only when a slow drawing
  holds up the views around it.

```swift
HStack(spacing: -16) {
    ForEach(members) { Avatar(member: $0) }
}
.compositingGroup()            // flatten first, so no avatar shows through another
.opacity(isPaused ? 0.3 : 1)

StatusLabel(isDelivered: isDelivered)
    .geometryGroup()           // capsule and text move as one
    .frame(maxWidth: .infinity, alignment: isDelivered ? .trailing : .leading)

TickRing(count: 360)
    .drawingGroup()            // hundreds of shapes, one offscreen image
```

```swift
struct Flake: Identifiable {
    let id: Int
    let x, startY, speed: Double   // unit coordinates; speed in heights per second
    let color: Color
}

struct Snowfall: View {
    let flakes: [Flake]
    @State private var start = Date.now
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in   // one timeline for every flake
            let seconds = context.date.timeIntervalSince(start)
            Canvas { gc, size in                                     // one canvas draws them all
                for flake in flakes {
                    let y = (flake.startY + flake.speed * seconds).truncatingRemainder(dividingBy: 1)
                    let dot = CGRect(x: flake.x * size.width, y: y * size.height, width: 6, height: 6)
                    gc.fill(Path(ellipseIn: dot), with: .color(flake.color))
                }
            }
        }
    }
}

Canvas { gc, size in
    gc.stroke(Path(ellipseIn: CGRect(origin: .zero, size: size)), with: .color(.primary), lineWidth: 2)
}
.rotationEffect(.degrees(isSpinning ? 360 : 0))   // turns the drawn image; the renderer reads no angle
.animation(.linear(duration: 2).repeatForever(autoreverses: false), value: isSpinning)
```

## 3D rotation across platforms
- On iOS, iPadOS, macOS, tvOS and watchOS, `rotation3DEffect(_:axis:anchor:anchorZ:perspective:)` projects the
  rotated view onto its own plane ([rotation3DEffect](https://developer.apple.com/documentation/swiftui/view/rotation3deffect(_:axis:anchor:anchorz:perspective:))):
  right for a tilt or a card flip of one view. Siblings do not sort by depth, so faces that must overlap in depth (a
  cube, a 3D carousel) need real 3D content such as RealityKit.
- In code shared with visionOS, leave out `anchorZ:` and `perspective:`. The plain call then resolves on visionOS to
  the form that rotates in real depth, while the `perspective:` form is deprecated there; for the flat look on
  visionOS, use `perspectiveRotationEffect`.
- `perspectiveRotationEffect`, `transform3DEffect` and the `rotation3DEffect` forms that take a `UnitPoint3D` or a
  `RotationAxis3D` exist only on visionOS: `#if os(visionOS)` in shared code. Layout in depth is in `platforms.md`
  ("visionOS").

```swift
CardFace(card: card)
    .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))   // no anchorZ:, no perspective:
```

See also `shapes-and-styles.md`, `off-switches.md`, `platforms.md`, `accessibility-swiftui` (Reduce Motion, drawn
content) and Apple's `xctrace`.
