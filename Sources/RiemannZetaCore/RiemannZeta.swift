import ComplexModule
import Foundation
import RealModule

/// Evaluates the Riemann zeta function ζ(s) over the complex plane using
/// Euler–Maclaurin summation for Re(s) >= 0.5 and Riemann's functional equation
/// (with Lanczos log-Gamma) for analytic continuation to Re(s) < 0.5.
public enum RiemannZeta {
    /// Imaginary parts `t` of the first 15 nontrivial zeros `1/2 + i·t` on the critical line.
    public static let knownNontrivialZeroTs: [Double] = [
        14.134725141734693,
        21.022039638771555,
        25.010857580145688,
        30.424876125859513,
        32.935061587739189,
        37.586178158825671,
        40.918719012147495,
        43.327073280914999,
        48.005150881167159,
        49.773832477672302,
        52.970321477714460,
        56.446247697063394,
        59.347044002602353,
        60.831778524609809,
        65.112544048081606
    ]

    /// Precomputed coefficients B_{2m} / (2m)! for m = 1...10.
    private static let eulerMaclaurinCoefficients: [Double] = [
        (1.0 / 6.0) / 2.0,                       // m = 1: B_2 / 2!
        (-1.0 / 30.0) / 24.0,                    // m = 2: B_4 / 4!
        (1.0 / 42.0) / 720.0,                    // m = 3: B_6 / 6!
        (-1.0 / 30.0) / 40_320.0,                // m = 4: B_8 / 8!
        (5.0 / 66.0) / 3_628_800.0,              // m = 5: B_10 / 10!
        (-691.0 / 2730.0) / 479_001_600.0,       // m = 6: B_12 / 12!
        (7.0 / 6.0) / 87_178_291_200.0,          // m = 7: B_14 / 14!
        (-3617.0 / 510.0) / 20_922_789_888_000.0,// m = 8: B_16 / 16!
        (43_867.0 / 798.0) / 6_402_373_705_728_000.0, // m = 9: B_18 / 18!
        (-174_611.0 / 330.0) / 2_432_902_008_176_640_000.0 // m = 10: B_20 / 20!
    ]

    /// Lanczos approximation coefficients (g = 7, n = 9) for log Γ(z), Re(z) >= 0.5.
    private static let lanczosCoefficients: [Double] = [
        0.99999999999980993,
        676.5203681218851,
        -1259.1392167224028,
        771.32342877765313,
        -176.61502916214059,
        12.507343278686905,
        -0.13857109526572012,
        9.9843695780195716e-6,
        1.5056327351493116e-7
    ]

    private static let log2Value = log(2.0)
    private static let logPiValue = log(Double.pi)
    private static let halfLog2Pi = 0.5 * log(2.0 * Double.pi)

    /// Evaluates ζ(s) for any complex number `s`.
    /// Returns `.infinity` at the simple pole `s = 1`.
    public static func evaluate(_ s: Complex<Double>) -> Complex<Double> {
        guard s.isFinite else { return .infinity }

        // Simple pole at s = 1
        let distFromPole = (s - Complex(1.0, 0.0)).length
        if distFromPole < 1e-14 {
            return .infinity
        }

        // Use Schwarz reflection symmetry: ζ(s̄) = conj(ζ(s))
        if s.imaginary < 0 {
            return evaluate(s.conjugate).conjugate
        }

        // Exact trivial zeros at negative even integers: s = -2, -4, -6, ...
        if s.imaginary == 0 && s.real < 0 {
            let rounded = s.real.rounded()
            if abs(s.real - rounded) < 1e-14 && Int(rounded) % 2 == 0 {
                return .zero
            }
        }

        // Use Euler–Maclaurin for Re(s) >= -0.5 (avoids the removable 0·∞ singularity
        // at s = 0 in the reflection formula, and converges to full Double precision).
        if s.real >= -0.5 {
            return eulerMaclaurin(s)
        } else {
            return functionalEquation(s)
        }
    }

    /// Convenience overload for real arguments.
    public static func evaluateReal(_ x: Double) -> Double {
        let value = evaluate(Complex(x, 0.0))
        return value.isFinite ? value.real : .infinity
    }

    /// Euler–Maclaurin summation for Re(s) >= 0.5, Im(s) >= 0.
    private static func eulerMaclaurin(_ s: Complex<Double>) -> Complex<Double> {
        let sigma = s.real
        let t = s.imaginary

        // Choose cutoff N large enough that |Im(s)| / (2πN) << 1 for full Double precision.
        let n = max(14, Int(ceil(abs(t))) + 14)

        var sum = Complex<Double>.zero
        for k in 1..<n {
            let logK = log(Double(k))
            let mag = exp(-sigma * logK)
            let angle = -t * logK
            sum += Complex(mag * cos(angle), mag * sin(angle))
        }

        let nDouble = Double(n)
        let logN = log(nDouble)
        let nNegSMag = exp(-sigma * logN)
        let nNegSAngle = -t * logN
        let nPowNegS = Complex(nNegSMag * cos(nNegSAngle), nNegSMag * sin(nNegSAngle))

        // Integral term: N^(1 - s) / (s - 1)
        let integralTerm = (Complex(nDouble, 0.0) * nPowNegS) / (s - Complex(1.0, 0.0))
        // Trapezoidal boundary term: 1/2 * N^(-s)
        let boundaryTerm = Complex(0.5, 0.0) * nPowNegS

        sum += integralTerm + boundaryTerm

        // Bernoulli correction series
        let invN2 = 1.0 / (nDouble * nDouble)
        var factor = s * nPowNegS * Complex(1.0 / nDouble, 0.0)
        var previousTermMagnitude = Double.infinity

        for (index, coeff) in eulerMaclaurinCoefficients.enumerated() {
            let m = index + 1
            if m > 1 {
                let a = s + Complex(Double(2 * m - 3), 0.0)
                let b = s + Complex(Double(2 * m - 2), 0.0)
                factor = factor * a * b * Complex(invN2, 0.0)
            }

            let term = Complex(coeff, 0.0) * factor
            let termMag = term.length

            // Stop if asymptotic series begins to diverge or is below machine epsilon.
            if !term.isFinite || termMag > previousTermMagnitude * 1.5 {
                break
            }
            sum += term
            previousTermMagnitude = termMag

            if termMag < 1e-16 * max(1.0, sum.length) {
                break
            }
        }

        return sum
    }

    /// Analytic continuation for Re(s) < 0.5, Im(s) >= 0 via Riemann's functional equation:
    /// ζ(s) = 2^s · π^(s - 1) · sin(πs / 2) · Γ(1 - s) · ζ(1 - s).
    private static func functionalEquation(_ s: Complex<Double>) -> Complex<Double> {
        let oneMinusS = Complex(1.0, 0.0) - s
        let zetaReflected = eulerMaclaurin(oneMinusS)

        // Compute sin(πs / 2) = e^y · (e^(-2y)·e^(ix) - e^(-ix)) / (2i)
        // where x = π·Re(s)/2 and y = π·Im(s)/2 >= 0.
        // Extracting e^y cancels the e^(-y) decay of Γ(1 - s), avoiding overflow at large Im(s).
        let x = 0.5 * Double.pi * s.real
        let y = 0.5 * Double.pi * s.imaginary

        let expNeg2y = exp(-2.0 * y)
        let ePosIX = Complex(cos(x), sin(x))
        let eNegIX = Complex(cos(x), -sin(x))
        let scaledSin = (Complex(expNeg2y, 0.0) * ePosIX - eNegIX) / Complex(0.0, 2.0)

        let logGammaVal = logGamma(oneMinusS)
        let logPrefactor =
            s * Complex(log2Value, 0.0) +
            (s - Complex(1.0, 0.0)) * Complex(logPiValue, 0.0) +
            logGammaVal +
            Complex(y, 0.0)

        return Complex.exp(logPrefactor) * scaledSin * zetaReflected
    }

    /// Principal branch of log Γ(z) for Re(z) >= 0.5 using the Lanczos approximation.
    public static func logGamma(_ z: Complex<Double>) -> Complex<Double> {
        let zMinusOne = z - Complex(1.0, 0.0)
        var x = Complex(lanczosCoefficients[0], 0.0)
        for i in 1..<lanczosCoefficients.count {
            x += Complex(lanczosCoefficients[i], 0.0) / (zMinusOne + Complex(Double(i), 0.0))
        }
        let w = zMinusOne + Complex(7.5, 0.0)
        return Complex(halfLog2Pi, 0.0)
            + (zMinusOne + Complex(0.5, 0.0)) * Complex.log(w)
            - w
            + Complex.log(x)
    }
}
