.pragma library
// Qt's SpringAnimation only moves every 16 ms, so it looks like 60 Hz on any screen. This finds a normal animation with the same bounce:
// how far it overshoots and when it first arrives, worked out from the same spring and damping.
var known = {}
function of(spring, damping) {
    var key = spring + " " + damping
    if (known[key]) return known[key]
    var w = Math.sqrt(spring / .016), z = Math.min(.95, damping / .016 / (2 * w)), d = w * Math.sqrt(1 - z * z)
    var peak = Math.exp(-Math.PI * z / Math.sqrt(1 - z * z)), arrives = (Math.PI - Math.acos(z)) / d
    var low = 0, high = 12
    for (var i = 0; i < 30; i++) { var s = (low + high) / 2; if (4 * s * s * s / (27 * (s + 1) * (s + 1)) < peak) low = s; else high = s }      // OutBack overshoots this far
    return known[key] = { time: Math.round(Math.min(900, 1000 * arrives * (low + 1))), over: low }
}
