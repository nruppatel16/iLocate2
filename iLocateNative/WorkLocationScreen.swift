import SwiftUI
import CoreLocation

struct WorkLocationScreen: View {
    @State private var coordinate = CLLocationCoordinate2D(latitude: 43.6532, longitude: -79.3832)

    var body: some View {
        VStack {
            Text("Tap to set your Work Location")
                .font(.headline)
                .padding()

            WorkLocationPickerView(selectedCoordinate: $coordinate)
                .edgesIgnoringSafeArea(.all)

            Text("Selected Location: \(coordinate.latitude), \(coordinate.longitude)")
                .padding()
        }
        .navigationTitle("Pick Work Location")
    }
}
