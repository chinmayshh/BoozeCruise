import Foundation

/// A plain latitude/longitude pair (decimal degrees), independent of CoreLocation
/// so the math below stays pure and unit-testable.
struct Coordinate: Equatable {
    let latitude: Double
    let longitude: Double
}

/// Pure compass maths: distance, bearing, wraparound-safe heading smoothing,
/// nearest-target selection with hysteresis, and distance formatting.
/// No CoreLocation / UIKit dependencies.
enum CompassMath {
    static let earthRadiusMeters: Double = 6_371_000
    /// Switch targets only when the new one is closer by more than this.
    static let switchHysteresisMeters: Double = 10
    /// Low-pass smoothing factor for heading (0...1, higher = snappier).
    static let defaultSmoothingAlpha: Double = 0.25

    struct TargetSelection: Equatable {
        let target: LocationPoint
        let distanceMeters: Double
        let bearingDegrees: Double
    }

    // MARK: - Angle helpers

    /// Normalize any angle into 0..<360.
    static func normalizedDegrees(_ degrees: Double) -> Double {
        var result = degrees.truncatingRemainder(dividingBy: 360)
        if result < 0 { result += 360 }
        return result == 0 ? 0 : result // avoid returning -0.0
    }

    /// Smallest signed angle from `from` to `to`, in (-180, 180].
    /// Handles the 359° -> 0° wraparound: (from: 359, to: 1) == 2, not -358.
    static func shortestAngleDifference(from: Double, to: Double) -> Double {
        var diff = normalizedDegrees(to - from)
        if diff > 180 { diff -= 360 }
        return diff
    }

    /// Rotation to apply to an upward arrow so it points at the target:
    /// rotate by (bearing - heading). E.g. target dead ahead -> 0.
    static func arrowRotationDegrees(bearing: Double, heading: Double) -> Double {
        normalizedDegrees(bearing - heading)
    }

    /// Circular low-pass filter for heading. Moves `previous` toward
    /// `newHeading` by `alpha` of the shortest angular difference,
    /// so smoothing across 359° -> 0° takes the short way round.
    static func smoothedHeading(previous: Double, newHeading: Double,
                                  alpha: Double = CompassMath.defaultSmoothingAlpha) -> Double {
        let clampedAlpha = min(max(alpha, 0), 1)
        let delta = shortestAngleDifference(from: previous, to: newHeading)
        return normalizedDegrees(previous + clampedAlpha * delta)
    }

    // MARK: - Distance & bearing

    /// Great-circle distance in meters (haversine).
    static func haversineDistanceMeters(from: Coordinate, to: Coordinate) -> Double {
        let phi1 = degreesToRadians(from.latitude)
        let phi2 = degreesToRadians(to.latitude)
        let deltaPhi = degreesToRadians(to.latitude - from.latitude)
        let deltaLambda = degreesToRadians(to.longitude - from.longitude)

        let a = sin(deltaPhi / 2) * sin(deltaPhi / 2)
            + cos(phi1) * cos(phi2) * sin(deltaLambda / 2) * sin(deltaLambda / 2)
        let c = 2 * atan2(sqrt(a), sqrt(1 - a))
        return earthRadiusMeters * c
    }

    /// Initial bearing from `from` to `to`, in degrees clockwise from true north,
    /// normalized to 0..<360. Returns 0 when both points are the same.
    static func initialBearingDegrees(from: Coordinate, to: Coordinate) -> Double {
        guard from != to else { return 0 }
        let phi1 = degreesToRadians(from.latitude)
        let phi2 = degreesToRadians(to.latitude)
        let deltaLambda = degreesToRadians(to.longitude - from.longitude)

        let y = sin(deltaLambda) * cos(phi2)
        let x = cos(phi1) * sin(phi2) - sin(phi1) * cos(phi2) * cos(deltaLambda)
        return normalizedDegrees(radiansToDegrees(atan2(y, x)))
    }

    // MARK: - Target selection

    /// Pick the nearest target to `user`, with hysteresis: if `currentTarget`
    /// is not the nearest but is within `hysteresisMeters` of the nearest
    /// distance, keep it — so the target doesn't flicker when roughly equidistant.
    static func selectTarget(from user: Coordinate, targets: [LocationPoint],
                               currentTarget: LocationPoint? = nil,
                               hysteresisMeters: Double = CompassMath.switchHysteresisMeters) -> TargetSelection? {
        guard !targets.isEmpty else { return nil }

        let distances: [(target: LocationPoint, distance: Double)] = targets.map { target in
            (target, haversineDistanceMeters(from: user, to: target.coordinate))
        }
        // ! is safe: guarded non-empty above.
        let nearest = distances.min(by: { $0.distance < $1.distance })!

        var chosen = nearest
        if let currentTarget,
           currentTarget != nearest.target,
           let currentEntry = distances.first(where: { $0.target == currentTarget }),
           currentEntry.distance - nearest.distance <= hysteresisMeters {
            chosen = currentEntry
        }

        return TargetSelection(
            target: chosen.target,
            distanceMeters: chosen.distance,
            bearingDegrees: initialBearingDegrees(from: user, to: chosen.target.coordinate)
        )
    }

    // MARK: - Formatting

    /// Meters under 1 km ("842 m"), kilometers above ("1.50 km").
    static func formatDistance(meters: Double) -> String {
        guard meters.isFinite, meters >= 0 else { return "-" }
        if meters < 1000 {
            return "\(Int(meters.rounded())) m"
        }
        return String(format: "%.2f km", meters / 1000)
    }

    // MARK: - Private

    private static func degreesToRadians(_ degrees: Double) -> Double {
        degrees * .pi / 180
    }

    private static func radiansToDegrees(_ radians: Double) -> Double {
        radians * 180 / .pi
    }
}
