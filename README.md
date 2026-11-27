# Riemann Zeta Explorer

A native macOS SwiftUI application and Swift library implementing the **Riemann zeta function** $\zeta(s)$ over the entire complex plane using Apple's [`swift-numerics`](https://github.com/apple/swift-numerics) (`ComplexModule` & `RealModule`).

## Screenshots

### Critical Line: $\zeta(\sigma + it)$
Plots $\operatorname{Re}(\zeta)$, $\operatorname{Im}(\zeta)$, and $|\zeta|$ along the critical line $\operatorname{Re}(s) = \frac{1}{2}$ (or any adjustable $\sigma$), highlighting nontrivial zeros with live hover inspection.

![Critical Line Graph](screenshots/critical-line.png)

### Complex Plane Domain Coloring
Multi-threaded 2D domain coloring where hue encodes $\arg(\zeta(s))$ and brightness/contours encode $|\zeta(s)|$. Nontrivial zeros appear as dark pinwheels along $\operatorname{Re}(s) = \frac{1}{2}$, and the simple pole at $s = 1$ appears bright white.

![Complex Plane Domain Coloring](screenshots/domain-coloring.png)

### Critical Line Spiral
Parametric trajectory $(\operatorname{Re}\,\zeta(\frac{1}{2} + it),\, \operatorname{Im}\,\zeta(\frac{1}{2} + it))$ colored by $t$, showing the loops passing through the origin $(0, 0)$ at every nontrivial zero.

![Critical Line Spiral](screenshots/critical-spiral.png)

### Real Axis: $\zeta(x)$
Analytic continuation across the real line displaying the simple pole at $x = 1$, trivial zeros at $x = -2, -4, -6, \dots$, and landmark values including $\zeta(2) = \frac{\pi^2}{6}$, $\zeta(0) = -\frac{1}{2}$, and $\zeta(-1) = -\frac{1}{12}$.

![Real Axis Graph](screenshots/real-axis.png)

## Mathematical Implementation

`RiemannZeta.evaluate(_:)` in [`Sources/RiemannZetaCore/RiemannZeta.swift`](Sources/RiemannZetaCore/RiemannZeta.swift) evaluates $\zeta(s)$ to near full `Double` precision across $\mathbb{C} \setminus \{1\}$:

- **Euler–Maclaurin summation** (with Bernoulli correction terms up to $B_{20}$) for $\operatorname{Re}(s) \ge -0.5$.
- **Riemann's functional equation** for analytic continuation to $\operatorname{Re}(s) < -0.5$:
  $$\zeta(s) = 2^s \pi^{s-1} \sin\!\left(\frac{\pi s}{2}\right) \Gamma(1 - s) \zeta(1 - s)$$
  using a 9-term Lanczos approximation for $\log \Gamma(1 - s)$ and overflow-safe scaling of $\sin(\pi s / 2)$ for large $|\operatorname{Im}(s)|$.
- **Schwarz reflection symmetry** $\zeta(\bar{s}) = \overline{\zeta(s)}$, exact trivial zeros at negative even integers, and pole handling at $s = 1$.

## Requirements

- macOS 14.0+
- Swift 6.0+ (Xcode 16+)

## Running the App

```bash
swift run
```

Or open `Package.swift` directly in Xcode and press **⌘R**.

## Running Tests

```bash
swift test
```

The test suite in [`Tests/RiemannZetaCoreTests/RiemannZetaTests.swift`](Tests/RiemannZetaCoreTests/RiemannZetaTests.swift) verifies known real values ($\zeta(2)$, $\zeta(4)$), analytic continuation ($\zeta(1/2)$, $\zeta(0)$, $\zeta(-1)$, $\zeta(-3)$, $\zeta(-5)$), trivial zeros, the simple pole at $s = 1$, the first 10 nontrivial zeros on $\operatorname{Re}(s) = \frac{1}{2}$, conjugate symmetry, and continuity across the reflection boundary.
