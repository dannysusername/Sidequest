import MapKit
import SwiftUI

/// Form for writing a new mission and dropping its pin.
struct CreateMissionView: View {
    let style: ThemeStyle
    let initialTarget: GeoPoint?
    let player: GeoPoint?
    let onSave: (Mission) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var objective = ""
    @State private var reward = 500
    @State private var timeLimit: Int?
    @State private var radius = Mission.defaultRadius
    @State private var difficulty: MissionDifficulty = .normal
    @State private var target: GeoPoint?
    @State private var placeName: String?
    @State private var camera: MapCameraPosition = .automatic

    @State private var query = ""
    @State private var results: [FoundPlace] = []
    @State private var isSearching = false

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && target != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Mission") {
                    TextField("Title, e.g. The Grocery Heist", text: $title)
                        .onChange(of: title) { _, newValue in
                            if newValue.count > Mission.maxTitleLength { title = String(newValue.prefix(Mission.maxTitleLength)) }
                        }
                    TextField("Objective, e.g. Grab eggs, milk and a treat", text: $objective, axis: .vertical)
                        .lineLimit(2...5)
                        .onChange(of: objective) { _, newValue in
                            if newValue.count > Mission.maxObjectiveLength { objective = String(newValue.prefix(Mission.maxObjectiveLength)) }
                        }
                    Picker("Difficulty", selection: $difficulty) {
                        ForEach(MissionDifficulty.allCases) { Text($0.label).tag($0) }
                    }
                }

                Section {
                    searchField
                    ForEach(results) { place in
                        Button { pick(place) } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(place.name).foregroundStyle(.primary)
                                HStack {
                                    if !place.subtitle.isEmpty { Text(place.subtitle) }
                                    if let player { Text(distanceText(GeoMath.distance(player, place.point))) }
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                        }
                    }
                    pinMap
                    if let placeName {
                        Label(placeName, systemImage: "mappin.and.ellipse")
                    } else if target != nil {
                        Label("Dropped pin", systemImage: "mappin")
                    }
                } header: {
                    Text("Location")
                } footer: {
                    Text("Search for a place, or tap the map to drop the pin anywhere.")
                }

                Section("Rules") {
                    Stepper(value: $reward, in: 0...1_000_000, step: rewardStep) {
                        HStack {
                            Text("Reward")
                            Spacer()
                            Text(style.id.rewardText(reward)).foregroundStyle(.secondary)
                        }
                    }
                    Picker("Time limit", selection: $timeLimit) {
                        ForEach(Mission.timeLimitOptions, id: \.self) { option in
                            Text(option.map { "\($0) min" } ?? "None").tag(option)
                        }
                    }
                    Picker("Counts when within", selection: $radius) {
                        ForEach(Mission.radiusOptions, id: \.self) { option in
                            Text(distanceText(option)).tag(option)
                        }
                    }
                }
            }
            .navigationTitle("New Mission")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!canSave)
                }
            }
            .onAppear {
                if target == nil, let start = initialTarget ?? player {
                    target = start
                    camera = .region(MKCoordinateRegion(center: start.coordinate, latitudinalMeters: 900, longitudinalMeters: 900))
                }
            }
        }
        .tint(style.controlTint)
    }

    private var rewardStep: Int {
        reward < 1_000 ? 50 : (reward < 10_000 ? 250 : 1_000)
    }

    private var searchField: some View {
        HStack {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Search places", text: $query)
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
                .onSubmit { Task { await search() } }
            if isSearching { ProgressView() }
        }
    }

    private var pinMap: some View {
        MapReader { proxy in
            Map(position: $camera) {
                if let target {
                    Marker(placeName ?? "Mission", systemImage: "flag.fill", coordinate: target.coordinate)
                        .tint(style.controlTint)
                    MapCircle(center: target.coordinate, radius: radius)
                        .foregroundStyle(style.accent.opacity(0.2))
                        .stroke(style.accent, lineWidth: 1.5)
                }
                if let player {
                    Annotation("You", coordinate: player.coordinate) {
                        Circle().fill(.blue).frame(width: 12, height: 12)
                            .overlay(Circle().stroke(.white, lineWidth: 2))
                    }
                }
            }
            .mapStyle(.standard(pointsOfInterest: .all))
            .onTapGesture { position in
                if let coordinate = proxy.convert(position, from: .local) {
                    target = GeoPoint(coordinate)
                    placeName = nil
                }
            }
        }
        .frame(height: 220)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
    }

    private func search() async {
        isSearching = true
        results = await MapServices.searchPlaces(query, near: player ?? target)
        results = Array(results.prefix(8))
        isSearching = false
    }

    private func pick(_ place: FoundPlace) {
        target = place.point
        placeName = place.name
        results = []
        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            title = "Run to \(place.name)"
        }
        camera = .region(MKCoordinateRegion(center: place.point.coordinate, latitudinalMeters: 700, longitudinalMeters: 700))
    }

    private func save() {
        guard let target else { return }
        let mission = Mission(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            objective: objective.trimmingCharacters(in: .whitespacesAndNewlines),
            target: target,
            placeName: placeName,
            radiusMeters: radius,
            reward: reward,
            timeLimitMinutes: timeLimit,
            difficulty: difficulty
        )
        onSave(mission)
        dismiss()
    }
}
