import SwiftUI

struct PrayerTimesView: View {
    let service: LocationHeadingService
    let settings: AppSettings

    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedDate: Date = Date()
    @State private var showCityPicker = false

    private var activeLocation: CachedLocation {
        service.activeLocation ?? CachedLocation(
            latitude: City.defaultCity.latitude,
            longitude: City.defaultCity.longitude,
            displayName: City.defaultCity.displayName,
            source: .city,
            timeZoneIdentifier: City.defaultCity.timeZoneIdentifier,
            savedAt: Date()
        )
    }

    private var cityCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = activeLocation.timeZone
        return cal
    }

    private var schedule: PrayerSchedule {
        PrayerTimeCalculator.calculate(
            for: selectedDate,
            coordinate: activeLocation.coordinate,
            timeZone: activeLocation.timeZone,
            method: settings.calculationMethod,
            asrMethod: settings.asrMethod
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                QiblaTheme.background(for: colorScheme)
                    .ignoresSafeArea()

                TimelineView(.periodic(from: .now, by: 30)) { context in
                    let now = context.date
                    let isSelectedToday = cityCalendar.isDate(selectedDate, inSameDayAs: now)
                    let nextPrayer = isSelectedToday
                        ? schedule.nextPrayer(after: now)
                        : nil

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 16) {
                            // Next prayer hero card
                            nextPrayerHeroCard(nextPrayer: nextPrayer, now: now, isSelectedToday: isSelectedToday)

                            // Date navigation bar
                            dateNavigator

                            // Prayer schedule list
                            VStack(spacing: 0) {
                                ForEach(Array(schedule.entries.enumerated()), id: \.element.id) { index, entry in
                                    let isNext = nextPrayer?.id == entry.id
                                    prayerRow(entry: entry, isNext: isNext, timeZone: activeLocation.timeZone)
                                    if index < schedule.entries.count - 1 {
                                        Divider()
                                            .padding(.leading, 52)
                                    }
                                }
                            }
                            .background(QiblaTheme.surface(for: colorScheme), in: RoundedRectangle(cornerRadius: 18))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18)
                                    .strokeBorder(QiblaTheme.surfaceBorder(for: colorScheme))
                            )

                            // Calculation method footer
                            HStack {
                                Label(settings.calculationMethod.displayName, systemImage: "function")
                                Spacer()
                                Text(settings.asrMethod == .hanafi ? "Hanafi Asr" : "Standard Asr")
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 4)
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                    }
                }
            }
            .navigationTitle("Prayer Times")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showCityPicker = true
                    } label: {
                        Image(systemName: "mappin.and.ellipse")
                    }
                    .accessibilityLabel("Change City")
                }
            }
            .sheet(isPresented: $showCityPicker) {
                CityPickerView(service: service, settings: settings)
            }
        }
    }

    private func nextPrayerHeroCard(nextPrayer: PrayerEntry?, now: Date, isSelectedToday: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(activeLocation.displayName, systemImage: "mappin.circle.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.white.opacity(0.88))
                Spacer()
                Text(settings.calculationMethod.shortName)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.white.opacity(0.18), in: Capsule())
            }

            if let nextPrayer {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("NEXT PRAYER")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(Color.white.opacity(0.72))
                        Text(nextPrayer.name.rawValue)
                            .font(.title.bold())
                            .foregroundStyle(Color.white)
                            .accessibilityIdentifier("nextPrayerName")
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(formattedTime(nextPrayer.time, timeZone: activeLocation.timeZone))
                            .font(.title2.weight(.bold).monospacedDigit())
                            .foregroundStyle(Color.white)
                        Text("in \(countdownString(from: now, to: nextPrayer.time))")
                            .font(.caption.weight(.medium).monospacedDigit())
                            .foregroundStyle(Color.white.opacity(0.85))
                    }
                }
            } else {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(isSelectedToday ? "ALL PRAYERS COMPLETED" : "DAILY SCHEDULE")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(Color.white.opacity(0.72))
                        Text(formattedDateTitle(selectedDate))
                            .font(.title3.bold())
                            .foregroundStyle(Color.white)
                    }
                    Spacer()
                    Image(systemName: "moon.stars.fill")
                        .font(.title2)
                        .foregroundStyle(Color.white.opacity(0.9))
                }
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.34, blue: 0.25),
                    Color(red: 0.11, green: 0.48, blue: 0.35)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 20)
        )
        .shadow(color: Color.black.opacity(0.14), radius: 10, x: 0, y: 5)
    }

    private var dateNavigator: some View {
        HStack {
            Button {
                if let prev = cityCalendar.date(byAdding: .day, value: -1, to: selectedDate) {
                    selectedDate = prev
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 34, height: 34)
            }
            .accessibilityLabel("Previous Day")

            Spacer()

            Button {
                selectedDate = Date()
            } label: {
                Text(formattedDateTitle(selectedDate))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
            }

            Spacer()

            Button {
                if let next = cityCalendar.date(byAdding: .day, value: 1, to: selectedDate) {
                    selectedDate = next
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 34, height: 34)
            }
            .accessibilityLabel("Next Day")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(QiblaTheme.surface(for: colorScheme), in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(QiblaTheme.surfaceBorder(for: colorScheme))
        )
    }

    private func prayerRow(entry: PrayerEntry, isNext: Bool, timeZone: TimeZone) -> some View {
        let accent = QiblaTheme.primaryAccent(for: colorScheme)
        return HStack(spacing: 14) {
            Image(systemName: entry.name.systemImage)
                .font(.body.weight(.semibold))
                .foregroundStyle(isNext ? accent : QiblaTheme.gold(for: colorScheme))
                .frame(width: 26)

            Text(entry.name.rawValue)
                .font(.body.weight(isNext ? .bold : .medium))
                .foregroundStyle(.primary)

            if isNext {
                Text("Next")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(accent.opacity(0.14), in: Capsule())
            }

            Spacer()

            Text(formattedTime(entry.time, timeZone: timeZone))
                .font(.body.weight(isNext ? .bold : .semibold).monospacedDigit())
                .foregroundStyle(isNext ? accent : .primary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(isNext ? accent.opacity(0.06) : Color.clear)
        .accessibilityIdentifier("prayerRow_\(entry.name.rawValue)")
    }

    private func formattedTime(_ date: Date, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.timeZone = timeZone
        return formatter.string(from: date)
    }

    private func formattedDateTitle(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeZone = activeLocation.timeZone
        return formatter.string(from: date)
    }

    private func countdownString(from now: Date, to target: Date) -> String {
        let seconds = max(0, Int(target.timeIntervalSince(now)))
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(max(1, minutes))m"
    }
}
