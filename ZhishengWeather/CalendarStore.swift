import EventKit
import Foundation

@MainActor
final class CalendarStore: ObservableObject {
    @Published var events: [CalendarEventItem] = []
    @Published var syncMessage: String?

    private let key = "calendarEvents"
    private let eventStore = EKEventStore()

    init() {
        load()
    }

    func events(on date: Date) -> [CalendarEventItem] {
        events
            .filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
            .sorted { $0.date < $1.date }
    }

    func hasEvents(on date: Date) -> Bool {
        events.contains { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }

    func add(_ item: CalendarEventItem) {
        events.append(item)
        save()
    }

    func update(_ item: CalendarEventItem) {
        guard let index = events.firstIndex(where: { $0.id == item.id }) else { return }
        events[index] = item
        save()
    }

    func delete(_ item: CalendarEventItem) {
        events.removeAll { $0.id == item.id }
        save()
    }

    func syncToSystemCalendar(_ item: CalendarEventItem) async {
        do {
            let granted: Bool
            if #available(iOS 17.0, *) {
                granted = try await eventStore.requestWriteOnlyAccessToEvents()
            } else {
                granted = try await eventStore.requestAccess(to: .event)
            }
            guard granted else {
                syncMessage = "没有获得系统日历权限，事项仍保存在本机。"
                return
            }
            let event = EKEvent(eventStore: eventStore)
            event.title = item.title
            event.notes = item.note
            event.startDate = item.date
            event.endDate = item.date.addingTimeInterval(item.hasTime ? 3600 : 86400)
            event.isAllDay = !item.hasTime
            event.calendar = eventStore.defaultCalendarForNewEvents
            if let minutes = item.reminderMinutes {
                event.addAlarm(EKAlarm(relativeOffset: TimeInterval(-minutes * 60)))
            }
            try eventStore.save(event, span: .thisEvent)
            var updated = item
            updated.systemEventIdentifier = event.eventIdentifier
            update(updated)
            syncMessage = "已同步到系统日历。"
        } catch {
            syncMessage = "同步失败：\(error.localizedDescription)"
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode([CalendarEventItem].self, from: data) else {
            return
        }
        events = decoded
    }

    private func save() {
        if let data = try? JSONEncoder().encode(events) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

enum ChineseCalendar {
    private static let lunarMonths = ["正月", "二月", "三月", "四月", "五月", "六月", "七月", "八月", "九月", "十月", "冬月", "腊月"]
    private static let lunarDays = [
        "初一", "初二", "初三", "初四", "初五", "初六", "初七", "初八", "初九", "初十",
        "十一", "十二", "十三", "十四", "十五", "十六", "十七", "十八", "十九", "二十",
        "廿一", "廿二", "廿三", "廿四", "廿五", "廿六", "廿七", "廿八", "廿九", "三十"
    ]

    static func lunarText(_ date: Date) -> String {
        let calendar = Calendar(identifier: .chinese)
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)
        let monthText = lunarMonths[safe: month - 1] ?? ""
        let dayText = lunarDays[safe: day - 1] ?? ""
        return day == 1 ? monthText : dayText
    }

    static func lunarFullText(_ date: Date) -> String {
        let calendar = Calendar(identifier: .chinese)
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)
        return "农历\(lunarMonths[safe: month - 1] ?? "")\(lunarDays[safe: day - 1] ?? "")"
    }

    static func festival(_ date: Date) -> String? {
        let gregorian = Calendar(identifier: .gregorian)
        let month = gregorian.component(.month, from: date)
        let day = gregorian.component(.day, from: date)
        let solar: [String: String] = [
            "1-1": "元旦", "2-14": "情人节", "3-8": "妇女节", "3-12": "植树节",
            "4-1": "愚人节", "5-1": "劳动节", "5-4": "青年节", "6-1": "儿童节",
            "7-1": "建党节", "8-1": "建军节", "9-10": "教师节", "10-1": "国庆节",
            "12-25": "圣诞节"
        ]
        if let value = solar["\(month)-\(day)"] { return value }

        let chinese = Calendar(identifier: .chinese)
        let lunarMonth = chinese.component(.month, from: date)
        let lunarDay = chinese.component(.day, from: date)
        let lunar: [String: String] = [
            "1-1": "春节", "1-15": "元宵节", "2-2": "龙抬头", "5-5": "端午节",
            "7-7": "七夕", "7-15": "中元节", "8-15": "中秋节", "9-9": "重阳节",
            "12-8": "腊八节", "12-23": "小年"
        ]
        if let value = lunar["\(lunarMonth)-\(lunarDay)"] { return value }

        // 除夕：农历腊月最后一天
        if lunarMonth == 12 {
            let tomorrow = gregorian.date(byAdding: .day, value: 1, to: date) ?? date
            if chinese.component(.month, from: tomorrow) == 1,
               chinese.component(.day, from: tomorrow) == 1 {
                return "除夕"
            }
        }
        return nil
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
