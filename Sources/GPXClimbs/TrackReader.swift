import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif

/// Reads the points of a GPX or TCX file.
public enum TrackReader {
    /// A recorded track wins over a planned route in the same file. A broken file gives the points read before the error.
    public static func points(from data: Data) -> [TrackPoint] {
        let reader = Reader()
        let parser = XMLParser(data: data)
        parser.delegate = reader
        parser.parse()
        return reader.track.isEmpty ? reader.route : reader.track
    }

    public static func points(contentsOf url: URL) throws -> [TrackPoint] {
        points(from: try Data(contentsOf: url))
    }

    /// Distance between two places given in degrees, km.
    public static func distanceKm(from a: (lat: Double, lon: Double), to b: (lat: Double, lon: Double)) -> Double {
        let rad = Double.pi / 180
        let x = pow(sin((b.lat - a.lat) * rad / 2), 2)
            + cos(a.lat * rad) * cos(b.lat * rad) * pow(sin((b.lon - a.lon) * rad / 2), 2)
        return 2 * 6371 * asin(min(1, x.squareRoot()))
    }

    private final class Reader: NSObject, XMLParserDelegate {
        var track: [TrackPoint] = [], route: [TrackPoint] = []
        private var lat: Double?, lon: Double?, ele: Double?
        private var inside = false
        private var text = ""

        func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
                    qualifiedName: String?, attributes: [String: String] = [:]) {
            text = ""
            guard ["trkpt", "rtept", "Trackpoint"].contains(name) else { return }
            inside = true
            lat = attributes["lat"].flatMap(number)
            lon = attributes["lon"].flatMap(number)
            ele = nil
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) { text += string }

        func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
            guard inside else { return }
            switch name {
            case "ele", "AltitudeMeters": ele = number(text)
            case "LatitudeDegrees": lat = number(text)
            case "LongitudeDegrees": lon = number(text)
            case "trkpt", "Trackpoint": add(to: &track)
            case "rtept": add(to: &route)
            default: break
            }
        }

        private func number(_ s: String) -> Double? {
            Double(s.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isFinite ? $0 : nil }
        }

        private func add(to list: inout [TrackPoint]) {
            inside = false
            guard let lat, let lon, abs(lat) <= 90, abs(lon) <= 180 else { return }
            let km = list.last.map { $0.km + distanceKm(from: ($0.lat, $0.lon), to: (lat, lon)) } ?? 0
            list.append(TrackPoint(lat: lat, lon: lon, ele: ele, km: km))
        }
    }
}
