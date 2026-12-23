import SwiftUI

struct CalendarView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.skyTheme) private var theme
    @StateObject private var calendarStore = CalendarStore()
    @State private var displayedMonth = Date()
    @State private var selectedDate = Date()
    @State private var editingEvent: CalendarEventItem?
    @State private var showingEditor = false

    private let weekdays = ["一", "二", "三", "四", "五", "六", "日"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        monthHeader
                        monthGrid
                        selectedDayCard
                        eventsCard
                    }
                    .padding(18)
                }
            }
            .navigationTitle("日历")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button("今天") {
                        displayedMonth = Date()
                        selectedDate = Date()
                    }
                    Button {
                        editingEvent = nil
                        showingEditor = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("添加事项")
                }
            }
            .sheet(isPresented: $showingEditor) {
                EventEditorView(
                    initialDate: selectedDate,
                    existing: editingEvent
                ) { item, sync in
                    if editingEvent == nil {
                        calendarStore.add(item)
                    } else {
                        calendarStore.update(item)
                    }
                    if sync {
                        Task { await calendarStore.syncToSystemCalendar(item) }
                    }
                }
            }
            .alert("日历同步", isPresented: Binding(
                get: { calendarStore.syncMessage != nil },
                set: { if !$0 { calendarStore.syncMessage = nil } }
            )) {
                Button("好", role: .cancel) { calendarStore.syncMessage = nil }
            } message: {
                Text(calendarStore.syncMessage ?? "")
            }
            .task {
                await store.refresh()
            }
        }
    }

    private var monthHeader: some View {
        HStack {
            Button {
                changeMonth(-1)
            } label: {
                Image(systemName: "chevron.left")
                    .frame(width: 36, height: 36)
            }
            Spacer()
            VStack(spacing: 2) {
                Text(displayedMonth.formatted(.dateTime.year().month(.wide)))
                    .font(theme.font(22, weight: .semibold))
                    .foregroundStyle(theme.foreground)
                Text(ChineseCalendar.lunarFullText(selectedDate))
                    .font(theme.font(12))
                    .foregroundStyle(theme.secondary)
            }
            Spacer()
            Button {
                changeMonth(1)
            } label: {
                Image(systemName: "chevron.right")
                    .frame(width: 36, height: 36)
            }
        }
        .foregroundStyle(theme.foreground)
    }

    private var monthGrid: some View {
        GlassCard(padding: 12) {
            VStack(spacing: 8) {
                HStack(spacing: 4) {
                    ForEach(weekdays, id: \.self) { day in
                        Text(day)
                            .font(theme.font(12, weight: .medium))
                            .foregroundStyle(theme.secondary)
                            .frame(maxWidth: .infinity)
                    }
                }
                LazyVGrid(columns: columns, spacing: 4) {
                    ForEach(monthDays, id: \.self) { date in
                        dayCell(date)
                    }
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: 40)
                .onEnded { value in
                    if value.translation.width < -40 { changeMonth(1) }
                    if value.translation.width > 40 { changeMonth(-1) }
                }
        )
    }

    private func dayCell(_ date: Date) -> some View {
        let calendar = Calendar.current
        let inMonth = calendar.isDate(date, equalTo: displayedMonth, toGranularity: .month)
        let isToday = calendar.isDateInToday(date)
        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
        let festival = ChineseCalendar.festival(date)
        let weather = store.weather?.day(for: date)

        return Button {
            selectedDate = date
            if !inMonth { displayedMonth = date }
        } label: {
            VStack(spacing: 1) {
                Text("\(calendar.component(.day, from: date))")
                    .font(theme.font(16, weight: isToday ? .bold : .regular))
                Text(festival ?? ChineseCalendar.lunarText(date))
                    .font(theme.font(9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                HStack(spacing: 3) {
                    if let weather {
                        Image(systemName: WeatherCode.symbol(weather.weatherCode))
                            .font(.system(size: 9))
                            .symbolRenderingMode(.multicolor)
                        Text(Format.temp(weather.maxTemperature, fahrenheit: store.useFahrenheit))
                            .font(theme.font(9))
                    }
                    if calendarStore.hasEvents(on: date) {
                        Circle()
                            .fill(theme.warm)
                            .frame(width: 5, height: 5)
                    }
                }
                .frame(height: 12)
            }
            .foregroundStyle(
                isSelected ? Color.white : theme.foreground.opacity(inMonth ? 1 : 0.34)
            )
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(
                isSelected ? theme.accent : (isToday ? theme.accent.opacity(0.16) : Color.clear),
                in: RoundedRectangle(cornerRadius: 13)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13)
                    .stroke(isToday && !isSelected ? theme.accent.opacity(0.55) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }

    private var selectedDayCard: some View {
        let weather = store.weather?.day(for: selectedDate)
        let festival = ChineseCalendar.festival(selectedDate)
        return VStack(alignment: .leading, spacing: 10) {
            SectionTitle(
                title: selectedDate.formatted(date: .long, time: .omitted),
                trailing: festival
            )
            GlassCard {
                HStack(spacing: 14) {
                    if let weather {
                        Image(systemName: WeatherCode.symbol(weather.weatherCode))
                            .font(.system(size: 42))
                            .symbolRenderingMode(.multicolor)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(store.selectedCity.name) · \(WeatherCode.text(weather.weatherCode))")
                                .font(theme.font(17, weight: .semibold))
                                .foregroundStyle(theme.foreground)
                            Text("最高 \(Format.temp(weather.maxTemperature, fahrenheit: store.useFahrenheit)) · 最低 \(Format.temp(weather.minTemperature, fahrenheit: store.useFahrenheit))")
                                .font(theme.font(13))
                                .foregroundStyle(theme.secondary)
                            if let probability = weather.precipitationProbabilityMax {
                                Text("降水概率 \(Int(probability.rounded()))%")
                                    .font(theme.font(12))
                                    .foregroundStyle(theme.secondary)
                            }
                        }
                    } else {
                        Image(systemName: "calendar")
                            .font(.system(size: 34))
                            .foregroundStyle(theme.accent)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(ChineseCalendar.lunarFullText(selectedDate))
                                .font(theme.font(17, weight: .semibold))
                                .foregroundStyle(theme.foreground)
                            Text("这一天不在当前 15 日预报范围内")
                                .font(theme.font(13))
                                .foregroundStyle(theme.secondary)
                        }
                    }
                    Spacer()
                }
            }
        }
    }

    private var eventsCard: some View {
        let items = calendarStore.events(on: selectedDate)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionTitle(title: "这一天的事项", trailing: items.isEmpty ? nil : "\(items.count) 项")
                Button {
                    editingEvent = nil
                    showingEditor = true
                } label: {
                    Label("添加", systemImage: "plus")
                        .font(theme.font(13, weight: .medium))
                        .foregroundStyle(theme.accent)
                }
            }
            if items.isEmpty {
                GlassCard {
                    Text("还没有事项。点右上角加号，把这一天记下来。")
                        .font(theme.font(13))
                        .foregroundStyle(theme.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                VStack(spacing: 10) {
                    ForEach(items) { item in
                        GlassCard(padding: 13) {
                            HStack(spacing: 12) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(theme.warm)
                                    .frame(width: 4, height: 42)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.title)
                                        .font(theme.font(16, weight: .medium))
                                        .foregroundStyle(theme.foreground)
                                    HStack(spacing: 8) {
                                        Text(item.hasTime ? item.date.formatted(date: .omitted, time: .shortened) : "全天")
                                        if item.systemEventIdentifier != nil {
                                            Label("已同步", systemImage: "checkmark.icloud")
                                        }
                                    }
                                    .font(theme.font(12))
                                    .foregroundStyle(theme.secondary)
                                    if !item.note.isEmpty {
                                        Text(item.note)
                                            .font(theme.font(12))
                                            .foregroundStyle(theme.secondary)
                                            .lineLimit(2)
                                    }
                                }
                                Spacer()
                                Menu {
                                    Button("编辑", systemImage: "pencil") {
                                        editingEvent = item
                                        showingEditor = true
                                    }
                                    Button("同步到系统日历", systemImage: "calendar.badge.plus") {
                                        Task { await calendarStore.syncToSystemCalendar(item) }
                                    }
                                    Button("删除", systemImage: "trash", role: .destructive) {
                                        calendarStore.delete(item)
                                    }
                                } label: {
                                    Image(systemName: "ellipsis.circle")
                                        .foregroundStyle(theme.secondary)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var monthDays: [Date] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2 // Monday
        guard let monthInterval = calendar.dateInterval(of: .month, for: displayedMonth),
              let firstWeek = calendar.dateInterval(of: .weekOfMonth, for: monthInterval.start) else {
            return []
        }
        return (0..<42).compactMap {
            calendar.date(byAdding: .day, value: $0, to: firstWeek.start)
        }
    }

    private func changeMonth(_ value: Int) {
        if let next = Calendar.current.date(byAdding: .month, value: value, to: displayedMonth) {
            displayedMonth = next
        }
    }
}

struct EventEditorView: View {
    @Environment(\.dismiss) private var dismiss
    var initialDate: Date
    var existing: CalendarEventItem?
    var onSave: (CalendarEventItem, Bool) -> Void

    @State private var title = ""
    @State private var note = ""
    @State private var date = Date()
    @State private var hasTime = false
    @State private var reminder = -1
    @State private var syncToSystem = false

    var body: some View {
        NavigationStack {
            Form {
                Section("事项") {
                    TextField("标题", text: $title)
                    TextField("备注（可选）", text: $note, axis: .vertical)
                        .lineLimit(2...5)
                }
                Section("时间") {
                    Toggle("指定时间", isOn: $hasTime)
                    DatePicker(
                        "日期",
                        selection: $date,
                        displayedComponents: hasTime ? [.date, .hourAndMinute] : [.date]
                    )
                    Picker("提醒", selection: $reminder) {
                        Text("不提醒").tag(-1)
                        Text("准时").tag(0)
                        Text("提前 10 分钟").tag(10)
                        Text("提前 1 小时").tag(60)
                        Text("提前 1 天").tag(1440)
                    }
                }
                Section {
                    Toggle("同时同步到系统日历", isOn: $syncToSystem)
                } footer: {
                    Text("本地事项保存在本机；同步时会请求系统日历写入权限。")
                }
            }
            .navigationTitle(existing == nil ? "添加事项" : "编辑事项")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        var item = existing ?? CalendarEventItem(title: title, date: date)
                        item.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        item.note = note
                        item.date = date
                        item.hasTime = hasTime
                        item.reminderMinutes = reminder < 0 ? nil : reminder
                        onSave(item, syncToSystem)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let existing {
                    title = existing.title
                    note = existing.note
                    date = existing.date
                    hasTime = existing.hasTime
                    reminder = existing.reminderMinutes ?? -1
                } else {
                    date = initialDate
                }
            }
        }
    }
}
