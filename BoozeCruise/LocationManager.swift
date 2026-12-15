import CoreLocation
import Foundation

/// Owns all CoreLocation work: live GPS position and compass heading.
/// Views only observe the published state. Delegate callbacks are delivered
/// on the main run loop (no custom delegate queue is set), so publishing
/// directly from them is safe for SwiftUI.
final class LocationManager: NSObject, ObservableObject {

    // MARK: - Published state

    @Published private(set) var userCoordinate: Coordinate?
    /// Horizontal GPS accuracy in meters; nil when unknown/invalid.
    @Published private(set) var horizontalAccuracyMeters: Double?
    /// Smoothed heading in degrees (true heading when available, else magnetic).
    @Published private(set) var headingDegrees: Double?
    /// Heading accuracy as reported by CoreLocation; negative means invalid.
    @Published private(set) var headingAccuracyDegrees: Double?
    @Published private(set) var currentTarget: LocationPoint?
    @Published private(set) var targetDistanceMeters: Double?
    @Published private(set) var targetBearingDegrees: Double?
    @Published private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published private(set) var isLocationServicesEnabled: Bool = CLLocationManager.locationServicesEnabled()
    @Published private(set) var lastErrorMessage: String?

    // MARK: - Derived

    var hasHeading: Bool { headingDegrees != nil }

    var isAuthorized: Bool {
        authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways
    }

    /// True when a heading exists but CoreLocation reports it as poor
    /// (invalid/<0, unknown, or worse than ~15°) — i.e. show the calibrate hint.
    var needsCompassCalibration: Bool {
        guard headingDegrees != nil else { return false }
        guard let accuracy = headingAccuracyDegrees else { return true }
        return accuracy < 0 || accuracy > 15
    }

    /// Rotation for the on-screen arrow: (bearing - heading), normalized.
    var arrowRotationDegrees: Double? {
        guard let bearing = targetBearingDegrees, let heading = headingDegrees else { return nil }
        return CompassMath.arrowRotationDegrees(bearing: bearing, heading: heading)
    }

    // MARK: - Setup

    private let manager = CLLocationManager()
    private let smoothingAlpha = CompassMath.defaultSmoothingAlpha

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 1.0   // re-evaluate roughly every meter moved
        manager.headingFilter = 1.0    // report heading changes of ~1°
        authorizationStatus = manager.authorizationStatus
    }

    /// Call once on launch. Requests When-In-Use permission if undetermined,
    /// then starts updates now (if already authorized) or as soon as the
    /// authorization callback fires after the user grants it.
    func start() {
        isLocationServicesEnabled = CLLocationManager.locationServicesEnabled()
        authorizationStatus = manager.authorizationStatus

        switch authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
            startUpdatingIfAuthorized()
        case .authorizedWhenInUse, .authorizedAlways:
            startUpdatingIfAuthorized()
        case .denied, .restricted:
            break // The view tells the user how to fix this in Settings.
        @unknown default:
            break
        }
    }

    private func startUpdatingIfAuthorized() {
        guard manager.authorizationStatus == .authorizedWhenInUse
            || manager.authorizationStatus == .authorizedAlways else { return }
        manager.startUpdatingLocation()
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        }
    }

    // MARK: - Target re-evaluation (every location update)

    private func reevaluateTarget() {
        guard let user = userCoordinate,
              let selection = CompassMath.selectTarget(from: user,
                                                       targets: Locations.all,
                                                       currentTarget: currentTarget) else { return }
        currentTarget = selection.target
        targetDistanceMeters = selection.distanceMeters
        targetBearingDegrees = selection.bearingDegrees
    }
}

// MARK: - CLLocationManagerDelegate

extension LocationManager: CLLocationManagerDelegate {

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        isLocationServicesEnabled = CLLocationManager.locationServicesEnabled()
        if isAuthorized {
            startUpdatingIfAuthorized()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        userCoordinate = Coordinate(latitude: location.coordinate.latitude,
                                      longitude: location.coordinate.longitude)
        horizontalAccuracyMeters = location.horizontalAccuracy >= 0 ? location.horizontalAccuracy : nil
        reevaluateTarget()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let rawDegrees: Double
        let accuracy: Double
        // CoreLocation exposes a single headingAccuracy for the measurement.
        if newHeading.trueHeading >= 0 {
            rawDegrees = newHeading.trueHeading
            accuracy = newHeading.headingAccuracy
        } else if newHeading.magneticHeading >= 0 {
            rawDegrees = newHeading.magneticHeading
            accuracy = newHeading.headingAccuracy
        } else {
            return
        }

        headingAccuracyDegrees = accuracy
        if let previous = headingDegrees {
            headingDegrees = CompassMath.smoothedHeading(previous: previous,
                                                         newHeading: rawDegrees,
                                                         alpha: smoothingAlpha)
        } else {
            headingDegrees = CompassMath.normalizedDegrees(rawDegrees)
        }
        // No target re-evaluation needed here: the target depends on position,
        // not heading. The arrow rotates because arrowRotationDegrees is derived
        // from the newly published headingDegrees.
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        lastErrorMessage = error.localizedDescription
    }
}
