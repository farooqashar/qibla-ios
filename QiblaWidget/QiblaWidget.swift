import AppIntents
import CoreLocation
import SwiftUI
import WidgetKit

struct WidgetCityEntity: AppEntity {
    let id: String
    let name: String
    let country: String

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "City"
    static var defaultQuery = WidgetCityQuery()

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(country)")
    }

    var city: City {
        City.find(identifierOrName: id) ?? City.defaultCity
    }
}

struct WidgetCityQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [WidgetCityEntity] {
        City.catalog
            .filter { identifiers.contains($0.id) }
            .map { WidgetCityEntity(id: $0.id, name: $0.name, country: $0.country) }
    }

    func suggestedEntities() async throws -> [WidgetCityEntity] {
        City.catalog.map { WidgetCityEntity(id: $0.id, name: $0.name, country: $0.country) }
    }

    func defaultResult() async -> WidgetCityEntity? {
        let c = City.defaultCity
        return WidgetCityEntity(id: c.id, name: c.name, country: c.country)
    }
}

struct QiblaWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Qibla City"
    static var description = IntentDescription("Choose the city for your Qibla direction and prayer times widget.")

    @Parameter(title: "City")
    var city: WidgetCityEntity?
}

struct QiblaWidgetEntry: TimelineEntry {
    let date: Date
    let city: City
    let qiblaBearing: Double
    let distanceKm: Double
    let nextPrayer: PrayerEntry?
}

struct QiblaWidgetProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> QiblaWidgetEntry {
        makeEntry(for: City.defaultCity, date: Date())
    }

    func snapshot(for configuration: QiblaWidgetIntent, in context: Context) async -> QiblaWidgetEntry {
        makeEntry(for: configuration.city?.city ?? City.defaultCity, date: Date())
    }

    func timeline(for configuration: QiblaWidgetIntent, in context: Context) async -> Timeline<QiblaWidgetEntry> {
        let city = configuration.city?.city ?? City.defaultCity
        let now = Date()
        let entry = makeEntry(for: city, date: now)
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: now) ?? now.addingTimeInterval(1800)
        return Timeline(entries: [entry], policy: .after(nextRefresh))
    }

    private func makeEntry(for city: City, date: Date) -> QiblaWidgetEntry {
        let bearing = city.qiblaBearing
        let distance = city.distanceToKaabaKm
        let schedule = PrayerTimeCalculator.calculate(
            for: date,
            coordinate: city.coordinate,
            timeZone: city.timeZone
        )
        return QiblaWidgetEntry(
            date: date,
            city: city,
            qiblaBearing: bearing,
            distanceKm: distance,
            nextPrayer: schedule.nextPrayer(after: date)
        )
    }
}

struct QiblaWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: QiblaWidgetEntry

    private var bearingText: String {
        "\(Int(entry.qiblaBearing.rounded()))° \(QiblaCalculator.cardinalDirection(for: entry.qiblaBearing))"
    }

    var body: some View {
        switch family {
        case .systemMedium:
            mediumLayout
        default:
            smallLayout
        }
    }

    private var smallLayout: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("QIBLA")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
                Spacer()
                Image(systemName: "location.north.fill")
                    .font(.title3)
                    .foregroundStyle(Color(red: 0.086, green: 0.48, blue: 0.35))
                    .rotationEffect(.degrees(entry.qiblaBearing))
            }

            Spacer()

            Text(bearingText)
                .font(.title2.weight(.bold).monospacedDigit())

            Text(QiblaCalculator.formattedDistance(kilometers: entry.distanceKm))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)

            Text(entry.city.name)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var mediumLayout: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("QIBLA DIRECTION")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)

                Text(bearingText)
                    .font(.title.weight(.bold).monospacedDigit())

                Text(QiblaCalculator.formattedDistance(kilometers: entry.distanceKm))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)

                Spacer()

                Label(entry.city.name, systemImage: "mappin.circle.fill")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color(red: 0.086, green: 0.48, blue: 0.35))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 8) {
                ZStack {
                    Circle()
                        .strokeBorder(Color(red: 0.086, green: 0.48, blue: 0.35).opacity(0.25), lineWidth: 3)
                        .frame(width: 56, height: 56)
                    Image(systemName: "location.north.fill")
                        .font(.title2)
                        .foregroundStyle(Color(red: 0.086, green: 0.48, blue: 0.35))
                        .rotationEffect(.degrees(entry.qiblaBearing))
                }

                Spacer()

                if let next = entry.nextPrayer {
                    VStack(alignment: .trailing, spacing: 1) {
                        Text("Next: \(next.name.rawValue)")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(formattedTime(next.time, timeZone: entry.city.timeZone))
                            .font(.subheadline.weight(.bold).monospacedDigit())
                    }
                }
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private func formattedTime(_ date: Date, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.timeZone = timeZone
        return formatter.string(from: date)
    }
}

@main
struct QiblaWidgetBundle: WidgetBundle {
    var body: some Widget {
        QiblaWidget()
    }
}

struct QiblaWidget: Widget {
    let kind: String = "QiblaWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: QiblaWidgetIntent.self, provider: QiblaWidgetProvider()) { entry in
            QiblaWidgetView(entry: entry)
        }
        .configurationDisplayName("Qibla Direction")
        .description("Shows the Qibla bearing, distance to Mecca, and next prayer time.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
