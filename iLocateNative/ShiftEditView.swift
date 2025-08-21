import SwiftUI
import FirebaseFirestore

struct ShiftEditView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var shift: Shift

    @State private var startTime = Date()
    @State private var endTime = Date()

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Start Time")) {
                    DatePicker("Start", selection: $startTime)
                        .datePickerStyle(.wheel)
                }

                Section(header: Text("End Time")) {
                    DatePicker("End", selection: $endTime)
                        .datePickerStyle(.wheel)
                }

                Section {
                    Button("Save Changes") {
                        saveEditedShift()
                    }
                    .disabled(startTime >= endTime)
                }
            }
            .navigationTitle("Edit Shift")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                startTime = shift.startTime
                endTime = shift.endTime
            }
        }
    }

    func saveEditedShift() {
        let flooredStart = floorToNearestHalfHour(startTime)
        let flooredEnd = floorToNearestHalfHour(endTime)

        let interval = flooredEnd.timeIntervalSince(flooredStart)
        guard interval >= 0 else {
            print("❌ End time cannot be before start time after flooring")
            return
        }

        let duration = max(0, Int(interval / 60))

        let updatedShift: [String: Any] = [
            "startTime": Timestamp(date: flooredStart),
            "endTime": Timestamp(date: flooredEnd),
            "durationMinutes": duration
        ]

        Firestore.firestore()
            .collection("shifts")
            .document(shift.id)
            .setData(updatedShift, merge: true) { error in
                if let error = error {
                    print("❌ Error saving shift: \(error.localizedDescription)")
                } else {
                    print("✅ Shift updated successfully")
                    shift.startTime = flooredStart
                    shift.endTime = flooredEnd
                    shift.durationMinutes = duration
                    dismiss()
                }
            }
    }

    func floorToNearestHalfHour(_ date: Date) -> Date {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)

        guard let minute = components.minute, let hour = components.hour else {
            return date
        }

        if minute < 15 {
            components.minute = 0
        } else if minute < 45 {
            components.minute = 30
        } else {
            components.hour = hour + 1
            components.minute = 0
        }

        return calendar.date(from: components) ?? date
    }
}
