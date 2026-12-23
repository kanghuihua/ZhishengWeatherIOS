import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.skyTheme) private var theme

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()
                if let weather = store.weather {
                    content(weather)
                } else if store.isLoading {
                    VStack(spacing: 14) {
                        ProgressView()
                        Text("正在看天空…")
                            .font(theme.font(15))
                            .foregroundStyle(theme.secondary)
                    }
                } else {
                    VStack(spacing: 14) {
                        Image(systemName: "cloud.sun.fill")
                            .font(.system(size: 52))
                            .foregroundStyle(theme.accent)
                        Text(store.errorMessage ?? "还没有天气数据")
                            .font(theme.font(15))
                            .foregroundStyle(theme.secondary)
                            .multilineTextAlignment(.center)
                        Button("重新加载") {
                            Task { await store.refresh(force: true) }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(28)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(store.selectedCity.name)
                            .font(theme.font(17, weight: .semibold))
                            .foregroundStyle(theme.foreground)
                        Text(store.selectedCity.region)
                            .font(theme.font(11))
                            .foregroundStyle(theme.secondary)
                            .lineLimit(1)
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        Task { await store.refresh(force: true) }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("刷新天气")
                }
            }
        }
    }

    @ViewBuilder
    private func content(_ weather: WeatherBundle) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header(weather)
                if store.showAdvice { adviceCard(weather) }
                hourlyCard(weather)
                precipitationCard(weather)
                dailyCard(weather)
                if store.showOutfit { outfitCard(weather) }
                detailsGrid(weather)
                sunMoonCard(weather)
                sourceNote(weather)
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .refreshable {
            await store.refresh(force: true)
        }
    }

    private func header(_ weather: WeatherBundle) -> some View {
        let today = weather.day(for: Date())
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("更新于 \(weather.fetchedAt.formatted(date: .omitted, time: .shortened))")
                    .font(theme.font(12))
                    .foregroundStyle(theme.secondary)
                Spacer()
                Text("天气来源 →")
                    .font(theme.font(12))
                    .foregroundStyle(theme.secondary)
            }

            HStack(alignment: .top) {
                HStack(alignment: .top, spacing: 2) {
                    Text("\(Int(converted(weather.current.temperature).rounded()))")
                        .font(theme.font(92, weight: .light))
                        .foregroundStyle(theme.foreground)
                    Text(store.useFahrenheit ? "°F" : "°C")
                        .font(theme.font(24, weight: .light))
                        .foregroundStyle(theme.foreground)
                        .padding(.top, 14)
                }
                Spacer()
                Image(systemName: WeatherCode.symbol(weather.current.weatherCode, isDay: weather.current.isDay))
                    .font(.system(size: 72))
                    .symbolRenderingMode(.multicolor)
                    .padding(.top, 16)
            }

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(WeatherCode.text(weather.current.weatherCode))
                        .font(theme.font(22, weight: .medium))
                        .foregroundStyle(theme.foreground)
                    Text("体感 \(Format.temp(weather.current.apparentTemperature, fahrenheit: store.useFahrenheit))")
                        .font(theme.font(13))
                        .foregroundStyle(theme.secondary)
                }
                Spacer()
                if let today {
                    VStack(alignment: .trailing, spacing: 3) {
                        Text("\(Format.temp(today.maxTemperature, fahrenheit: store.useFahrenheit)) / \(Format.temp(today.minTemperature, fahrenheit: store.useFahrenheit))")
                            .font(theme.font(17, weight: .medium))
                            .foregroundStyle(theme.foreground)
                        Text("最高 / 最低")
                            .font(theme.font(11))
                            .foregroundStyle(theme.secondary)
                    }
                }
            }

            HStack(spacing: 16) {
                Label(
                    "\(Format.windDirection(weather.current.windDirection))风 \(Int(weather.current.windSpeed.rounded())) km/h",
                    systemImage: "wind"
                )
                if let aqi = weather.airQuality {
                    Label("空气质量 \(aqi) · \(Format.aqiText(aqi))", systemImage: "aqi.medium")
                }
            }
            .font(theme.font(12))
            .foregroundStyle(theme.secondary)
            .padding(.top, 4)
        }
    }

    private func adviceCard(_ weather: WeatherBundle) -> some View {
        let text = advice(for: weather)
        return VStack(alignment: .leading, spacing: 4) {
            Text(text.title)
                .font(theme.font(16, weight: .semibold))
                .foregroundStyle(theme.foreground)
            Text(text.body)
                .font(theme.font(13))
                .foregroundStyle(theme.secondary)
        }
    }

    private func hourlyCard(_ weather: WeatherBundle) -> some View {
        let now = Date()
        let hours = Array(weather.hourly.filter { $0.date >= now.addingTimeInterval(-3600) }.prefix(24))
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionTitle(title: "逐时预报")
                NavigationLink {
                    HourlyView(weather: weather)
                } label: {
                    Text("详情")
                        .font(theme.font(13))
                        .foregroundStyle(theme.accent)
                }
            }
            GlassCard {
                VStack(alignment: .leading, spacing: 12) {
                    if let first = hours.first, let last = hours.last {
                        Text("接下来几小时 \(WeatherCode.text(first.weatherCode))，\(Format.temp(first.temperature, fahrenheit: store.useFahrenheit)) → \(Format.temp(last.temperature, fahrenheit: store.useFahrenheit))")
                            .font(theme.font(12))
                            .foregroundStyle(theme.secondary)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: 18) {
                            ForEach(Array(hours.enumerated()), id: \.element.id) { index, hour in
                                VStack(spacing: 7) {
                                    Text(index == 0 ? "现在" : "\(Calendar.current.component(.hour, from: hour.date))时")
                                        .font(theme.font(12))
                                        .foregroundStyle(theme.secondary)
                                    Image(systemName: WeatherCode.symbol(hour.weatherCode, isDay: hour.isDay))
                                        .symbolRenderingMode(.multicolor)
                                        .frame(height: 24)
                                    Text(Format.temp(hour.temperature, fahrenheit: store.useFahrenheit))
                                        .font(theme.font(16, weight: .medium))
                                        .foregroundStyle(theme.foreground)
                                    Text(WeatherCode.text(hour.weatherCode))
                                        .font(theme.font(11))
                                        .foregroundStyle(theme.secondary)
                                    if let probability = hour.precipitationProbability {
                                        Text("💧 \(Int(probability.rounded()))%")
                                            .font(theme.font(10))
                                            .foregroundStyle(theme.secondary)
                                    }
                                    Text("\(Format.windDirection(hour.windDirection))风\(Format.windLevel(hour.windSpeed))级")
                                        .font(theme.font(10))
                                        .foregroundStyle(theme.secondary)
                                }
                                .frame(width: 48)
                            }
                        }
                    }
                    TemperatureCurve(values: hours.prefix(12).map(\.temperature))
                        .frame(height: 34)
                }
            }
        }
    }

    private func precipitationCard(_ weather: WeatherBundle) -> some View {
        let now = Date()
        let next = weather.hourly.filter { $0.date >= now }.prefix(12)
        let rainy = next.first { ($0.precipitationProbability ?? 0) >= 40 || WeatherCode.isRain($0.weatherCode) }
        return VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "短时降水")
            GlassCard {
                HStack(spacing: 12) {
                    Image(systemName: rainy == nil ? "cloud.sun.fill" : "cloud.rain.fill")
                        .font(.system(size: 28))
                        .symbolRenderingMode(.multicolor)
                    VStack(alignment: .leading, spacing: 3) {
                        if let rainy {
                            Text("约 \(rainy.date.formatted(date: .omitted, time: .shortened)) 可能有\(WeatherCode.text(rainy.weatherCode))")
                                .font(theme.font(15, weight: .medium))
                                .foregroundStyle(theme.foreground)
                            Text("降水概率 \(Int((rainy.precipitationProbability ?? 0).rounded()))%，出门记得带伞。")
                                .font(theme.font(12))
                                .foregroundStyle(theme.secondary)
                        } else {
                            Text("未来 12 小时暂无明显降水")
                                .font(theme.font(15, weight: .medium))
                                .foregroundStyle(theme.foreground)
                            Text("可以放心出门，仍建议留意临近预报。")
                                .font(theme.font(12))
                                .foregroundStyle(theme.secondary)
                        }
                    }
                    Spacer()
                }
            }
        }
    }

    private func dailyCard(_ weather: WeatherBundle) -> some View {
        let days = Array(weather.daily.dropFirst().prefix(15))
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionTitle(title: "15 日天气预报")
                NavigationLink {
                    DailyView(weather: weather)
                } label: {
                    Text("趋势")
                        .font(theme.font(13))
                        .foregroundStyle(theme.accent)
                }
            }
            GlassCard(padding: 8) {
                VStack(spacing: 0) {
                    ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(dayLabel(day.date, index: index))
                                    .font(theme.font(14, weight: .medium))
                                    .foregroundStyle(theme.foreground)
                                Text(day.date.formatted(.dateTime.month().day()))
                                    .font(theme.font(11))
                                    .foregroundStyle(theme.secondary)
                            }
                            .frame(width: 58, alignment: .leading)
                            Image(systemName: WeatherCode.symbol(day.weatherCode))
                                .symbolRenderingMode(.multicolor)
                                .frame(width: 28)
                            Text(WeatherCode.text(day.weatherCode))
                                .font(theme.font(12))
                                .foregroundStyle(theme.secondary)
                                .frame(width: 62, alignment: .leading)
                            Spacer()
                            Text(Format.temp(day.minTemperature, fahrenheit: store.useFahrenheit))
                                .font(theme.font(14))
                                .foregroundStyle(theme.secondary)
                            TemperatureRangeBar(
                                min: day.minTemperature,
                                max: day.maxTemperature,
                                overallMin: days.map(\.minTemperature).min() ?? day.minTemperature,
                                overallMax: days.map(\.maxTemperature).max() ?? day.maxTemperature
                            )
                            .frame(width: 72, height: 5)
                            Text(Format.temp(day.maxTemperature, fahrenheit: store.useFahrenheit))
                                .font(theme.font(14, weight: .medium))
                                .foregroundStyle(theme.foreground)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 9)
                        if index < days.count - 1 {
                            Divider().opacity(0.35)
                        }
                    }
                }
            }
        }
    }

    private func outfitCard(_ weather: WeatherBundle) -> some View {
        let outfit = outfitAdvice(weather)
        return VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "出门前，搭一套", trailing: "按体感与风雨")
            GlassCard {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        Image(systemName: "tshirt.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(theme.accent)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(outfit.title)
                                .font(theme.font(16, weight: .semibold))
                                .foregroundStyle(theme.foreground)
                            Text(outfit.reason)
                                .font(theme.font(12))
                                .foregroundStyle(theme.secondary)
                        }
                    }
                    HStack(spacing: 8) {
                        ForEach(outfit.items, id: \.self) { item in
                            Text(item)
                                .font(theme.font(12))
                                .foregroundStyle(theme.foreground)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(theme.card, in: Capsule())
                                .overlay(Capsule().stroke(theme.cardStroke))
                        }
                    }
                }
            }
        }
    }

    private func detailsGrid(_ weather: WeatherBundle) -> some View {
        let today = weather.day(for: Date())
        let items: [(String, String, String)] = [
            ("湿度", "\(Int(weather.current.humidity.rounded()))%", "humidity.fill"),
            ("气压", "\(Int(weather.current.pressure.rounded())) hPa", "gauge.with.dots.needle.50percent"),
            ("紫外线", today?.uvIndexMax.map { "\(Int($0.rounded())) · \(Format.uvText($0))" } ?? "—", "sun.max.fill"),
            ("降水概率", today?.precipitationProbabilityMax.map { "\(Int($0.rounded()))%" } ?? "—", "cloud.rain.fill"),
            ("风力", "\(Format.windDirection(weather.current.windDirection))风 \(Format.windLevel(weather.current.windSpeed)) 级", "wind"),
            ("空气质量", weather.airQuality.map { "\($0) · \(Format.aqiText($0))" } ?? "—", "aqi.medium")
        ]
        return VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "天气详情")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(items, id: \.0) { item in
                    GlassCard(padding: 13) {
                        VStack(alignment: .leading, spacing: 7) {
                            Label(item.0, systemImage: item.2)
                                .font(theme.font(12))
                                .foregroundStyle(theme.secondary)
                            Text(item.1)
                                .font(theme.font(19, weight: .medium))
                                .foregroundStyle(theme.foreground)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
        }
    }

    private func sunMoonCard(_ weather: WeatherBundle) -> some View {
        let today = weather.day(for: Date())
        return VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "日出日落 · 月相")
            GlassCard {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Label("日出", systemImage: "sunrise.fill")
                            .foregroundStyle(theme.warm)
                        Text(timeText(today?.sunrise))
                            .font(theme.font(20, weight: .medium))
                            .foregroundStyle(theme.foreground)
                    }
                    Spacer()
                    Image(systemName: moonSymbol())
                        .font(.system(size: 38))
                        .foregroundStyle(theme.accent)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Label("日落", systemImage: "sunset.fill")
                            .foregroundStyle(theme.warm)
                        Text(timeText(today?.sunset))
                            .font(theme.font(20, weight: .medium))
                            .foregroundStyle(theme.foreground)
                    }
                }
                .font(theme.font(12))
            }
        }
    }

    private func sourceNote(_ weather: WeatherBundle) -> some View {
        Text("数据来源：Open-Meteo · 无广告，不用登录。防灾决策请以当地气象部门发布的信息为准。")
            .font(theme.font(11))
            .foregroundStyle(theme.secondary)
            .frame(maxWidth: .infinity, alignment: .center)
            .multilineTextAlignment(.center)
    }

    private func converted(_ celsius: Double) -> Double {
        store.useFahrenheit ? celsius * 9 / 5 + 32 : celsius
    }

    private func dayLabel(_ date: Date, index: Int) -> String {
        if Calendar.current.isDateInToday(date) { return "今天" }
        if Calendar.current.isDateInTomorrow(date) { return "明天" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "EEE"
        return formatter.string(from: date)
    }

    private func timeText(_ value: String?) -> String {
        guard let value, let date = DateParsing.dateTime(value) else { return "—" }
        return date.formatted(date: .omitted, time: .shortened)
    }

    private func moonSymbol() -> String {
        let chinese = Calendar(identifier: .chinese)
        let day = chinese.component(.day, from: Date())
        switch day {
        case 1, 30: return "moonphase.new.moon"
        case 2...7: return "moonphase.waxing.crescent"
        case 8, 9: return "moonphase.first.quarter"
        case 10...14: return "moonphase.waxing.gibbous"
        case 15, 16: return "moonphase.full.moon"
        case 17...22: return "moonphase.waning.gibbous"
        case 23, 24: return "moonphase.last.quarter"
        default: return "moonphase.waning.crescent"
        }
    }

    private func advice(for weather: WeatherBundle) -> (title: String, body: String) {
        let code = weather.current.weatherCode
        if WeatherCode.isRain(code) {
            return ("有雨，带好伞", "路面可能湿滑，出门预留一点时间。")
        }
        if WeatherCode.isSnow(code) {
            return ("正在下雪", "注意保暖防滑，鞋子选防滑的。")
        }
        if weather.current.windSpeed >= 29 {
            return ("有风但不碍事", "出门注意高空坠物，骑行放慢速度。")
        }
        if weather.current.temperature >= 32 {
            return ("今天有点热", "多喝水，午后尽量避开暴晒。")
        }
        if weather.current.temperature <= 0 {
            return ("天冷，注意保暖", "帽子手套一起上，别让耳朵受冻。")
        }
        return ("天气比较平稳", "可以安心出门，看看天空再出发。")
    }

    private func outfitAdvice(_ weather: WeatherBundle) -> (title: String, reason: String, items: [String]) {
        let feels = weather.current.apparentTemperature
        let rainy = WeatherCode.isRain(weather.current.weatherCode)
        switch feels {
        case ..<0:
            return ("厚羽绒 + 保暖层", "体感寒冷，风会带走热量。", ["羽绒服", "毛衣", "加绒长裤", "防滑靴"] + (rainy ? ["雨伞"] : []))
        case ..<8:
            return ("大衣或轻羽绒", "早晚偏冷，外搭别太薄。", ["轻羽绒", "针织衫", "长裤", "运动鞋"] + (rainy ? ["雨伞"] : []))
        case ..<16:
            return ("薄外套正合适", "昼夜有温差，方便穿脱。", ["夹克", "长袖", "长裤", "休闲鞋"] + (rainy ? ["雨伞"] : []))
        case ..<24:
            return ("长袖或薄衬衫", "体感舒适，活动起来不闷。", ["长袖上衣", "薄外搭", "长裤", "运动鞋"] + (rainy ? ["雨伞"] : []))
        case ..<30:
            return ("短袖 + 防晒", "紫外线和闷热都要留意。", ["短袖", "薄长裤", "透气鞋", "防晒帽"] + (rainy ? ["雨伞"] : []))
        default:
            return ("清凉透气", "高温天气，补水比穿搭更重要。", ["速干短袖", "短裤", "凉鞋", "遮阳帽"] + (rainy ? ["雨伞"] : []))
        }
    }
}

struct TemperatureCurve: View {
    @Environment(\.skyTheme) private var theme
    var values: [Double]

    var body: some View {
        GeometryReader { proxy in
            if values.count > 1 {
                let minValue = values.min() ?? 0
                let maxValue = values.max() ?? 1
                let range = max(maxValue - minValue, 1)
                Path { path in
                    for (index, value) in values.enumerated() {
                        let x = proxy.size.width * CGFloat(index) / CGFloat(values.count - 1)
                        let y = proxy.size.height - 4 - (proxy.size.height - 8) * CGFloat((value - minValue) / range)
                        if index == 0 { path.move(to: CGPoint(x: x, y: y)) }
                        else { path.addLine(to: CGPoint(x: x, y: y)) }
                    }
                }
                .stroke(theme.accent, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            }
        }
    }
}

struct TemperatureRangeBar: View {
    var min: Double
    var max: Double
    var overallMin: Double
    var overallMax: Double

    var body: some View {
        GeometryReader { proxy in
            let range = Swift.max(overallMax - overallMin, 1)
            let start = CGFloat((min - overallMin) / range) * proxy.size.width
            let width = Swift.max(CGFloat((max - min) / range) * proxy.size.width, 8)
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.12))
                Capsule()
                    .fill(LinearGradient(colors: [.cyan, .green, .yellow, .orange], startPoint: .leading, endPoint: .trailing))
                    .frame(width: width)
                    .offset(x: start)
            }
        }
    }
}
