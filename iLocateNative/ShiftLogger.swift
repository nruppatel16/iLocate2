import FirebaseFirestore

class ShiftLogger {
    static let db = Firestore.firestore()

    static func logShift(startTime: Date, endTime: Date) {
        let shiftData: [String: Any] = [
            "startTime": Timestamp(date: startTime),
            "endTime": Timestamp(date: endTime),
            "durationMinutes": Int(endTime.timeIntervalSince(startTime) / 60),
            "loggedAt": Timestamp(date: Date())
        ]

        db.collection("shifts").addDocument(data: shiftData) { error in
            if let error = error {
                print("❌ Error saving shift: \(error.localizedDescription)")
            } else {
                print("✅ Shift successfully logged to Firestore")
            }
        }
    }
}
