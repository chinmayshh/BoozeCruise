# BoozeCruise — nearest liquor-store compass (SwiftUI, iOS 16+)

A native iPhone compass that always points at the nearest of a hard-coded
list of liquor stores, shown by nickname (Partyy, Cheers, Happy Hour…).
Turn the phone and the arrow turns with you; walk closer to another store
and the target switches (with 10 m hysteresis so it doesn't flicker).

No backend, no third-party dependencies, no location data leaves the phone.

## Edit the places (the only edit you normally need)

Open `BoozeCruise/Locations.swift` and edit the `Locations.all` array —
currently 28 nicknamed liquor-store points in North Delhi
(Shalimar Bagh / Pitampura / Rohini) and South Delhi (Okhla / Kalkaji),
including a few marked closed on Google:

```swift
LocationPoint(name: "Partyy", latitude: 28.7162464, longitude: 77.1637262),
```

Decimal degrees; longitude is negative west of Greenwich. Names must be unique
(the name is each point's identity).

## Run it on a physical iPhone

The compass does not work in the Simulator (it has no compass hardware, and
simulated locations provide no heading), so run it on a real iPhone.

### 0. On your Mac (once)

1. Install **Xcode** from the Mac App Store (free; it's large — let it finish
   and open it once).
2. Open `BoozeCruise.xcodeproj` in Xcode (double-click it in Finder).

### 1. Signing with a free Apple ID (no paid developer account needed)

1. In Xcode: **Settings → Accounts → + → Apple ID**, sign in with your Apple ID.
2. Select the **BoozeCruise** target in the left navigator → **Signing & Capabilities**.
3. Tick **Automatically manage signing** and choose your **Personal Team**.
4. The bundle ID is intentionally `com.chinmaysharma.CompassApp` (unchanged from
   earlier builds so the app updates in place). If Xcode complains it is
   taken/invalid, change it to something else unique and yours, e.g.
   `com.yourname.boozecruise` (Project → BoozeCruise target → Signing & Capabilities → Bundle Identifier).

Free provisioning notes: the installed app **expires after 7 days** — just
reconnect the iPhone and press Run again to renew it. Delete the old copy first
if iOS complains about an expired profile.

### 2. On your iPhone (once)

1. **Enable Developer Mode** (required on iOS 16+): *Settings → Privacy &
   Security → Developer Mode → On*, then restart the phone and tap **Turn On**.
2. Connect the iPhone to the Mac with a cable (or pair it over Wi‑Fi in
   Xcode's *Window → Devices and Simulators*). Unlock the phone and tap
   **Trust This Computer** if asked.
3. The first time you launch a sideloaded build, iOS may ask you to trust the
   developer profile: *Settings → General → VPN & Device Management →* your
   Apple ID entry → **Trust**.

### 3. Run

1. In Xcode's toolbar, pick your iPhone as the run destination (not a Simulator).
2. **Product → Run** (⌘R).
3. On the phone, when prompted, allow location **While Using the App**.

### 4. Use it outdoors

- Go outside, away from buildings, for a good GPS fix (watch the
  "GPS accuracy: ±… m" line shrink).
- Hold the phone flat and move it in a **figure‑8** to calibrate the compass,
  especially if you see "Calibrate compass…".
- The big yellow arrow points at the nearest place: it stays centred when
  you're facing it. The name and distance are at the top (m under 1 km,
  km above). Walk toward the other place — once you're >10 m closer to it,
  the target (and arrow) switch to it.
- Keep metal cases, magnets, and speakers away from the phone while using it.
- The screen stays awake while the app is open. Portrait only, by design.

## Tests

In Xcode: **Product → Test** (⌘U). `BoozeCruiseTests/CompassMathTests.swift`
covers haversine distance, cardinal bearings, 359°→0° wraparound, heading
smoothing, hysteresis, and distance formatting.

## Troubleshooting

| Symptom | Fix |
|---|---|
| "Location permission denied" / services off | The app shows a button to open Settings; enable *While Using the App* under *Privacy & Security → Location Services*. |
| "No heading available" | You're on the Simulator or a device with no compass — run on a physical iPhone. |
| Arrow greyed out / "No heading yet" | Hold flat, figure‑8 calibration, outdoors, away from magnets/metal. |
| Stuck on "Waiting for GPS fix…" | Go outdoors; make sure Location Services are on system-wide. |
| App disappears after ~7 days | Normal for free signing — reconnect and press ⌘R again. |
| Xcode signing error | Pick your Personal Team and use a unique bundle ID (step 1.4). |

## Project layout

| File | What it does |
|---|---|
| `BoozeCruise/Locations.swift` | The hard-coded target array (nicknamed store points) — edit this. |
| `BoozeCruise/CompassMath.swift` | Pure functions: haversine, initial bearing, wraparound-safe smoothing, nearest-with-hysteresis, formatting. Unit-tested. |
| `BoozeCruise/LocationManager.swift` | `ObservableObject` wrapping `CLLocationManager` (best accuracy, 1° heading filter, true heading with magnetic fallback, low-pass smoothing α = 0.25). |
| `BoozeCruise/ContentView.swift` | The big orange arrow, target nickname/distance, GPS accuracy, calibration hint, and permission/service-off messages. |
| `BoozeCruise/BoozeCruiseApp.swift` | App entry; keeps the screen awake. |
| `BoozeCruise/Info.plist` | `CFBundleDisplayName` (BoozeCruise), `NSLocationWhenInUseUsageDescription`, portrait-only orientations. |
| `project.yml` | XcodeGen spec used to generate the `.xcodeproj` (optional — regenerate with `brew install xcodegen && xcodegen generate`). You don't need XcodeGen to open the project. |
