import Foundation

enum ShiftModel {
    struct Shift: Identifiable {
        var id: String
        var startTime: Date
        var endTime: Date
        var durationMinutes: Int
    }
}
