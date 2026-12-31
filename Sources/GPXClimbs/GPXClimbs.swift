import Foundation

/// One point of a track. `ele` is `nil` when the file has no height there.
public struct TrackPoint: Equatable, Sendable {
    public var lat: Double
    public var lon: Double
    /// Height, m.
    public var ele: Double?
    /// Distance from the start, km.
    public var km: Double

    public init(lat: Double, lon: Double, ele: Double?, km: Double) {
        self.lat = lat
        self.lon = lon
        self.ele = ele
        self.km = km
    }
}

/// One point of the smoothed profile.
public struct ProfilePoint: Equatable, Sendable {
    public let km: Double
    public let ele: Double
}

/// Size of a climb, from the hardest to the smallest.
public enum ClimbCategory: String, Sendable, CaseIterable {
    case hc = "HC", one = "1", two = "2", three = "3", four = "4"

    /// `score` is length in metres times average gradient in percent. `nil` below 8,000.
    public init?(score: Double) {
        switch score {
        case 80_000...: self = .hc
        case 64_000...: self = .one
        case 32_000...: self = .two
        case 16_000...: self = .three
        case 8_000...: self = .four
        default: return nil
        }
    }
}

public struct Climb: Equatable, Sendable {
    public let startKm: Double
    public let endKm: Double
    public let lengthKm: Double
    public let gainM: Double
    public let startEleM: Double
    public let topEleM: Double
    /// Average gradient, percent.
    public let avgGrade: Double
    /// Gradient of the steepest `steepKm`, percent.
    public let maxGrade: Double
    /// Where the steepest part starts, km from the start of the track.
    public let steepestAtKm: Double
    /// Length in metres times average gradient in percent.
    public let score: Double
    public var category: ClimbCategory? { ClimbCategory(score: score) }
}

/// Finds the climbs of a track. The defaults suit road cycling.
public struct ClimbFinder: Equatable, Sendable {
    /// Smallest height gain, m.
    public var minGainM = 50.0
    /// Shortest climb, km.
    public var minLengthKm = 0.5
    /// Lowest average gradient, percent.
    public var minGrade = 3.0
    /// Flatter road is trimmed from the ends, percent.
    public var baseGrade = 2.0
    /// How big a break a climb survives, m.
    public var toleranceM = 30.0
    /// Distance over which `maxGrade` is measured, km.
    public var steepKm = 0.5
    /// Step of the even grid, km. Must be above 0.
    public var stepKm = 0.05
    /// Averaging of heights, km; 0 switches it off.
    public var smoothKm = 0.3

    public init() {}

    /// The climbs in the order you ride them.
    public func climbs(in points: [TrackPoint]) -> [Climb] {
        let p = profile(of: points)
        guard p.count > 1 else { return [] }
        // Height above a slope of baseGrade: it grows where the road is steeper than that and falls elsewhere,
        // so the lowest and the highest point of each rise are the real foot and the real top.
        let h = p.map { $0.ele - ($0.km - p[0].km) * baseGrade * 10 }
        var found: [Climb] = [], foot = 0, top = 0
        for i in 1..<p.count {
            if h[i] < h[foot], top == foot {
                foot = i
                top = i
            } else if h[i] > h[top] {
                top = i
            } else if h[top] - h[i] > toleranceM || h[i] < h[foot] {
                if let climb = measure(p, foot, top) { found.append(climb) }
                foot = i
                top = i
            }
        }
        if let climb = measure(p, foot, top) { found.append(climb) }
        return found
    }

    /// Heights on an even grid with the noise averaged out. Empty when fewer than two points have a height.
    public func profile(of points: [TrackPoint]) -> [ProfilePoint] {
        precondition(stepKm > 0, "stepKm must be above 0")
        let known = points.compactMap { p in p.ele.map { ProfilePoint(km: p.km, ele: $0) } }
        guard known.count > 1 else { return [] }
        let from = known[0].km
        let count = Int(((known[known.count - 1].km - from) / stepKm + 1e-9).rounded(.down))
        guard count >= 0 else { return [] }
        var j = 0
        let grid: [ProfilePoint] = (0...count).map { i in
            let km = from + Double(i) * stepKm
            while j + 2 < known.count, known[j + 1].km < km { j += 1 }
            let a = known[j], b = known[j + 1]
            let t = b.km > a.km ? min(1, max(0, (km - a.km) / (b.km - a.km))) : 0
            return ProfilePoint(km: km, ele: a.ele + (b.ele - a.ele) * t)
        }
        var sum = [0.0]
        for p in grid { sum.append(sum[sum.count - 1] + p.ele) }
        // the window shrinks near the ends, so the first and the last height stay as they are
        let half = Int((max(0, smoothKm) / stepKm / 2).rounded())
        return grid.indices.map { i in
            let w = min(half, i, grid.count - 1 - i)
            return ProfilePoint(km: grid[i].km, ele: (sum[i + w + 1] - sum[i - w]) / Double(2 * w + 1))
        }
    }

    private func measure(_ p: [ProfilePoint], _ foot: Int, _ top: Int) -> Climb? {
        let a = p[foot], b = p[top], length = b.km - a.km, gain = b.ele - a.ele
        guard top > foot, gain >= minGainM, length >= minLengthKm else { return nil }
        let average = gain / length / 10
        guard average >= minGrade else { return nil }
        let w = max(1, Int((steepKm / stepKm).rounded()))
        var steepest = (grade: average, km: a.km)
        for i in stride(from: foot, through: top - w, by: 1) {
            let grade = (p[i + w].ele - p[i].ele) / (Double(w) * stepKm) / 10
            if grade > steepest.grade { steepest = (grade, p[i].km) }
        }
        return Climb(
            startKm: a.km, endKm: b.km, lengthKm: length, gainM: gain, startEleM: a.ele, topEleM: b.ele,
            avgGrade: average, maxGrade: steepest.grade, steepestAtKm: steepest.km, score: length * 1000 * average)
    }
}
