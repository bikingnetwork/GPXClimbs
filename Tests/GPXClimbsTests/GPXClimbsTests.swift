import Foundation
import XCTest
@testable import GPXClimbs

final class GPXClimbsTests: XCTestCase {
    func testSellaRondaGivesTheSameClimbsAsTheJavaScriptVersion() {
        let points = sella.enumerated().map { TrackPoint(lat: 0, lon: 0, ele: Double($1), km: Double($0) * 0.2) }
        let climbs = ClimbFinder().climbs(in: points)
        // start km, length km, gain m, average %, steepest %, category
        let expected: [(Double, Double, Double, Double, Double, String)] = [
            (0.35, 8.75, 590.0, 6.7, 9.0, "2"),
            (14.95, 5.25, 361.0, 6.9, 8.3, "2"),
            (25.85, 6.3, 421.0, 6.7, 7.6, "2"),
            (41.6, 3.8, 272.0, 7.2, 8.7, "3"),
        ]
        XCTAssertEqual(climbs.count, expected.count)
        for (c, e) in zip(climbs, expected) {
            XCTAssertEqual(c.startKm, e.0, accuracy: 0.006)
            XCTAssertEqual(c.lengthKm, e.1, accuracy: 0.006)
            XCTAssertEqual(c.gainM, e.2, accuracy: 0.51)
            XCTAssertEqual(c.avgGrade, e.3, accuracy: 0.051)
            XCTAssertEqual(c.maxGrade, e.4, accuracy: 0.051)
            XCTAssertEqual(c.category?.rawValue ?? "", e.5)
        }
    }

    func testReadsGPXAndPrefersTheTrack() {
        let gpx = """
        <gpx><rte><rtept lat="1" lon="1"/></rte><trk><trkseg>
        <trkpt lat="45.0" lon="7.0"><ele>500</ele></trkpt>
        <trkpt lon='7.0' lat='45.01'><ele> 510.5 </ele></trkpt>
        <trkpt lat="45.02" lon="7.0"/>
        <trkpt lat="99" lon="7.0"><ele>1</ele></trkpt>
        </trkseg></trk></gpx>
        """
        let p = TrackReader.points(from: Data(gpx.utf8))
        XCTAssertEqual(p.count, 3)
        XCTAssertEqual(p[1].ele, 510.5)
        XCTAssertNil(p[2].ele)
        XCTAssertEqual(p[2].km, 2.2239, accuracy: 0.001)
    }

    func testReadsARouteAndTCX() {
        XCTAssertEqual(TrackReader.points(from: Data(#"<gpx><rte><rtept lat="1" lon="2"><ele>3</ele></rtept></rte></gpx>"#.utf8)).count, 1)
        let tcx = "<Track><Trackpoint><Position><LatitudeDegrees>46.5</LatitudeDegrees><LongitudeDegrees>11.8</LongitudeDegrees></Position><AltitudeMeters>1568</AltitudeMeters></Trackpoint><Trackpoint><Time>no fix</Time></Trackpoint></Track>"
        let p = TrackReader.points(from: Data(tcx.utf8))
        XCTAssertEqual(p.count, 1)
        XCTAssertEqual(p[0].ele, 1568)
    }

    func testOddInputGivesNothing() {
        for text in ["", "<", "<gpx>", "not xml"] {
            XCTAssertTrue(ClimbFinder().climbs(in: TrackReader.points(from: Data(text.utf8))).isEmpty)
        }
        let still = Array(repeating: TrackPoint(lat: 1, lon: 1, ele: 5, km: 0), count: 3)
        XCTAssertTrue(ClimbFinder().climbs(in: still).isEmpty)
    }
}

/// Heights of the Sella Ronda road, one every 200 m.
private let sella = [
    1527, 1523, 1525, 1532, 1539, 1544, 1560, 1576, 1591, 1608, 1625, 1637, 1649, 1663, 1674, 1688,
    1702, 1716, 1728, 1741, 1756, 1770, 1784, 1798, 1811, 1824, 1839, 1853, 1866, 1880, 1897, 1911,
    1922, 1936, 1954, 1971, 1992, 2005, 2017, 2028, 2044, 2055, 2068, 2083, 2097, 2112, 2119, 2111,
    2098, 2082, 2071, 2060, 2045, 2032, 2019, 2011, 2012, 2011, 2013, 2015, 2015, 2016, 2017, 2018,
    2019, 2010, 1995, 1981, 1966, 1949, 1934, 1922, 1906, 1892, 1878, 1875, 1893, 1909, 1925, 1931,
    1937, 1941, 1955, 1973, 1989, 2006, 2022, 2038, 2054, 2070, 2087, 2103, 2119, 2135, 2152, 2168,
    2181, 2194, 2207, 2219, 2229, 2244, 2236, 2224, 2208, 2190, 2176, 2164, 2144, 2126, 2109, 2093,
    2079, 2063, 2047, 2029, 2012, 1998, 1980, 1962, 1944, 1926, 1909, 1890, 1876, 1867, 1853, 1845,
    1823, 1808, 1821, 1836, 1851, 1864, 1877, 1891, 1906, 1919, 1933, 1944, 1958, 1974, 1986, 2000,
    2013, 2027, 2038, 2053, 2066, 2076, 2088, 2103, 2115, 2130, 2146, 2161, 2174, 2189, 2203, 2216,
    2230, 2239, 2233, 2216, 2206, 2197, 2183, 2167, 2151, 2138, 2124, 2113, 2098, 2086, 2071, 2060,
    2046, 2030, 2016, 2005, 1992, 1977, 1966, 1951, 1937, 1924, 1904, 1890, 1875, 1863, 1851, 1834,
    1822, 1806, 1796, 1780, 1762, 1746, 1733, 1720, 1705, 1689, 1675, 1661, 1642, 1629, 1617, 1602,
    1601, 1609, 1623, 1635, 1652, 1665, 1685, 1698, 1717, 1736, 1749, 1764, 1785, 1797, 1814, 1828,
    1848, 1862, 1869, 1877, 1877, 1865, 1849, 1838, 1831, 1819, 1806, 1792, 1777, 1763, 1756, 1743,
    1731, 1719, 1705, 1697, 1695, 1690, 1678, 1661, 1643, 1629, 1614, 1599, 1584, 1568, 1556, 1541,
    1532,
]
