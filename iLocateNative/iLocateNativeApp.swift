import SwiftUI

@main
struct iLocateNativeApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject var shiftEditManager = ShiftEditManager()
    @StateObject var locationManager = LocationManager()
    @Environment(\.scenePhase) var scenePhase

    var body: some Scene {
        WindowGroup {
            ShiftHistoryView()
                .environmentObject(shiftEditManager)
                .environmentObject(locationManager)
                .onChange(of: scenePhase, initial: false) { oldPhase, newPhase in
                    if newPhase == .active {
                        if UserDefaults.standard.bool(forKey: "showShiftEditor") {
                            let start = UserDefaults.standard.double(forKey: "pendingStartTime")
                            let end = UserDefaults.standard.double(forKey: "pendingEndTime")

                            shiftEditManager.pendingStart = Date(timeIntervalSince1970: start)
                            shiftEditManager.pendingEnd = Date(timeIntervalSince1970: end)
                            shiftEditManager.showEditor = true
                        }
                    }
                }
        }
    }
}
