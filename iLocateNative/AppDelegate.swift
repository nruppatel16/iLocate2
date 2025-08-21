import SwiftUI
import UserNotifications
import FirebaseCore
import FirebaseFirestore

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {

        FirebaseApp.configure() // ✅ Initialize Firebase
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    // ✅ Show banner even if app is foregrounded
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    // ✅ Handle Yes/No responses
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {

        switch response.actionIdentifier {
        case ACTION_YES_ID:
            print("✅ YES pressed — log shift to DB")

            let db = Firestore.firestore()
            let now = Date()
            let shiftData: [String: Any] = [
                "startTime": Timestamp(date: now.addingTimeInterval(-3600)),
                "endTime": Timestamp(date: now),
                "durationMinutes": 60
            ]

            db.collection("shifts").addDocument(data: shiftData) { error in
                if let error = error {
                    print("❌ Failed to log shift: \(error.localizedDescription)")
                } else {
                    print("✅ Shift logged successfully to Firestore")
                }
            }

        case ACTION_NO_ID:
            print("📝 NO pressed — open editable screen")

            let now = Date()
            let start = now.addingTimeInterval(-3600)
            let end = now

            // Save to UserDefaults so ContentView can show the editor
            UserDefaults.standard.set(start.timeIntervalSince1970, forKey: "pendingStartTime")
            UserDefaults.standard.set(end.timeIntervalSince1970, forKey: "pendingEndTime")
            UserDefaults.standard.set(true, forKey: "showShiftEditor")

        default:
            print("🔔 Notification tapped without button.")
        }

        completionHandler()
    }
}
