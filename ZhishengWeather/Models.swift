import Foundation

struct City: Identifiable, Codable, Hashable {
    var id: String { "\(latitude),\(longitude)" }
    var name: String
    var region: String
    var latitude: Double
    var longitude: Double
    var timezone: String

    static let defaults: [City] = [
        City(name: "北京", region: "北京市", latitude: 39.9042, longitude: 116.4074, timezone: "Asia/Shanghai"),
        City(name: "上海", region: "上海市", latitude: 31.2304, longitude: 121.4737, timezone: "Asia/Shanghai"),
        City(name: "广州", region: "广东省", latitude: 23.1291, longitude: 113.2644, timezone: "Asia/Shanghai"),
        City(name: "成都", region: "四川省", latitude: 30.5728, longitude: 104.0668, timezone: "Asia/Shanghai")
    ]
}

struct CurrentWeather: Codable {
    var time: String
    var temperature: Double
    var apparentTemperature: Double
    var humidity: Double
    var weatherCode: Int
    var windSpeed: Double
    var windDirection: Double
    var pressure: Double
    var isDay: Bool
}

struct HourWeather: Identifiable, Codable {
    var id: String { time }
    var time: String
    var temperature: Double
    var apparentTemperature: Double
    var weatherCode: Int
    var precipitationProbability: Double?
    var precipitation: Double?
    var windSpeed: Double
    var windDirection: Double
    var humidity: Double
    var uvIndex: Double?
    var isDay: Bool

    var date: Date { DateParsing.dateTime(time) ?? Date() }
}

struct DayWeather: Identifiable, Codable {
    var id: String { dateString }
    var dateString: String
    var weatherCode: Int
    var maxTemperature: Double
    var minTemperature: Double
    var sunrise: String
    var sunset: String
    var uvIndexMax: Double?
    var precipitationProbabilityMax: Double?
    var precipitationSum: Double?
    var windSpeedMax: Double?

    var date: Date { DateParsing.date(dateString) ?? Date() }
}

struct WeatherBundle: Codable {
    var city: City
    var current: CurrentWeather
    var hourly: [HourWeather]
    var daily: [DayWeather]
    var airQuality: Int?
    var fetchedAt: Date

    func day(for date: Date) -> DayWeather? {
        let key = DateParsing.dayKey(date)
        return daily.first { $0.dateString == key }
    }

    func hours(for date: Date) -> [HourWeather] {
        let key = DateParsing.dayKey(date)
        return hourly.filter { $0.time.hasPrefix(key) }
    }
}

struct CalendarEventItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var note: String = ""
    var date: Date
    var hasTime: Bool = false
    var reminderMinutes: Int? = nil
    var systemEventIdentifier: String? = nil
}

enum DateParsing {
    static func dateTime(_ value: String) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm"
        return formatter.date(from: value)
    }

    static func date(_ value: String) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: value)
    }

    static func dayKey(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

enum WeatherCode {
    static func text(_ code: Int) -> String {
        switch code {
        case 0: return "晴"
        case 1: return "晴间多云"
        case 2: return "多云"
        case 3: return "阴"
        case 45, 48: return "雾"
        case 51: return "毛毛雨"
        case 53: return "小雨"
        case 55: return "中雨"
        case 56, 57: return "冻毛毛雨"
        case 61: return "小雨"
        case 63: return "中雨"
        case 65: return "大雨"
        case 66, 67: return "冻雨"
        case 71: return "小雪"
        case 73: return "中雪"
        case 75: return "大雪"
        case 77: return "雪粒"
        case 80: return "阵雨"
        case 81: return "中阵雨"
        case 82: return "暴雨"
        case 85: return "阵雪"
        case 86: return "大阵雪"
        case 95: return "雷阵雨"
        case 96, 99: return "雷阵雨伴冰雹"
        default: return "天气"
        }
    }

    static func symbol(_ code: Int, isDay: Bool = true) -> String {
        switch code {
        case 0: return isDay ? "sun.max.fill" : "moon.stars.fill"
        case 1: return isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case 2: return "cloud.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51, 53, 55, 61, 80: return "cloud.drizzle.fill"
        case 56, 57, 66, 67: return "cloud.sleet.fill"
        case 63, 65, 81, 82: return "cloud.heavyrain.fill"
        case 71, 73, 75, 77, 85, 86: return "cloud.snow.fill"
        case 95, 96, 99: return "cloud.bolt.rain.fill"
        default: return "cloud.fill"
        }
    }

    static func isRain(_ code: Int) -> Bool {
        [51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82, 95, 96, 99].contains(code)
    }

    static func isSnow(_ code: Int) -> Bool {
        [71, 73, 75, 77, 85, 86].contains(code)
    }
}

enum Format {
    static func temp(_ value: Double, fahrenheit: Bool = false) -> String {
        let converted = fahrenheit ? value * 9 / 5 + 32 : value
        return "\(Int(converted.rounded()))°"
    }

    static func windDirection(_ degrees: Double) -> String {
        let names = ["北", "东北", "东", "东南", "南", "西南", "西", "西北"]
        let index = Int(((degrees + 22.5).truncatingRemainder(dividingBy: 360)) / 45)
        return names[max(0, min(7, index))]
    }

    static func windLevel(_ kmh: Double) -> Int {
        switch kmh {
        case ..<1: return 0
        case ..<6: return 1
        case ..<12: return 2
        case ..<20: return 3
        case ..<29: return 4
        case ..<39: return 5
        case ..<50: return 6
        case ..<62: return 7
        case ..<75: return 8
        case ..<89: return 9
        case ..<103: return 10
        case ..<118: return 11
        default: return 12
        }
    }

    static func aqiText(_ aqi: Int) -> String {
        switch aqi {
        case ..<51: return "优"
        case ..<101: return "良"
        case ..<151: return "轻度污染"
        case ..<201: return "中度污染"
        case ..<301: return "重度污染"
        default: return "严重污染"
        }
    }

    static func uvText(_ uv: Double) -> String {
        switch uv {
        case ..<3: return "弱"
        case ..<6: return "中等"
        case ..<8: return "强"
        case ..<11: return "很强"
        default: return "极强"
        }
    }
}
