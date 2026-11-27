import ComplexModule
import CoreGraphics
import RealModule
import RiemannZetaCore
import SwiftUI

struct DomainPreset: Identifiable, Hashable {
    let id: String
    let name: String
    let xMin: Double
    let xMax: Double
    let yMin: Double
    let yMax: Double

    static let all: [DomainPreset] = [
        DomainPreset(id: "critical", name: "Critical Strip", xMin: -2.0, xMax: 3.0, yMin: -2.0, yMax: 34.0),
        DomainPreset(id: "overview", name: "Overview (Pole & Trivial Zeros)", xMin: -10.0, xMax: 6.0, yMin: -16.0, yMax: 16.0),
        DomainPreset(id: "zeros", name: "First 3 Nontrivial Zeros", xMin: -1.0, xMax: 2.0, yMin: 10.0, yMax: 28.0),
        DomainPreset(id: "pole", name: "Pole at s = 1", xMin: -3.0, xMax: 4.0, yMin: -4.0, yMax: 4.0)
    ]
}

struct DomainColoringView: View {
    @State private var preset: DomainPreset = DomainPreset.all[0]
    @State private var renderedImage: CGImage?
    @State private var isRendering: Bool = false
    @State private var showContours: Bool = true
    @State private var showCriticalLine: Bool = true
    @State private var hoverLocation: CGPoint?

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            canvasArea
            Divider()
            controlsBar
        }
        .task(id: "\(preset.id)-\(showContours)") {
            await renderDomainImage()
        }
    }

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Complex Plane Domain Coloring: ζ(s)")
                    .font(.title2.bold())
                Text("Hue = arg(ζ(s)), Brightness = |ζ(s)| · Zeros appear dark, pole at s = 1 appears bright white")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if isRendering {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var canvasArea: some View {
        GeometryReader { geo in
            let rect = CGRect(origin: .zero, size: geo.size)
            ZStack(alignment: .topTrailing) {
                if let image = renderedImage {
                    Image(decorative: image, scale: 1.0)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: geo.size.width, height: geo.size.height)
                } else {
                    Color.black
                }

                Canvas { context, size in
                    drawOverlayAxes(in: &context, size: size)
                    if let hover = hoverLocation {
                        drawCrosshair(in: &context, size: size, point: hover)
                    }
                }
                .allowsHitTesting(false)

                if let hover = hoverLocation, rect.contains(hover) {
                    let s = complexAt(point: hover, size: geo.size)
                    let z = RiemannZeta.evaluate(s)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("s = \(formatComplex(s, digits: 3))")
                        if z.isFinite {
                            Text("ζ(s) = \(formatComplex(z, digits: 4))")
                            Text("|ζ(s)| = \(String(format: "%.4g", z.length))")
                        } else {
                            Text("ζ(s) = ∞ (pole)")
                        }
                    }
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(8)
                    .background(.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 8))
                    .padding(14)
                }
            }
            .onContinuousHover { phase in
                switch phase {
                case .active(let loc): hoverLocation = loc
                case .ended: hoverLocation = nil
                }
            }
        }
    }

    private var controlsBar: some View {
        HStack(spacing: 16) {
            Picker("Region", selection: $preset) {
                ForEach(DomainPreset.all) { item in
                    Text(item.name).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 640)

            Spacer()

            Toggle("Magnitude Contours", isOn: $showContours)
                .toggleStyle(.checkbox)
            Toggle("Critical Line", isOn: $showCriticalLine)
                .toggleStyle(.checkbox)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private func complexAt(point: CGPoint, size: CGSize) -> Complex<Double> {
        let u = Double(point.x / max(1, size.width))
        let v = Double(point.y / max(1, size.height))
        let re = preset.xMin + u * (preset.xMax - preset.xMin)
        let im = preset.yMax - v * (preset.yMax - preset.yMin)
        return Complex(re, im)
    }

    private func drawOverlayAxes(in context: inout GraphicsContext, size: CGSize) {
        let xSpan = preset.xMax - preset.xMin
        let ySpan = preset.yMax - preset.yMin

        // Real axis (Im = 0)
        if preset.yMin <= 0 && preset.yMax >= 0 {
            let y0 = CGFloat((preset.yMax - 0.0) / ySpan) * size.height
            var path = Path()
            path.move(to: CGPoint(x: 0, y: y0))
            path.addLine(to: CGPoint(x: size.width, y: y0))
            context.stroke(path, with: .color(.white.opacity(0.45)), lineWidth: 1)
        }

        // Imaginary axis (Re = 0)
        if preset.xMin <= 0 && preset.xMax >= 0 {
            let x0 = CGFloat((0.0 - preset.xMin) / xSpan) * size.width
            var path = Path()
            path.move(to: CGPoint(x: x0, y: 0))
            path.addLine(to: CGPoint(x: x0, y: size.height))
            context.stroke(path, with: .color(.white.opacity(0.45)), lineWidth: 1)
        }

        // Critical line Re(s) = 0.5
        if showCriticalLine && preset.xMin <= 0.5 && preset.xMax >= 0.5 {
            let xc = CGFloat((0.5 - preset.xMin) / xSpan) * size.width
            var path = Path()
            path.move(to: CGPoint(x: xc, y: 0))
            path.addLine(to: CGPoint(x: xc, y: size.height))
            context.stroke(
                path,
                with: .color(.white.opacity(0.75)),
                style: StrokeStyle(lineWidth: 1.25, dash: [6, 4])
            )
            let label = Text("Re(s) = ½")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white)
            context.draw(label, at: CGPoint(x: xc + 38, y: 16), anchor: .center)
        }
    }

    private func drawCrosshair(in context: inout GraphicsContext, size: CGSize, point: CGPoint) {
        var h = Path()
        h.move(to: CGPoint(x: 0, y: point.y))
        h.addLine(to: CGPoint(x: size.width, y: point.y))
        var v = Path()
        v.move(to: CGPoint(x: point.x, y: 0))
        v.addLine(to: CGPoint(x: point.x, y: size.height))
        let style = StrokeStyle(lineWidth: 0.75, dash: [3, 3])
        context.stroke(h, with: .color(.white.opacity(0.55)), style: style)
        context.stroke(v, with: .color(.white.opacity(0.55)), style: style)
    }

    private func renderDomainImage() async {
        isRendering = true
        let currentPreset = preset
        let contours = showContours

        let image: CGImage? = await Task.detached(priority: .userInitiated) {
            DomainColoringRenderer.render(
                width: 520,
                height: 380,
                xMin: currentPreset.xMin,
                xMax: currentPreset.xMax,
                yMin: currentPreset.yMin,
                yMax: currentPreset.yMax,
                contours: contours
            )
        }.value

        if !Task.isCancelled {
            renderedImage = image
            isRendering = false
        }
    }
}

private struct UncheckedPixelBuffer: @unchecked Sendable {
    let base: UnsafeMutablePointer<UInt8>
}

private enum DomainColoringRenderer {
    static func render(
        width: Int,
        height: Int,
        xMin: Double,
        xMax: Double,
        yMin: Double,
        yMax: Double,
        contours: Bool
    ) -> CGImage? {
        var pixels = [UInt8](repeating: 255, count: width * height * 4)
        let xSpan = xMax - xMin
        let ySpan = yMax - yMin

        pixels.withUnsafeMutableBufferPointer { buffer in
            guard let base = buffer.baseAddress else { return }
            let sendableBuffer = UncheckedPixelBuffer(base: base)
            DispatchQueue.concurrentPerform(iterations: height) { row in
                let im = yMax - (Double(row) + 0.5) / Double(height) * ySpan
                let rowOffset = row * width * 4
                for col in 0..<width {
                    let re = xMin + (Double(col) + 0.5) / Double(width) * xSpan
                    let z = RiemannZeta.evaluate(Complex(re, im))
                    let (r, g, b) = colorForComplex(z, contours: contours)
                    let idx = rowOffset + col * 4
                    sendableBuffer.base[idx] = r
                    sendableBuffer.base[idx + 1] = g
                    sendableBuffer.base[idx + 2] = b
                    sendableBuffer.base[idx + 3] = 255
                }
            }
        }

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo,
            provider: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        )
    }

    private static func colorForComplex(_ z: Complex<Double>, contours: Bool) -> (UInt8, UInt8, UInt8) {
        guard z.isFinite else { return (255, 255, 255) }
        let mag = z.length
        if mag < 1e-15 { return (0, 0, 0) }

        // Map phase [-π, π] to hue [0, 1)
        var hue = z.phase / (2.0 * Double.pi)
        if hue < 0 { hue += 1.0 }

        // Smooth lightness mapping: 0 -> black, 1 -> vivid, ∞ -> white
        let logMag = log2(mag)
        var lightness = 0.5 + atan(logMag * 0.55) / Double.pi

        if contours {
            let frac = logMag - floor(logMag)
            let contourShade = 0.84 + 0.16 * pow(sin(frac * Double.pi), 0.35)
            lightness *= contourShade
        }

        lightness = max(0.0, min(1.0, lightness))
        let saturation = 0.88
        return hslToRGB(h: hue, s: saturation, l: lightness)
    }

    private static func hslToRGB(h: Double, s: Double, l: Double) -> (UInt8, UInt8, UInt8) {
        let c = (1.0 - abs(2.0 * l - 1.0)) * s
        let hp = h * 6.0
        let x = c * (1.0 - abs(hp.truncatingRemainder(dividingBy: 2.0) - 1.0))
        let (r1, g1, b1): (Double, Double, Double)
        switch hp {
        case 0..<1: (r1, g1, b1) = (c, x, 0)
        case 1..<2: (r1, g1, b1) = (x, c, 0)
        case 2..<3: (r1, g1, b1) = (0, c, x)
        case 3..<4: (r1, g1, b1) = (0, x, c)
        case 4..<5: (r1, g1, b1) = (x, 0, c)
        default:    (r1, g1, b1) = (c, 0, x)
        }
        let m = l - 0.5 * c
        let r = UInt8(max(0, min(255, Int((r1 + m) * 255.0))))
        let g = UInt8(max(0, min(255, Int((g1 + m) * 255.0))))
        let b = UInt8(max(0, min(255, Int((b1 + m) * 255.0))))
        return (r, g, b)
    }
}
