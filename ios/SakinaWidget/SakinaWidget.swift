import SwiftUI
import WidgetKit

// MARK: - Signer-Agnostic Shared App Group Store

private enum SakinaWidgetStore {
    static let fallbackAppGroupId = "group.com.sakina.app.sakina"
    static let snapshotFileName = "sakina_widget_snapshot.json"

    static func resolveAppGroupId() -> String? {
        var candidates: [String] = []
        var seen = Set<String>()

        func appendCandidate(_ raw: String) {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, !trimmed.contains("*"), !seen.contains(trimmed) else { return }
            seen.insert(trimmed)
            candidates.append(trimmed)
        }

        let mainURL = Bundle.main.bundleURL
        let containingURL: URL? = mainURL.pathExtension == "appex"
            ? mainURL.deletingLastPathComponent().deletingLastPathComponent()
            : nil

        // 1. Parse embedded.mobileprovision from extension and containing app bundle.
        var profileGroups: [String] = []
        for baseURL in [mainURL, containingURL].compactMap({ $0 }) {
            let profileURL = baseURL.appendingPathComponent("embedded.mobileprovision")
            profileGroups.append(contentsOf: parseAppGroups(fromProvisionAt: profileURL))
        }
        for g in profileGroups.sorted() {
            appendCandidate(g)
        }

        // 2. Check ALTAppGroups injected by AltStore / SideStore.
        if let altGroups = Bundle.main.infoDictionary?["ALTAppGroups"] as? [String] {
            for g in altGroups { appendCandidate(g) }
        }
        if let appURL = containingURL {
            let infoURL = appURL.appendingPathComponent("Info.plist")
            if let data = try? Data(contentsOf: infoURL),
               let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
               let altGroups = plist["ALTAppGroups"] as? [String] {
                for g in altGroups { appendCandidate(g) }
            }
        }

        // 3. Derive group.<mainBundleId> (stripping extension suffix when running inside .appex).
        if let bundleId = Bundle.main.bundleIdentifier, !bundleId.isEmpty {
            let mainBundleId: String
            if mainURL.pathExtension == "appex", let dot = bundleId.lastIndex(of: ".") {
                mainBundleId = String(bundleId[..<dot])
            } else {
                mainBundleId = bundleId
            }
            appendCandidate("group.\(mainBundleId)")
        }

        // 4. Hardcoded default fallback.
        appendCandidate(fallbackAppGroupId)

        let fm = FileManager.default
        for candidate in candidates {
            if fm.containerURL(forSecurityApplicationGroupIdentifier: candidate) != nil {
                return candidate
            }
        }
        return nil
    }

    private static func parseAppGroups(fromProvisionAt url: URL) -> [String] {
        guard let rawData = try? Data(contentsOf: url) else { return [] }
        let startMarker = Data("<plist".utf8)
        let endMarker = Data("</plist>".utf8)
        guard let startRange = rawData.range(of: startMarker),
              let endRange = rawData.range(of: endMarker, in: startRange.lowerBound..<rawData.endIndex)
        else { return [] }

        let plistData = rawData.subdata(in: startRange.lowerBound..<endRange.upperBound)
        guard let plist = try? PropertyListSerialization.propertyList(from: plistData, options: [], format: nil) as? [String: Any],
              let entitlements = plist["Entitlements"] as? [String: Any],
              let groups = entitlements["com.apple.security.application-groups"] as? [String]
        else { return [] }

        return groups
    }

    struct StoreContext {
        let groupId: String?
        let defaults: UserDefaults?
        let snapshot: [String: Any]

        var hasAppGroup: Bool { groupId != nil }

        func string(_ key: String) -> String? {
            if let s = snapshot[key] as? String {
                let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
                if !t.isEmpty { return t }
            }
            if let s = defaults?.string(forKey: key) {
                let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
                if !t.isEmpty { return t }
            }
            return nil
        }

        func string(_ key: String, fallback: String) -> String {
            return string(key) ?? fallback
        }

        func double(_ key: String) -> Double? {
            if let num = snapshot[key] as? NSNumber {
                return num.doubleValue
            }
            if let d = snapshot[key] as? Double {
                return d
            }
            if let i = snapshot[key] as? Int {
                return Double(i)
            }
            if let num = defaults?.object(forKey: key) as? NSNumber {
                return num.doubleValue
            }
            return nil
        }

        func int(_ key: String, fallback: Int = 0) -> Int {
            if let num = snapshot[key] as? NSNumber {
                return num.intValue
            }
            if let i = snapshot[key] as? Int {
                return i
            }
            if let num = defaults?.object(forKey: key) as? NSNumber {
                return num.intValue
            }
            return fallback
        }

        func parseUpcomingPrayer(after now: Date) -> (name: String, date: Date, index: Int)? {
            let csv = string("prayer_epochs_csv") ?? ""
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

    static func loadContext() -> StoreContext {
        let groupId = resolveAppGroupId()
        var snapshot: [String: Any] = [:]
        var defaults: UserDefaults? = nil

        if let gid = groupId {
            defaults = UserDefaults(suiteName: gid)
            if let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: gid) {
                let fileURL = containerURL.appendingPathComponent(snapshotFileName)
                if let data = try? Data(contentsOf: fileURL),
                   let json = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] {
                    snapshot = json
                }
            }
        } else {
            defaults = .standard
        }

        return StoreContext(groupId: groupId, defaults: defaults, snapshot: snapshot)
    }
}

// MARK: - Sakina Palette & iOS 15–18 Compatibility Helpers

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

    @ViewBuilder
    func sakinaAccessoryBackground() -> some View {
        if #available(iOS 17.0, *) {
            containerBackground(for: .widget) {
                Color.clear
            }
        } else {
            self
        }
    }
}

private extension WidgetConfiguration {
    func sakinaContentMarginsDisabled() -> some WidgetConfiguration {
        contentMarginsDisabled()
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
    let hasAppGroup: Bool
}

struct SakinaProvider: TimelineProvider {
    private func loadEntry(for date: Date, ctx: SakinaWidgetStore.StoreContext) -> SakinaEntry {
        let upcoming = ctx.parseUpcomingPrayer(after: date)
        let hasData = ctx.double("next_prayer_epoch_ms") != nil || ctx.string("fajr_time") != nil
        let syncPrompt = ctx.hasAppGroup ? "افتح سكينة للمزامنة" : "أعد التثبيت مع App Group"

        let hadith = ctx.string("daily_hadith_text") ?? ""
        let hadithSrc = ctx.string("daily_hadith_source") ?? ""
        let ayah = ctx.string("daily_ayah_text") ?? ""
        let ayahRef = ctx.string("daily_ayah_ref") ?? ""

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
            reminderSource = "متفق عليه • \(syncPrompt)"
        }

        let formattedNextTime: String
        if let upDate = upcoming?.date {
            let f = DateFormatter()
            f.locale = Locale(identifier: "ar_SA")
            f.dateFormat = "h:mm a"
            formattedNextTime = f.string(from: upDate)
        } else {
            formattedNextTime = ctx.string("next_prayer_time", fallback: "--:--")
        }

        return SakinaEntry(
            date: date,
            nextPrayerName: upcoming?.name ?? ctx.string("next_prayer_name", fallback: "الصلاة القادمة"),
            nextPrayerTimeText: formattedNextTime,
            nextPrayerDate: upcoming?.date,
            nextPrayerIndex: upcoming?.index ?? ctx.int("next_prayer_index", fallback: 0),
            hijriDate: ctx.string("hijri_date", fallback: "سكينة"),
            cityName: ctx.string("city_name", fallback: syncPrompt),
            fajr: ctx.string("fajr_time", fallback: "--:--"),
            dhuhr: ctx.string("dhuhr_time", fallback: "--:--"),
            asr: ctx.string("asr_time", fallback: "--:--"),
            maghrib: ctx.string("maghrib_time", fallback: "--:--"),
            isha: ctx.string("isha_time", fallback: "--:--"),
            reminderText: reminderText,
            reminderSource: reminderSource,
            hasSyncedData: hasData,
            hasAppGroup: ctx.hasAppGroup
        )
    }

    func placeholder(in context: Context) -> SakinaEntry {
        loadEntry(for: Date(), ctx: SakinaWidgetStore.loadContext())
    }

    func getSnapshot(in context: Context, completion: @escaping (SakinaEntry) -> Void) {
        completion(loadEntry(for: Date(), ctx: SakinaWidgetStore.loadContext()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SakinaEntry>) -> Void) {
        let now = Date()
        let ctx = SakinaWidgetStore.loadContext()
        var entries: [SakinaEntry] = [loadEntry(for: now, ctx: ctx)]

        // Pre-schedule refreshes right after each upcoming prayer so the widget rolls forward automatically.
        let csv = ctx.string("prayer_epochs_csv") ?? ""
        for part in csv.split(separator: ",") {
            let pair = part.split(separator: "|")
            guard pair.count == 2, let ms = Double(pair[1]) else { continue }
            let prayerTime = Date(timeIntervalSince1970: ms / 1000.0).addingTimeInterval(2)
            if prayerTime > now {
                entries.append(loadEntry(for: prayerTime, ctx: ctx))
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
        VStack(alignment: .leading, spacing: 5) {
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
                .font(.system(size: 21, weight: .bold))
                .foregroundColor(SakinaColors.goldSoft)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(entry.nextPrayerTimeText)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(SakinaColors.textLight)
            if let target = entry.nextPrayerDate, target > entry.date {
                Text(target, style: .timer)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(SakinaColors.gold)
                    .multilineTextAlignment(.leading)
            } else {
                Text(entry.hasSyncedData ? "حان الآن" : (entry.hasAppGroup ? "افتح سكينة" : "أعد التثبيت"))
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundColor(SakinaColors.gold)
                    .lineLimit(1)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .environment(\.layoutDirection, .rightToLeft)
        .sakinaWidgetBackground()
    }

    private var mediumView: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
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
                    .font(.system(size: 17.5, weight: .bold))
                    .foregroundColor(SakinaColors.goldSoft)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(entry.hijriDate)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(SakinaColors.textMuted)
                    .lineLimit(1)
                Spacer(minLength: 2)
                Text("موعد الأذان: \(entry.nextPrayerTimeText)")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(SakinaColors.textLight)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 4) {
                Text("المتبقي")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundColor(SakinaColors.textMuted)
                if let target = entry.nextPrayerDate, target > entry.date {
                    Text(target, style: .timer)
                        .font(.system(size: 19, weight: .bold, design: .rounded))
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
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.layoutDirection, .rightToLeft)
        .sakinaWidgetBackground()
    }

    @available(iOS 16.0, *)
    private var lockScreenView: some View {
        Group {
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
                    } else {
                        Text(entry.nextPrayerTimeText)
                            .font(.system(size: 9, weight: .semibold))
                            .lineLimit(1)
                    }
                }
            default:
                VStack(alignment: .leading, spacing: 2) {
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
                    Text(entry.hasSyncedData ? entry.hijriDate : entry.cityName)
                        .font(.system(size: 10))
                        .opacity(0.8)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, .rightToLeft)
            }
        }
        .sakinaAccessoryBackground()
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
        .sakinaContentMarginsDisabled()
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
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundColor(SakinaColors.goldSoft)
                        .lineLimit(1)
                }
                Spacer()
                Text(entry.hijriDate)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(SakinaColors.textMuted)
                    .lineLimit(1)
            }

            HStack(spacing: 5) {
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
                            .minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 2)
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
            } else if !entry.hasSyncedData {
                Text(entry.hasAppGroup ? "افتح تطبيق سكينة لمزامنة المواقيت" : "أعد التثبيت مع تفعيل App Group")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundColor(SakinaColors.gold)
                    .lineLimit(1)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.layoutDirection, .rightToLeft)
        .sakinaWidgetBackground()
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
        .sakinaContentMarginsDisabled()
    }
}

// MARK: - Widget 3: Daily Hadith / Ayah (Home + Lock Screen)

struct SakinaDailyReminderView: View {
    @Environment(\.widgetFamily) var family
    let entry: SakinaEntry

    var body: some View {
        if #available(iOS 16.0, *), family == .accessoryRectangular {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.reminderText)
                    .font(.system(size: 11, weight: .semibold))
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                Text(entry.reminderSource)
                    .font(.system(size: 9.5))
                    .opacity(0.75)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.layoutDirection, .rightToLeft)
            .sakinaAccessoryBackground()
        } else {
            VStack(alignment: .leading, spacing: 8) {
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
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
                Spacer(minLength: 2)
                Text(entry.reminderSource)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(SakinaColors.gold)
                    .lineLimit(1)
            }
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .environment(\.layoutDirection, .rightToLeft)
            .sakinaWidgetBackground()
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
        .sakinaContentMarginsDisabled()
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
