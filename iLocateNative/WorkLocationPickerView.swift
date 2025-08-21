import SwiftUI
import GoogleMaps
import GooglePlaces

struct WorkLocationPickerView: UIViewRepresentable {
    @Binding var selectedCoordinate: CLLocationCoordinate2D

    private let mapView = GMSMapView(frame: .zero)
    private let marker = GMSMarker()

    func makeUIView(context: Context) -> GMSMapView {
        mapView.delegate = context.coordinator  // ✅ This now works
        mapView.isMyLocationEnabled = true
        mapView.settings.myLocationButton = true

        // Default camera
        let camera = GMSCameraPosition.camera(withLatitude: 43.6532, longitude: -79.3832, zoom: 12)
        mapView.camera = camera

        // Tap gesture to drop marker
        let tapGesture = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        mapView.addGestureRecognizer(tapGesture)

        return mapView
    }

    func updateUIView(_ uiView: GMSMapView, context: Context) {
        // Update marker position
        marker.map = uiView
        marker.position = selectedCoordinate
    }

    func makeCoordinator() -> Coordinator {
        return Coordinator(self)
    }

    class Coordinator: NSObject, GMSMapViewDelegate {  // ✅ Conforming to delegate
        var parent: WorkLocationPickerView

        init(_ parent: WorkLocationPickerView) {
            self.parent = parent
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            let point = gesture.location(in: parent.mapView)
            let coordinate = parent.mapView.projection.coordinate(for: point)
            parent.selectedCoordinate = coordinate
        }
    }
}
