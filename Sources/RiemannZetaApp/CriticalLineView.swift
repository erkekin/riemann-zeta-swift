import ComplexModule
import RealModule
import RiemannZetaCore
import SwiftUI

struct CriticalLineView: View {
    @State private var sigma: Double = 0.5
    @State private var tMax: Double = 45.0
    @State private var showReal: Bool = true
    @State private var showImag: Bool = true
    @State private var showMagnitude: Bool = true
    @State private var showZeros: Bool = true
    @State private var hoverLocation: CGPoint?

    private let yLimit: Double = 4.5

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            graphArea
            Divider()
            controlsBar
        }
    }

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Critical Line: ζ(σ + it)")
                    .font(.title2.bold())
                Text("Real, imaginary, and magnitude components along Re(s) = \(String(format: "%.3f", sigma))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 14) {
                legendItem("Re(ζ)", color: .blue)
                legendItem("Im(ζ)", color: .orange)
                legendItem("|ζ|", color: .purple)
                if showZeros && abs(sigma - 0.5) < 0.015 {
                    legendItem("Nontrivial Zeros", color: .red)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var graphArea: some View {
        GeometryReader { geo in
            let padding = EdgeInsets(top: 24, leading: 52, bottom: 36, trailing: 24)
            let plotRect = CGRect(
                x: padding.leading,
                y: padding.top,
                width: max(1, geo.size.width - padding.leading - padding.trailing),
                height: max(1, geo.size.height - padding.top - padding.bottom)
            )

            ZStack(alignment: .topTrailing) {
                Canvas { context, size in
                    drawGridAndAxes(in: &context, plotRect: plotRect)
                    drawCurves(in: &context, plotRect: plotRect)
                    if showZeros && abs(sigma - 0.5) < 0.015 {
                        drawKnownZeros(in: &context, plotRect: plotRect)
                    }
                    if let hover = hoverLocation, plotRect.contains(hover) {
                        drawHoverGuide(in: &context, plotRect: plotRect, hoverX: hover.x)
                    }
                }
                .background(Color(nsColor: .textBackgroundColor))
                .onContinuousHover { phase in
                    switch phase {
                    case .active(let location):
                        hoverLocation = location
                    case .ended:
                        hoverLocation = nil
                    }
                }

                if let hover = hoverLocation, plotRect.contains(hover) {
                    let t = ((hover.x - plotRect.minX) / plotRect.width) * tMax
                    let s = Complex(sigma, t)
                    let z = RiemannZeta.evaluate(s)
                    hoverReadout(t: t, z: z)
                        .padding(16)
                }
            }
        }
    }

    private var controlsBar: some View {
        HStack(spacing: 24) {
            HStack(spacing: 8) {
                Text("σ:")
                    .font(.system(.body, design: .monospaced))
                Slider(value: $sigma, in: -0.5...2.0)
                    .frame(width: 170)
                Text(String(format: "%.3f", sigma))
                    .font(.system(.body, design: .monospaced))
                    .frame(width: 52, alignment: .trailing)
                Button("0.5") { sigma = 0.5 }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .help("Snap to the critical line Re(s) = 0.5")
            }

            HStack(spacing: 8) {
                Text("t max:")
                    .font(.system(.body, design: .monospaced))
                Slider(value: $tMax, in: 15...65, step: 1)
                    .frame(width: 150)
                Text("\(Int(tMax))")
                    .font(.system(.body, design: .monospaced))
                    .frame(width: 28, alignment: .trailing)
            }

            Spacer()

            HStack(spacing: 12) {
                Toggle("Re", isOn: $showReal)
                Toggle("Im", isOn: $showImag)
                Toggle("|ζ|", isOn: $showMagnitude)
                Toggle("Zeros", isOn: $showZeros)
            }
            .toggleStyle(.checkbox)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private func drawGridAndAxes(in context: inout GraphicsContext, plotRect: CGRect) {
        let gridColor = Color.secondary.opacity(0.18)
        let axisColor = Color.secondary.opacity(0.6)

        // Horizontal grid lines
        for yVal in stride(from: -4.0, through: 4.0, by: 1.0) {
            let y = yCoord(yVal, in: plotRect)
            var path = Path()
            path.move(to: CGPoint(x: plotRect.minX, y: y))
            path.addLine(to: CGPoint(x: plotRect.maxX, y: y))
            context.stroke(path, with: .color(yVal == 0 ? axisColor : gridColor), lineWidth: yVal == 0 ? 1.5 : 1)

            let label = Text(String(format: "%.0f", yVal))
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.secondary)
            context.draw(label, at: CGPoint(x: plotRect.minX - 18, y: y), anchor: .trailing)
        }

        // Vertical grid lines
        let tStep: Double = tMax > 45 ? 10 : 5
        for tVal in stride(from: 0.0, through: tMax, by: tStep) {
            let x = xCoord(tVal, in: plotRect)
            var path = Path()
            path.move(to: CGPoint(x: x, y: plotRect.minY))
            path.addLine(to: CGPoint(x: x, y: plotRect.maxY))
            context.stroke(path, with: .color(tVal == 0 ? axisColor : gridColor), lineWidth: tVal == 0 ? 1.5 : 1)

            let label = Text("\(Int(tVal))")
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.secondary)
            context.draw(label, at: CGPoint(x: x, y: plotRect.maxY + 14), anchor: .center)
        }

        // Plot border
        context.stroke(Path(plotRect), with: .color(.secondary.opacity(0.3)), lineWidth: 1)
    }

    private func drawCurves(in context: inout GraphicsContext, plotRect: CGRect) {
        let sampleCount = max(300, Int(plotRect.width * 1.2))
        var realPath = Path()
        var imagPath = Path()
        var magPath = Path()

        var realStarted = false
        var imagStarted = false
        var magStarted = false

        for i in 0...sampleCount {
            let fraction = Double(i) / Double(sampleCount)
            let t = fraction * tMax
            let z = RiemannZeta.evaluate(Complex(sigma, t))
            let x = xCoord(t, in: plotRect)

            if z.isFinite && abs(z.real) < 50 && abs(z.imaginary) < 50 {
                let ry = yCoord(z.real, in: plotRect)
                let iy = yCoord(z.imaginary, in: plotRect)
                let my = yCoord(z.length, in: plotRect)

                if !realStarted { realPath.move(to: CGPoint(x: x, y: ry)); realStarted = true }
                else { realPath.addLine(to: CGPoint(x: x, y: ry)) }

                if !imagStarted { imagPath.move(to: CGPoint(x: x, y: iy)); imagStarted = true }
                else { imagPath.addLine(to: CGPoint(x: x, y: iy)) }

                if !magStarted { magPath.move(to: CGPoint(x: x, y: my)); magStarted = true }
                else { magPath.addLine(to: CGPoint(x: x, y: my)) }
            } else {
                realStarted = false
                imagStarted = false
                magStarted = false
            }
        }

        context.clip(to: Path(plotRect))
        if showReal {
            context.stroke(realPath, with: .color(.blue), lineWidth: 1.75)
        }
        if showImag {
            context.stroke(imagPath, with: .color(.orange), lineWidth: 1.75)
        }
        if showMagnitude {
            context.stroke(magPath, with: .color(.purple), lineWidth: 2.0)
        }
    }

    private func drawKnownZeros(in context: inout GraphicsContext, plotRect: CGRect) {
        let zeroY = yCoord(0, in: plotRect)
        for t in RiemannZeta.knownNontrivialZeroTs where t <= tMax {
            let x = xCoord(t, in: plotRect)
            let dotRect = CGRect(x: x - 4, y: zeroY - 4, width: 8, height: 8)
            context.fill(Path(ellipseIn: dotRect), with: .color(.red))

            let label = Text(String(format: "%.2f", t))
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(.red)
            context.draw(label, at: CGPoint(x: x, y: zeroY + 13), anchor: .center)
        }
    }

    private func drawHoverGuide(in context: inout GraphicsContext, plotRect: CGRect, hoverX: CGFloat) {
        var guide = Path()
        guide.move(to: CGPoint(x: hoverX, y: plotRect.minY))
        guide.addLine(to: CGPoint(x: hoverX, y: plotRect.maxY))
        context.stroke(
            guide,
            with: .color(.primary.opacity(0.45)),
            style: StrokeStyle(lineWidth: 1, dash: [4, 4])
        )
    }

    private func hoverReadout(t: Double, z: Complex<Double>) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("s = \(String(format: "%.3f", sigma)) + \(String(format: "%.4f", t))i")
            if z.isFinite {
                Text("ζ(s) = \(formatComplex(z, digits: 4))")
                Text("|ζ(s)| = \(String(format: "%.4f", z.length))")
            } else {
                Text("ζ(s) = ∞")
            }
        }
        .font(.system(size: 11, design: .monospaced))
        .padding(8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(.secondary.opacity(0.3), lineWidth: 1)
        )
    }

    private func legendItem(_ title: String, color: Color) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
    }

    private func xCoord(_ t: Double, in rect: CGRect) -> CGFloat {
        rect.minX + CGFloat(t / tMax) * rect.width
    }

    private func yCoord(_ y: Double, in rect: CGRect) -> CGFloat {
        let clamped = max(-yLimit * 1.5, min(yLimit * 1.5, y))
        let norm = (clamped + yLimit) / (2.0 * yLimit)
        return rect.maxY - CGFloat(norm) * rect.height
    }
}
