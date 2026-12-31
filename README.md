# GPXClimbs

Finds the climbs in a GPX or TCX file and says how long and how steep each one is. Swift, no dependencies, for iOS, macOS, watchOS, tvOS and Linux.

```swift
import GPXClimbs

let points = try TrackReader.points(contentsOf: url)
for climb in ClimbFinder().climbs(in: points) {
    print(climb.startKm, climb.lengthKm, climb.gainM, climb.avgGrade, climb.category?.rawValue ?? "")
}
```

## Install

```swift
.package(url: "https://github.com/bikingnetwork/GPXClimbs.git", from: "1.0.0")
```

## How a climb is found

1. Heights are put on an even 50 m grid and averaged over 300 m.
2. A slope of 2% is subtracted from the profile. What is left grows only where the road is steeper than that, so a long false flat before a pass does not end up in the climb.
3. Every rise of that new line is a candidate. It ends once the line has dropped by 30 m, so a short dip does not cut a pass in two and a real descent does.
4. Rises under 50 m, under 500 m of road or under 3% on average are left out.

The category comes from length in metres times average gradient: HC from 80,000, then 64,000, 32,000, 16,000 and 8,000 for category 4. Race organisers also look at where the climb comes in the stage, so theirs may differ.

`maxGrade` is the steepest half kilometre, not the steepest metre, because a single metre in a GPS file is mostly noise. Every limit is a property of `ClimbFinder`:

```swift
var finder = ClimbFinder()
finder.minGainM = 25
finder.smoothKm = 0.1
```

`profile(of:)` returns the smoothed profile if you want to draw it.

## Limits

- A file without heights gives an empty list. The [GPX editor](https://biking.network/gpx/) of Biking Network can add them.
- The foot and the top may be off by about 150 m because of the averaging.
- For walls under 500 m lower `minLengthKm`, `smoothKm` and `steepKm`.

## See also

The same method for JavaScript is in [gpx-climbs](https://github.com/bikingnetwork/gpx-climbs). Both are made by [Biking Network](https://biking.network), where you can see [famous climbs](https://biking.network/routes/) measured this way.

MIT licence.
