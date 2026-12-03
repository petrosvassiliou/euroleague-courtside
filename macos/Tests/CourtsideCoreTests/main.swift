import Foundation
import CourtsideCore

@main
struct CourtsideMacTestsRunner {
    static func check(_ condition: @autoclosure () -> Bool, _ message: String, file: String = #fileID, line: Int = #line) {
        if !condition() {
            fputs("❌ Test failure at \(file):\(line) — \(message)\n", stderr)
            exit(1)
        }
    }

    static func main() throws {
        print("🧪 Running EuroLeague Courtside 2.0 macOS Liquid Glass Test Suite…")

        // 1. Official EuroLeague PIR calculation
        let edwards = PlayerBoxscoreStat(
            playerId: "p5", playerName: "Carsen Edwards", jerseyNumber: 3, teamId: "MUN",
            minutes: "31:42", points: 26, offRebounds: 1, defRebounds: 3, assists: 5,
            steals: 2, blocks: 0, turnovers: 2, twoPtMade: 5, twoPtAttempted: 9,
            threePtMade: 4, threePtAttempted: 9, ftMade: 4, ftAttempted: 4,
            foulsDrawn: 5, foulsCommitted: 2
        )
        check(edwards.pir == 29, "Expected PIR 29, got \(edwards.pir)")
        check(edwards.totalRebounds == 4, "Expected 4 total rebounds")

        // 2. Passport comma cleanup & Light Mode default
        check(CourtsideAnalytics.cleanPlayerDisplayName("Evan , Mehdi Fournier") == "Evan Fournier", "Name comma cleanup failed")
        check(AppThemeMode.defaultMode == .light, "Light Liquid Glass must be default")

        // 3. Bundled Snapshot Decoding (20 clubs, 344 players, 380 games)
        let repoSnapshot = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("app/src/main/assets/euroleague_live_snapshot.json")
        let fallbackSnapshot = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("../app/src/main/assets/euroleague_live_snapshot.json")
        let snapUrl = FileManager.default.fileExists(atPath: repoSnapshot.path) ? repoSnapshot : fallbackSnapshot
        let snapData = try Data(contentsOf: snapUrl)
        let decoded = try CourtsideLiveEngine.decodeBundledSnapshot(snapData)
        check(decoded.teams.count == 20, "Expected 20 EuroLeague clubs, got \(decoded.teams.count)")
        check(decoded.players.count >= 300, "Expected >=300 verified players, got \(decoded.players.count)")
        check(decoded.games.count >= 300, "Expected full season games, got \(decoded.games.count)")
        check(decoded.teams.reduce(0) { $0 + $1.pointsFor } == decoded.teams.reduce(0) { $0 + $1.pointsAgainst }, "Sum of regulation PF must equal sum of PA")

        // 4. RFC 5545 .ics Season Exporter
        let bayern = decoded.teams.first { CourtsideAnalytics.canonicalClubId($0.id) == "MUN" } ?? decoded.teams[0]
        let bayernGames = decoded.games.filter {
            CourtsideAnalytics.canonicalClubId($0.homeTeam.id) == "MUN" ||
            CourtsideAnalytics.canonicalClubId($0.awayTeam.id) == "MUN"
        }
        let ics = CourtsideAnalytics.buildRfc5545IcsPayload(team: bayern, games: bayernGames)
        check(ics.hasPrefix("BEGIN:VCALENDAR\r\n"), "Invalid VCALENDAR header")
        check(ics.contains("TRIGGER:-PT30M\r\n"), "Missing 30m VALARM")
        check(ics.hasSuffix("END:VCALENDAR\r\n"), "Invalid VCALENDAR footer")

        // 5. Cloudflare 3s Cache-Busting + Live Header OT + Play-by-Play + Momentum
        let u0 = CourtsideLiveEngine.buildLiveApiUrl(endpoint: "Header", gameCode: 140, seasonCode: "E2026", nowMillis: 1_700_000_000_000)
        let u4 = CourtsideLiveEngine.buildLiveApiUrl(endpoint: "Header", gameCode: 140, seasonCode: "E2026", nowMillis: 1_700_000_004_000)
        check(u0 != u4 && u0.contains("&_t="), "Cloudflare 3s cache-busting bucket must advance")

        let otHeader = LiveHeaderDto(
            Live: false, Round: "14", ScoreA: "117", ScoreB: "114",
            Quarter: "", RemainingPartialTime: "00:00", GameTime: "45:00",
            ScoreQuarter1A: 19, ScoreQuarter2A: 50, ScoreQuarter3A: 78, ScoreQuarter4A: 101, ScoreExtraTimeA: 117,
            ScoreQuarter1B: 25, ScoreQuarter2B: 57, ScoreQuarter3B: 79, ScoreQuarter4B: 101, ScoreExtraTimeB: 114
        )
        let otEnriched = CourtsideLiveEngine.applyLiveHeader(to: decoded.games[0], header: otHeader)
        check(otEnriched.status == .final_ && otEnriched.quarters.otHome == 16 && otEnriched.quarters.otAway == 13, "OT Header parsing failed")

        // 6. Per-Game Reminders (Q1, HT, Q3, Crunch Time, Final) & Menu Bar Formatter
        var crunchGame = decoded.games[0]
        crunchGame.id = "E2026_999"
        crunchGame.status = .live
        crunchGame.currentQuarter = 4
        crunchGame.remainingClock = "01:24"
        crunchGame.homeScore = 84
        crunchGame.awayScore = 82
        check(crunchGame.isCloseGameFourthQuarter, "Crunch time detection failed")

        let alerts = CourtsideLiveEngine.evaluateAlertActions(
            games: [crunchGame],
            favoriteTeamIds: [],
            perGameReminders: ["E2026_999": [.crunchTime, .finalScore]],
            tipOffEnabled: false,
            halftimeFinalEnabled: false,
            closeGameEnabled: false,
            alreadySentKeys: [],
            language: .en
        )
        check(alerts.count == 1 && alerts[0].kind == .crunchTime, "Per-game crunch-time reminder failed")

        let mbLabel = CourtsideLiveEngine.formatMenuBarLabel(
            games: [crunchGame],
            primaryTeam: bayern,
            perGameReminders: ["E2026_999": [.crunchTime]]
        )
        check(mbLabel.contains("84:82") && mbLabel.contains("Q4"), "Menu bar live label formatting failed: \(mbLabel)")

        // 7. Offline Gamecast Cache v2 Save & Reload
        let tmpCacheUrl = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("courtside_test_cache_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tmpCacheUrl) }
        crunchGame.playByPlay = [
            PlayByPlayEvent(
                id: "pbp_1", playNumber: 1, quarter: 4, clock: "01:24", gameMinute: 38.6,
                teamId: crunchGame.homeTeam.id, playerId: "p5", playerName: "Carsen Edwards",
                playType: "3FGM", category: .threePt, description: "Clutch 3PT",
                homeScore: 84, awayScore: 82, pointsScored: 3
            )
        ]
        let cacheIn = OfflineGamecastCacheV2(
            seasonCode: "E2026", activeRound: 14,
            teams: decoded.teams, players: decoded.players, games: [crunchGame]
        )
        try CourtsideLiveEngine.saveOfflineCacheV2(cacheIn, to: tmpCacheUrl)
        let cacheOut = try CourtsideLiveEngine.loadOfflineCacheV2(from: tmpCacheUrl)
        check(cacheOut.version == 2 && cacheOut.games.first?.playByPlay.first?.description == "Clutch 3PT", "Offline cache v2 round-trip failed")

        // 8. 6-Language Localization & GitHub Semantic Version Comparison
        for lang in AppLanguage.allCases {
            let s = CourtsideTranslations.forLanguage(lang)
            check(!s.navMyTeam.isEmpty && !s.menuBarTrackerTitle.isEmpty && !s.onboardingWelcomeTitle.isEmpty, "Missing localization for \(lang)")
            check(!s.openMatchCenterButton.isEmpty && !s.viewMatchDetailsAction.isEmpty && !s.refreshMatchLiveAction.isEmpty, "Missing Match Center action localization for \(lang)")
            check(!s.cleanGameRemindersLabel.hasPrefix("🔔") && !s.cleanSetAsMyTeamLabel.hasPrefix("★"), "Menu labels must not duplicate leading icon emojis for \(lang)")
        }
        check(CourtsideLiveEngine.compareSemanticVersions("v2.0.0-beta.2", "v2.0.0-beta.1") > 0, "SemVer beta comparison failed")
        check(CourtsideLiveEngine.compareSemanticVersions("v2.0.0-beta.6", "v2.0.0-beta.4") > 0, "SemVer beta.6 > beta.4 failed")
        check(CourtsideLiveEngine.compareSemanticVersions("v2.0.0", "v2.0.0-beta.6") > 0, "SemVer final vs beta failed")
        check(CourtsideLiveEngine.compareSemanticVersions("v2.0.0", "v2.0.0-beta.13") > 0, "SemVer v2.0.0 final vs beta.13 failed")
        check(CourtsideLiveEngine.compareSemanticVersions("v2.1.0", "v2.0.2") > 0, "SemVer v2.1.0 vs v2.0.2 failed")
        check(CourtsideLiveEngine.compareSemanticVersions("v2.1.1", "v2.1.0") > 0, "SemVer v2.1.1 vs v2.1.0 failed")
        check(CourtsideLiveEngine.compareSemanticVersions("v2.1.2", "v2.1.1") > 0, "SemVer v2.1.2 vs v2.1.1 failed")
        check(CourtsideLiveEngine.compareSemanticVersions("v2.1.3", "v2.1.2") > 0, "SemVer v2.1.3 vs v2.1.2 failed")
        check(CourtsideLiveEngine.currentVersionName == "2.1.3" && CourtsideLiveEngine.currentBuildNumber == 44, "Expected official v2.1.3 (Build 44)")
        check(CourtsideLiveEngine.formatCommaLastFirstName("SHORTS, TJ") == "TJ Shorts", "Expected 'TJ Shorts'")
        check(CourtsideLiveEngine.formatCommaLastFirstName("LUWAWU-CABARROT, TIMOTHE") == "Timothe Luwawu-Cabarrot", "Expected 'Timothe Luwawu-Cabarrot'")

        let sampleReleasesJson = """
        [
          {
            "tag_name": "v2.0.0-beta.6",
            "name": "EuroLeague Courtside v2.0.0-beta.6",
            "html_url": "https://github.com/petrosvassiliou/euroleague-courtside/releases/tag/v2.0.0-beta.6",
            "draft": false,
            "prerelease": true,
            "assets": [
              {
                "name": "EuroLeague-Courtside-v2.0.0-beta.6-macOS.dmg",
                "browser_download_url": "https://github.com/petrosvassiliou/euroleague-courtside/releases/download/v2.0.0-beta.6/EuroLeague-Courtside-v2.0.0-beta.6-macOS.dmg"
              },
              {
                "name": "EuroLeague-Courtside-v2.0.0-beta.6-macOS.zip",
                "browser_download_url": "https://github.com/petrosvassiliou/euroleague-courtside/releases/download/v2.0.0-beta.6/EuroLeague-Courtside-v2.0.0-beta.6-macOS.zip"
              }
            ]
          }
        ]
        """.data(using: .utf8)!
        let updEval = CourtsideLiveEngine.evaluateGitHubReleasesJson(
            rawData: sampleReleasesJson,
            currentVersion: "2.0.0-beta.4",
            includePrereleases: false
        )
        check(updEval.status == .updateAvailable && updEval.latestVersionName == "2.0.0-beta.6", "Beta build must always detect newer beta")
        check(updEval.macDownloadUrl.hasSuffix(".dmg") && updEval.macZipUrl.hasSuffix(".zip"), "Updater must resolve both .dmg and .zip URLs")

        // 9. Localized Upcoming Game Date/Time Formatting (6 Languages + Today/Tomorrow) & V2 Schedule Sync
        let sampleTipOffMs = CourtsideLiveEngine.parseIsoEpochMillis("2026-12-03T17:45:00Z")
        check(sampleTipOffMs == 1_796_319_900_000, "ISO-8601 UTC timestamp parsing failed: \(sampleTipOffMs)")
        let athensTz = TimeZone(identifier: "Europe/Athens") ?? .current
        let dec1NowMs = CourtsideLiveEngine.parseIsoEpochMillis("2026-12-01T16:00:00Z")
        for lang in AppLanguage.allCases {
            let formatted = CourtsideLiveEngine.formatTipOffDateTime(
                sampleTipOffMs,
                language: lang,
                includeTime: true,
                timeZone: athensTz,
                nowMillis: dec1NowMs
            )
            check(formatted.contains("19:45") && formatted.contains("•"), "Localized tip-off missing Athens 19:45 time for \(lang): \(formatted)")
        }
        let todayGreek = CourtsideLiveEngine.formatTipOffDateTime(
            sampleTipOffMs,
            language: .el,
            includeTime: true,
            timeZone: athensTz,
            nowMillis: sampleTipOffMs - 3_600_000
        )
        check(todayGreek == "Σήμερα • 19:45", "Expected 'Σήμερα • 19:45', got \(todayGreek)")
        let tomorrowGreek = CourtsideLiveEngine.formatTipOffDateTime(
            sampleTipOffMs,
            language: .el,
            includeTime: true,
            timeZone: athensTz,
            nowMillis: sampleTipOffMs - 86_400_000
        )
        check(tomorrowGreek == "Αύριο • 19:45", "Expected 'Αύριο • 19:45', got \(tomorrowGreek)")

        let resolvedMatchweek = CourtsideLiveEngine.resolveCurrentMatchweekRound(
            games: decoded.games,
            fallbackRound: 14,
            nowMillis: dec1NowMs
        )
        check(resolvedMatchweek >= 15, "Expected active matchweek >= 15 after Round 14 completion, got \(resolvedMatchweek)")

        let sampleV2Json = """
        {
          "data": [
            {
              "gameCode": 144,
              "round": 15,
              "played": false,
              "utcDate": "2026-12-03T18:00:00Z",
              "venue": { "name": "ULKER SPORTS AND EVENT HALL" }
            }
          ]
        }
        """.data(using: .utf8)!
        let syncedSchedule = CourtsideLiveEngine.applyV2ScheduleJson(rawData: sampleV2Json, to: decoded.games)
        let r15Game = syncedSchedule.first { $0.gameCode == 144 }
        check(r15Game?.tipOffEpochMillis == 1_796_320_800_000, "V2 schedule sync must update tipOffEpochMillis")

        // 10. WidgetSharedSnapshot Bridge & Deep-Link URL Parser (`courtside://`)
        let tmpWidgetUrl = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("courtside_widget_snap_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tmpWidgetUrl) }
        let wSnap = CourtsideLiveEngine.buildWidgetSnapshot(
            seasonCode: decoded.seasonCode,
            activeRound: 15,
            language: .el,
            themeMode: .light,
            primaryTeam: bayern,
            games: decoded.games,
            standings: decoded.teams
        )
        try CourtsideLiveEngine.saveWidgetSnapshot(wSnap, to: tmpWidgetUrl)
        let loadedWSnap = CourtsideLiveEngine.loadWidgetSnapshot(from: tmpWidgetUrl)
        check(loadedWSnap?.activeRound == 15 && !(loadedWSnap?.roundGames.isEmpty ?? true), "WidgetSharedSnapshot round-trip failed")
        check(loadedWSnap?.topStandings.count == 8, "WidgetSharedSnapshot expected top 8 standings")

        let gameUrl = URL(string: "courtside://game/E2026_150?round=15")!
        check(CourtsideLiveEngine.parseCourtsideDeepLink(gameUrl) == .game(id: "E2026_150", round: 15), "Widget game deep-link failed")
        check(CourtsideLiveEngine.parseCourtsideDeepLink(URL(string: "courtside://club/OLY")!) == .club(id: "OLY"), "Club deep-link failed")
        check(CourtsideLiveEngine.parseCourtsideDeepLink(URL(string: "courtside://player/OLY_003469")!) == .player(id: "OLY_003469"), "Player deep-link failed")
        check(CourtsideLiveEngine.parseCourtsideDeepLink(URL(string: "courtside://standings")!) == .standings, "Widget standings deep-link failed")
        check(CourtsideLiveEngine.sharedWidgetSnapshotURL.path.hasSuffix("/Library/Application Support/EuroLeagueCourtside/widget_snapshot_v2.json"), "Real home widget snapshot URL resolution failed")

        // 11. v2.1 Suite: 2nd Club Widget Pinning, Player H2H Radar, Playoff Simulator & ⌘K Quick Jump
        let olyTeam = decoded.teams.first { CourtsideAnalytics.canonicalClubId($0.id) == "OLY" } ?? decoded.teams[0]
        let panTeam = decoded.teams.first { CourtsideAnalytics.canonicalClubId($0.id) == "PAN" } ?? decoded.teams[1]
        let dualSnap = CourtsideLiveEngine.buildWidgetSnapshot(
            seasonCode: decoded.seasonCode,
            activeRound: 15,
            language: .el,
            themeMode: .light,
            primaryTeam: bayern,
            pinnedWidget1Team: olyTeam,
            pinnedWidget2Team: panTeam,
            games: decoded.games,
            standings: decoded.teams
        )
        check(dualSnap.primaryTeamId == olyTeam.id && dualSnap.secondaryTeamCode == panTeam.code && dualSnap.secondarySpotlightGame != nil, "2nd Club Widget pinning failed")

        let sortedStars = decoded.players.sorted { $0.pir > $1.pir }
        let radarA = CourtsideAnalytics.computePlayerRadarProfile(player: sortedStars[0], games: decoded.games)
        let radarB = CourtsideAnalytics.computePlayerRadarProfile(player: sortedStars[1], games: decoded.games)
        check(radarA.axes.count == 5 && radarB.axes.count == 5 && radarA.pirNorm >= radarB.pirNorm, "Player H2H 5-axis radar calculation failed")

        let upcomingGames = decoded.games.filter { $0.status != .final_ }.prefix(10)
        var simPicks: [String: String] = [:]
        for g in upcomingGames {
            simPicks[g.id] = g.awayTeam.id
        }
        let simResult = CourtsideAnalytics.simulatePlayoffRace(teams: decoded.teams, games: decoded.games, simulatedWinners: simPicks)
        check(simResult.simulatedStandings.count == 20 && simResult.quarterfinals.count == 4 && simResult.playInMatchups.count == 2, "Interactive Playoff & Play-In simulator failed")

        let quickResults = CourtsideAnalytics.searchQuickJumpItems(
            query: "Vezenkov",
            activeRound: 15,
            teams: decoded.teams,
            players: decoded.players,
            games: decoded.games,
            strings: CourtsideTranslations.el
        )
        check(quickResults.contains { $0.title.contains("Vezenkov") }, "⌘K Quick Jump player search failed")

        print("✅ All 11 EuroLeague Courtside 2.1 macOS test suites PASSED (\(decoded.teams.count) clubs, \(decoded.players.count) players, \(decoded.games.count) games verified)!")
    }
}
