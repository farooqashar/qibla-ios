import SwiftUI

struct CityPickerView: View {
    let service: LocationHeadingService
    let settings: AppSettings

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var searchText: String = ""

    private var filteredCities: [City] {
        City.search(searchText)
    }

    private var groupedRegions: [(region: String, cities: [City])] {
        let grouped = Dictionary(grouping: filteredCities, by: \.region)
        let preferredOrder = [
            "North America",
            "Europe",
            "Middle East & North Africa",
            "South & Southeast Asia",
            "East Asia",
            "Africa",
            "South America",
            "Oceania"
        ]
        return preferredOrder.compactMap { region in
            guard let list = grouped[region], !list.isEmpty else { return nil }
            return (region: region, cities: list)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                // GPS option section
                Section {
                    Button {
                        service.requestGPSLocationOnce(force: true)
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: service.isLocationDenied ? "location.slash.fill" : "location.fill")
                                .foregroundStyle(service.isLocationDenied ? .orange : QiblaTheme.primaryAccent(for: colorScheme))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Use Current GPS Location")
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(.primary)
                                Text(service.isLocationDenied
                                     ? "Location permission denied — enable in iOS Settings or pick a city below"
                                     : "Fetches once, then works completely offline")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .disabled(service.isLocationDenied)
                    .accessibilityIdentifier("useGPSButton")
                }

                // Curated offline city catalog
                ForEach(groupedRegions, id: \.region) { group in
                    Section(group.region) {
                        ForEach(group.cities) { city in
                            Button {
                                service.selectCity(city)
                                dismiss()
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(city.name)
                                            .font(.body.weight(.medium))
                                            .foregroundStyle(.primary)
                                        Text(city.country)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }

                                    Spacer()

                                    VStack(alignment: .trailing, spacing: 2) {
                                        let bearing = city.qiblaBearing
                                        Text("\(Int(bearing.rounded()))° \(QiblaCalculator.cardinalDirection(for: bearing))")
                                            .font(.subheadline.weight(.semibold).monospacedDigit())
                                            .foregroundStyle(QiblaTheme.primaryAccent(for: colorScheme))
                                        Text(QiblaCalculator.formattedDistance(kilometers: city.distanceToKaabaKm, unit: settings.distanceUnit))
                                            .font(.caption.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                    }

                                    if service.activeLocation?.displayName == city.displayName {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(QiblaTheme.alignedGreen(for: colorScheme))
                                            .padding(.leading, 4)
                                    }
                                }
                            }
                            .accessibilityIdentifier("cityRow_\(city.id)")
                        }
                    }
                }
            }
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search cities or countries")
            .navigationTitle("Choose Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
