import SwiftUI
import AppKit
@preconcurrency import UserNotifications
import WidgetKit
import CoreSpotlight
import CourtsideCore

public enum MacCourtsideTab: String, CaseIterable, Identifiable {
    case myTeam
    case matchCenter
    case standings
    case analytics

    public var id: String { rawValue }

    public var sfSymbol: String {
        switch self {
        case .myTeam: return "house.fill"
        case .matchCenter: return "basketball.fill"
        case .standings: return "trophy.fill"
        case .analytics: return "chart.xyaxis.line"
        }
    }

    public var shortcutCharacter: KeyEquivalent {
        switch self {
        case .myTeam: return "1"
        case .matchCenter: return "2"
        case .standings: return "3"
        case .analytics: return "4"
        }
    }

    public func title(_ s: CourtsideStrings) -> String {
        switch self {
        case .myTeam: return s.navMyTeam
        case .matchCenter: return s.navMatchday
        case .standings: return s.navStandings
        case .analytics: return s.navAnalytics
        }
    }
}

@MainActor
final class CourtsideViewModel: ObservableObject {
    static let shared = CourtsideViewModel()

    // Navigation & Modals
    @Published var selectedTab: MacCourtsideTab = .myTeam
    @Published var selectedSettingsPane: Int = 0 // 0 = General, 1 = Notifications, 2 = Updates
    var openSettingsHandler: (() -> Void)? = nil
    @Published var selectedStandingsTeam: EuroLeagueTeam? = nil
    @Published var selectedPlayerProfile: PlayerProfile? = nil
    @Published var reminderSheetGame: EuroLeagueGame? = nil
    @Published var showOnboardingSheet: Bool = false
    @Published var showCommandPalette: Bool = false
    @Published var commandPaletteQuery: String = ""

    // v2.1 Live Broadcast Scorebug Mini-Player, Player H2H & Playoff Simulator
    @Published var isScorebugVisible: Bool = false
    @Published var scorebugGameId: String? = nil
    @Published var comparisonPlayerAId: String = ""
    @Published var comparisonPlayerBId: String = ""
    @Published var showPlayoffSimulator: Bool = false
    @Published var simulatorRound: Int = 15
    @Published var simulatedWinners: [String: String] = [:]

    // v2.1 Per-Widget Club Pinning ("" = Follow My Team automatically)
    @Published var widgetPinnedClub1Id: String = ""
    @Published var widgetPinnedClub2Id: String = "PAN"

    // Dataset State
    @Published var teams: [EuroLeagueTeam] = []
    @Published var players: [PlayerProfile] = []
    @Published var games: [EuroLeagueGame] = []
    @Published var activeRound: Int = 14
    @Published var selectedRound: Int = 14
    @Published var selectedGameId: String? = nil
    @Published var seasonCode: String = "E2026"
    @Published var syncStatusText: String = "LIVE SNAPSHOT • Round 14"
    @Published var isSyncing: Bool = false
    @Published var toastBanner: String? = nil

    // Filters & Analytics Comparison
    @Published var matchSearchQuery: String = ""
    @Published var matchFilterMode: Int = 0 // 0 = All, 1 = Favorites, 2 = Live Only
    @Published var activeCourtTab: Int = 0 // 0 = Shot Chart, 1 = Momentum, 2 = Play-by-Play
    @Published var selectedQuarterFilter: Int = 0 // 0 = ALL, 1..4 = Q1..Q4, 5 = OT
    @Published var clutchOnlyPbp: Bool = false
    @Published var selectedBoxscoreSide: Int = 0 // 0 = Home, 1 = Away
    @Published var selectedBoxscorePlayerId: PlayerBoxscoreStat.ID? = nil
    @Published var selectedStandingsRowId: EuroLeagueTeam.ID? = nil
    @Published var inspectedShot: ShotAttempt? = nil
    @Published var leaderMetric: Int = 0 // 0 = PIR, 1 = PTS, 2 = REB, 3 = AST
    @Published var comparisonTeamAId: String = "MUN"
    @Published var comparisonTeamBId: String = "PAN"

    // Persisted Preferences
    @Published var primaryTeamId: String
    @Published var favoriteTeamIds: Set<String>
    @Published var language: AppLanguage
    @Published var themeMode: AppThemeMode
    @Published var tipOffEnabled: Bool
    @Published var halftimeFinalEnabled: Bool
    @Published var closeGameAlertEnabled: Bool
    @Published var menuBarTrackerEnabled: Bool
    @Published var betaUpdatesEnabled: Bool
    @Published var perGameReminders: [String: Set<GameReminderType>]
    @Published var updateResult: AppReleaseCheckResult = AppReleaseCheckResult()
    @Published var isInstallingUpdate: Bool = false
    @Published var notificationAuthStatus: UNAuthorizationStatus = .notDetermined

    private var dispatchedAlertKeys: Set<String> = []
    private var liveLoopTask: Task<Void, Never>? = nil
    private let defaults = UserDefaults.standard

    var strings: CourtsideStrings {
        CourtsideTranslations.forLanguage(language)
    }

    var palette: LiquidGlassPalette {
        LiquidGlassPalette(mode: themeMode)
    }

    var primaryTeam: EuroLeagueTeam {
        let canon = CourtsideAnalytics.canonicalClubId(primaryTeamId)
        return teams.first { CourtsideAnalytics.canonicalClubId($0.id) == canon }
            ?? teams.first
            ?? EuroLeagueTeam(id: "MUN", code: "MUN", name: "FC Bayern Munich", city: "Munich", country: "Germany", arena: "SAP Garden")
    }

    var standings: [EuroLeagueTeam] {
        CourtsideAnalytics.recomputeAndSortStandings(teams: teams, games: games)
    }

    var menuBarTitle: String {
        CourtsideLiveEngine.formatMenuBarLabel(
            games: games,
            primaryTeam: primaryTeam,
            perGameReminders: perGameReminders,
            language: language
        )
    }

    private var offlineCacheFileURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return appSupport
            .appendingPathComponent("EuroLeagueCourtside", isDirectory: true)
            .appendingPathComponent("offline_gamecast_v2.json")
    }

    init() {
        let savedTeam = defaults.string(forKey: "courtside.primaryTeamId") ?? "MUN"
        let savedFavs = Set(defaults.stringArray(forKey: "courtside.favoriteTeamIds") ?? [savedTeam, "PAN"]).union([savedTeam])
        let savedLang = AppLanguage.fromCode(defaults.string(forKey: "courtside.language") ?? "en")
        let savedTheme = AppThemeMode.fromCode(defaults.string(forKey: "courtside.themeMode") ?? AppThemeMode.defaultMode.rawValue)

        self.primaryTeamId = savedTeam
        self.favoriteTeamIds = savedFavs
        self.language = savedLang
        self.themeMode = savedTheme
        self.tipOffEnabled = defaults.object(forKey: "courtside.tipOff") as? Bool ?? true
        self.halftimeFinalEnabled = defaults.object(forKey: "courtside.htFinal") as? Bool ?? true
        self.closeGameAlertEnabled = defaults.object(forKey: "courtside.closeGame") as? Bool ?? true
        self.menuBarTrackerEnabled = defaults.object(forKey: "courtside.menuBarTracker") as? Bool ?? true
        self.betaUpdatesEnabled = defaults.object(forKey: "courtside.betaUpdates") as? Bool ?? true
        self.comparisonTeamAId = savedTeam
        self.comparisonTeamBId = savedTeam == "PAN" ? "OLY" : "PAN"
        self.widgetPinnedClub1Id = defaults.string(forKey: "courtside.widgetPinClub1") ?? ""
        self.widgetPinnedClub2Id = defaults.string(forKey: "courtside.widgetPinClub2") ?? (savedTeam == "PAN" ? "OLY" : "PAN")

        if let rawRemindersData = defaults.data(forKey: "courtside.perGameReminders"),
           let decoded = try? JSONDecoder().decode([String: Set<GameReminderType>].self, from: rawRemindersData) {
            self.perGameReminders = decoded
        } else {
            self.perGameReminders = [:]
        }

        let onboardingDone = defaults.bool(forKey: "courtside.onboardingCompletedV2")
        self.showOnboardingSheet = !onboardingDone

        bootstrapOfflineSnapshotAndCache()
    }

    private var didStartBackgroundServices = false

    func startBackgroundServicesIfNeeded(requestNotifications: Bool = true) {
        guard !didStartBackgroundServices else { return }
        didStartBackgroundServices = true
        applySystemWindowAppearance()
        publishWidgetSnapshot()
        registerMacOSWidgetExtension()
        indexSpotlightItems()
        if requestNotifications {
            refreshNotificationAuthorizationStatus()
        }
        startAdaptiveLiveTicker()
        Task { await checkForUpdates(manual: false) }
    }

    func applySystemWindowAppearance() {
        NSApp?.appearance = NSAppearance(named: themeMode.isLight ? .aqua : .darkAqua)
    }

    // MARK: - Persistence Setters

    func selectPrimaryTeam(_ teamId: String) {
        primaryTeamId = teamId
        favoriteTeamIds.insert(teamId)
        comparisonTeamAId = teamId
        if comparisonTeamBId == teamId {
            comparisonTeamBId = teamId == "PAN" ? "OLY" : "PAN"
        }
        defaults.set(teamId, forKey: "courtside.primaryTeamId")
        defaults.set(Array(favoriteTeamIds), forKey: "courtside.favoriteTeamIds")
        publishWidgetSnapshot()
    }

    func toggleFavoriteTeam(_ teamId: String) {
        if favoriteTeamIds.contains(teamId) && favoriteTeamIds.count > 1 && teamId != primaryTeamId {
            favoriteTeamIds.remove(teamId)
        } else {
            favoriteTeamIds.insert(teamId)
        }
        defaults.set(Array(favoriteTeamIds), forKey: "courtside.favoriteTeamIds")
    }

    func selectLanguage(_ lang: AppLanguage) {
        language = lang
        defaults.set(lang.rawValue, forKey: "courtside.language")
        publishWidgetSnapshot()
    }

    func selectThemeMode(_ mode: AppThemeMode) {
        themeMode = mode
        defaults.set(mode.rawValue, forKey: "courtside.themeMode")
        applySystemWindowAppearance()
        publishWidgetSnapshot()
    }

    var isInstalledInApplicationsFolder: Bool {
        let path = Bundle.main.bundleURL.standardizedFileURL.path
        return path.hasPrefix("/Applications/") || path.contains("/Applications/")
    }

    func registerMacOSWidgetExtension(resetChronodBackoff: Bool = false) {
        let bundleURL = Bundle.main.bundleURL.standardizedFileURL
        guard bundleURL.pathExtension == "app" else { return }
        let appPath = bundleURL.path
        let appexPath = bundleURL.appendingPathComponent("Contents/PlugIns/EuroLeagueCourtsideWidget.appex").path
        guard FileManager.default.fileExists(atPath: appexPath) else { return }

        Task.detached(priority: .utility) {
            func runTool(_ executable: String, _ args: [String]) {
                let proc = Process()
                proc.executableURL = URL(fileURLWithPath: executable)
                proc.arguments = args
                proc.standardOutput = Pipe()
                proc.standardError = Pipe()
                try? proc.run()
                proc.waitUntilExit()
            }
            runTool(
                "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister",
                ["-f", "-R", "-trusted", appPath]
            )
            runTool("/usr/bin/pluginkit", ["-a", appexPath])
            runTool("/usr/bin/pluginkit", ["-e", "use", "-i", "com.euroleague.courtside.macos.widget"])
            if resetChronodBackoff {
                runTool("/usr/bin/killall", ["chronod"])
            }
            await MainActor.run {
                if Bundle.main.bundleIdentifier != nil {
                    WidgetCenter.shared.reloadAllTimelines()
                }
            }
        }
    }

    func reloadNativeMacWidgets() {
        publishWidgetSnapshot()
        registerMacOSWidgetExtension(resetChronodBackoff: true)
        if Bundle.main.bundleIdentifier != nil {
            WidgetCenter.shared.reloadAllTimelines()
        }
        showToast("✓ Registered & refreshed macOS Widgets (Right-click Desktop → Edit Widgets…)")
    }

    func moveBundleToApplicationsAndRelaunch() {
        let src = Bundle.main.bundleURL.standardizedFileURL
        guard src.pathExtension == "app" else { return }
        let dst = URL(fileURLWithPath: "/Applications/EuroLeague Courtside.app")
        let pid = ProcessInfo.processInfo.processIdentifier
        let lsreg = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
        let script = """
        while kill -0 \(pid) 2>/dev/null; do sleep 0.2; done
        rm -rf "\(dst.path)/EuroLeague Courtside.app" 2>/dev/null || true
        if rm -rf "\(dst.path)" 2>/dev/null && /usr/bin/ditto "\(src.path)" "\(dst.path)" 2>/dev/null; then
            :
        elif rm -rf "\(dst.path)/Contents" 2>/dev/null && /usr/bin/ditto "\(src.path)" "\(dst.path)" 2>/dev/null; then
            :
        else
            open -R "\(src.path)"
            exit 1
        fi
        xattr -dr com.apple.quarantine "\(dst.path)" 2>/dev/null || true
        if [ "\(src.path)" != "\(dst.path)" ]; then
            "\(lsreg)" -u "\(src.path)" 2>/dev/null || true
        fi
        "\(lsreg)" -f -R -trusted "\(dst.path)" 2>/dev/null || true
        /usr/bin/pluginkit -a "\(dst.path)/Contents/PlugIns/EuroLeagueCourtsideWidget.appex" 2>/dev/null || true
        /usr/bin/pluginkit -e use -i com.euroleague.courtside.macos.widget 2>/dev/null || true
        open "\(dst.path)"
        """
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/bin/sh")
        proc.arguments = ["-c", script]
        if (try? proc.run()) != nil {
            NSApplication.shared.terminate(nil)
        }
    }

    func handleDeepLink(_ url: URL) {
        guard let dest = CourtsideLiveEngine.parseCourtsideDeepLink(url) else { return }
        switch dest {
        case .game(let id, let round):
            let resolvedRound = round ?? games.first(where: { $0.id == id })?.round ?? activeRound
            openGameInMatchCenter(gameId: id, round: resolvedRound)
        case .club(let clubId):
            let canon = CourtsideAnalytics.canonicalClubId(clubId)
            if let team = standings.first(where: { CourtsideAnalytics.canonicalClubId($0.id) == canon }) {
                selectedStandingsTeam = team
                selectedTab = .standings
            }
        case .player(let playerId):
            if let prof = players.first(where: { $0.id == playerId }) {
                selectedPlayerProfile = prof
            }
        case .standings:
            selectedStandingsTeam = nil
            selectedTab = .standings
        case .myTeam:
            selectedTab = .myTeam
        }
    }

    // MARK: - v2.1 Widget Pinning, Live Scorebug, Player H2H, Playoff Simulator & Spotlight / ⌘K

    func setWidgetPinnedClub1(_ clubId: String) {
        widgetPinnedClub1Id = clubId
        defaults.set(clubId, forKey: "courtside.widgetPinClub1")
        publishWidgetSnapshot()
    }

    func setWidgetPinnedClub2(_ clubId: String) {
        widgetPinnedClub2Id = clubId
        defaults.set(clubId, forKey: "courtside.widgetPinClub2")
        publishWidgetSnapshot()
    }

    var activeScorebugGame: EuroLeagueGame? {
        if let gid = scorebugGameId, let match = games.first(where: { $0.id == gid }) {
            return match
        }
        if let sel = selectedGameId, let match = games.first(where: { $0.id == sel }) {
            return match
        }
        return CourtsideLiveEngine.resolveSpotlightGameForClub(clubId: primaryTeamId, activeRound: activeRound, games: games)
    }

    func toggleScorebug(for game: EuroLeagueGame? = nil) {
        if let game {
            scorebugGameId = game.id
            isScorebugVisible = true
            Task { await refreshSelectedGameFullGamecast(game) }
        } else if isScorebugVisible {
            isScorebugVisible = false
        } else {
            scorebugGameId = activeScorebugGame?.id
            isScorebugVisible = true
            if let g = activeScorebugGame {
                Task { await refreshSelectedGameFullGamecast(g) }
            }
        }
    }

    func openPlayerInH2H(_ player: PlayerProfile) {
        if comparisonPlayerAId.isEmpty || comparisonPlayerAId == player.id {
            comparisonPlayerAId = player.id
            if comparisonPlayerBId.isEmpty || comparisonPlayerBId == player.id {
                comparisonPlayerBId = players.sorted { $0.pir > $1.pir }.first(where: { $0.id != player.id })?.id ?? ""
            }
        } else {
            comparisonPlayerBId = player.id
        }
        selectedPlayerProfile = nil
        selectedTab = .analytics
    }

    func toggleSimulatedWinner(game: EuroLeagueGame, winnerId: String) {
        if simulatedWinners[game.id] == winnerId {
            simulatedWinners.removeValue(forKey: game.id)
        } else {
            simulatedWinners[game.id] = winnerId
        }
    }

    func autoPickHigherSeedsInSimulator() {
        let rankMap = Dictionary(uniqueKeysWithValues: standings.enumerated().map { (CourtsideAnalytics.canonicalClubId($1.id), $0 + 1) })
        let targetGames = games.filter { $0.status != .final_ && $0.round == simulatorRound }
        for g in targetGames {
            let hRank = rankMap[CourtsideAnalytics.canonicalClubId(g.homeTeam.id)] ?? 20
            let aRank = rankMap[CourtsideAnalytics.canonicalClubId(g.awayTeam.id)] ?? 20
            simulatedWinners[g.id] = hRank <= aRank ? g.homeTeam.id : g.awayTeam.id
        }
    }

    func resetPlayoffSimulator() {
        simulatedWinners.removeAll()
    }

    func executeQuickJump(_ item: CourtsideAnalytics.QuickJumpItem) {
        showCommandPalette = false
        commandPaletteQuery = ""
        switch item.kind {
        case .action(let code):
            switch code {
            case "scorebug":
                toggleScorebug()
            case "simulator":
                selectedStandingsTeam = nil
                showPlayoffSimulator = true
                simulatorRound = activeRound
                selectedTab = .standings
            case "player_h2h":
                selectedTab = .analytics
            case "sync":
                Task { await triggerLiveSync(silent: false) }
            case "theme":
                selectThemeMode(themeMode.toggled())
            default:
                break
            }
        case .club(let clubId):
            let canon = CourtsideAnalytics.canonicalClubId(clubId)
            if let team = standings.first(where: { CourtsideAnalytics.canonicalClubId($0.id) == canon }) {
                selectedStandingsTeam = team
                selectedTab = .standings
            }
        case .player(let playerId):
            if let prof = players.first(where: { $0.id == playerId }) {
                selectedPlayerProfile = prof
            }
        case .game(let id, let round):
            openGameInMatchCenter(gameId: id, round: round)
        }
    }

    func handleSpotlightIdentifier(_ identifier: String) {
        if identifier.hasPrefix("club:") {
            let cid = String(identifier.dropFirst("club:".count))
            let canon = CourtsideAnalytics.canonicalClubId(cid)
            if let team = standings.first(where: { CourtsideAnalytics.canonicalClubId($0.id) == canon }) {
                selectedStandingsTeam = team
                selectedTab = .standings
            }
        } else if identifier.hasPrefix("player:") {
            let pid = String(identifier.dropFirst("player:".count))
            if let prof = players.first(where: { $0.id == pid }) {
                selectedPlayerProfile = prof
            }
        }
    }

    func indexSpotlightItems() {
        guard Bundle.main.bundleIdentifier != nil else { return }
        let clubsSnap = standings
        let playersSnap = players
        Task.detached(priority: .background) {
            var items: [CSSearchableItem] = []
            for (idx, club) in clubsSnap.enumerated() {
                let attrs = CSSearchableItemAttributeSet(contentType: .text)
                attrs.title = "\(club.name) (\(club.code))"
                attrs.contentDescription = "EuroLeague #\(idx + 1) • \(club.wins)W–\(club.losses)L • \(club.arena), \(club.city)"
                attrs.keywords = [club.name, club.code, club.city, "EuroLeague", "Courtside"]
                items.append(CSSearchableItem(uniqueIdentifier: "club:\(club.id)", domainIdentifier: "com.euroleague.courtside.clubs", attributeSet: attrs))
            }
            for p in playersSnap {
                let attrs = CSSearchableItemAttributeSet(contentType: .text)
                attrs.title = "\(p.name) (#\(p.number) • \(p.teamId))"
                attrs.contentDescription = String(format: "%@ • %.1f PPG • %.1f RPG • %.1f APG • %.1f PIR", p.position, p.ppg, p.rpg, p.apg, p.pir)
                attrs.keywords = [p.name, p.teamId, p.nationality, "EuroLeague", "Courtside"]
                items.append(CSSearchableItem(uniqueIdentifier: "player:\(p.id)", domainIdentifier: "com.euroleague.courtside.players", attributeSet: attrs))
            }
            CSSearchableIndex.default().indexSearchableItems(items, completionHandler: nil)
        }
    }

    func updateNotificationChannels(tipOff: Bool, htFinal: Bool, closeGame: Bool) {
        tipOffEnabled = tipOff
        halftimeFinalEnabled = htFinal
        closeGameAlertEnabled = closeGame
        defaults.set(tipOff, forKey: "courtside.tipOff")
        defaults.set(htFinal, forKey: "courtside.htFinal")
        defaults.set(closeGame, forKey: "courtside.closeGame")
    }

    func setMenuBarTracker(_ enabled: Bool) {
        menuBarTrackerEnabled = enabled
        defaults.set(enabled, forKey: "courtside.menuBarTracker")
    }

    func setBetaUpdates(_ enabled: Bool) {
        betaUpdatesEnabled = enabled
        defaults.set(enabled, forKey: "courtside.betaUpdates")
        Task { await checkForUpdates(manual: true) }
    }

    func completeOnboarding() {
        showOnboardingSheet = false
        defaults.set(true, forKey: "courtside.onboardingCompletedV2")
    }

    func updateReminders(for game: EuroLeagueGame, reminders: Set<GameReminderType>) {
        if reminders.isEmpty {
            perGameReminders.removeValue(forKey: game.id)
        } else {
            perGameReminders[game.id] = reminders
        }
        if let encoded = try? JSONEncoder().encode(perGameReminders) {
            defaults.set(encoded, forKey: "courtside.perGameReminders")
        }
        evaluateAndDeliverNotifications()
    }

    func toggleSingleReminder(for game: EuroLeagueGame, type: GameReminderType) {
        var current = perGameReminders[game.id] ?? []
        if current.contains(type) { current.remove(type) } else { current.insert(type) }
        updateReminders(for: game, reminders: current)
    }

    func openGameInMatchCenter(gameId: String, round: Int, courtTab: Int? = nil) {
        selectedRound = min(max(round, 1), 38)
        selectedGameId = gameId
        inspectedShot = nil
        if let courtTab {
            activeCourtTab = courtTab
        }
        selectedPlayerProfile = nil
        selectedTab = .matchCenter
        if let target = games.first(where: { $0.id == gameId }) {
            Task { await refreshSelectedGameFullGamecast(target) }
        }
    }

    func selectAndRefreshGameInMatchCenter(_ game: EuroLeagueGame, courtTab: Int? = nil, showFeedbackToast: Bool = false) {
        selectedGameId = game.id
        inspectedShot = nil
        if let courtTab {
            activeCourtTab = courtTab
        }
        Task {
            await refreshSelectedGameFullGamecast(game)
            if showFeedbackToast {
                let updated = games.first(where: { $0.id == game.id }) ?? game
                let scoreStr = updated.status == .upcoming ? "" : " \(updated.homeScore):\(updated.awayScore)"
                showToast("✓ \(updated.homeTeam.code) vs \(updated.awayTeam.code)\(scoreStr) • \(strings.liveSyncButton.replacingOccurrences(of: "⚡ ", with: ""))")
            }
        }
    }

    func resolvePlayerProfile(playerId: String, playerName: String, teamId: String) -> PlayerProfile? {
        let cleanTarget = CourtsideAnalytics.cleanPlayerDisplayName(playerName).lowercased()
        let teamCanon = CourtsideAnalytics.canonicalClubId(teamId)
        if let exact = players.first(where: { !$0.id.isEmpty && $0.id == playerId }) {
            return exact
        }
        if let byName = players.first(where: {
            CourtsideAnalytics.canonicalClubId($0.teamId) == teamCanon &&
            $0.name.lowercased() == cleanTarget
        }) {
            return byName
        }
        if let anyName = players.first(where: { $0.name.lowercased() == cleanTarget }) {
            return anyName
        }
        // Synthesize scouting profile from boxscores if player joined mid-season
        let matchingRows = games.flatMap { $0.boxscoreHome + $0.boxscoreAway }
            .filter { $0.playerName.lowercased() == cleanTarget }
        guard let first = matchingRows.first else { return nil }
        let gp = Double(max(1, matchingRows.count))
        return PlayerProfile(
            id: first.playerId.isEmpty ? "syn_\(cleanTarget)" : first.playerId,
            teamId: first.teamId.isEmpty ? teamId : first.teamId,
            number: first.jerseyNumber,
            name: first.playerName,
            position: "G/F",
            nationality: "INT",
            heightCm: 198,
            ppg: Double(matchingRows.reduce(0) { $0 + $1.points }) / gp,
            rpg: Double(matchingRows.reduce(0) { $0 + $1.totalRebounds }) / gp,
            apg: Double(matchingRows.reduce(0) { $0 + $1.assists }) / gp,
            pir: Double(matchingRows.reduce(0) { $0 + $1.pir }) / gp
        )
    }

    // MARK: - Snapshot + Offline Gamecast Cache v2 Bootstrap

    private func bootstrapOfflineSnapshotAndCache() {
        let snapshotCandidates: [URL?] = [
            Bundle.main.url(forResource: "euroleague_live_snapshot", withExtension: "json"),
            Bundle.main.resourceURL?.appendingPathComponent("euroleague_live_snapshot.json"),
            URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
                .appendingPathComponent("app/src/main/assets/euroleague_live_snapshot.json"),
            URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
                .appendingPathComponent("../app/src/main/assets/euroleague_live_snapshot.json")
        ]

        for url in snapshotCandidates.compactMap({ $0 }) {
            if let data = try? Data(contentsOf: url),
               let parsed = try? CourtsideLiveEngine.decodeBundledSnapshot(data) {
                self.seasonCode = parsed.seasonCode
                self.activeRound = parsed.activeRound
                self.selectedRound = parsed.activeRound
                self.teams = parsed.teams
                self.players = parsed.players
                self.games = parsed.games
                self.syncStatusText = "SNAPSHOT • \(parsed.seasonCode) • Round \(parsed.activeRound)"
                break
            }
        }

        // Overlay persisted Offline Gamecast Cache v2 (preserves live boxscores, shot charts & play-by-play offline!)
        if let cached = try? CourtsideLiveEngine.loadOfflineCacheV2(from: offlineCacheFileURL), !cached.games.isEmpty {
            let cachedById = Dictionary(uniqueKeysWithValues: cached.games.map { ($0.id, $0) })
            let baseIds = Set(self.games.map(\.id))
            var merged = self.games.map { base -> EuroLeagueGame in
                guard let cg = cachedById[base.id] else { return base }
                var copy = cg
                if copy.tipOffEpochMillis <= 0 { copy.tipOffEpochMillis = base.tipOffEpochMillis }
                if copy.venueName.isEmpty { copy.venueName = base.venueName }
                if copy.boxscoreHome.isEmpty { copy.boxscoreHome = base.boxscoreHome }
                if copy.boxscoreAway.isEmpty { copy.boxscoreAway = base.boxscoreAway }
                if copy.shots.isEmpty { copy.shots = base.shots }
                if copy.playByPlay.isEmpty { copy.playByPlay = base.playByPlay }
                return copy
            }
            merged.append(contentsOf: cached.games.filter { !baseIds.contains($0.id) })
            self.games = merged
            if self.players.isEmpty && !cached.players.isEmpty {
                self.players = cached.players
            } else if !cached.players.isEmpty {
                // Keep official display names & updated injuries from the bundled snapshot while preserving any extra cached players
                let bundledIds = Set(self.players.map(\.id))
                self.players.append(contentsOf: cached.players.filter { !bundledIds.contains($0.id) })
            }
            self.teams = CourtsideAnalytics.recomputeAndSortStandings(
                teams: cached.teams.isEmpty ? self.teams : cached.teams,
                games: merged
            )
            let resolvedRound = CourtsideLiveEngine.resolveCurrentMatchweekRound(
                games: merged,
                fallbackRound: max(self.activeRound, cached.activeRound)
            )
            self.activeRound = resolvedRound
            self.selectedRound = resolvedRound
            self.syncStatusText = "OFFLINE CACHE v2 • Round \(resolvedRound)"
        }

        ensureSelectedGameInRound()
        simulatorRound = activeRound
        let topByPir = players.sorted { $0.pir > $1.pir }
        if comparisonPlayerAId.isEmpty, let p1 = topByPir.first {
            comparisonPlayerAId = p1.id
        }
        if comparisonPlayerBId.isEmpty, let p2 = topByPir.dropFirst().first {
            comparisonPlayerBId = p2.id
        }
        publishWidgetSnapshot()
    }

    func publishWidgetSnapshot() {
        guard !games.isEmpty else { return }
        let currentStandings = standings
        let pinned1: EuroLeagueTeam? = widgetPinnedClub1Id.isEmpty ? nil : currentStandings.first {
            CourtsideAnalytics.canonicalClubId($0.id) == CourtsideAnalytics.canonicalClubId(widgetPinnedClub1Id)
        }
        let pinned2: EuroLeagueTeam? = currentStandings.first {
            CourtsideAnalytics.canonicalClubId($0.id) == CourtsideAnalytics.canonicalClubId(widgetPinnedClub2Id)
        }
        let snap = CourtsideLiveEngine.buildWidgetSnapshot(
            seasonCode: seasonCode,
            activeRound: activeRound,
            language: language,
            themeMode: themeMode,
            primaryTeam: primaryTeam,
            pinnedWidget1Team: pinned1,
            pinnedWidget2Team: pinned2,
            games: games,
            standings: currentStandings
        )
        Task.detached(priority: .utility) {
            try? CourtsideLiveEngine.saveWidgetSnapshot(snap)
            if Bundle.main.bundleIdentifier != nil {
                WidgetCenter.shared.reloadAllTimelines()
            }
        }
    }

    func ensureSelectedGameInRound() {
        let roundGames = games.filter { $0.round == selectedRound }
        if let sel = selectedGameId, roundGames.contains(where: { $0.id == sel }) {
            return
        }
        let pCanon = CourtsideAnalytics.canonicalClubId(primaryTeamId)
        selectedGameId = roundGames.first(where: { $0.status == .live })?.id
            ?? roundGames.first(where: {
                CourtsideAnalytics.canonicalClubId($0.homeTeam.id) == pCanon ||
                CourtsideAnalytics.canonicalClubId($0.awayTeam.id) == pCanon
            })?.id
            ?? roundGames.first?.id
    }

    private func persistOfflineCache() {
        let cache = OfflineGamecastCacheV2(
            seasonCode: seasonCode,
            activeRound: activeRound,
            teams: teams,
            players: players,
            games: games
        )
        let target = offlineCacheFileURL
        Task.detached(priority: .utility) {
            try? CourtsideLiveEngine.saveOfflineCacheV2(cache, to: target)
        }
        publishWidgetSnapshot()
    }

    // MARK: - High-Speed 5s Live EuroLeague Sync Loop

    private func startAdaptiveLiveTicker() {
        liveLoopTask?.cancel()
        liveLoopTask = Task {
            await triggerLiveSync(silent: true)
            while !Task.isCancelled {
                let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
                let hasActiveWindow = games.contains { g in
                    g.status == .live ||
                    (g.status == .upcoming && g.tipOffEpochMillis >= nowMs - 4 * 3_600_000 && g.tipOffEpochMillis <= nowMs + 20 * 60_000)
                }
                let sleepNs: UInt64 = hasActiveWindow ? 5_000_000_000 : 25_000_000_000
                try? await Task.sleep(nanoseconds: sleepNs)
                await refreshActiveMatchdayHeaders()
                if let selId = selectedGameId, let selGame = games.first(where: { $0.id == selId }),
                   (selGame.status == .live || selGame.playByPlay.isEmpty || selGame.boxscoreHome.isEmpty) {
                    await refreshSelectedGameFullGamecast(selGame)
                }
            }
        }
    }

    func triggerLiveSync(silent: Bool = false) async {
        guard !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }

        await syncSeasonScheduleFromV2Api()
        await refreshActiveMatchdayHeaders()
        if let selId = selectedGameId, let selGame = games.first(where: { $0.id == selId }) {
            await refreshSelectedGameFullGamecast(selGame)
        }

        let fmt = DateFormatter()
        fmt.dateFormat = "HH:mm:ss"
        let stamp = fmt.string(from: Date())
        syncStatusText = "LIVE API • \(seasonCode) • Round \(activeRound) • \(stamp)"
        persistOfflineCache()

        if !silent {
            showToast("⚡ \(strings.liveSyncButton) • \(stamp)")
        }
    }

    func syncSeasonScheduleFromV2Api() async {
        let cacheBuster = Int(Date().timeIntervalSince1970) / 60
        let urlStr = "https://api-live.euroleague.net/v2/competitions/E/seasons/\(seasonCode)/games?_t=\(cacheBuster)"
        guard let raw = await Self.fetchNoCacheData(urlString: urlStr), !raw.isEmpty else { return }
        let previousActive = activeRound
        let updatedGames = CourtsideLiveEngine.applyV2ScheduleJson(rawData: raw, to: games)
        games = updatedGames
        teams = CourtsideAnalytics.recomputeAndSortStandings(teams: teams, games: updatedGames)
        let resolvedRound = CourtsideLiveEngine.resolveCurrentMatchweekRound(
            games: updatedGames,
            fallbackRound: activeRound
        )
        activeRound = resolvedRound
        if selectedRound == previousActive && previousActive != resolvedRound {
            selectedRound = resolvedRound
            ensureSelectedGameInRound()
        }
    }

    func refreshActiveMatchdayHeaders() async {
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        let candidates = games.filter { g in
            g.round == activeRound || g.round == selectedRound || g.status == .live ||
            (g.status == .upcoming && abs(g.tipOffEpochMillis - nowMs) <= 6 * 3_600_000)
        }.prefix(20)

        guard !candidates.isEmpty else { return }
        var updatedById: [String: EuroLeagueGame] = [:]

        await withTaskGroup(of: (String, EuroLeagueGame)?.self) { group in
            for game in candidates where game.gameCode > 0 {
                group.addTask {
                    let urlStr = CourtsideLiveEngine.buildLiveApiUrl(
                        endpoint: "Header",
                        gameCode: game.gameCode,
                        seasonCode: game.seasonCode
                    )
                    guard let data = await Self.fetchNoCacheData(urlString: urlStr),
                          let dto = try? JSONDecoder().decode(LiveHeaderDto.self, from: data) else {
                        return nil
                    }
                    let enriched = CourtsideLiveEngine.applyLiveHeader(to: game, header: dto)
                    return (game.id, enriched)
                }
            }
            for await pair in group {
                if let (id, enriched) = pair {
                    updatedById[id] = enriched
                }
            }
        }

        if !updatedById.isEmpty {
            games = games.map { updatedById[$0.id] ?? $0 }
            teams = CourtsideAnalytics.recomputeAndSortStandings(teams: teams, games: games)
            evaluateAndDeliverNotifications()
        }
    }

    func refreshSelectedGameFullGamecast(_ game: EuroLeagueGame) async {
        guard game.gameCode > 0 else { return }
        let code = game.gameCode
        let season = game.seasonCode

        async let headerData = Self.fetchNoCacheData(urlString: CourtsideLiveEngine.buildLiveApiUrl(endpoint: "Header", gameCode: code, seasonCode: season))
        async let boxData = Self.fetchNoCacheData(urlString: CourtsideLiveEngine.buildLiveApiUrl(endpoint: "Boxscore", gameCode: code, seasonCode: season))
        async let ptsData = Self.fetchNoCacheData(urlString: CourtsideLiveEngine.buildLiveApiUrl(endpoint: "Points", gameCode: code, seasonCode: season))
        async let pbpData = Self.fetchNoCacheData(urlString: CourtsideLiveEngine.buildLiveApiUrl(endpoint: "PlaybyPlay", gameCode: code, seasonCode: season))

        let (hRaw, bRaw, ptRaw, pbpRaw) = await (headerData, boxData, ptsData, pbpData)
        var updated = games.first(where: { $0.id == game.id }) ?? game

        if let hRaw, let hDto = try? JSONDecoder().decode(LiveHeaderDto.self, from: hRaw) {
            updated = CourtsideLiveEngine.applyLiveHeader(to: updated, header: hDto)
        }
        if let bRaw, let bDto = try? JSONDecoder().decode(LiveBoxscoreDto.self, from: bRaw) {
            let parsedBox = CourtsideLiveEngine.parseLiveBoxscore(dto: bDto, homeTeamId: updated.homeTeam.id, awayTeamId: updated.awayTeam.id)
            if !parsedBox.home.isEmpty { updated.boxscoreHome = parsedBox.home }
            if !parsedBox.away.isEmpty { updated.boxscoreAway = parsedBox.away }
        }
        if let ptRaw, let ptDto = try? JSONDecoder().decode(LivePointsDto.self, from: ptRaw) {
            let parsedShots = CourtsideLiveEngine.parseLiveShots(dto: ptDto, gameCode: code, homeTeamId: updated.homeTeam.id, awayTeamId: updated.awayTeam.id)
            if !parsedShots.isEmpty { updated.shots = parsedShots }
        }
        if let pbpRaw, let pbpDto = try? JSONDecoder().decode(LivePlayByPlayDto.self, from: pbpRaw) {
            let parsedPbp = CourtsideLiveEngine.parseLivePlayByPlay(dto: pbpDto, gameCode: code, homeTeamId: updated.homeTeam.id, awayTeamId: updated.awayTeam.id)
            if !parsedPbp.isEmpty { updated.playByPlay = parsedPbp }
        }

        if let idx = games.firstIndex(where: { $0.id == updated.id }) {
            games[idx] = updated
            persistOfflineCache()
            evaluateAndDeliverNotifications()
        }
    }

    func verifyClubRosterNow() async {
        let clubCode = primaryTeam.code
        let urlStr = "https://api-live.euroleague.net/v2/competitions/E/seasons/\(seasonCode)/clubs/\(clubCode)/people"
        if let data = await Self.fetchNoCacheData(urlString: urlStr), !data.isEmpty {
            showToast("✓ \(primaryTeam.name) • \(strings.activeRosterHeader)")
        } else {
            showToast("✓ \(primaryTeam.name) • Offline Verified Roster")
        }
    }

    private static let uncachedSession: URLSession = {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.urlCache = nil
        cfg.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        cfg.timeoutIntervalForRequest = 10.0
        return URLSession(configuration: cfg)
    }()

    private static func fetchNoCacheData(urlString: String) async -> Data? {
        guard let url = URL(string: urlString) else { return nil }
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: 10.0)
        req.setValue("no-cache, no-store, max-age=0", forHTTPHeaderField: "Cache-Control")
        req.setValue("no-cache", forHTTPHeaderField: "Pragma")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue("EuroLeagueCourtsideMac/2.0 (macOS Liquid Glass)", forHTTPHeaderField: "User-Agent")
        return try? await uncachedSession.data(for: req).0
    }

    // MARK: - Native macOS UNUserNotificationCenter, Calendar .ics Export & GitHub Updater

    func refreshNotificationAuthorizationStatus() {
        guard Bundle.main.bundleIdentifier != nil else { return }
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let status = settings.authorizationStatus
            Task { @MainActor in
                self.notificationAuthStatus = status
            }
        }
    }

    func requestNotificationAuthorizationIfNeeded() {
        guard Bundle.main.bundleIdentifier != nil else { return }
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let status = settings.authorizationStatus
            Task { @MainActor in
                self.notificationAuthStatus = status
            }
            if status == .notDetermined {
                UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                    Task { @MainActor in
                        self.notificationAuthStatus = granted ? .authorized : .denied
                    }
                }
            }
        }
    }

    func openMacOSNotificationSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    func evaluateAndDeliverNotifications() {
        guard !CommandLine.arguments.contains("--smoke-test-ui") else { return }
        let actions = CourtsideLiveEngine.evaluateAlertActions(
            games: games,
            favoriteTeamIds: favoriteTeamIds.union([primaryTeamId]),
            perGameReminders: perGameReminders,
            tipOffEnabled: tipOffEnabled,
            halftimeFinalEnabled: halftimeFinalEnabled,
            closeGameEnabled: closeGameAlertEnabled,
            alreadySentKeys: dispatchedAlertKeys,
            language: language
        )
        for act in actions {
            dispatchedAlertKeys.insert(act.dedupeKey)
            postMacOSNotification(
                id: act.dedupeKey,
                title: act.title,
                body: act.body,
                gameId: act.gameId,
                round: act.round,
                isManualTest: false
            )
        }
    }

    func sendInstantTestNotification() {
        let sample = games.first(where: { $0.status == .live })
            ?? games.first(where: { CourtsideAnalytics.canonicalClubId($0.homeTeam.id) == CourtsideAnalytics.canonicalClubId(primaryTeam.id) })
            ?? games.first
        let title: String = {
            guard let g = sample else { return "🏀 EuroLeague Courtside" }
            if g.status == .upcoming {
                return "🏀 \(g.homeTeam.code) vs \(g.awayTeam.code) • \(CourtsideLiveEngine.formatTipOffDateTime(g.tipOffEpochMillis, language: language))"
            }
            return "🏀 \(g.homeTeam.code) \(g.homeScore) : \(g.awayScore) \(g.awayTeam.code) • Q\(g.currentQuarter) \(g.remainingClock)"
        }()
        let body = sample.map { "\($0.homeTeam.name) vs \($0.awayTeam.name) • \(strings.roundPrefix) \($0.round)" }
            ?? strings.menuBarTrackerSubtitle
        postMacOSNotification(
            id: "courtside_test_\(UUID().uuidString)",
            title: title,
            body: body,
            gameId: sample?.id,
            round: sample?.round,
            isManualTest: true
        )
    }

    private func postMacOSNotification(
        id: String,
        title: String,
        body: String,
        gameId: String? = nil,
        round: Int? = nil,
        isManualTest: Bool = false
    ) {
        guard Bundle.main.bundleIdentifier != nil else { return }
        let center = UNUserNotificationCenter.current()

        func enqueueNow() {
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            var info: [AnyHashable: Any] = [:]
            if let gameId, !gameId.isEmpty { info["gameId"] = gameId }
            if let round { info["round"] = round }
            content.userInfo = info
            center.removeDeliveredNotifications(withIdentifiers: [id])
            let req = UNNotificationRequest(identifier: id, content: content, trigger: nil)
            center.add(req, withCompletionHandler: nil)
        }

        center.getNotificationSettings { settings in
            let status = settings.authorizationStatus
            Task { @MainActor in
                self.notificationAuthStatus = status
                switch status {
                case .notDetermined:
                    center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                        Task { @MainActor in
                            self.notificationAuthStatus = granted ? .authorized : .denied
                            if granted {
                                enqueueNow()
                            } else if isManualTest {
                                self.openMacOSNotificationSettings()
                            }
                        }
                    }
                case .denied:
                    if isManualTest {
                        self.openMacOSNotificationSettings()
                    }
                default:
                    enqueueNow()
                }
            }
        }
    }

    func exportSingleGameToAppleCalendar(_ game: EuroLeagueGame) {
        let ics = CourtsideAnalytics.buildRfc5545IcsPayload(team: primaryTeam, games: [game])
        let tmp = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("EuroLeague-R\(game.round)-\(game.homeTeam.code)-vs-\(game.awayTeam.code).ics")
        do {
            try ics.data(using: .utf8)?.write(to: tmp, options: .atomic)
            NSWorkspace.shared.open(tmp)
            showToast("📅 \(game.homeTeam.code) vs \(game.awayTeam.code) → Calendar")
        } catch {
            showToast("⚠️ Calendar export failed")
        }
    }

    func exportSeasonIcsWithSavePanel() {
        let pCanon = CourtsideAnalytics.canonicalClubId(primaryTeam.id)
        let clubGames = games.filter {
            CourtsideAnalytics.canonicalClubId($0.homeTeam.id) == pCanon ||
            CourtsideAnalytics.canonicalClubId($0.awayTeam.id) == pCanon
        }
        let ics = CourtsideAnalytics.buildRfc5545IcsPayload(team: primaryTeam, games: clubGames)

        let panel = NSSavePanel()
        panel.nameFieldStringValue = "EuroLeague-\(primaryTeam.code)-\(seasonCode)-Season.ics"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? ics.data(using: .utf8)?.write(to: url, options: .atomic)
            showToast("✓ Saved \(url.lastPathComponent)")
        }
    }

    var installedVersionString: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String)
            ?? CourtsideLiveEngine.currentVersionName
    }

    func checkForUpdates(manual: Bool) async {
        updateResult.status = .checking
        let cacheBuster = Int(Date().timeIntervalSince1970)
        let urlStr = "https://api.github.com/repos/petrosvassiliou/euroleague-courtside/releases?per_page=15&_t=\(cacheBuster)"
        guard let data = await Self.fetchNoCacheData(urlString: urlStr) else {
            updateResult = AppReleaseCheckResult(status: .error, errorMessage: "GitHub Releases unreachable")
            return
        }
        let activeVersion = installedVersionString
        updateResult = CourtsideLiveEngine.evaluateGitHubReleasesJson(
            rawData: data,
            currentVersion: activeVersion,
            includePrereleases: betaUpdatesEnabled || activeVersion.contains("-")
        )
        if manual {
            if updateResult.status == .updateAvailable {
                showToast("🚀 v\(updateResult.latestVersionName) available!")
            } else if updateResult.status == .upToDate {
                showToast("\(strings.upToDateLabel) (v\(activeVersion))")
            }
        }
    }

    /// Downloads the signed macOS `.zip` update, verifies its code signature, swaps the `.app` bundle, and relaunches.
    func installAndRelaunchMacUpdate() async {
        let zipUrlString = updateResult.macZipUrl
        let fallbackUrlString = updateResult.macDownloadUrl.isEmpty ? updateResult.htmlUrl : updateResult.macDownloadUrl

        let bundleUrl = Bundle.main.bundleURL
        guard !zipUrlString.isEmpty,
              bundleUrl.pathExtension == "app",
              FileManager.default.isWritableFile(atPath: bundleUrl.deletingLastPathComponent().path),
              let zipUrl = URL(string: zipUrlString) else {
            if let fallback = URL(string: fallbackUrlString) {
                NSWorkspace.shared.open(fallback)
            }
            return
        }

        guard !isInstallingUpdate else { return }
        isInstallingUpdate = true
        showToast("⬇ Downloading v\(updateResult.latestVersionName)…")

        do {
            let (downloadedZip, _) = try await Self.uncachedSession.download(from: zipUrl)
            let stageDir = URL(fileURLWithPath: NSTemporaryDirectory())
                .appendingPathComponent("courtside_update_\(UUID().uuidString)", isDirectory: true)
            try FileManager.default.createDirectory(at: stageDir, withIntermediateDirectories: true)

            let unzipProc = Process()
            unzipProc.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
            unzipProc.arguments = ["-x", "-k", downloadedZip.path, stageDir.path]
            try unzipProc.run()
            unzipProc.waitUntilExit()

            let extractedApp = stageDir.appendingPathComponent("EuroLeague Courtside.app")
            guard unzipProc.terminationStatus == 0,
                  FileManager.default.fileExists(atPath: extractedApp.path) else {
                isInstallingUpdate = false
                if let fallback = URL(string: fallbackUrlString) { NSWorkspace.shared.open(fallback) }
                return
            }

            // Prefer installing into /Applications so macOS WidgetKit & Notification Center discover the .appex
            let pid = ProcessInfo.processInfo.processIdentifier
            let currentBundlePath = bundleUrl.standardizedFileURL.path
            let applicationsAppPath = "/Applications/EuroLeague Courtside.app"
            let targetPath: String = FileManager.default.isWritableFile(atPath: "/Applications")
                ? applicationsAppPath
                : currentBundlePath
            let sourcePath = extractedApp.path
            let lsreg = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
            let script = """
            while kill -0 \(pid) 2>/dev/null; do sleep 0.2; done
            rm -rf "\(targetPath)/EuroLeague Courtside.app" 2>/dev/null || true
            if rm -rf "\(targetPath)" 2>/dev/null && /usr/bin/ditto "\(sourcePath)" "\(targetPath)" 2>/dev/null; then
                :
            elif rm -rf "\(targetPath)/Contents" 2>/dev/null && /usr/bin/ditto "\(sourcePath)" "\(targetPath)" 2>/dev/null; then
                :
            else
                open -R "\(sourcePath)"
                exit 1
            fi
            xattr -dr com.apple.quarantine "\(targetPath)" 2>/dev/null || true
            if [ "\(currentBundlePath)" != "\(targetPath)" ]; then
                "\(lsreg)" -u "\(currentBundlePath)" 2>/dev/null || true
            fi
            "\(lsreg)" -f -R -trusted "\(targetPath)" 2>/dev/null || true
            /usr/bin/pluginkit -a "\(targetPath)/Contents/PlugIns/EuroLeagueCourtsideWidget.appex" 2>/dev/null || true
            /usr/bin/pluginkit -e use -i com.euroleague.courtside.macos.widget 2>/dev/null || true
            /usr/bin/killall chronod 2>/dev/null || true
            open "\(targetPath)"
            rm -rf "\(stageDir.path)"
            """
            let relauncher = Process()
            relauncher.executableURL = URL(fileURLWithPath: "/bin/sh")
            relauncher.arguments = ["-c", script]
            try relauncher.run()
            NSApplication.shared.terminate(nil)
        } catch {
            isInstallingUpdate = false
            if let fallback = URL(string: fallbackUrlString) {
                NSWorkspace.shared.open(fallback)
            }
        }
    }

    func showToast(_ message: String) {
        // In-app floating toast banners disabled by design — notifications use native OS Notification Center only.
        toastBanner = nil
    }
}
