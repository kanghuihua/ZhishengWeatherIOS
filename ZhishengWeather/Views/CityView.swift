import SwiftUI

struct CityView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.skyTheme) private var theme
    @StateObject private var location = LocationManager()
    @State private var query = ""
    @State private var results: [City] = []
    @State private var searching = false
    @State private var editMode: EditMode = .inactive

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()
                List {
                    Section {
                        HStack {
                            Image(systemName: "magnifyingglass")
                                .foregroundStyle(theme.secondary)
                            TextField("搜索位置", text: $query)
                                .textInputAutocapitalization(.never)
                                .onSubmit { Task { await search() } }
                            if searching {
                                ProgressView()
                            } else if !query.isEmpty {
                                Button("搜索") { Task { await search() } }
                                    .font(theme.font(13, weight: .medium))
                            }
                        }
                    }
                    .listRowBackground(theme.card)

                    if !results.isEmpty {
                        Section("搜索结果") {
                            ForEach(results) { city in
                                Button {
                                    store.add(city)
                                    query = ""
                                    results = []
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(city.name)
                                                .font(theme.font(16, weight: .medium))
                                                .foregroundStyle(theme.foreground)
                                            Text(city.region)
                                                .font(theme.font(12))
                                                .foregroundStyle(theme.secondary)
                                        }
                                        Spacer()
                                        Image(systemName: "plus.circle.fill")
                                            .foregroundStyle(theme.accent)
                                    }
                                }
                            }
                        }
                        .listRowBackground(theme.card)
                    }

                    Section("已添加城市") {
                        ForEach(store.cities) { city in
                            Button {
                                store.select(city)
                            } label: {
                                cityRow(city)
                            }
                        }
                        .onDelete { store.remove(at: $0) }
                        .onMove { store.move(from: $0, to: $1) }
                    }
                    .listRowBackground(theme.card)

                    Section {
                        Button {
                            location.requestLocation()
                        } label: {
                            Label("定位当前位置", systemImage: "location.fill")
                                .font(theme.font(15, weight: .medium))
                        }
                        if let message = location.errorMessage {
                            Text(message)
                                .font(theme.font(12))
                                .foregroundStyle(theme.secondary)
                        }
                    }
                    .listRowBackground(theme.card)
                }
                .scrollContentBackground(.hidden)
                .environment(\.editMode, $editMode)
            }
            .navigationTitle("城市管理")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(editMode == .active ? "完成" : "管理") {
                        editMode = editMode == .active ? .inactive : .active
                    }
                }
            }
            .task {
                await store.refreshAll()
            }
            .onChange(of: location.city) { _, newCity in
                if let newCity {
                    store.add(newCity)
                }
            }
        }
    }

    private func cityRow(_ city: City) -> some View {
        let weather = store.weatherByCity[city.id]
        let today = weather?.day(for: Date())
        return HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(city.name)
                        .font(theme.font(18, weight: .medium))
                        .foregroundStyle(theme.foreground)
                    if city.id == store.selectedCityID {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(theme.accent)
                            .font(.system(size: 14))
                    }
                }
                Text("\(city.latitude, specifier: "%.4f"), \(city.longitude, specifier: "%.4f") · \(city.region)")
                    .font(theme.font(11))
                    .foregroundStyle(theme.secondary)
                    .lineLimit(1)
                if let weather {
                    Text(WeatherCode.text(weather.current.weatherCode))
                        .font(theme.font(12))
                        .foregroundStyle(theme.secondary)
                }
            }
            Spacer()
            if let weather {
                VStack(alignment: .trailing, spacing: 3) {
                    Text(Format.temp(weather.current.temperature, fahrenheit: store.useFahrenheit))
                        .font(theme.font(30, weight: .light))
                        .foregroundStyle(theme.foreground)
                    if let today {
                        Text("\(Format.temp(today.maxTemperature, fahrenheit: store.useFahrenheit)) / \(Format.temp(today.minTemperature, fahrenheit: store.useFahrenheit))")
                            .font(theme.font(12))
                            .foregroundStyle(theme.secondary)
                    }
                }
            } else {
                ProgressView()
            }
        }
        .padding(.vertical, 4)
    }

    private func search() async {
        searching = true
        defer { searching = false }
        do {
            results = try await WeatherService.searchCities(query)
        } catch {
            results = []
            store.errorMessage = "城市搜索失败，请检查网络后重试。"
        }
    }
}
