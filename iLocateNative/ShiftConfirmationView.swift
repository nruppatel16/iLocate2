import SwiftUI
import FirebaseFirestore

struct ShiftConfirmationView: View {
    @State var startTime: Date
    @State var endTime: Date
    @State private var confirmed = false
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Text("Log Your Shift")
                .font(.title)
                .bold()

            DatePicker("Start Time", selection: $startTime, displayedComponents: .hourAndMinute)
            DatePicker("End Time", selection: $endTime, displayedComponents: .hourAndMinute)

            Button("Confirm Shift") {
                let duration = Int(endTime.timeIntervalSince(startTime) / 60)
                let shiftData: [String: Any] = [
                    "startTime": Timestamp(date: startTime),
                    "endTime": Timestamp(date: endTime),
                    "durationMinutes": duration
                ]

                Firestore.firestore().collection("shifts").addDocument(data: shiftData) { error in
                    if let error = error {
                        print("❌ Failed to save edited shift: \(error.localizedDescription)")
                    } else {
                        print("✅ Edited shift saved to Firestore")
                        confirmed = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            dismiss() // close sheet
                        }
                    }
                }
            }
            .buttonStyle(.borderedProminent)

            if confirmed {
                Text("✅ Shift confirmed!")
                    .foregroundColor(.green)
                    .padding()
            }
        }
        .padding()
    }
}
