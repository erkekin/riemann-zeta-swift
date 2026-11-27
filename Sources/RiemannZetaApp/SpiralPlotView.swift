import ComplexModule
import RealModule
import RiemannZetaCore
import SwiftUI

struct SpiralPlotView: View {
    @State private var sigma: Double = 0.5
    @State private var tMax: Double = 36.0
    @State private var highlightT: Double = 14.1347

    private let viewRadius: Double = 3.2

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            spiralCanvas
            Divider()
            controlsBar
        }
    }

    private var headerBar: some View {
        let zNow = RiemannZeta.evaluate(Complex(sigma, highlightT))
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Critical Line Spiral: (Re ζ, Im ζ)")
                    .font(.title2.bold())
                Text("Parametric trajectory of ζ(\(String(format: "%.3f", sigma)) + it) for t ∈ [0, \(Int(tMax))]. Loops pass through (0, 0) at each nontrivial zero.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("t = \(String(format: "%.4f", highlightT))")
                    .font(.system(.caption, design: .monospaced))
                Text("ζ = \(formatComplex(zNow, digits: 4))")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var spiralCanvas: some View {
        Canvas { context, size in
            let side = min(size.width, size.height) - 48
            let scale = side / (2.0 * viewRadius)
            let center = CGPoint(x: size.width / 2.0, y: size.height / 2.0)

            func map(_ z: Complex<Double>) -> CGPoint {
                CGPoint(
                    x: center.x + CGFloat(z.real) * scale,
                    y: center.y - CGFloat(z.imaginary) * scale
                )
            }

            // Concentric reference circles
            for r in 1...3 {
                let rad = CGFloat(r) * scale
                let circleRect = CGRect(x: center.x - rad, y: center.y - rad, width: rad * 2, height: rad * 2)
                context.stroke(Path(ellipseIn: circleRect), with: .color(.secondary.opacity(0.16)), lineWidth: 1)
            }

            // Axes
            var xAxis = Path()
            xAxis.move(to: CGPoint(x: 16, y: center.y))
            xAxis.addLine(to: CGPoint(x: size.width - 16, y: center.y))
            var yAxis = Path()
            yAxis.move(to: CGPoint(x: center.x, y: 16))
            yAxis.addLine(to: CGPoint(x: center.x, y: size.height - 16))
            context.stroke(xAxis, with: .color(.secondary.opacity(0.45)), lineWidth: 1)
            context.stroke(yAxis, with: .color(.secondary.opacity(0.45)), lineWidth: 1)

            // Draw curve in colored segments so progression in t is visible
            let steps = 900
            let dt = tMax / Double(steps)
            var prevPoint: CGPoint?

            for i in 0...steps {
                let t = Double(i) * dt
                let z = RiemannZeta.evaluate(Complex(sigma, t))
                guard z.isFinite && z.length < 20 else {
                    prevPoint = nil
                    continue
                }
                let pt = map(z)
                if let prev = prevPoint {
                    var seg = Path()
                    seg.move(to: prev)
                    seg.addLine(to: pt)
                    let hue = (Double(i) / Double(steps)) * 0.82
                    context.stroke(
                        seg,
                        with: .color(Color(hue: hue, saturation: 0.85, brightness: 0.88)),
                        lineWidth: 2.0
                    )
                }
                prevPoint = pt
            }

            // Origin marker (0, 0)
            let originRect = CGRect(x: center.x - 4.5, y: center.y - 4.5, width: 9, height: 9)
            context.fill(Path(ellipseIn: originRect), with: .color(.red))

            // Highlighted point at highlightT
            let zHighlight = RiemannZeta.evaluate(Complex(sigma, highlightT))
            if zHighlight.isFinite {
                let pt = map(zHighlight)
                let glow = CGRect(x: pt.x - 7, y: pt.y - 7, width: 14, height: 14)
                let core = CGRect(x: pt.x - 4, y: pt.y - 4, width: 8, height: 8)
                context.fill(Path(ellipseIn: glow), with: .color(.primary.opacity(0.25)))
                context.fill(Path(ellipseIn: core), with: .color(.primary))
            }
        }
        .background(Color(nsColor: .textBackgroundColor))
    }

    private var controlsBar: some View {
        HStack(spacing: 22) {
            HStack(spacing: 8) {
                Text("σ:")
                    .font(.system(.body, design: .monospaced))
                Slider(value: $sigma, in: 0.1...1.5)
                    .frame(width: 140)
                Text(String(format: "%.3f", sigma))
                    .font(.system(.body, design: .monospaced))
                    .frame(width: 48, alignment: .trailing)
                Button("0.5") { sigma = 0.5 }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }

            HStack(spacing: 8) {
                Text("t max:")
                    .font(.system(.body, design: .monospaced))
                Slider(value: $tMax, in: 15...55, step: 1)
                    .frame(width: 120)
                Text("\(Int(tMax))")
                    .font(.system(.body, design: .monospaced))
                    .frame(width: 24, alignment: .trailing)
            }

            HStack(spacing: 8) {
                Text("Trace t:")
                    .font(.system(.body, design: .monospaced))
                Slider(value: $highlightT, in: 0...tMax)
                    .frame(width: 160)
                Button("1st Zero") { highlightT = 14.134725 }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }

            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
}
