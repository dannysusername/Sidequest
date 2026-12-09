import Combine
import MapKit
import SwiftUI
import UIKit

/// The main screen: the themed map, the HUD and every way into the other screens.
struct MapScreen: View {
    @Environment(MissionStore.self) private var store
    @Environment(LocationManager.self) private var location
    @Environment(\.openURL) private var openURL

    @AppStorage("themeID") private var theme: ThemeID = .sunsetSyndicate
    @AppStorage("playerName") private var playerName = ""
    @AppStorage("travelMode") private var travel: MapServices.Travel = .walking

    @State private var camera: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var visibleCenter: GeoPoint?
    @State private var selectedID: UUID?
    @State private var route: MKRoute?
    @State private var routeOrigin: GeoPoint?
    @State private var routeNonce = 0
    /// Zone size for each mission, fixed when the mission starts so the circle only ever shrinks.
    @State private var zoneStart: [UUID: Double] = [:]
    @State private var now = Date()

    @State private var sheet: SheetKind?
    @State private var queuedSheet: SheetKind?
    @State private var incoming: Mission?
    @State private var queuedIncoming: Mission?

    @State private var startBanner: String?
    @State private var toast: String?
    @State private var isRolling = false

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    enum SheetKind: String, Identifiable {
        case create, list, themes, importLink, profile
        var id: String { rawValue }
    }

    private var style: ThemeStyle { theme.style }
    private var selectedMission: Mission? { store.mission(id: selectedID) }

    var body: some View {
        ZStack {
            map
            ThemeEffectsView(style: style)

            VStack(spacing: 10) {
                topBar
                if let active = store.activeMission {
                    MissionHUD(
                        mission: active,
                        style: style,
                        player: location.point,
                        heading: location.heading,
                        now: now,
                        travelTime: route?.expectedTravelTime,
                        onStop: { stopActive() }
                    )
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
                if location.isDenied { locationOffBanner }
                Spacer()
                if let toast {
                    Text(toast)
                        .font(style.font(14, .bold))
                        .hudPanel(style, padding: 10)
                        .transition(.opacity)
                }
                if let mission = selectedMission, !mission.isFinished {
                    MissionCard(
                        mission: mission,
                        style: style,
                        player: location.point,
                        senderName: playerName,
                        onStart: { start(mission) },
                        onStop: { stopActive() },
                        onDelete: { delete(mission) },
                        onClose: { selectedID = nil }
                    )
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                bottomBar
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 4)
            .animation(.spring(duration: 0.3), value: store.activeMission?.id)
            .animation(.spring(duration: 0.3), value: selectedID)

            if let startBanner {
                StartBanner(title: theme.startTitle, subtitle: startBanner, style: style)
                    .transition(.scale(scale: 1.4).combined(with: .opacity))
            }

            if let result = store.lastResult {
                MissionResultView(result: result, style: style) {
                    withAnimation { store.lastResult = nil }
                }
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .preferredColorScheme(style.colorScheme)
        .animation(.easeInOut(duration: 0.3), value: store.lastResult?.id)
        .animation(.easeInOut(duration: 0.3), value: startBanner)
        .sensoryFeedback(trigger: store.lastResult) { _, new in
            guard let new else { return nil }
            return new.success ? .success : .error
        }
        .onAppear {
            location.start()
            if DemoMode.isOn { startDemo() }
        }
        .onReceive(ticker) { date in
            now = date
            tick()
        }
        .onChange(of: location.location) { _, _ in tick() }
        .task(id: routeKey) { await refreshRoute() }
        .onOpenURL { url in openMissionLink(url) }
        .sheet(item: $sheet, onDismiss: showQueued) { kind in
            sheetContent(kind)
        }
        .sheet(item: $incoming) { mission in
            IncomingMissionView(mission: mission, style: style, player: location.point) { startNow in
                accept(mission, startNow: startNow)
            }
        }
    }

    // MARK: Map

    private var map: some View {
        Map(position: $camera) {
            if let player = location.point {
                Annotation("You", coordinate: player.coordinate, anchor: .center) {
                    PlayerMarker(style: style, heading: location.heading)
                }
                .annotationTitles(.hidden)
            }

            ForEach(store.openMissions) { mission in
                Annotation(mission.title, coordinate: mission.target.coordinate, anchor: .bottom) {
                    MissionMarker(
                        mission: mission,
                        style: style,
                        isActive: mission.status == .active,
                        isSelected: mission.id == selectedID
                    )
                    .onTapGesture { select(mission) }
                }
                .annotationTitles(.hidden)
            }

            if let active = store.activeMission {
                MapCircle(center: active.target.coordinate, radius: active.radiusMeters)
                    .foregroundStyle(style.accent.opacity(0.2))
                    .stroke(style.accent, lineWidth: 2)

                if theme.drawsZone, active.timeLimitMinutes != nil {
                    MapCircle(center: active.target.coordinate, radius: zoneRadius(for: active))
                        .foregroundStyle(style.zone.opacity(0.07))
                        .stroke(style.zone, style: StrokeStyle(lineWidth: 3, dash: [10, 6]))
                }
            }

            if let route {
                MapPolyline(route)
                    .stroke(style.route.opacity(0.35), lineWidth: 12)
                MapPolyline(route)
                    .stroke(style.route, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            }
        }
        .mapStyle(style.mapStyle)
        .mapControls {
            MapCompass()
            MapScaleView()
        }
        .environment(\.colorScheme, style.colorScheme)
        .onMapCameraChange(frequency: .onEnd) { context in
            visibleCenter = GeoPoint(context.region.center)
        }
        .ignoresSafeArea()
    }

    /// The zone starts a bit wider than the player's distance when the mission began (at least 300 m) and closes in.
    private func zoneRadius(for mission: Mission) -> Double {
        MissionEngine.zoneRadius(for: mission, now: now, startRadius: zoneStart[mission.id] ?? 300)
    }

    // MARK: HUD

    private var topBar: some View {
        HStack(alignment: .top) {
            Button { sheet = .profile } label: {
                HStack(spacing: 8) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(style.accent)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(style.text(playerName.isEmpty ? "Player 1" : playerName))
                            .font(style.font(12, .heavy))
                            .lineLimit(1)
                        Text(theme.rewardText(store.stats.totalReward))
                            .font(style.font(18, .black).monospacedDigit())
                            .foregroundStyle(style.accent)
                            .contentTransition(.numericText())
                    }
                }
                .hudPanel(style, padding: 8)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Profile and stats")

            Spacer()

            Button { sheet = .themes } label: {
                HStack(spacing: 6) {
                    Image(systemName: "paintpalette.fill")
                    Text(style.text(theme.name))
                        .font(style.font(13, .heavy))
                        .lineLimit(1)
                }
                .hudPanel(style, padding: 10)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Map style: \(theme.name)")
        }
    }

    private var bottomBar: some View {
        HStack(alignment: .bottom) {
            HUDButton(symbol: "list.bullet", label: "Missions", style: style) { sheet = .list }
            Spacer()
            HUDButton(symbol: isRolling ? "hourglass" : "dice.fill", label: "Random", style: style) {
                Task { await rollRandomMission() }
            }
            .disabled(isRolling)
            Spacer()
            HUDButton(symbol: "plus", label: "New", style: style, prominent: true) { sheet = .create }
            Spacer()
            HUDButton(symbol: "tray.and.arrow.down.fill", label: "Paste", style: style) { sheet = .importLink }
            Spacer()
            HUDButton(symbol: "location.fill", label: "Me", style: style) { recenter() }
        }
        .padding(.horizontal, 4)
    }

    private var locationOffBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(style.text("Location is off"))
                .font(style.font(16, .black))
            Text("QuestPin needs your location to tell when you reach a mission. Turn it on in Settings.")
                .font(style.font(13, .medium))
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .font(style.font(14, .bold))
            .foregroundStyle(style.accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .hudPanel(style)
    }

    @ViewBuilder
    private func sheetContent(_ kind: SheetKind) -> some View {
        switch kind {
        case .create:
            CreateMissionView(style: style, initialTarget: visibleCenter, player: location.point) { mission in
                store.add(mission)
                selectedID = mission.id
                focus(on: mission)
            }
        case .list:
            MissionListView(style: style, player: location.point) { mission in
                if mission.isFinished { store.replay(id: mission.id) }
                selectedID = mission.id
                focus(on: mission)
            }
        case .themes:
            ThemePickerView(selection: $theme)
        case .importLink:
            ImportMissionView(style: style) { mission in
                queuedIncoming = mission
            }
        case .profile:
            ProfileView(style: style, playerName: $playerName, travel: $travel) {
                queuedSheet = .importLink
            }
        }
    }

    // MARK: Actions

    private func startDemo() {
        if store.missions.isEmpty { store.seedDemo(around: DemoMode.center) }
        camera = .region(MKCoordinateRegion(center: DemoMode.center.coordinate,
                                            latitudinalMeters: 2_600, longitudinalMeters: 2_600))
        if let raw = DemoMode.sheet, let kind = SheetKind(rawValue: raw) {
            sheet = kind
        } else if DemoMode.sheet == "incoming" {
            incoming = Mission(
                title: "Taco Run",
                objective: "Bring back three al pastor tacos.",
                target: GeoMath.offset(DemoMode.center, bearingDegrees: 60, meters: 500),
                placeName: "Taqueria",
                reward: 900,
                timeLimitMinutes: 25,
                difficulty: .hard,
                sender: "Marco"
            )
        }
        if let result = DemoMode.result {
            store.showDemoResult(success: result != "failed")
        }
    }

    private func tick() {
        let check = store.tick(player: location.point, horizontalAccuracy: location.location?.horizontalAccuracy, now: now)
        if case .inProgress = check, let player = location.point, let origin = routeOrigin,
           GeoMath.distance(player, origin) > 150 {
            // The player moved well off the old start point: refresh directions.
            routeNonce += 1
        }
        if store.activeMission == nil, route != nil {
            route = nil
            routeOrigin = nil
        }
    }

    private var routeKey: String {
        "\(store.activeMission?.id.uuidString ?? "none")-\(travel.rawValue)-\(routeNonce)"
    }

    private func refreshRoute() async {
        guard let active = store.activeMission else {
            route = nil
            return
        }
        // Wait briefly for a first location fix if there isn't one yet.
        var attempts = 0
        while location.point == nil, attempts < 20, !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(500))
            attempts += 1
        }
        guard let player = location.point, !Task.isCancelled else { return }
        routeOrigin = player
        if zoneStart[active.id] == nil {
            zoneStart[active.id] = max(300, GeoMath.distance(player, active.target) * 1.15)
        }
        let newRoute = await MapServices.route(from: player, to: active.target, travel: travel)
        guard !Task.isCancelled else { return }
        withAnimation { route = newRoute }
    }

    private func select(_ mission: Mission) {
        selectedID = (selectedID == mission.id) ? nil : mission.id
    }

    private func start(_ mission: Mission) {
        store.start(id: mission.id, now: Date())
        now = Date()
        selectedID = nil
        route = nil
        routeOrigin = nil
        zoneStart[mission.id] = nil
        routeNonce += 1
        showBanner(mission.title)
        focus(on: mission)
        tick()
    }

    private func stopActive() {
        store.abandonActive()
        route = nil
        routeOrigin = nil
    }

    private func delete(_ mission: Mission) {
        if selectedID == mission.id { selectedID = nil }
        store.delete(id: mission.id)
    }

    private func accept(_ mission: Mission, startNow: Bool) {
        // Opening the same link twice shouldn't make two copies of the mission.
        let existing = store.openMissions.first {
            $0.title == mission.title && GeoMath.distance($0.target, mission.target) < 5
        }
        let mission = existing ?? mission
        if existing == nil { store.add(mission) }
        if startNow {
            start(mission)
        } else {
            selectedID = mission.id
            focus(on: mission)
        }
    }

    private func openMissionLink(_ url: URL) {
        let mission: Mission
        do {
            mission = try MissionCodec.decode(url)
        } catch {
            flash("That mission link is broken or incomplete.")
            return
        }
        if sheet != nil {
            // Only one sheet can show at a time: close the open one, then show the mission.
            queuedIncoming = mission
            sheet = nil
        } else {
            incoming = mission
        }
    }

    private func showQueued() {
        if let mission = queuedIncoming {
            queuedIncoming = nil
            incoming = mission
        } else if let next = queuedSheet {
            queuedSheet = nil
            sheet = next
        }
    }

    private func recenter() {
        if location.isDenied {
            flash("Turn on location in Settings to find yourself.")
            return
        }
        location.start()
        withAnimation { camera = .userLocation(fallback: .automatic) }
    }

    /// Frames the player and the mission together, or just the mission.
    private func focus(on mission: Mission) {
        let target = mission.target
        var points = [target]
        if let player = location.point { points.append(player) }
        let lats = points.map(\.latitude), lons = points.map(\.longitude)
        let center = CLLocationCoordinate2D(
            latitude: (lats.min()! + lats.max()!) / 2,
            longitude: (lons.min()! + lons.max()!) / 2
        )
        let span = MKCoordinateSpan(
            latitudeDelta: max(0.006, (lats.max()! - lats.min()!) * 1.8),
            longitudeDelta: max(0.006, (lons.max()! - lons.min()!) * 1.8)
        )
        withAnimation(.easeInOut(duration: 0.6)) {
            camera = .region(MKCoordinateRegion(center: center, span: span))
        }
    }

    private func showBanner(_ subtitle: String) {
        startBanner = subtitle
        Task {
            try? await Task.sleep(for: .seconds(2))
            if startBanner == subtitle { startBanner = nil }
        }
    }

    private func flash(_ message: String) {
        toast = message
        Task {
            try? await Task.sleep(for: .seconds(3))
            if toast == message { withAnimation { toast = nil } }
        }
    }

    /// Picks a random mission idea and drops it on a real nearby place.
    private func rollRandomMission() async {
        guard let player = location.point ?? visibleCenter else {
            flash("Waiting for your location…")
            return
        }
        isRolling = true
        defer { isRolling = false }

        let template = MissionTemplate.all.randomElement()!
        let places = await MapServices.searchPlaces(template.searchQuery, near: player, radiusMeters: 2_500)
            .filter { GeoMath.distance(player, $0.point) > 80 }
        let place = places.prefix(6).randomElement()
        let target = place?.point ?? MissionTemplate.fallbackTarget(near: player, seed: Double.random(in: 0..<1))

        let mission = Mission(
            title: template.title,
            objective: template.objective,
            target: target,
            placeName: place?.name,
            reward: template.reward,
            timeLimitMinutes: template.timeLimitMinutes,
            difficulty: template.difficulty
        )
        store.add(mission)
        selectedID = mission.id
        focus(on: mission)
    }
}
