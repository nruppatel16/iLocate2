import SwiftUI
import FirebaseFirestore

struct ShiftHistoryView: View {
    @State private var shifts: [ShiftModel.Shift] = []
    @State private var isLoading = true

    @State private var selectedShift: ShiftModel.Shift? = nil
    @State private var showEditSheet = false

    var body: some View {
        NavigationView {
            List(shifts) { shift in
                VStack(alignment: .leading) {
                    Text("🕒 \(formatted(shift.startTime)) → \(formatted(shift.endTime))")
                        .font(.headline)
                    Text("Duration: \(shift.durationMinutes) mins")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
                .onTapGesture {
                    selectedShift = shift
                    showEditSheet = true
                }
            }
            .navigationTitle("Shift History")
            .onAppear(perform: fetchShifts)
            .overlay {
                if isLoading {
                    ProgressView("Loading...")
                }
            }
            .sheet(isPresented: $showEditSheet, onDismiss: fetchShifts) {
                if let shift = selectedShift,
                   let index = shifts.firstIndex(where: { $0.id == shift.id }) {
                    ShiftEditView(
                        shift: Binding(
                            get: { self.shifts[index] },
                            set: { self.shifts[index] = $0 }
                        )
                    )
                } else {
                    Text("Error loading shift")
                }
            }
        }
    }

    func fetchShifts() {
        let db = Firestore.firestore()
        db.collection("shifts").order(by: "startTime", descending: true).getDocuments { snapshot, error in
            isLoading = false
            if let error = error {
                print("❌ Failed to fetch shifts: \(error.localizedDescription)")
                return
            }

            guard let documents = snapshot?.documents else { return }

            shifts = documents.compactMap { doc in
                let data = doc.data()
                guard
                    let start = (data["startTime"] as? Timestamp)?.dateValue(),
                    let end = (data["endTime"] as? Timestamp)?.dateValue(),
                    let duration = data["durationMinutes"] as? Int
                else {
                    return nil
                }

                return Shift(id: doc.documentID, startTime: start, endTime: end, durationMinutes: duration)
            }
        }
    }

    func formatted(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
