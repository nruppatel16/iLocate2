import SwiftUI
import FirebaseFirestore
import Foundation
import UniformTypeIdentifiers

struct PaySettings {
    static var hourlyRate: Int {
        get {
            let rate = UserDefaults.standard.integer(forKey: "hourlyRate")
            return rate == 0 ? 12 : rate
        }
        set {
            UserDefaults.standard.set(newValue, forKey: "hourlyRate")
        }
    }
}

struct ShiftCalendarView: View {
    @State private var shiftsByWeek: [String: [ShiftModel.Shift]] = [:]
    @State private var weeklyTotals: [String: Int] = [:]
    @State private var isLoading = true
    @State private var selectedShift: ShiftModel.Shift?
    @State private var isEditing = false

    @State private var showShareSheet = false
    @State private var csvURL: URL?

    var body: some View {
        NavigationView {
            Group {
                if isLoading {
                    ProgressView("Loading shifts...")
                } else if shiftsByWeek.isEmpty {
                    Text("No shifts logged.")
                        .foregroundColor(.gray)
                } else {
                    shiftListView
                }
            }
            .navigationTitle("Shift History")
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button(action: exportShiftsToCSV) {
                        Text("Export CSV")
                    }
                }
            }
            .sheet(isPresented: $isEditing) {
                if let selectedShift = selectedShift {
                    ShiftEditView(shift: Binding(
                        get: { selectedShift },
                        set: { self.selectedShift = $0 }
                    ))
                }
            }
            .sheet(isPresented: $showShareSheet, onDismiss: {
                csvURL = nil
            }) {
                if let url = csvURL {
                    ShareSheet(activityItems: [url])
                }
            }
        }
        .onAppear {
            fetchShifts()
        }
    }

    private var shiftListView: some View {
        List {
            ForEach(shiftsByWeek.keys.sorted(by: >), id: \.self) { weekKey in
                Section(header: VStack(alignment: .leading) {
                    Text(formattedWeekRange(from: weekKey))
                    if let total = weeklyTotals[weekKey] {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("📟 Total: \(formattedDuration(total))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("💰 Est. Pay: $\(calculatePay(total))")
                                .font(.caption2)
                                .foregroundColor(.green)
                        }
                    }
                }) {
                    ForEach(shiftsByWeek[weekKey] ?? []) { shift in
                        Button(action: {
                            selectedShift = shift
                            isEditing = true
                        }) {
                            VStack(alignment: .leading) {
                                Text("⏱️ \(formattedTime(shift.startTime)) - \(formattedTime(shift.endTime))")
                                Text("🕒 Duration: \(formattedDuration(shift.durationMinutes))")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .onDelete { indexSet in
                        deleteShift(at: indexSet, for: weekKey)
                    }
                }
            }
        }
    }

    private func fetchShifts() {
        Firestore.firestore().collection("shifts")
            .order(by: "startTime", descending: true)
            .getDocuments { snapshot, error in
                isLoading = false
                guard let documents = snapshot?.documents, error == nil else {
                    print("❌ Error fetching shifts: \(error?.localizedDescription ?? "Unknown")")
                    return
                }

                var grouped: [String: [ShiftModel.Shift]] = [:]
                var totals: [String: Int] = [:]

                for doc in documents {
                    let data = doc.data()
                    if let start = (data["startTime"] as? Timestamp)?.dateValue(),
                       let end = (data["endTime"] as? Timestamp)?.dateValue(),
                       let duration = data["durationMinutes"] as? Int,
                       duration > 0 {

                        let shift = ShiftModel.Shift(
                            id: doc.documentID,
                            startTime: start,
                            endTime: end,
                            durationMinutes: duration
                        )

                        let weekKey = weekIdentifier(from: shift.startTime)
                        grouped[weekKey, default: []].append(shift)
                        totals[weekKey, default: 0] += duration
                    }
                }

                self.shiftsByWeek = grouped
                self.weeklyTotals = totals
            }
    }

    private func deleteShift(at indexSet: IndexSet, for weekKey: String) {
        guard var shifts = shiftsByWeek[weekKey] else { return }

        for index in indexSet {
            let shift = shifts[index]
            Firestore.firestore().collection("shifts").document(shift.id).delete { error in
                if let error = error {
                    print("❌ Failed to delete shift: \(error.localizedDescription)")
                } else {
                    shifts.remove(at: index)
                    if shifts.isEmpty {
                        shiftsByWeek.removeValue(forKey: weekKey)
                        weeklyTotals.removeValue(forKey: weekKey)
                    } else {
                        shiftsByWeek[weekKey] = shifts
                        weeklyTotals[weekKey] = shifts.reduce(0) { $0 + $1.durationMinutes }
                    }
                }
            }
        }
    }

    private func exportShiftsToCSV() {
        var csvText = "Week,Start Time,End Time,Duration (min)\n"

        for weekKey in shiftsByWeek.keys.sorted(by: >) {
            for shift in shiftsByWeek[weekKey] ?? [] {
                let start = formattedDateTime(shift.startTime)
                let end = formattedDateTime(shift.endTime)
                csvText += "\(formattedWeekRange(from: weekKey)),\(start),\(end),\(shift.durationMinutes)\n"
            }
        }

        do {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("ShiftExport.csv")
            try csvText.write(to: url, atomically: true, encoding: .utf8)
            self.csvURL = url
            self.showShareSheet = true
        } catch {
            print("❌ Failed to write CSV: \(error.localizedDescription)")
        }
    }

    private func formattedDuration(_ minutes: Int) -> String {
        let hours = minutes / 60
        let remainingMinutes = minutes % 60
        return hours > 0 ? "\(hours)h \(remainingMinutes)m" : "\(remainingMinutes)m"
    }

    private func calculatePay(_ minutes: Int) -> Int {
        let fullHours = minutes / 60
        let remaining = minutes % 60

        let partialPay = remaining < 15 ? 0 : (remaining < 45 ? 6 : 12)
        return (fullHours * 12) + partialPay
    }

    private func formattedWeekRange(from key: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-ww"

        guard let startOfWeek = formatter.date(from: key) else { return key }
        let calendar = Calendar.current
        let endOfWeek = calendar.date(byAdding: .day, value: 6, to: startOfWeek)!

        formatter.dateFormat = "MMM d"
        return "\(formatter.string(from: startOfWeek)) - \(formatter.string(from: endOfWeek))"
    }

    private func weekIdentifier(from date: Date) -> String {
        let calendar = Calendar.current
        let year = calendar.component(.yearForWeekOfYear, from: date)
        let week = calendar.component(.weekOfYear, from: date)
        return String(format: "%04d-%02d", year, week)
    }

    private func formattedTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private func formattedDateTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: date)
    }
}
