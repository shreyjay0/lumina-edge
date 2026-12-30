import Foundation

struct PlaybackPolicy {
    static let quietThreshold = 0.005
    private var newest = -Double.infinity
    private var loudAt = -Double.infinity

    static func delay(_ milliseconds: Double) -> Double {
        min(500, max(0, milliseconds)) / 1000
    }

    // Shortening the live delay can overtake already queued frames.
    mutating func accept(_ timestamp: Double, rms: Double, displayedAt: Double) -> Bool {
        guard timestamp > newest else { return false }
        newest = timestamp
        if rms >= Self.quietThreshold { loudAt = displayedAt }
        return true
    }

    func conserve(at now: Double, enabled: Bool, battery: Bool, lowPower: Bool) -> Bool {
        enabled && (battery || lowPower) && now - loudAt >= 1.5
    }
}
