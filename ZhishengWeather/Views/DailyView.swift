import Charts
import SwiftUI

struct DailyView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.skyTheme) private var theme
    var weather: WeatherBundle
    @State private var selectedDate = Date()

    private var days: [DayWeather] {
        Array(weather.daily.dropFirst().prefix(15))
    }

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("\(weather.city.name) · \(weather.city.region)")
                        .font(theme.font(12))
                        .foregroundStyle(theme.secondary)

                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("温度变化")
                                    .font(theme.font(15, weight: .semibold))
                                    .foregroundStyle(theme.foreground)
                                Spacer()
                                Text("最高 / 最低")
                                    .font(theme.font(11))
                                    .foregroundStyle(theme.secondary)
                            }
                            Chart(days) { day in
                                LineMark(
                                    x: .value("日期", day.date),
                                    y: .value("最高", converted(day.maxTemperature))
                                )
                                .foregroundStyle(.orange)
                                .symbol(.circle)
                                .interpolationMethod(.catmullRom)
                                LineMark(
                                    x: .value("日期", day.date),
                                    y: .value("最低", converted(day.minTemperature))
                                )
                                .foregroundStyle(.cyan)
                                .symbol(.circle)
                                .interpolationMethod(.catmullRom)
                            }
                            .frame(height: 190)
                            .chartXAxis {
                                AxisMarks(values: .stride(by: .day, count: 2)) { _ in
                                    AxisGridLine().foregroundStyle(theme.foreground.opacity(0.08))
                                    AxisValueLabel(format: .dateTime.month().day())
                                        .foregroundStyle(theme.secondary)
                                }
                            }
                            .chartYAxis {
                                AxisMarks { _ in
                                    AxisGridLine().foregroundStyle(theme.foreground.opacity(0.08))
                                    AxisValueLabel().foregroundStyle(theme.secondary)
                                }
                            }

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 16) {
                                    ForEach(days) { day in
                                        Button {
                                            selectedDate = day.date
                                        } label: {
                                            VStack(spacing: 6) {
                                                Text(dayLabel(day.date))
                                                    .font(theme.font(12))
                                                    .foregroundStyle(theme.secondary)
                                                Text(day.date.formatted(.dateTime.month().day()))
                                                    .font(theme.font(11))
                                                    .foregroundStyle(theme.secondary)
                                                Image(systemName: WeatherCode.symbol(day.weatherCode))
                                                    .symbolRenderingMode(.multicolor)
                                                Text(WeatherCode.text(day.weatherCode))
                                                    .font(theme.font(11))
                                                    .foregroundStyle(theme.foreground)
                                                Text(Format.temp(day.maxTemperature, fahrenheit: store.useFahrenheit))
                                                    .font(theme.font(13, weight: .medium))
                                                    .foregroundStyle(.orange)
                                                Text(Format.temp(day.minTemperature, fahrenheit: store.useFahrenheit))
                                                    .font(theme.font(13))
                                                    .foregroundStyle(.cyan)
                                            }
                                            .frame(width: 54)
                                            .padding(.vertical, 8)
                                            .background(
                                                Calendar.current.isDate(day.date, inSameDayAs: selectedDate)
                                                    ? theme.accent.opacity(0.16)
                                                    : Color.clear,
                                                in: RoundedRectangle(cornerRadius: 12)
                                            )
                                        }
                                    }
                                }
                            }
                        }
                    }

                    if let selected = days.first(where: { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }) {
                        selectedCard(selected)
                    }
                }
                .padding(18)
            }
        }
        .navigationTitle("15 日天气预报")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func selectedCard(_ day: DayWeather) -> some View {
        let hours = weather.hours(for: day.date)
        return VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "当日逐小时温度", trailing: day.date.formatted(date: .abbreviated, time: .omitted))
            GlassCard {
                VStack(alignment: .leading, spacing: 14) {
                    Chart(hours) { hour in
                        LineMark(
                            x: .value("时间", hour.date),
                            y: .value("温度", converted(hour.temperature))
                        )
                        .foregroundStyle(theme.accent)
                        .interpolationMethod(.catmullRom)
                    }
                    .frame(height: 130)
                    .chartXAxis {
                        AxisMarks(values: .stride(by: .hour, count: 6)) { _ in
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

                    HStack {
                        Image(systemName: WeatherCode.symbol(day.weatherCode))
                            .font(.system(size: 34))
                            .symbolRenderingMode(.multicolor)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(WeatherCode.text(day.weatherCode))
                                .font(theme.font(20, weight: .semibold))
                                .foregroundStyle(theme.foreground)
                            Text("最高 \(Format.temp(day.maxTemperature, fahrenheit: store.useFahrenheit)) · 最低 \(Format.temp(day.minTemperature, fahrenheit: store.useFahrenheit))")
                                .font(theme.font(12))
                                .foregroundStyle(theme.secondary)
                        }
                        Spacer()
                        if let probability = day.precipitationProbabilityMax {
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(Int(probability.rounded()))%")
                                    .font(theme.font(18, weight: .medium))
                                    .foregroundStyle(theme.foreground)
                                Text("降水概率")
                                    .font(theme.font(11))
                                    .foregroundStyle(theme.secondary)
                            }
                        }
                    }
                }
            }
        }
    }

    private func dayLabel(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return "今天" }
        if Calendar.current.isDateInTomorrow(date) { return "明天" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "EEE"
        return formatter.string(from: date)
    }

    private func converted(_ celsius: Double) -> Double {
        store.useFahrenheit ? celsius * 9 / 5 + 32 : celsius
    }
}
