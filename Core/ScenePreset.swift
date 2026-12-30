import Foundation

enum StageMode: String, Codable, CaseIterable {
    case ambient = "Ambient", dj = "DJ", auto = "Smart Auto"
}

struct ScenePreset: Codable, Identifiable {
    var id = UUID()
    var name = ""
    var mode = StageMode.dj
    var palette = "Aurora"
    var intensity = 0.94
    static let sensitivityRange = 0.25...3.0
    static let sensitivityStep = 0.05
    var sensitivity = 1.0

    mutating func adjustSensitivity(by steps: Int) {
        let next = ((sensitivity / Self.sensitivityStep).rounded() + Double(steps)) * Self.sensitivityStep
        sensitivity = min(Self.sensitivityRange.upperBound, max(Self.sensitivityRange.lowerBound, next))
    }

    static let palettes = ["Aurora", "Ember", "Ultraviolet", "Glacier"]
    var hue: Double {
        switch palette {
        case "Ember": return 0.02
        case "Ultraviolet": return 0.76
        case "Glacier": return 0.57
        default: return 0.41
        }
    }
}
