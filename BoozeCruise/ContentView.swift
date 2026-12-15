import CoreLocation
import SwiftUI
import UIKit

/// Minimal, high-contrast compass view: one large arrow, the current target
/// name + distance, and small status lines (GPS accuracy, calibration,
/// permission/service problems). Portrait only — enforced in Info.plist.
struct ContentView: View {
    @StateObject private var locationManager = LocationManager()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 24) {
                header
                arrow
                statusSection
                Spacer()
            }
            .padding()
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            locationManager.start()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    // MARK: - Header: target name + distance

    private var header: some View {
        VStack(spacing: 8) {
            if let target = locationManager.currentTarget {
                Text(target.name)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)

                if let distance = locationManager.targetDistanceMeters {
                    Text(CompassMath.formatDistance(meters: distance))
                        .font(.system(size: 48, weight: .semibold, design: .monospaced))
                        .foregroundColor(.orange)
                }
            } else {
                Text("Compass")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("Waiting for GPS fix…")
                    .font(.title3)
                    .foregroundColor(.white.opacity(0.8))
            }
        }
        .padding(.top, 16)
    }

    // MARK: - Center arrow

    private var arrow: some View {
        let rotation = locationManager.arrowRotationDegrees
        return ZStack {
            Circle()
                .stroke(Color.white.opacity(0.25), lineWidth: 2)
                .frame(width: 260, height: 260)

            Image(systemName: "arrow.up")
                .font(.system(size: 170, weight: .bold))
                .foregroundColor(.orange)
                .rotationEffect(.degrees(rotation ?? 0))
                .opacity(rotation == nil ? 0.35 : 1.0)
                // Deliberately no .animation on the rotation: headings arrive
                // every ~1°, and animating across the 359°/0° wrap would spin
                // the long way round.
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(arrowAccessibilityLabel)
    }

    private var arrowAccessibilityLabel: String {
        if let target = locationManager.currentTarget {
            return "Arrow pointing to \(target.name)"
        }
        return "Compass arrow"
    }

    // MARK: - Status: accuracy, calibration, errors

    private var statusSection: some View {
        VStack(spacing: 10) {
            gpsAccuracyText

            if let bearing = locationManager.targetBearingDegrees,
               let heading = locationManager.headingDegrees {
                Text(String(format: "Bearing %.0f° · Heading %.0f°", bearing, heading))
                    .font(.footnote.monospacedDigit())
                    .foregroundColor(.white.opacity(0.6))
            }

            messageView
        }
        .multilineTextAlignment(.center)
    }

    private var gpsAccuracyText: some View {
        Text(gpsAccuracyString)
            .font(.callout)
            .foregroundColor(.white.opacity(0.85))
    }

    private var gpsAccuracyString: String {
        if let accuracy = locationManager.horizontalAccuracyMeters {
            return String(format: "GPS accuracy: ±%.0f m", accuracy)
        }
        return locationManager.isAuthorized && locationManager.isLocationServicesEnabled
            ? "GPS accuracy: waiting…"
            : "GPS accuracy: —"
    }

    /// One clear message for each failure mode, in priority order.
    @ViewBuilder
    private var messageView: some View {
        if !locationManager.isLocationServicesEnabled {
            warningText("Location Services are turned off. Turn them on in Settings > Privacy & Security > Location Services.")
            openSettingsButton
        } else if locationManager.authorizationStatus == .denied
            || locationManager.authorizationStatus == .restricted {
            warningText("Location permission denied. Allow “While Using the App” in Settings > Privacy & Security > Location Services > BoozeCruise.")
            openSettingsButton
        } else if locationManager.authorizationStatus == .notDetermined {
            infoText("Waiting for location permission… tap “Allow While Using App” when prompted.")
        } else if !CLLocationManager.headingAvailable() {
            warningText("No heading available: this device has no compass. The Simulator has no compass either — run on a physical iPhone.")
        } else if !locationManager.hasHeading {
            infoText("No heading yet. Hold the iPhone flat and move it in a figure-8, away from metal and magnets.")
        } else if locationManager.needsCompassCalibration {
            Text("Calibrate compass: move your iPhone in a figure-8, away from metal cases, magnets, and speakers.")
                .font(.callout.weight(.semibold))
                .foregroundColor(.orange)
        }

        if locationManager.userCoordinate == nil,
           locationManager.isAuthorized,
           locationManager.isLocationServicesEnabled,
           let error = locationManager.lastErrorMessage {
            infoText("Location error: \(error)")
        }
    }

    private func warningText(_ string: String) -> some View {
        Text(string)
            .font(.callout.weight(.semibold))
            .foregroundColor(.orange)
    }

    private func infoText(_ string: String) -> some View {
        Text(string)
            .font(.callout)
            .foregroundColor(.white.opacity(0.85))
    }

    private var openSettingsButton: some View {
        Button("Open Settings") {
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        }
        .buttonStyle(.bordered)
        .tint(.orange)
    }
}

#Preview {
    ContentView()
}
