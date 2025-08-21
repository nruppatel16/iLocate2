import SwiftUI
import UserNotifications
import CoreLocation

struct ContentView: View {
    @EnvironmentObject var shiftEditManager: ShiftEditManager

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("📦 Notification Test")
                    .font(.title)

                Button("🔔 Send Test Notification with Yes/No") {
                    sendTestNotification()
                }

                NavigationLink(destination: ShiftCalendarView()) {
                    Text("📅 View Shift History")
                        .foregroundColor(.white)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(8)
                }
            }
            .sheet(isPresented: $shiftEditManager.showEditor) {
                ShiftConfirmationView(
                    startTime: shiftEditManager.pendingStart,
                    endTime: shiftEditManager.pendingEnd
                )
            }
            .onAppear {
                setupNotificationActions()
                requestNotificationPermission()
            }
            .padding()
            .navigationTitle("iLocate Native")
            
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink(destination: PaySettingsView()) {
                        Image(systemName: "gear")
                    }
                }
            }

        }
    }

    func setupNotificationActions() {
        let yesAction = UNNotificationAction(identifier: ACTION_YES_ID, title: "Yes", options: [])
        let noAction = UNNotificationAction(identifier: ACTION_NO_ID, title: "No", options: [.foreground])

        let category = UNNotificationCategory(
            identifier: SHIFT_CATEGORY_ID,
            actions: [yesAction, noAction],
            intentIdentifiers: [],
            options: []
        )

        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                print("✅ Permission granted")
            } else if let error = error {
                print("❌ Permission error: \(error.localizedDescription)")
            }
        }
    }

    func sendTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Log your shift?"
        content.body = "You stayed from 16:00 to 17:00. Log this shift?"
        content.sound = .default
        content.categoryIdentifier = SHIFT_CATEGORY_ID

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Notification error: \(error.localizedDescription)")
            } else {
                print("✅ Test notification scheduled")
            }
        }
    }
}

