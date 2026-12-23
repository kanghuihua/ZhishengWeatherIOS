import CoreLocation
import Foundation

@MainActor
final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var city: City?
    @Published var errorMessage: String?

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func requestLocation() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        default:
            errorMessage = "定位权限未开启，可以手动搜索城市。"
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                self.manager.requestLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            do {
                let placemarks = try await self.geocoder.reverseGeocodeLocation(location)
                let mark = placemarks.first
                let name = mark?.locality ?? mark?.subLocality ?? mark?.administrativeArea ?? "当前位置"
                let region = [mark?.administrativeArea, mark?.country]
                    .compactMap { $0 }
                    .joined(separator: " · ")
                self.city = City(
                    name: name,
                    region: region.isEmpty ? "当前位置" : region,
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude,
                    timezone: mark?.timeZone?.identifier ?? TimeZone.current.identifier
                )
            } catch {
                self.city = City(
                    name: "当前位置",
                    region: "GPS 定位",
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude,
                    timezone: TimeZone.current.identifier
                )
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.errorMessage = "定位失败，可以手动搜索城市。"
        }
    }
}
