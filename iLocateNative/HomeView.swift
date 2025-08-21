import SwiftUI
import CoreLocation

struct HomeView: View {
    @EnvironmentObject var locationManager: LocationManager
    @State private var timer: Timer?
    @State private var elapsedTime: TimeInterval = 0
    @State private var shiftStartedAt: Date?
    @State private var isOnShift: Bool = false

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                NavigationLink(destination: WorkLocationScreen()) {
                    Label("Set Work Location", systemImage: "mappin.and.ellipse")
                }

                Text("🛰 iLocateNative")
                    .font(.largeTitle.bold())
                    .padding(.top)

                if isOnShift, let start = shiftStartedAt {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("🟢 Shift in Progress")
                            .font(.headline)
                        Text("Started at \(formattedTime(start))")
                        Text("Elapsed: \(formattedElapsedTime())")
                            .font(.system(.title2, design: .monospaced))
                            .foregroundColor(.green)
                    }
                    .padding()
                    .background(.ultraThickMaterial)
                    .cornerRadius(16)
                    .shadow(radius: 5)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("📍 Location Status")
                        .font(.headline)
                    Text(locationStatusText())
                        .foregroundColor(locationManager.isInsideInnerGeofence ? .green : .red)
                }
                .padding()
                .background(.ultraThinMaterial)
                .cornerRadius(12)

                VStack(alignment: .leading, spacing: 4) {
                    Text("📅 Weekly Summary")
                        .font(.headline)
                    Text("Hours: 24h 30m")
                    Text("Pay: $294")
                        .foregroundColor(.green)
                }
                .padding()
                .background(.thinMaterial)
                .cornerRadius(12)

                Spacer()
            }
            .padding()
            .navigationTitle("Home")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink(destination: PaySettingsView()) {
                        Image(systemName: "gearshape.fill")
                    }
                }
            }
        }
        .onAppear {
            loadShiftData()
        }
    }

    func loadShiftData() {
        if let exampleStart = UserDefaults.standard.object(forKey: "currentShiftStart") as? Date {
            self.shiftStartedAt = exampleStart
            self.isOnShift = true
            startTimer()
        }
    }

    func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            if let start = shiftStartedAt {
                self.elapsedTime = Date().timeIntervalSince(start)
            }
        }
    }

    func formattedTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    func formattedElapsedTime() -> String {
        let hours = Int(elapsedTime) / 3600
        let minutes = (Int(elapsedTime) % 3600) / 60
        let seconds = Int(elapsedTime) % 60
        return String(format: "%02dh %02dm %02ds", hours, minutes, seconds)
    }

    func locationStatusText() -> String {
        if locationManager.isInsideInnerGeofence {
            return "You are inside the work geofence"
        } else if let distance = locationManager.location?.distance(from: CLLocation(latitude: workplaceLatitude, longitude: workplaceLongitude)) {
            return "You are \(Int(distance))m from work"
        } else {
            return "Location unknown"
        }
    }
}
