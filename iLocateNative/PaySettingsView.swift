import SwiftUI

struct PaySettingsView: View {
    @State private var rate = PaySettings.hourlyRate
    @State private var saved = false

    var body: some View {
        Form {
            Section(header: Text("Hourly Pay Rate")) {
                Stepper(value: $rate, in: 1...100) {
                    Text("$\(rate)/hr")
                }
            }

            if saved {
                Text("✅ Saved!")
                    .font(.caption)
                    .foregroundColor(.green)
            }

            Button("Save") {
                PaySettings.hourlyRate = rate
                saved = true
            }
            .disabled(rate == PaySettings.hourlyRate)
        }
        .navigationTitle("Pay Settings")
        .onAppear {
            rate = PaySettings.hourlyRate
        }
    }
}
