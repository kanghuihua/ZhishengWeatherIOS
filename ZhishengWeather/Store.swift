import Foundation
import SwiftUI

@MainActor
final class AppStore: ObservableObject {
    @Published var cities: [City] = []
    @Published var selectedCityID: String = ""
    @Published var weatherByCity: [String: WeatherBundle] = [:]
    @Published var isLoading = false
    @Published var errorMessage: String?

    @AppStorage("interfaceStyle") var interfaceStyleRaw = InterfaceStyle.clearSky.rawValue
    @AppStorage("appearanceMode") var appearanceModeRaw = AppearanceMode.system.rawValue
    @AppStorage("useFahrenheit") var useFahrenheit = false
    @AppStorage("showOutfit") var showOutfit = true
    @AppStorage("showAdvice") var showAdvice = true

    var interfaceStyle: InterfaceStyle {
        get { InterfaceStyle(rawValue: interfaceStyleRaw) ?? .clearSky }
        set { interfaceStyleRaw = newValue.rawValue }
    }

    var appearanceMode: AppearanceMode {
        get { AppearanceMode(rawValue: appearanceModeRaw) ?? .system }
        set { appearanceModeRaw = newValue.rawValue }
    }

    var selectedCity: City {
        cities.first { $0.id == selectedCityID } ?? cities.first ?? City.defaults[0]
    }

    var weather: WeatherBundle? { weatherByCity[selectedCity.id] }

    init() {
        loadCities()
    }

    func loadCities() {
        if let data = UserDefaults.standard.data(forKey: "cities"),
           let decoded = try? JSONDecoder().decode([City].self, from: data),
           !decoded.isEmpty {
            cities = decoded
        } else {
            cities = City.defaults
        }
        selectedCityID = UserDefaults.standard.string(forKey: "selectedCityID") ?? cities[0].id
        if !cities.contains(where: { $0.id == selectedCityID }) {
            selectedCityID = cities[0].id
        }
    }

    func saveCities() {
        if let data = try? JSONEncoder().encode(cities) {
            UserDefaults.standard.set(data, forKey: "cities")
        }
        UserDefaults.standard.set(selectedCityID, forKey: "selectedCityID")
    }

    func select(_ city: City) {
        selectedCityID = city.id
        saveCities()
        Task { await refresh(city: city) }
    }

    func add(_ city: City) {
        if let existing = cities.first(where: { $0.id == city.id }) {
            select(existing)
            return
        }
        cities.append(city)
        select(city)
    }

    func remove(at offsets: IndexSet) {
        let removedIDs = offsets.map { cities[$0].id }
        cities.remove(atOffsets: offsets)
        if cities.isEmpty { cities = [City.defaults[0]] }
        if removedIDs.contains(selectedCityID) {
            selectedCityID = cities[0].id
        }
        saveCities()
    }

    func move(from source: IndexSet, to destination: Int) {
        cities.move(fromOffsets: source, toOffset: destination)
        saveCities()
    }

    func refresh(city: City? = nil, force: Bool = false) async {
        let target = city ?? selectedCity
        if !force, let cached = weatherByCity[target.id],
           Date().timeIntervalSince(cached.fetchedAt) < 600 {
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            let bundle = try await WeatherService.fetch(city: target)
            weatherByCity[target.id] = bundle
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refreshAll() async {
        for city in cities {
            if let bundle = try? await WeatherService.fetch(city: city) {
                weatherByCity[city.id] = bundle
            }
        }
    }
}
