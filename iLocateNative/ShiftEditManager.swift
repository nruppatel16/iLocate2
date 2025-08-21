import Foundation

class ShiftEditManager: ObservableObject {
    @Published var showEditor = false
    @Published var pendingStart = Date()
    @Published var pendingEnd = Date()

    init() {
        if UserDefaults.standard.bool(forKey: "showShiftEditor") {
            let start = UserDefaults.standard.double(forKey: "pendingStartTime")
            let end = UserDefaults.standard.double(forKey: "pendingEndTime")
            pendingStart = Date(timeIntervalSince1970: start)
            pendingEnd = Date(timeIntervalSince1970: end)
            showEditor = true

            // Reset flag
            UserDefaults.standard.set(false, forKey: "showShiftEditor")
        }
    }
}
