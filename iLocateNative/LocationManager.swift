import Foundation
import CoreLocation
import UserNotifications
import iLocateNative


let workplaceLatitude = 43.797289
let workplaceLongitude = -79.525954

let outerRadius: Double = 1000  // 1 km
let innerRadius: Double = 200   // 200 meters



class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()

    @Published var location: CLLocation?
    @Published var isInsideOuterGeofence = false
    @Published var isInsideInnerGeofence = false
    @Published var shiftStartTime: Date?
    @Published var isTrackingHour = false
    @Published var timeSinceEntry: TimeInterval = 0
    @Published var hasCompletedHour: Bool = false

    private var stayTimer: Timer?
    private var tickTimer: Timer?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.requestAlwaysAuthorization()
        manager.startUpdatingLocation()

        // ✅ Step 1: Register notification actions BEFORE permission
        let yesAction = UNNotificationAction(
            identifier: ACTION_YES_ID,
            title: "Yes",
            options: [.authenticationRequired]
        )

        let noAction = UNNotificationAction(
            identifier: ACTION_NO_ID,
            title: "No",
            options: [.foreground]  // opens app
        )

        let category = UNNotificationCategory(
            identifier: SHIFT_CATEGORY_ID,
            actions: [yesAction, noAction],
            intentIdentifiers: [],
            options: []
        )

        UNUserNotificationCenter.current().setNotificationCategories([category])

        // ✅ Step 2: Now request permission
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                print("🔔 Notification permission granted")
            } else if let error = error {
                print("❌ Notification permission error: \(error.localizedDescription)")
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let currentLocation = locations.last else { return }
        location = currentLocation

        let distance = distanceFromWork(currentLocation)
        print("📍 Distance from workplace: \(distance) meters")

        if distance <= outerRadius {
            if !isInsideOuterGeofence {
                print("✅ Entered 1km geofence")
                isInsideOuterGeofence = true
            }

            if distance <= innerRadius {
                if !isInsideInnerGeofence {
                    print("🟢 Entered 200m geofence — starting tracking")
                    isInsideInnerGeofence = true
                    startOneHourTracking()
                }
            } else {
                if isInsideInnerGeofence {
                    print("🔴 Left 200m geofence before 1 hour — canceling")
                    cancelTracking()
                }
            }
        } else {
            if isInsideOuterGeofence {
                print("❌ Left 1km geofence")
                isInsideOuterGeofence = false
                cancelTracking()
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("❌ Location error: \(error.localizedDescription)")
    }

    func distanceFromWork(_ currentLocation: CLLocation) -> CLLocationDistance {
        let workplaceLocation = CLLocation(latitude: workplaceLatitude, longitude: workplaceLongitude)
        return currentLocation.distance(from: workplaceLocation)
    }

    private func startOneHourTracking() {
        if isTrackingHour { return }

        isTrackingHour = true
        shiftStartTime = Date()
        timeSinceEntry = 0
        hasCompletedHour = false

        // Tick every second
        tickTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self, let entry = self.shiftStartTime else { return }
            self.timeSinceEntry = Date().timeIntervalSince(entry)
        }

        // Simulate full hour with 30s timer for testing
        stayTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: false) { [weak self] _ in
            guard let self = self else { return }
            self.hasCompletedHour = true
            print("✅ Completed 1 hour inside 200m (30s test) — Simulating exit.")
            self.cancelTracking()  // simulate exit
        }
    }

    private func cancelTracking() {
        if hasCompletedHour, let startTime = shiftStartTime {
            let now = Date()
            let roundedStart = floorToNearestHour(startTime)
            let roundedEnd = floorToNearestHour(now)

            let formatter = DateFormatter()
            formatter.timeStyle = .short

            let startStr = formatter.string(from: roundedStart)
            let endStr = formatter.string(from: roundedEnd)

            triggerShiftNotification(start: startStr, end: endStr)
        }

        isTrackingHour = false
        shiftStartTime = nil
        timeSinceEntry = 0
        hasCompletedHour = false

        stayTimer?.invalidate()
        tickTimer?.invalidate()
        stayTimer = nil
        tickTimer = nil
        isInsideInnerGeofence = false
    }

    private func triggerShiftNotification(start: String, end: String) {
        let content = UNMutableNotificationContent()
        content.title = "Log your shift?"
        content.body = "You stayed from \(start) to \(end). Do you want to log this shift?"
        content.sound = UNNotificationSound.default
        content.categoryIdentifier = SHIFT_CATEGORY_ID  // ✅ must be BEFORE request

        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Notification error: \(error.localizedDescription)")
            } else {
                print("✅ Notification scheduled")
            }
        }
    }

    private func floorToNearestHour(_ date: Date) -> Date {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month, .day, .hour], from: date)
        return calendar.date(from: components)!
    }
}
