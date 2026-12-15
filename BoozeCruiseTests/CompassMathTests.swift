import XCTest
@testable import BoozeCruise

final class CompassMathTests: XCTestCase {

    // MARK: - Helpers

    private func point(name: String, lat: Double, lon: Double) -> LocationPoint {
        LocationPoint(name: name, latitude: lat, longitude: lon)
    }

    /// A point exactly `meters` east/west of (0, 0) on the equator,
    /// so its haversine distance from the origin is ~|meters|.
    private func equatorPoint(name: String, metersEast: Double) -> LocationPoint {
        let longitude = metersEast * 180 / (.pi * CompassMath.earthRadiusMeters)
        return point(name: name, lat: 0, lon: longitude)
    }

    // MARK: - Haversine

    func testHaversineZeroDistance() {
        let origin = Coordinate(latitude: 12.34, longitude: 56.78)
        XCTAssertEqual(CompassMath.haversineDistanceMeters(from: origin, to: origin), 0, accuracy: 0.001)
    }

    func testHaversineOneDegreeLongitudeAtEquator() {
        // 1 degree at the equator = R * pi / 180 ≈ 111,195 m for R = 6,371,000 m.
        let distance = CompassMath.haversineDistanceMeters(
            from: Coordinate(latitude: 0, longitude: 0),
            to: Coordinate(latitude: 0, longitude: 1))
        XCTAssertEqual(distance, 111_195, accuracy: 1)
    }

    func testHaversineSanFranciscoToLosAngeles() {
        let sf = Coordinate(latitude: 37.7749, longitude: -122.4194)
        let la = Coordinate(latitude: 34.0522, longitude: -118.2437)
        let distance = CompassMath.haversineDistanceMeters(from: sf, to: la)
        XCTAssertTrue((550_000...565_000).contains(distance),
                      "expected ~559 km, got \(distance) m")
    }

    // MARK: - Bearing

    func testCardinalBearings() {
        let origin = Coordinate(latitude: 0, longitude: 0)
        XCTAssertEqual(CompassMath.initialBearingDegrees(from: origin, to: Coordinate(latitude: 1, longitude: 0)), 0, accuracy: 0.001, "north")
        XCTAssertEqual(CompassMath.initialBearingDegrees(from: origin, to: Coordinate(latitude: 0, longitude: 1)), 90, accuracy: 0.001, "east")
        XCTAssertEqual(CompassMath.initialBearingDegrees(from: origin, to: Coordinate(latitude: -1, longitude: 0)), 180, accuracy: 0.001, "south")
        XCTAssertEqual(CompassMath.initialBearingDegrees(from: origin, to: Coordinate(latitude: 0, longitude: -1)), 270, accuracy: 0.001, "west")
    }

    func testBearingToSamePointIsZero() {
        let origin = Coordinate(latitude: 10, longitude: 20)
        XCTAssertEqual(CompassMath.initialBearingDegrees(from: origin, to: origin), 0, accuracy: 0.001)
    }

    // MARK: - Angle normalization / wraparound

    func testNormalizedDegrees() {
        XCTAssertEqual(CompassMath.normalizedDegrees(0), 0, accuracy: 0.001)
        XCTAssertEqual(CompassMath.normalizedDegrees(360), 0, accuracy: 0.001)
        XCTAssertEqual(CompassMath.normalizedDegrees(-10), 350, accuracy: 0.001)
        XCTAssertEqual(CompassMath.normalizedDegrees(725), 5, accuracy: 0.001)
    }

    func testShortestAngleDifferenceWrapsAround() {
        XCTAssertEqual(CompassMath.shortestAngleDifference(from: 359, to: 1), 2, accuracy: 0.001)
        XCTAssertEqual(CompassMath.shortestAngleDifference(from: 1, to: 359), -2, accuracy: 0.001)
        XCTAssertEqual(CompassMath.shortestAngleDifference(from: 10, to: 350), -20, accuracy: 0.001)
        XCTAssertEqual(CompassMath.shortestAngleDifference(from: 90, to: 90), 0, accuracy: 0.001)
    }

    func testArrowRotation() {
        XCTAssertEqual(CompassMath.arrowRotationDegrees(bearing: 90, heading: 90), 0, accuracy: 0.001, "target dead ahead")
        XCTAssertEqual(CompassMath.arrowRotationDegrees(bearing: 0, heading: 90), 270, accuracy: 0.001, "facing east, target north = arrow left")
        XCTAssertEqual(CompassMath.arrowRotationDegrees(bearing: 0, heading: 359), 1, accuracy: 0.001)
        XCTAssertEqual(CompassMath.arrowRotationDegrees(bearing: 10, heading: 350), 20, accuracy: 0.001)
    }

    // MARK: - Heading smoothing

    func testSmoothedHeadingWrapsAroundNorth() {
        // Halfway (alpha 0.5) from 359° to 1° the short way is 0°, not 180°.
        XCTAssertEqual(CompassMath.smoothedHeading(previous: 359, newHeading: 1, alpha: 0.5), 0, accuracy: 0.001)
        XCTAssertEqual(CompassMath.smoothedHeading(previous: 350, newHeading: 10, alpha: 0.25), 355, accuracy: 0.001)
    }

    func testSmoothedHeadingBasics() {
        XCTAssertEqual(CompassMath.smoothedHeading(previous: 90, newHeading: 90, alpha: 0.25), 90, accuracy: 0.001)
        XCTAssertEqual(CompassMath.smoothedHeading(previous: 100, newHeading: 200, alpha: 0), 100, accuracy: 0.001, "alpha 0 keeps previous")
        XCTAssertEqual(CompassMath.smoothedHeading(previous: 100, newHeading: 200, alpha: 1), 200, accuracy: 0.001, "alpha 1 jumps to new")
    }

    // MARK: - Nearest-target selection + hysteresis

    func testSelectsNearestTarget() {
        let user = Coordinate(latitude: 0, longitude: 0)
        let far = equatorPoint(name: "far", metersEast: 2000)
        let near = equatorPoint(name: "near", metersEast: -500)
        let selection = CompassMath.selectTarget(from: user, targets: [far, near])
        XCTAssertEqual(selection?.target, near)
        XCTAssertEqual(selection?.distanceMeters ?? -1, 500, accuracy: 1)
        XCTAssertEqual(selection?.bearingDegrees ?? -1, 270, accuracy: 0.001, "west")
    }

    func testSelectTargetReturnsNilForEmptyTargets() {
        XCTAssertNil(CompassMath.selectTarget(from: Coordinate(latitude: 0, longitude: 0), targets: []))
    }

    func testHysteresisKeepsCurrentWhenRivalIsCloserByLessThan10m() {
        let user = Coordinate(latitude: 0, longitude: 0)
        let current = equatorPoint(name: "current", metersEast: 1000)   // 1000 m away
        let rival = equatorPoint(name: "rival", metersEast: -995)       // 995 m: closer by only 5 m
        let selection = CompassMath.selectTarget(from: user, targets: [current, rival], currentTarget: current)
        XCTAssertEqual(selection?.target, current, "5 m difference is within hysteresis, keep current")
    }

    func testHysteresisSwitchesWhenRivalIsCloserByMoreThan10m() {
        let user = Coordinate(latitude: 0, longitude: 0)
        let current = equatorPoint(name: "current", metersEast: 1000)   // 1000 m away
        let rival = equatorPoint(name: "rival", metersEast: -985)       // 985 m: closer by 15 m
        let selection = CompassMath.selectTarget(from: user, targets: [current, rival], currentTarget: current)
        XCTAssertEqual(selection?.target, rival, "15 m difference exceeds hysteresis, switch")
        XCTAssertEqual(selection?.distanceMeters ?? -1, 985, accuracy: 1)
    }

    func testNoCurrentTargetPicksNearest() {
        let user = Coordinate(latitude: 0, longitude: 0)
        let a = equatorPoint(name: "a", metersEast: 300)
        let b = equatorPoint(name: "b", metersEast: -100)
        let selection = CompassMath.selectTarget(from: user, targets: [a, b], currentTarget: nil)
        XCTAssertEqual(selection?.target, b)
    }

    // MARK: - Formatting

    func testFormatDistance() {
        XCTAssertEqual(CompassMath.formatDistance(meters: 0), "0 m")
        XCTAssertEqual(CompassMath.formatDistance(meters: 42.4), "42 m")
        XCTAssertEqual(CompassMath.formatDistance(meters: 999.4), "999 m")
        XCTAssertEqual(CompassMath.formatDistance(meters: 1000), "1.00 km")
        XCTAssertEqual(CompassMath.formatDistance(meters: 1500), "1.50 km")
        XCTAssertEqual(CompassMath.formatDistance(meters: 12_345), "12.35 km")
    }
}
