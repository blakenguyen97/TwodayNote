// Writes Sounds/TwodayNote-Reminder.wav: the reminder chime. Two quick rising
// runs of bell notes (G5 C6 E6 G6), unlike the Mac's one-note alerts, so a
// reminder stands out from other notifications. About 2 s, 16-bit mono.
//   swift tools/make_sound.swift
import Foundation

let rate = 44_100.0
let length = 2.0
var samples = [Double](repeating: 0, count: Int(rate * length))

/// One bell strike: a few partials, the higher ones fading faster.
func strike(_ frequency: Double, at start: Double, gain: Double, decay: Double = 0.42) {
    let partials: [(ratio: Double, amp: Double, decay: Double)] = [
        (1, 1, decay), (2, 0.32, decay * 0.6), (2.76, 0.14, decay * 0.35), (3, 0.1, decay * 0.4), (5.4, 0.05, decay * 0.2),
    ]
    let first = Int(start * rate)
    for i in first..<samples.count {
        let t = Double(i - first) / rate
        let attack = min(1, t / 0.004)
        var value = 0.0
        for p in partials {
            value += p.amp * exp(-t / p.decay) * sin(2 * .pi * frequency * p.ratio * t)
        }
        samples[i] += gain * attack * value
        if t > decay * 8 { break }
    }
}

let notes = [783.99, 1046.5, 1318.51, 1567.98]
for (round, offset) in [0.0, 0.62].enumerated() {
    for (n, note) in notes.enumerated() {
        let last = n == notes.count - 1
        strike(note, at: offset + Double(n) * 0.1, gain: round == 0 ? 0.8 : 1, decay: last && round == 1 ? 0.7 : 0.42)
    }
}

let peak = samples.map(abs).max() ?? 1
let pcm = samples.map { Int16(max(-1, min(1, $0 / peak * 0.85)) * Double(Int16.max)) }

var data = Data()
func put<T: FixedWidthInteger>(_ value: T) { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
data.append(contentsOf: Array("RIFF".utf8)); put(UInt32(36 + pcm.count * 2))
data.append(contentsOf: Array("WAVE".utf8))
data.append(contentsOf: Array("fmt ".utf8)); put(UInt32(16)); put(UInt16(1)); put(UInt16(1))
put(UInt32(rate)); put(UInt32(rate) * 2); put(UInt16(2)); put(UInt16(16))
data.append(contentsOf: Array("data".utf8)); put(UInt32(pcm.count * 2))
for s in pcm { put(s) }

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let out = root.appending(path: "Sounds/TwodayNote-Reminder.wav")
try FileManager.default.createDirectory(at: out.deletingLastPathComponent(), withIntermediateDirectories: true)
try data.write(to: out)
print("wrote \(out.path)")
