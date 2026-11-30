import Foundation

/// Burns CPU on the calling thread for roughly `microseconds`.
///
/// Stands in for the real work a body might do (layout math, string building,
/// image resizing…) so each wasted re-render is big enough to see in
/// Instruments. Called from `body`, so it runs on the main thread, which is
/// where SwiftUI body updates run.
enum Workload {
    @inline(never)
    static func simulate(microseconds: Int) {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .microseconds(microseconds))
        var spins: UInt64 = 0
        while clock.now < deadline { spins &+= 1 }
        if spins == .max { print(spins) } // keep the loop from being optimized away
    }
}

/// Counts how often each view's body runs.
///
/// Deliberately *not* observable: writing observed state from inside `body`
/// would schedule another update. Each card reads its own count while it is
/// rendering, so a card that doesn't re-render keeps showing its old number,
/// which is exactly the point.
final class RenderCounter {
    static let shared = RenderCounter()

    private var counts: [String: Int] = [:]

    @discardableResult
    func tick(_ name: String) -> Int {
        counts[name, default: 0] += 1
        return counts[name]!
    }

    func reset() {
        counts = [:]
    }
}

/// `Self._printChanges()` floods the console at 60 Hz, so it's opt-in:
/// add `-printChanges YES` to the scheme's launch arguments.
enum PrintChanges {
    static let enabled = UserDefaults.standard.bool(forKey: "printChanges")
}
