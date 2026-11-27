import ComplexModule
import RealModule
import RiemannZetaCore
import SwiftUI

enum GraphMode: String, CaseIterable, Identifiable {
    case criticalLine = "Critical Line"
    case domainColoring = "Complex Plane"
    case spiral = "Critical Spiral"
    case realAxis = "Real Axis"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .criticalLine: return "ζ(σ + it) vs t"
        case .domainColoring: return "2D Domain Coloring"
        case .spiral: return "Parametric ζ-Plane"
        case .realAxis: return "ζ(x) for x ∈ ℝ"
        }
    }

    var systemImage: String {
        switch self {
        case .criticalLine: return "waveform.path.ecg"
        case .domainColoring: return "square.grid.3x3.fill"
        case .spiral: return "hurricane"
        case .realAxis: return "chart.xyaxis.line"
        }
    }
}

struct ContentView: View {
    @State private var selectedMode: GraphMode
    @State private var evalSigmaText: String = "0.5"
    @State private var evalTText: String = "14.1347251417"

    init(initialMode: GraphMode = .criticalLine) {
        _selectedMode = State(initialValue: initialMode)
    }

    private var evaluatedInput: Complex<Double>? {
        guard let sigma = Double(evalSigmaText.trimmingCharacters(in: .whitespaces)),
              let t = Double(evalTText.trimmingCharacters(in: .whitespaces)) else {
            return nil
        }
        return Complex(sigma, t)
    }

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                List(GraphMode.allCases, selection: $selectedMode) { mode in
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(mode.rawValue)
                                .font(.headline)
                            Text(mode.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: mode.systemImage)
                            .foregroundStyle(.tint)
                    }
                    .padding(.vertical, 4)
                    .tag(mode)
                }
                .listStyle(.sidebar)

                Divider()

                evaluatorPanel
                    .padding(14)
                    .background(.quaternary.opacity(0.3))
            }
            .navigationSplitViewColumnWidth(min: 230, ideal: 260, max: 300)
        } detail: {
            Group {
                switch selectedMode {
                case .criticalLine:
                    CriticalLineView()
                case .domainColoring:
                    DomainColoringView()
                case .spiral:
                    SpiralPlotView()
                case .realAxis:
                    RealAxisView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(nsColor: .windowBackgroundColor))
        }
    }

    private var evaluatorPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ζ(s) Evaluator")
                .font(.headline)

            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("σ = Re(s)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    TextField("0.5", text: $evalSigmaText)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(.body, design: .monospaced))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("t = Im(s)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    TextField("14.1347", text: $evalTText)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(.body, design: .monospaced))
                }
            }

            HStack(spacing: 6) {
                presetButton("1st Zero", sigma: "0.5", t: "14.1347251417")
                presetButton("ζ(2)", sigma: "2", t: "0")
                presetButton("ζ(-1)", sigma: "-1", t: "0")
            }

            if let s = evaluatedInput {
                let z = RiemannZeta.evaluate(s)
                VStack(alignment: .leading, spacing: 4) {
                    if z.isFinite {
                        Text("ζ(s) = \(formatComplex(z))")
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                        HStack {
                            Text("|ζ| = \(String(format: "%.6g", z.length))")
                            Spacer()
                            Text("arg = \(String(format: "%.3f", z.phase)) rad")
                        }
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(.secondary)
                    } else {
                        Text("ζ(s) = ∞ (simple pole at s = 1)")
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(.orange)
                    }
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.background, in: RoundedRectangle(cornerRadius: 8))
            } else {
                Text("Enter valid numbers for σ and t.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func presetButton(_ title: String, sigma: String, t: String) -> some View {
        Button(title) {
            evalSigmaText = sigma
            evalTText = t
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
    }
}

func formatComplex(_ z: Complex<Double>, digits: Int = 5) -> String {
    guard z.isFinite else { return "∞" }
    let sign = z.imaginary >= 0 ? "+" : "-"
    let re = String(format: "%.\(digits)f", z.real)
    let im = String(format: "%.\(digits)f", abs(z.imaginary))
    return "\(re) \(sign) \(im)i"
}
