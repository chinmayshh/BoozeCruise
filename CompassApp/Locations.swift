import Foundation

/// A single hard-coded destination the compass can point to.
struct LocationPoint: Identifiable, Equatable {
    let name: String
    let latitude: Double
    let longitude: Double

    /// Names must be unique in `Locations.all` — the name is the identity.
    var id: String { name }

    var coordinate: Coordinate {
        Coordinate(latitude: latitude, longitude: longitude)
    }
}

/// Hard-coded targets with nicknames (the app displays these names).
/// Coordinates are from Google Maps place listings for liquor shops in
/// North Delhi (Shalimar Bagh / Pitampura / Rohini) and South Delhi
/// (Okhla / Kalkaji). Entries marked closed are included on purpose —
/// Google's closed status is often outdated for Delhi vends.
/// There is deliberately no UI to add, edit, or import points.
///
/// Latitude/longitude are decimal degrees. Longitude is negative west of Greenwich.
enum Locations {
    static let all: [LocationPoint] = [
        // North Delhi — open
        LocationPoint(name: "Partyy", latitude: 28.7162464, longitude: 77.1637262),
        LocationPoint(name: "Cheers", latitude: 28.7222081, longitude: 77.1560037),
        LocationPoint(name: "Tipsy", latitude: 28.7184409, longitude: 77.1405663),
        LocationPoint(name: "High Spirits", latitude: 28.7124195, longitude: 77.1373546),
        LocationPoint(name: "Bottoms Up", latitude: 28.6930967, longitude: 77.1467414),
        LocationPoint(name: "Last Peg", latitude: 28.691873, longitude: 77.1491024),
        LocationPoint(name: "Happy Hour", latitude: 28.731872, longitude: 77.1275174),
        LocationPoint(name: "Breezer Point", latitude: 28.7023778, longitude: 77.1232396),
        LocationPoint(name: "Theka No. 1", latitude: 28.7437987, longitude: 77.1267156), // verify: one review says no shop here
        LocationPoint(name: "Peg Point", latitude: 28.7348586, longitude: 77.119369),
        LocationPoint(name: "Last Call", latitude: 28.7172797, longitude: 77.1145381),
        LocationPoint(name: "Adda", latitude: 28.7057062, longitude: 77.113423),

        // North Delhi — closed on Google (added anyway)
        LocationPoint(name: "Thana Pegs", latitude: 28.7163573, longitude: 77.156222), // permanently closed, Police Colony Shalimar Bagh, 0.73 km from Partyy
        LocationPoint(name: "Purani Peg", latitude: 28.7026685, longitude: 77.1580288), // permanently closed, Poorbi Shalimar Bagh, 1.61 km
        LocationPoint(name: "King Peg", latitude: 28.714173, longitude: 77.145695), // permanently closed, Ranikhet Pitampura, 1.77 km
        LocationPoint(name: "Pacific Pegs", latitude: 28.7057345, longitude: 77.1429813), // permanently closed, Pacific Mall Pitampura, 2.34 km
        LocationPoint(name: "Mall Pegs", latitude: 28.6989703, longitude: 77.1387225), // temporarily closed, Dakshini Pitampura, 3.10 km
        LocationPoint(name: "Gali Pegs", latitude: 28.7025703, longitude: 77.1335644), // permanently closed, GD Block Dakshini Pitampura, 3.31 km
        LocationPoint(name: "Rocky Pegs", latitude: 28.7146848, longitude: 77.1294519), // permanently closed, Rajapur Prashant Vihar, 3.35 km
        LocationPoint(name: "Samrat Spirits", latitude: 28.6872804, longitude: 77.1412471), // temporarily closed, Samrat Enclave Shakurpur, 3.90 km
        LocationPoint(name: "Plaza Pegs", latitude: 28.6881903, longitude: 77.1338547), // permanently closed, Times Plaza Pitampura, 4.27 km

        // South Delhi — Okhla / Kalkaji, open
        LocationPoint(name: "Phase Point", latitude: 28.5255223, longitude: 77.2742016),
        LocationPoint(name: "Pocket Pegs", latitude: 28.52742, longitude: 77.277248),
        LocationPoint(name: "Premium Pegs", latitude: 28.5323961, longitude: 77.2662424),
        LocationPoint(name: "Okhla Adda", latitude: 28.5361345, longitude: 77.2813039),
        LocationPoint(name: "South Pegs", latitude: 28.530806, longitude: 77.257245),

        // South Delhi — closed on Google (added anyway)
        LocationPoint(name: "Pocket D Pegs", latitude: 28.538267, longitude: 77.2725747), // permanently closed, Okhla Phase II, 1.43 km from Phase Point
        LocationPoint(name: "Block B Pegs", latitude: 28.5427891, longitude: 77.2527729), // temporarily closed, Kalkaji Block B, 2.84 km from Phase Point
    ]
}
