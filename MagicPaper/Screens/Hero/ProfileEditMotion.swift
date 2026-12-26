import CoreGraphics
import Foundation

/// Profili düzenle ekranlarının hareketi: saf hesap, zamandan duruma. Test edilir.
enum ProfileEditMotion {

    /// Bir değerin eskisinden yenisine geçişi; `run` artınca saat yeniden çalışır.
    struct Change: Equatable {
        var from: Int
        var to: Int
        var run = 0

        func next(from old: Int, to new: Int) -> Change { Change(from: old, to: new, run: run + 1) }
    }

    // MARK: Ev

    /// Evin katı: jöle gibi uzar ya da kısalır, sonunda tam yeni değerdedir.
    static func level(_ change: Change, at t: Double) -> Double {
        guard t < MP.M.ProfileBeat.grow else { return Double(change.to) }
        return Double(change.from) + Double(change.to - change.from) * MPCurve.jelly(t)
    }

    /// Boyanın aldığı yol, 0...1.
    static func paint(at t: Double) -> Double {
        MPCurve.easeInOut(MPCurve.part(t, from: 0, to: MP.M.ProfileBeat.paint))
    }

    /// Yan yana akan altı damla: her biri kendi hızında, sonunda hepsi yerde.
    static func drip(_ index: Int, paint: Double) -> Double {
        let pace = [0.12, 0.34, 0.05, 0.28, 0.4, 0.18][index % 6]
        return min(1, paint * (1 + pace))
    }

    /// Tabelanın bir satırına küçülmeden sığan harf.
    private static let signLetters = 10

    /// Uzun ad ortaya en yakın boşluktan ikiye bölünür, tek kelimeyse bölünmez.
    static func signLines(_ name: String) -> [String] {
        let letters = Array(name)
        let gaps = letters.indices.filter { letters[$0] == " " }
        guard letters.count > signLetters,
              let gap = gaps.min(by: { abs(2 * $0 - letters.count) < abs(2 * $1 - letters.count) }) else { return [name] }
        return [String(letters[..<gap]), String(letters[(gap + 1)...])]
    }

    /// Yine de uzun kalan satır tabelayı küçültür.
    static func signScale(letters: Int) -> CGFloat { min(1, CGFloat(signLetters) / CGFloat(max(letters, 1))) }

    // MARK: Şövale

    struct Flip: Equatable {
        /// Tuvalin eni; 0 yandan görünüş.
        var width = 1.0
        var showsNew = true
        var turn = 0.0
    }

    /// Tuval çevrilir: önce eski resim daralır, arkasından yenisi açılır, sallanıp durur.
    static func flip(at t: Double) -> Flip {
        let b = MP.M.ProfileBeat.self
        guard t < b.flipTotal else { return Flip() }
        let u = MPCurve.easeInOut(MPCurve.part(t, from: 0, to: b.flip))
        let after = max(0, t - b.flip)
        return Flip(width: max(0.03, abs(cos(u * .pi))) * (1 + wobble(after, 0.07, 22, 8)),
                    showsNew: u >= 0.5, turn: wobble(after, 0.08, 18, 6))
    }

    // MARK: Uçuş

    struct Flight: Equatable {
        /// Şövaleden karta alınan yol, 0...1.
        var way = 1.0
        /// Yolun ortasında yükselme ve eğilme, 0...1...0.
        var arc = 0.0
        /// Konunca ezilme.
        var squash = 0.0
    }

    static func flight(at t: Double) -> Flight {
        let b = MP.M.ProfileBeat.self
        guard t < b.flightTotal else { return Flight() }
        let u = MPCurve.easeInOut(MPCurve.part(t, from: b.lift, to: b.land))
        return Flight(way: u, arc: 4 * u * (1 - u), squash: wobble(t - b.land, 0.12, 22, 7))
    }

    private static func wobble(_ t: Double, _ amount: Double, _ speed: Double, _ decay: Double) -> Double {
        t > 0 ? amount * exp(-decay * t) * sin(speed * t) : 0
    }
}
