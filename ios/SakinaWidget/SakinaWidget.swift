import SwiftUI
import WidgetKit

// MARK: - Shared App Group Store

private enum SakinaWidgetStore {
    static let appGroupId = "group.com.sakina.app.sakina"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupId) ?? .standard
    }

    static func string(_ key: String, fallback: String) -> String {
        let value = defaults.string(forKey: key)?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (value?.isEmpty == false) ? value! : fallback
    }

    static func double(_ key: String) -> Double? {
        guard let num = defaults.object(forKey: key) as? NSNumber else { return nil }
        return num.doubleValue
    }

    static func int(_ key: String, fallback: Int = 0) -> Int {
        guard let num = defaults.object(forKey: key) as? NSNumber else { return fallback }
        return num.intValue
    }

    static func parseUpcomingPrayer(after now: Date) -> (name: String, date: Date, index: Int)? {
        let csv = defaults.string(forKey: "prayer_epochs_csv") ?? ""
        let parts = csv.split(separator: ",")
        var parsed: [(String, Date, Int)] = []
        for (idx, part) in parts.enumerated() {
            let pair = part.split(separator: "|")
            guard pair.count == 2, let ms = Double(pair[1]) else { continue }
            parsed.append((String(pair[0]), Date(timeIntervalSince1970: ms / 1000.0), idx))
        }
        if let next = parsed.first(where: { $0.1 > now }) {
            return next
        }
        if let epochMs = double("next_prayer_epoch_ms") {
            let date = Date(timeIntervalSince1970: epochMs / 1000.0)
            let name = string("next_prayer_name", fallback: "الصلاة القادمة")
            return (name, date, int("next_prayer_index", fallback: 0))
        }
        return nil
    }
}

// MARK: - Sakina Palette

private enum SakinaColors {
    static let bgTop = Color(red: 0.06, green: 0.16, blue: 0.13)
    static let bgBottom = Color(red: 0.03, green: 0.09, blue: 0.08)
    static let gold = Color(red: 0.88, green: 0.78, blue: 0.54)
    static let goldSoft = Color(red: 0.94, green: 0.87, blue: 0.70)
    static let textLight = Color(red: 0.96, green: 0.94, blue: 0.89)
    static let textMuted = Color(red: 0.72, green: 0.76, blue: 0.73)
    static let cardHighlight = Color.white.opacity(0.11)
}

private extension View {
    @ViewBuilder
    func sakinaWidgetBackground() -> some View {
        if #available(iOS 17.0, *) {
            containerBackground(for: .widget) {
                LinearGradient(
                    colors: [SakinaColors.bgTop, SakinaColors.bgBottom],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        } else {
            background(
                LinearGradient(
                    colors: [SakinaColors.bgTop, SakinaColors.bgBottom],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        }
    }
}

// MARK: - Timeline Entry

struct SakinaEntry: TimelineEntry {
    let date: Date
    let nextPrayerName: String
    let nextPrayerTimeText: String
    let nextPrayerDate: Date?
    let nextPrayerIndex: Int
    let hijriDate: String
    let cityName: String
    let fajr: String
    let dhuhr: String
    let asr: String
    let maghrib: String
    let isha: String
    let reminderText: String
    let reminderSource: String
    let hasSyncedData: Bool
}

struct SakinaProvider: TimelineProvider {
    private func loadEntry(for date: Date) -> SakinaEntry {
        let upcoming = SakinaWidgetStore.parseUpcomingPrayer(after: date)
        let hasData = SakinaWidgetStore.double("next_prayer_epoch_ms") != nil ||
            SakinaWidgetStore.defaults.string(forKey: "fajr_time") != nil

        let hadith = SakinaWidgetStore.defaults.string(forKey: "daily_hadith_text")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let hadithSrc = SakinaWidgetStore.defaults.string(forKey: "daily_hadith_source")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let ayah = SakinaWidgetStore.defaults.string(forKey: "daily_ayah_text")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let ayahRef = SakinaWidgetStore.defaults.string(forKey: "daily_ayah_ref")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        let reminderText: String
        let reminderSource: String
        if !hadith.isEmpty {
            reminderText = hadith
            reminderSource = hadithSrc.isEmpty ? "حديث نبوي" : hadithSrc
        } else if !ayah.isEmpty {
            reminderText = "﴿\(ayah)﴾"
            reminderSource = ayahRef.isEmpty ? "القرآن الكريم" : ayahRef
        } else {
            reminderText = "«أَحَبُّ الأَعْمَالِ إِلَى اللَّهِ أَدْوَمُهَا وَإِنْ قَلَّ»"
            reminderSource = "متفق عليه • افتح سكينة للمزامنة"
        }

        let formattedNextTime: String
        if let upDate = upcoming?.date {
            let f = DateFormatter()
            f.locale = Locale(identifier: "ar_SA")
            f.dateFormat = "h:mm a"
            formattedNextTime = f.string(from: upDate)
        } else {
            formattedNextTime = SakinaWidgetStore.string("next_prayer_time", fallback: "--:--")
        }

        return SakinaEntry(
            date: date,
            nextPrayerName: upcoming?.name ?? SakinaWidgetStore.string("next_prayer_name", fallback: "الصلاة القادمة"),
            nextPrayerTimeText: formattedNextTime,
            nextPrayerDate: upcoming?.date,
            nextPrayerIndex: upcoming?.index ?? SakinaWidgetStore.int("next_prayer_index", fallback: 0),
            hijriDate: SakinaWidgetStore.string("hijri_date", fallback: "سكينة"),
            cityName: SakinaWidgetStore.string("city_name", fallback: "افتح التطبيق للمزامنة"),
            fajr: SakinaWidgetStore.string("fajr_time", fallback: "--:--"),
            dhuhr: SakinaWidgetStore.string("dhuhr_time", fallback: "--:--"),
            asr: SakinaWidgetStore.string("asr_time", fallback: "--:--"),
            maghrib: SakinaWidgetStore.string("maghrib_time", fallback: "--:--"),
            isha: SakinaWidgetStore.string("isha_time", fallback: "--:--"),
            reminderText: reminderText,
            reminderSource: reminderSource,
            hasSyncedData: hasData
        )
    }

    func placeholder(in context: Context) -> SakinaEntry {
        loadEntry(for: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (SakinaEntry) -> Void) {
        completion(loadEntry(for: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SakinaEntry>) -> Void) {
        let now = Date()
        var entries: [SakinaEntry] = [loadEntry(for: now)]

        // Pre-schedule refreshes right after each upcoming prayer so the widget rolls forward automatically.
        let csv = SakinaWidgetStore.defaults.string(forKey: "prayer_epochs_csv") ?? ""
        for part in csv.split(separator: ",") {
            let pair = part.split(separator: "|")
            guard pair.count == 2, let ms = Double(pair[1]) else { continue }
            let prayerTime = Date(timeIntervalSince1970: ms / 1000.0).addingTimeInterval(2)
            if prayerTime > now {
                entries.append(loadEntry(for: prayerTime))
            }
        }

        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: now) ?? now.addingTimeInterval(1800)
        completion(Timeline(entries: entries, policy: .after(nextRefresh)))
    }
}

// MARK: - Widget 1: Next Prayer & Live Countdown (Home + Lock Screen)

struct SakinaNextPrayerView: View {
    @Environment(\.widgetFamily) var family
    let entry: SakinaEntry

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
        case .systemMedium:
            mediumView
        default:
            if #available(iOS 16.0, *) {
                lockScreenView
            } else {
                smallView
            }
        }
    }

    private var smallView: some View {
        VStack(alignment: .trailing, spacing: 6) {
            HStack {
                Text(entry.hijriDate)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(SakinaColors.textMuted)
                    .lineLimit(1)
                Spacer()
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 12))
                    .foregroundColor(SakinaColors.gold)
            }
            Spacer(minLength: 2)
            Text("الصلاة القادمة")
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(SakinaColors.textMuted)
            Text(entry.nextPrayerName)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(SakinaColors.goldSoft)
                .lineLimit(1)
            Text(entry.nextPrayerTimeText)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(SakinaColors.textLight)
            if let target = entry.nextPrayerDate, target > entry.date {
                Text(target, style: .timer)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(SakinaColors.gold)
                    .multilineTextAlignment(.trailing)
            } else {
                Text(entry.hasSyncedData ? "حان الآن" : "افتح سكينة")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(SakinaColors.gold)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
        .sakinaWidgetBackground()
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var mediumView: some View {
        HStack(spacing: 14) {
            VStack(alignment: .trailing, spacing: 5) {
                HStack(spacing: 6) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 13))
                        .foregroundColor(SakinaColors.gold)
                    Text("سكينة • \(entry.cityName)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(SakinaColors.textMuted)
                        .lineLimit(1)
                }
                Spacer(minLength: 2)
                Text("الصلاة القادمة: \(entry.nextPrayerName)")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(SakinaColors.goldSoft)
                    .lineLimit(1)
                Text(entry.hijriDate)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(SakinaColors.textMuted)
                    .lineLimit(1)
                Spacer(minLength: 2)
                Text("موعد الأذان: \(entry.nextPrayerTimeText)")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(SakinaColors.textLight)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)

            VStack(spacing: 4) {
                Text("المتبقي")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundColor(SakinaColors.textMuted)
                if let target = entry.nextPrayerDate, target > entry.date {
                    Text(target, style: .timer)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(SakinaColors.gold)
                        .multilineTextAlignment(.center)
                } else {
                    Text(entry.hasSyncedData ? "الآن" : "--:--")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(SakinaColors.gold)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 14)
            .background(SakinaColors.cardHighlight)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .sakinaWidgetBackground()
        .environment(\.layoutDirection, .rightToLeft)
    }

    @available(iOS 16.0, *)
    @ViewBuilder
    private var lockScreenView: some View {
        switch family {
        case .accessoryInline:
            if let target = entry.nextPrayerDate, target > entry.date {
                Label {
                    Text("\(entry.nextPrayerName) • ") + Text(target, style: .timer)
                } icon: {
                    Image(systemName: "moon.stars.fill")
                }
            } else {
                Label("\(entry.nextPrayerName) \(entry.nextPrayerTimeText)", systemImage: "moon.stars.fill")
            }
        case .accessoryCircular:
            VStack(spacing: 1) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 11))
                Text(entry.nextPrayerName)
                    .font(.system(size: 10, weight: .bold))
                    .lineLimit(1)
                if let target = entry.nextPrayerDate, target > entry.date {
                    Text(target, style: .timer)
                        .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .multilineTextAlignment(.center)
                }
            }
        default:
            VStack(alignment: .trailing, spacing: 2) {
                HStack(spacing: 4) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 10))
                    Text("الصلاة القادمة: \(entry.nextPrayerName)")
                        .font(.system(size: 12.5, weight: .bold))
                        .lineLimit(1)
                }
                HStack(spacing: 6) {
                    Text(entry.nextPrayerTimeText)
                        .font(.system(size: 11.5, weight: .medium))
                    if let target = entry.nextPrayerDate, target > entry.date {
                        Text("•")
                        Text(target, style: .timer)
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .monospacedDigit()
                    }
                }
                Text(entry.hijriDate)
                    .font(.system(size: 10))
                    .opacity(0.8)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .environment(\.layoutDirection, .rightToLeft)
        }
    }
}

struct SakinaNextPrayerWidget: Widget {
    let kind: String = "SakinaNextPrayerWidget"

    private var supportedFamilies: [WidgetFamily] {
        if #available(iOS 16.0, *) {
            return [.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline, .accessoryCircular]
        }
        return [.systemSmall, .systemMedium]
    }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SakinaProvider()) { entry in
            SakinaNextPrayerView(entry: entry)
        }
        .configurationDisplayName("الصلاة القادمة • سكينة")
        .description("يعرض الصلاة القادمة والوقت المتبقي لها حيّاً على الشاشة الرئيسية وشاشة القفل.")
        .supportedFamilies(supportedFamilies)
    }
}

// MARK: - Widget 2: All 5 Daily Prayers (Home Medium)

struct SakinaAllPrayersView: View {
    let entry: SakinaEntry

    private var items: [(String, String, Int)] {
        [
            ("الفجر", entry.fajr, 0),
            ("الظهر", entry.dhuhr, 1),
            ("العصر", entry.asr, 2),
            ("المغرب", entry.maghrib, 3),
            ("العشاء", entry.isha, 4),
        ]
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 12))
                        .foregroundColor(SakinaColors.gold)
                    Text("مواقيت الصلاة • \(entry.cityName)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(SakinaColors.goldSoft)
                        .lineLimit(1)
                }
                Spacer()
                Text(entry.hijriDate)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(SakinaColors.textMuted)
                    .lineLimit(1)
            }

            HStack(spacing: 6) {
                ForEach(items, id: \.2) { item in
                    let isNext = entry.hasSyncedData && item.2 == entry.nextPrayerIndex
                    VStack(spacing: 4) {
                        Text(item.0)
                            .font(.system(size: 11, weight: isNext ? .bold : .medium))
                            .foregroundColor(isNext ? SakinaColors.gold : SakinaColors.textMuted)
                        Text(item.1)
                            .font(.system(size: 10.5, weight: isNext ? .bold : .semibold))
                            .foregroundColor(SakinaColors.textLight)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(isNext ? SakinaColors.cardHighlight : Color.white.opacity(0.04))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(isNext ? SakinaColors.gold.opacity(0.55) : Color.clear, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }

            if let target = entry.nextPrayerDate, target > entry.date {
                HStack(spacing: 6) {
                    Text("المتبقي لصلاة \(entry.nextPrayerName):")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(SakinaColors.textMuted)
                    Text(target, style: .timer)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(SakinaColors.gold)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .sakinaWidgetBackground()
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct SakinaAllPrayersWidget: Widget {
    let kind: String = "SakinaAllPrayersWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SakinaProvider()) { entry in
            SakinaAllPrayersView(entry: entry)
        }
        .configurationDisplayName("مواقيت الصلوات الخمس • سكينة")
        .description("عرض جميع الصلوات الخمس مع تمييز الصلاة القادمة والعدّاد الحي.")
        .supportedFamilies([.systemMedium])
    }
}

// MARK: - Widget 3: Daily Hadith / Ayah (Home + Lock Screen)

struct SakinaDailyReminderView: View {
    @Environment(\.widgetFamily) var family
    let entry: SakinaEntry

    var body: some View {
        if #available(iOS 16.0, *), family == .accessoryRectangular {
            VStack(alignment: .trailing, spacing: 2) {
                Text(entry.reminderText)
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(2)
                Text(entry.reminderSource)
                    .font(.system(size: 9.5))
                    .opacity(0.75)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .environment(\.layoutDirection, .rightToLeft)
        } else {
            VStack(alignment: .trailing, spacing: 8) {
                HStack {
                    HStack(spacing: 5) {
                        Image(systemName: "text.quote")
                            .font(.system(size: 11))
                            .foregroundColor(SakinaColors.gold)
                        Text("إشراقة اليوم • سكينة")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundColor(SakinaColors.goldSoft)
                    }
                    Spacer()
                    Text(entry.hijriDate)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(SakinaColors.textMuted)
                }
                Spacer(minLength: 2)
                Text(entry.reminderText)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundColor(SakinaColors.textLight)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(3)
                Spacer(minLength: 2)
                Text(entry.reminderSource)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(SakinaColors.gold)
                    .lineLimit(1)
            }
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
            .sakinaWidgetBackground()
            .environment(\.layoutDirection, .rightToLeft)
        }
    }
}

struct SakinaDailyReminderWidget: Widget {
    let kind: String = "SakinaDailyReminderWidget"

    private var supportedFamilies: [WidgetFamily] {
        if #available(iOS 16.0, *) {
            return [.systemMedium, .accessoryRectangular]
        }
        return [.systemMedium]
    }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SakinaProvider()) { entry in
            SakinaDailyReminderView(entry: entry)
        }
        .configurationDisplayName("حديث وآية اليوم • سكينة")
        .description("حديث نبوي شريف أو آية قرآنية متجددة يومياً على شاشتك الرئيسية وشاشة القفل.")
        .supportedFamilies(supportedFamilies)
    }
}

// MARK: - Bundle Entry Point

@main
struct SakinaWidgetBundle: WidgetBundle {
    var body: some Widget {
        SakinaNextPrayerWidget()
        SakinaAllPrayersWidget()
        SakinaDailyReminderWidget()
    }
}
