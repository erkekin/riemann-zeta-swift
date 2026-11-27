import ComplexModule
import RealModule
import RiemannZetaCore
import SwiftUI

struct RealAxisView: View {
    @State private var xMin: Double = -6.5
    @State private var xMax: Double = 6.5
    @State private var yLimit: Double = 6.0
    @State private var hoverLocation: CGPoint?

    private let landmarks: [(x: Double, label: String)] = [
        (-6.0, "ζ(-6) = 0"),
        (-4.0, "ζ(-4) = 0"),
        (-2.0, "ζ(-2) = 0"),
        (-1.0, "ζ(-1) = -1/12"),
        (0.0, "ζ(0) = -1/2"),
        (2.0, "ζ(2) = π²/6")
    ]

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            graphCanvas
            Divider()
            controlsBar
        }
    }

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Real Axis: ζ(x)")
                    .font(.title2.bold())
                Text("Analytic continuation across the real line showing the simple pole at x = 1 and trivial zeros at x = -2, -4, -6, ...")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var graphCanvas: some View {
        GeometryReader { geo in
            let padding = EdgeInsets(top: 24, leading: 52, bottom: 36, trailing: 24)
            let plotRect = CGRect(
                x: padding.leading,
                y: padding.top,
                width: max(1, geo.size.width - padding.leading - padding.trailing),
                height: max(1, geo.size.height - padding.top - padding.bottom)
            )

            ZStack(alignment: .topTrailing) {
                Canvas { context, _ in
                    drawAxes(in: &context, plotRect: plotRect)
                    drawCurve(in: &context, plotRect: plotRect)
                    drawLandmarks(in: &context, plotRect: plotRect)
                    if let hover = hoverLocation, plotRect.contains(hover) {
                        var guide = Path()
                        guide.move(to: CGPoint(x: hover.x, y: plotRect.minY))
                        guide.addLine(to: CGPoint(x: hover.x, y: plotRect.maxY))
                        context.stroke(
                            guide,
                            with: .color(.primary.opacity(0.45)),
                            style: StrokeStyle(lineWidth: 1, dash: [4, 4])
                        )
                    }
                }
                .background(Color(nsColor: .textBackgroundColor))
                .onContinuousHover { phase in
                    switch phase {
                    case .active(let loc): hoverLocation = loc
                    case .ended: hoverLocation = nil
                    }
                }

                if let hover = hoverLocation, plotRect.contains(hover) {
                    let x = xMin + Double((hover.x - plotRect.minX) / plotRect.width) * (xMax - xMin)
                    let y = RiemannZeta.evaluateReal(x)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("x = \(String(format: "%.4f", x))")
                        if y.isFinite {
                            Text("ζ(x) = \(String(format: "%.6f", y))")
                        } else {
                            Text("ζ(x) = ∞ (pole at x = 1)")
                        }
                    }
                    .font(.system(size: 11, design: .monospaced))
                    .padding(8)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(.secondary.opacity(0.3), lineWidth: 1)
                    )
                    .padding(16)
                }
            }
        }
    }

    private var controlsBar: some View {
        HStack(spacing: 24) {
            HStack(spacing: 8) {
                Text("Range:")
                    .font(.system(.body, design: .monospaced))
                Button("[-6.5, 6.5]") { xMin = -6.5; xMax = 6.5; yLimit = 6.0 }
                Button("[-10, 4]") { xMin = -10.0; xMax = 4.0; yLimit = 4.0 }
                Button("[-2, 5]") { xMin = -2.0; xMax = 5.0; yLimit = 8.0 }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            HStack(spacing: 8) {
                Text("Y scale:")
                    .font(.system(.body, design: .monospaced))
                Slider(value: $yLimit, in: 2...15)
                    .frame(width: 140)
                Text("±\(String(format: "%.1f", yLimit))")
                    .font(.system(.body, design: .monospaced))
            }

            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private func drawAxes(in context: inout GraphicsContext, plotRect: CGRect) {
        let gridColor = Color.secondary.opacity(0.18)
        let axisColor = Color.secondary.opacity(0.6)

        // Vertical grid lines
        let startX = Int(ceil(xMin))
        let endX = Int(floor(xMax))
        for xi in startX...endX {
            let x = xCoord(Double(xi), in: plotRect)
            var path = Path()
            path.move(to: CGPoint(x: x, y: plotRect.minY))
            path.addLine(to: CGPoint(x: x, y: plotRect.maxY))
            context.stroke(path, with: .color(xi == 0 ? axisColor : gridColor), lineWidth: xi == 0 ? 1.5 : 1)

            let label = Text("\(xi)")
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.secondary)
            context.draw(label, at: CGPoint(x: x, y: plotRect.maxY + 14), anchor: .center)
        }

        // Horizontal grid lines
        let yStep = yLimit > 8 ? 2.0 : 1.0
        var yv = -floor(yLimit / yStep) * yStep
        while yv <= yLimit {
            let y = yCoord(yv, in: plotRect)
            var path = Path()
            path.move(to: CGPoint(x: plotRect.minX, y: y))
            path.addLine(to: CGPoint(x: plotRect.maxX, y: y))
            context.stroke(path, with: .color(yv == 0 ? axisColor : gridColor), lineWidth: yv == 0 ? 1.5 : 1)

            let label = Text(String(format: "%.0f", yv))
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.secondary)
            context.draw(label, at: CGPoint(x: plotRect.minX - 16, y: y), anchor: .trailing)
            yv += yStep
        }

        // Vertical asymptote at x = 1
        if xMin < 1.0 && xMax > 1.0 {
            let xPole = xCoord(1.0, in: plotRect)
            var poleLine = Path()
            poleLine.move(to: CGPoint(x: xPole, y: plotRect.minY))
            poleLine.addLine(to: CGPoint(x: xPole, y: plotRect.maxY))
            context.stroke(
                poleLine,
                with: .color(.red.opacity(0.6)),
                style: StrokeStyle(lineWidth: 1.25, dash: [6, 4])
            )
            let poleLabel = Text("pole x = 1")
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.red)
            context.draw(poleLabel, at: CGPoint(x: xPole + 36, y: plotRect.minY + 14), anchor: .center)
        }

        context.stroke(Path(plotRect), with: .color(.secondary.opacity(0.3)), lineWidth: 1)
    }

    private func drawCurve(in context: inout GraphicsContext, plotRect: CGRect) {
        let samples = max(400, Int(plotRect.width * 1.5))
        var path = Path()
        var started = false

        for i in 0...samples {
            let x = xMin + (Double(i) / Double(samples)) * (xMax - xMin)
            if abs(x - 1.0) < 0.015 {
                started = false
                continue
            }
            let y = RiemannZeta.evaluateReal(x)
            if y.isFinite && abs(y) < yLimit * 3.0 {
                let pt = CGPoint(x: xCoord(x, in: plotRect), y: yCoord(y, in: plotRect))
                if !started {
                    path.move(to: pt)
                    started = true
                } else {
                    path.addLine(to: pt)
                }
            } else {
                started = false
            }
        }

        context.clip(to: Path(plotRect))
        context.stroke(path, with: .color(.blue), lineWidth: 2.2)
    }

    private func drawLandmarks(in context: inout GraphicsContext, plotRect: CGRect) {
        for mark in landmarks where mark.x >= xMin && mark.x <= xMax {
            let yVal = RiemannZeta.evaluateReal(mark.x)
            guard yVal.isFinite && abs(yVal) <= yLimit else { continue }
            let pt = CGPoint(x: xCoord(mark.x, in: plotRect), y: yCoord(yVal, in: plotRect))
            let dot = CGRect(x: pt.x - 4, y: pt.y - 4, width: 8, height: 8)
            context.fill(Path(ellipseIn: dot), with: .color(.orange))

            let label = Text(mark.label)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.primary)
            let yOffset: CGFloat = (mark.x == -1.0 || mark.x == 0.0) ? 16 : -14
            context.draw(label, at: CGPoint(x: pt.x, y: pt.y + yOffset), anchor: .center)
        }
    }

    private func xCoord(_ x: Double, in rect: CGRect) -> CGFloat {
        rect.minX + CGFloat((x - xMin) / (xMax - xMin)) * rect.width
    }

    private func yCoord(_ y: Double, in rect: CGRect) -> CGFloat {
        let clamped = max(-yLimit * 2.0, min(yLimit * 2.0, y))
        let norm = (clamped + yLimit) / (2.0 * yLimit)
        return rect.maxY - CGFloat(norm) * rect.height
    }
}
