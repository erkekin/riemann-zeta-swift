import ComplexModule
import Foundation
import RealModule
import Testing
@testable import RiemannZetaCore

@Suite("Riemann Zeta Function Tests")
struct RiemannZetaTests {
    @Test("Known real values for Re(s) > 1")
    func knownPositiveRealValues() {
        let zeta2 = RiemannZeta.evaluate(Complex(2.0, 0.0))
        #expect(abs(zeta2.real - (Double.pi * Double.pi / 6.0)) < 1e-12)
        #expect(abs(zeta2.imaginary) < 1e-12)

        let zeta4 = RiemannZeta.evaluate(Complex(4.0, 0.0))
        let expectedZeta4 = pow(Double.pi, 4.0) / 90.0
        #expect(abs(zeta4.real - expectedZeta4) < 1e-12)
        #expect(abs(zeta4.imaginary) < 1e-12)
    }

    @Test("Analytic continuation values for Re(s) <= 0.5")
    func analyticContinuationValues() {
        let zetaHalf = RiemannZeta.evaluate(Complex(0.5, 0.0))
        #expect(abs(zetaHalf.real - (-1.4603545088095868)) < 1e-11)
        #expect(abs(zetaHalf.imaginary) < 1e-12)

        let zeta0 = RiemannZeta.evaluate(Complex(0.0, 0.0))
        #expect(abs(zeta0.real - (-0.5)) < 1e-12)
        #expect(abs(zeta0.imaginary) < 1e-12)

        let zetaNeg1 = RiemannZeta.evaluate(Complex(-1.0, 0.0))
        #expect(abs(zetaNeg1.real - (-1.0 / 12.0)) < 1e-12)
        #expect(abs(zetaNeg1.imaginary) < 1e-12)

        let zetaNeg3 = RiemannZeta.evaluate(Complex(-3.0, 0.0))
        #expect(abs(zetaNeg3.real - (1.0 / 120.0)) < 1e-12)

        let zetaNeg5 = RiemannZeta.evaluate(Complex(-5.0, 0.0))
        #expect(abs(zetaNeg5.real - (-1.0 / 252.0)) < 1e-12)
    }

    @Test("Trivial zeros at negative even integers")
    func trivialZeros() {
        for n in stride(from: -2, through: -12, by: -2) {
            let val = RiemannZeta.evaluate(Complex(Double(n), 0.0))
            #expect(val.length < 1e-13)
        }
    }

    @Test("Simple pole at s = 1")
    func simplePole() {
        let val = RiemannZeta.evaluate(Complex(1.0, 0.0))
        #expect(!val.isFinite)
    }

    @Test("First 10 nontrivial zeros on the critical line")
    func nontrivialZeros() {
        for t in RiemannZeta.knownNontrivialZeroTs.prefix(10) {
            let val = RiemannZeta.evaluate(Complex(0.5, t))
            #expect(val.length < 1e-10, "Expected |ζ(0.5 + \(t)i)| ≈ 0, got \(val.length)")
        }
    }

    @Test("Conjugate symmetry ζ(s̄) = conj(ζ(s))")
    func conjugateSymmetry() {
        let testPoints = [
            Complex(0.5, 10.0),
            Complex(0.25, 18.5),
            Complex(1.7, 7.25),
            Complex(-2.3, 12.0)
        ]
        for s in testPoints {
            let a = RiemannZeta.evaluate(s.conjugate)
            let b = RiemannZeta.evaluate(s).conjugate
            #expect((a - b).length < 1e-11)
        }
    }

    @Test("Continuity across Re(s) = -0.5 reflection boundary")
    func continuityAcrossReflectionBoundary() {
        let eps = 1e-7
        let left = RiemannZeta.evaluate(Complex(-0.5 - eps, 20.0))
        let right = RiemannZeta.evaluate(Complex(-0.5 + eps, 20.0))
        #expect((left - right).length < 1e-4)
    }
}
