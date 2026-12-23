import Foundation

enum WeatherServiceError: LocalizedError {
    case badResponse
    var errorDescription: String? { "天气数据暂时不可用，请稍后重试。" }
}

/// 无需 Key 的 Open-Meteo 数据源（上游 Android 版同样支持该来源）。
enum WeatherService {
    static func fetch(city: City) async throws -> WeatherBundle {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: "\(city.latitude)"),
            URLQueryItem(name: "longitude", value: "\(city.longitude)"),
            URLQueryItem(name: "timezone", value: city.timezone),
            URLQueryItem(name: "past_days", value: "1"),
            URLQueryItem(name: "forecast_days", value: "16"),
            URLQueryItem(name: "current", value: "temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,surface_pressure,wind_speed_10m,wind_direction_10m"),
            URLQueryItem(name: "hourly", value: "temperature_2m,apparent_temperature,relative_humidity_2m,precipitation_probability,precipitation,weather_code,wind_speed_10m,wind_direction_10m,uv_index,is_day"),
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max,precipitation_sum,precipitation_probability_max,wind_speed_10m_max")
        ]
        guard let url = components.url else { throw WeatherServiceError.badResponse }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw WeatherServiceError.badResponse
        }
        let decoded = try JSONDecoder().decode(ForecastResponse.self, from: data)
        let aqi = try? await fetchAirQuality(city: city)
        return decoded.bundle(city: city, airQuality: aqi)
    }

    static func fetchAirQuality(city: City) async throws -> Int {
        var components = URLComponents(string: "https://air-quality-api.open-meteo.com/v1/air-quality")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: "\(city.latitude)"),
            URLQueryItem(name: "longitude", value: "\(city.longitude)"),
            URLQueryItem(name: "current", value: "us_aqi"),
            URLQueryItem(name: "timezone", value: city.timezone)
        ]
        guard let url = components.url else { throw WeatherServiceError.badResponse }
        let (data, _) = try await URLSession.shared.data(from: url)
        let decoded = try JSONDecoder().decode(AirQualityResponse.self, from: data)
        guard let value = decoded.current?.usAqi else { throw WeatherServiceError.badResponse }
        return Int(value.rounded())
    }

    static func searchCities(_ query: String) async throws -> [City] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
        components.queryItems = [
            URLQueryItem(name: "name", value: trimmed),
            URLQueryItem(name: "count", value: "12"),
            URLQueryItem(name: "language", value: "zh"),
            URLQueryItem(name: "format", value: "json")
        ]
        guard let url = components.url else { throw WeatherServiceError.badResponse }
        let (data, _) = try await URLSession.shared.data(from: url)
        let decoded = try JSONDecoder().decode(GeocodingResponse.self, from: data)
        return (decoded.results ?? []).map { item in
            let region = [item.admin1, item.country].compactMap { $0 }.joined(separator: " · ")
            return City(
                name: item.name,
                region: region,
                latitude: item.latitude,
                longitude: item.longitude,
                timezone: item.timezone ?? "Asia/Shanghai"
            )
        }
    }
}

private struct AirQualityResponse: Decodable {
    struct Current: Decodable {
        var usAqi: Double?
        enum CodingKeys: String, CodingKey { case usAqi = "us_aqi" }
    }
    var current: Current?
}

private struct GeocodingResponse: Decodable {
    struct Item: Decodable {
        var name: String
        var latitude: Double
        var longitude: Double
        var timezone: String?
        var admin1: String?
        var country: String?
    }
    var results: [Item]?
}

private struct ForecastResponse: Decodable {
    struct Current: Decodable {
        var time: String
        var temperature: Double
        var humidity: Double
        var apparent: Double
        var isDay: Int
        var code: Int
        var pressure: Double
        var windSpeed: Double
        var windDirection: Double
        enum CodingKeys: String, CodingKey {
            case time
            case temperature = "temperature_2m"
            case humidity = "relative_humidity_2m"
            case apparent = "apparent_temperature"
            case isDay = "is_day"
            case code = "weather_code"
            case pressure = "surface_pressure"
            case windSpeed = "wind_speed_10m"
            case windDirection = "wind_direction_10m"
        }
    }

    struct Hourly: Decodable {
        var time: [String]
        var temperature: [Double]
        var apparent: [Double]
        var humidity: [Double]
        var precipitationProbability: [Double?]?
        var precipitation: [Double?]?
        var code: [Int]
        var windSpeed: [Double]
        var windDirection: [Double]
        var uv: [Double?]?
        var isDay: [Int]
        enum CodingKeys: String, CodingKey {
            case time
            case temperature = "temperature_2m"
            case apparent = "apparent_temperature"
            case humidity = "relative_humidity_2m"
            case precipitationProbability = "precipitation_probability"
            case precipitation
            case code = "weather_code"
            case windSpeed = "wind_speed_10m"
            case windDirection = "wind_direction_10m"
            case uv = "uv_index"
            case isDay = "is_day"
        }
    }

    struct Daily: Decodable {
        var time: [String]
        var code: [Int]
        var max: [Double]
        var min: [Double]
        var sunrise: [String]
        var sunset: [String]
        var uvMax: [Double?]?
        var precipitationSum: [Double?]?
        var precipitationProbabilityMax: [Double?]?
        var windMax: [Double?]?
        enum CodingKeys: String, CodingKey {
            case time
            case code = "weather_code"
            case max = "temperature_2m_max"
            case min = "temperature_2m_min"
            case sunrise, sunset
            case uvMax = "uv_index_max"
            case precipitationSum = "precipitation_sum"
            case precipitationProbabilityMax = "precipitation_probability_max"
            case windMax = "wind_speed_10m_max"
        }
    }

    var current: Current
    var hourly: Hourly
    var daily: Daily

    func bundle(city: City, airQuality: Int?) -> WeatherBundle {
        let hours: [HourWeather] = hourly.time.indices.map { i in
            HourWeather(
                time: hourly.time[i],
                temperature: hourly.temperature[safe: i] ?? 0,
                apparentTemperature: hourly.apparent[safe: i] ?? 0,
                weatherCode: hourly.code[safe: i] ?? 3,
                precipitationProbability: hourly.precipitationProbability?[safe: i] ?? nil,
                precipitation: hourly.precipitation?[safe: i] ?? nil,
                windSpeed: hourly.windSpeed[safe: i] ?? 0,
                windDirection: hourly.windDirection[safe: i] ?? 0,
                humidity: hourly.humidity[safe: i] ?? 0,
                uvIndex: hourly.uv?[safe: i] ?? nil,
                isDay: (hourly.isDay[safe: i] ?? 1) == 1
            )
        }
        let days: [DayWeather] = daily.time.indices.map { i in
            DayWeather(
                dateString: daily.time[i],
                weatherCode: daily.code[safe: i] ?? 3,
                maxTemperature: daily.max[safe: i] ?? 0,
                minTemperature: daily.min[safe: i] ?? 0,
                sunrise: daily.sunrise[safe: i] ?? "",
                sunset: daily.sunset[safe: i] ?? "",
                uvIndexMax: daily.uvMax?[safe: i] ?? nil,
                precipitationProbabilityMax: daily.precipitationProbabilityMax?[safe: i] ?? nil,
                precipitationSum: daily.precipitationSum?[safe: i] ?? nil,
                windSpeedMax: daily.windMax?[safe: i] ?? nil
            )
        }
        return WeatherBundle(
            city: city,
            current: CurrentWeather(
                time: current.time,
                temperature: current.temperature,
                apparentTemperature: current.apparent,
                humidity: current.humidity,
                weatherCode: current.code,
                windSpeed: current.windSpeed,
                windDirection: current.windDirection,
                pressure: current.pressure,
                isDay: current.isDay == 1
            ),
            hourly: hours,
            daily: days,
            airQuality: airQuality,
            fetchedAt: Date()
        )
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
