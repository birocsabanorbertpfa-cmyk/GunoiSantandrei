import Foundation
import SwiftUI

enum Language: String, CaseIterable, Sendable {
    case ro, hu

    var other: Language { self == .ro ? .hu : .ro }

    /// The phone's language. iOS puts the one chosen for this app in its own settings first in the list.
    static var automatic: Language { preferred(from: Locale.preferredLanguages) }

    /// Romanian on phones that speak neither language. `Bundle.preferredLocalizations` would say Hungarian there.
    static func preferred(from identifiers: [String]) -> Language {
        identifiers.lazy
            .compactMap { Locale(identifier: $0).language.languageCode?.identifier }
            .compactMap(Language.init)
            .first ?? .ro
    }
}

/// The texts of one language. Looked up here and not by iOS, because the language can be changed in the app.
struct Texts: Sendable {
    let language: Language
    private let table: [String: String]

    init(_ language: Language) {
        self.language = language
        table = Bundle.main.url(
            forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: language.rawValue
        ).flatMap { NSDictionary(contentsOf: $0) as? [String: String] } ?? [:]
    }

    enum Key: String, CaseIterable {
        case datePattern = "date_pattern"
        case shortDatePattern = "short_date_pattern"
        case dayPattern = "day_pattern"
        case monthPattern = "month_pattern"
        case nextPickup = "next_pickup"
        case today, tomorrow
        case inDays = "in_days"
        case plastic, paper, glass, textile, residual
        case plasticContainer = "plastic_container"
        case paperContainer = "paper_container"
        case glassContainer = "glass_container"
        case textileContainer = "textile_container"
        case residualContainer = "residual_container"
        case noPickup = "no_pickup"
        case noDataTitle = "no_data_title"
        case noDataBody = "no_data_body"
        case noticeDetails = "notice_details"
        case previousMonth = "previous_month"
        case nextMonth = "next_month"
        case notOfficial = "not_official"
        case officialCalendar = "official_calendar"
        case settings, language
        case languageAuto = "language_auto"
        case wasteTypes = "waste_types"
        case about, version, reminder
        case reminderSwitch = "reminder_switch"
        case reminderTime = "reminder_time"
        case reminderBlocked = "reminder_blocked"
        case openPhoneSettings = "open_phone_settings"
        case reminderSample = "reminder_sample"
        case reminderSampleTitle = "reminder_sample_title"
        case reminderSampleSent = "reminder_sample_sent"
        case reminderSampleNext = "reminder_sample_next"
        case widget
        case widgetDescription = "widget_description"
        case widgetHome = "widget_home"
        case widgetHomeIOS17 = "widget_home_ios17"
        case widgetLock = "widget_lock"
        case widgetLanguage = "widget_language"
        case widgetInfo = "widget_info"
    }

    subscript(key: Key) -> String { table[key.rawValue] ?? key.rawValue }

    func callAsFunction(_ key: Key, _ arguments: CVarArg...) -> String {
        String(format: self[key], arguments: arguments)
    }

    /// Locale of the texts, so an English phone does not mix English day names into Romanian text.
    var locale: Locale { Locale(identifier: language == .ro ? "ro_RO" : "hu_HU") }

    /// "Miercuri, 6 ianuarie"
    func date(_ day: Day) -> String { format(day.utcDate, self[.datePattern]) }

    /// "19:00", by the clock in Sântandrei
    func time(_ date: Date) -> String {
        let parts = santandrei.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", parts.hour!, parts.minute!)
    }

    /// "Mie., 6 ian."
    func shortDate(_ day: Day) -> String { format(day.utcDate, self[.shortDatePattern]) }

    /// "6 ian."
    func shortestDate(_ day: Day) -> String { format(day.utcDate, self[.dayPattern]) }

    /// "Ianuarie 2027"
    func month(_ month: Month) -> String { format(month.firstDay.utcDate, self[.monthPattern]) }

    /// Monday first.
    var weekdays: [String] {
        let sundayFirst = formatter("").shortStandaloneWeekdaySymbols!
        return (sundayFirst[1...] + sundayFirst[..<1]).map { $0.replacingOccurrences(of: ".", with: "") }
    }

    func name(_ type: WasteType) -> String {
        switch type {
        case .plastic: self[.plastic]
        case .paper: self[.paper]
        case .glass: self[.glass]
        case .textile: self[.textile]
        case .residual: self[.residual]
        }
    }

    func container(_ type: WasteType) -> String {
        switch type {
        case .plastic: self[.plasticContainer]
        case .paper: self[.paperContainer]
        case .glass: self[.glassContainer]
        case .textile: self[.textileContainer]
        case .residual: self[.residualContainer]
        }
    }

    func names(_ types: [WasteType]) -> String { types.map(name).joined(separator: ", ") }

    func containers(_ types: [WasteType]) -> String { types.map(container).joined(separator: ", ") }

    private func formatter(_ pattern: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = utc.timeZone
        formatter.dateFormat = pattern
        return formatter
    }

    private func format(_ date: Date, _ pattern: String) -> String {
        let text = formatter(pattern).string(from: date)
        return text.prefix(1).uppercased(with: locale) + text.dropFirst()
    }
}

extension EnvironmentValues {
    @Entry var texts = Texts(.ro)
}
