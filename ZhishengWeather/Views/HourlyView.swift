import Charts
import SwiftUI

struct HourlyView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.skyTheme) private var theme
    var weather: WeatherBundle
    @State private var selectedDate = Date()

    private var availableDays: [DayWeather] {
        Array(weather.daily.dropFirst().prefix(7))
    }

    private var hours: [HourWeather] {
        weather.hours(for: selectedDate)
    }

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("\(weather.city.name) · \(weather.city.region)")
                        .font(theme.font(12))
                        .foregroundStyle(theme.secondary)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(availableDays) { day in
                                Button {
                                    selectedDate = day.date
                                } label: {
                                    Text(chipLabel(day.date))
                                        .font(theme.font(13, weight: .medium))
                                        .padding(.horizontal, 13)
                                        .padding(.vertical, 8)
                                        .background(
                                            Calendar.current.isDate(day.date, inSameDayAs: selectedDate)
                                                ? theme.accent.opacity(0.22)
                                                : theme.card,
                                            in: Capsule()
                                        )
                                        .foregroundStyle(theme.foreground)
                                }
                            }
                        }
                    }

                    chartCard(title: "温度", unit: store.useFahrenheit ? "°F" : "°C") {
                        Chart(hours) { hour in
                            LineMark(
                                x: .value("时间", hour.date),
                                y: .value("温度", converted(hour.temperature))
                            )
                            .foregroundStyle(.yellow)
                            .interpolationMethod(.catmullRom)
                            AreaMark(
                                x: .value("时间", hour.date),
                                y: .value("温度", converted(hour.temperature))
                            )
                            .foregroundStyle(.yellow.opacity(0.16))
                            .interpolationMethod(.catmullRom)
                            LineMark(
                                x: .value("时间", hour.date),
                                y: .value("体感", converted(hour.apparentTemperature))
                            )
                            .foregroundStyle(theme.accent)
                            .lineStyle(StrokeStyle(lineWidth: 1.4, dash: [4, 3]))
                            .interpolationMethod(.catmullRom)
                        }
                    }

                    chartCard(title: "降水概率", unit: "%") {
                        Chart(hours) { hour in
                            BarMark(
                                x: .value("时间", hour.date),
                                y: .value("概率", hour.precipitationProbability ?? 0)
                            )
                            .foregroundStyle(.cyan.opacity(0.75))
                        }
                    }

                    chartCard(title: "紫外线", unit: "UV") {
                        Chart(hours) { hour in
                            LineMark(
                                x: .value("时间", hour.date),
                                y: .value("紫外线", hour.uvIndex ?? 0)
                            )
                            .foregroundStyle(.purple)
                            .interpolationMethod(.catmullRom)
                        }
                    }

                    chartCard(title: "风力", unit: "km/h") {
                        Chart(hours) { hour in
                            LineMark(
                                x: .value("时间", hour.date),
                                y: .value("风速", hour.windSpeed)
                            )
                            .foregroundStyle(.teal)
                            .interpolationMethod(.catmullRom)
                        }
                    }

                    GlassCard(padding: 8) {
                        VStack(spacing: 0) {
                            ForEach(hours) { hour in
                                HStack {
                                    Text(hour.date.formatted(date: .omitted, time: .shortened))
                                        .frame(width: 58, alignment: .leading)
                                    Image(systemName: WeatherCode.symbol(hour.weatherCode, isDay: hour.isDay))
                                        .symbolRenderingMode(.multicolor)
                                        .frame(width: 28)
                                    Text(WeatherCode.text(hour.weatherCode))
                                        .frame(width: 76, alignment: .leading)
                                    Spacer()
                                    Text(Format.temp(hour.temperature, fahrenheit: store.useFahrenheit))
                                        .fontWeight(.medium)
                                    Text("体感 \(Format.temp(hour.apparentTemperature, fahrenheit: store.useFahrenheit))")
                                        .foregroundStyle(theme.secondary)
                                }
                                .font(theme.font(13))
                                .foregroundStyle(theme.foreground)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 8)
                            }
                        }
                    }
                }
                .padding(18)
            }
        }
        .navigationTitle("逐时详情")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func chartCard<Content: View>(title: String, unit: String, @ViewBuilder content: () -> Content) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(title)
                        .font(theme.font(15, weight: .semibold))
                        .foregroundStyle(theme.foreground)
                    Spacer()
                    Text(unit)
                        .font(theme.font(11))
                        .foregroundStyle(theme.secondary)
                }
                content()
                    .frame(height: 150)
                    .chartXAxis {
                        AxisMarks(values: .stride(by: .hour, count: 6)) { value in
                            AxisGridLine().foregroundStyle(theme.foreground.opacity(0.08))
                            AxisValueLabel(format: .dateTime.hour())
                                .foregroundStyle(theme.secondary)
                        }
                    }
                    .chartYAxis {
                        AxisMarks { _ in
                            AxisGridLine().foregroundStyle(theme.foreground.opacity(0.08))
                            AxisValueLabel().foregroundStyle(theme.secondary)
                        }
                    }
            }
        }
    }

    private func chipLabel(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) {
            return "今天 · \(date.formatted(.dateTime.month().day()))"
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "EEE · M-d"
        return formatter.string(from: date)
    }

    private func converted(_ celsius: Double) -> Double {
        store.useFahrenheit ? celsius * 9 / 5 + 32 : celsius
    }
}
