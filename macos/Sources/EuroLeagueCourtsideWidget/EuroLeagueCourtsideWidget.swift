import SwiftUI
import WidgetKit
import AppKit
import CourtsideCore

// MARK: - Timeline Entry & Provider

struct CourtsideWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSharedSnapshot
}

struct CourtsideTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> CourtsideWidgetEntry {
        CourtsideWidgetEntry(date: Date(), snapshot: Self.loadBestLocalSnapshot())
    }

    func getSnapshot(in context: Context, completion: @escaping (CourtsideWidgetEntry) -> Void) {
        completion(CourtsideWidgetEntry(date: Date(), snapshot: Self.loadBestLocalSnapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CourtsideWidgetEntry>) -> Void) {
        let base = Self.loadBestLocalSnapshot()
        let defaultNext = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)

        // Return immediately when Notification Center / Widget Gallery requests a preview
        // or when the main app wrote a fresh shared snapshot within the last 5 minutes.
        let ageMs = Int64(Date().timeIntervalSince1970 * 1000) - base.updatedAtEpochMs
        if context.isPreview || (ageMs >= 0 && ageMs < 300_000) {
            completion(Timeline(entries: [CourtsideWidgetEntry(date: Date(), snapshot: base)], policy: .after(defaultNext)))
            return
        }

        let urlStr = "https://api-live.euroleague.net/v2/competitions/E/seasons/\(base.seasonCode)/games?roundNumber=\(base.activeRound)"
        guard let url = URL(string: urlStr) else {
            completion(Timeline(entries: [CourtsideWidgetEntry(date: Date(), snapshot: base)], policy: .after(defaultNext)))
            return
        }

        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 5.0)
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue("EuroLeagueCourtsideWidget/2.0 (macOS WidgetKit)", forHTTPHeaderField: "User-Agent")

        URLSession.shared.dataTask(with: req) { data, _, _ in
            var resolved = base
            if let data, !data.isEmpty, let bundled = Self.decodeBundledFallback() {
                let updatedGames = CourtsideLiveEngine.applyV2ScheduleJson(rawData: data, to: bundled.games)
                let standings = CourtsideAnalytics.recomputeAndSortStandings(teams: bundled.teams, games: updatedGames)
                let lang = AppLanguage.fromCode(base.languageCode)
                let theme = AppThemeMode.fromCode(base.themeModeCode)
                let pCanon = CourtsideAnalytics.canonicalClubId(base.primaryTeamId)
                let pTeam = standings.first { CourtsideAnalytics.canonicalClubId($0.id) == pCanon } ?? standings.first ?? bundled.teams[0]
                let sTeam: EuroLeagueTeam? = base.secondaryTeamId.flatMap { sid in
                    let sc = CourtsideAnalytics.canonicalClubId(sid)
                    return standings.first { CourtsideAnalytics.canonicalClubId($0.id) == sc }
                }
                let round = CourtsideLiveEngine.resolveCurrentMatchweekRound(games: updatedGames, fallbackRound: base.activeRound)
                resolved = CourtsideLiveEngine.buildWidgetSnapshot(
                    seasonCode: base.seasonCode,
                    activeRound: round,
                    language: lang,
                    themeMode: theme,
                    primaryTeam: pTeam,
                    pinnedWidget1Team: pTeam,
                    pinnedWidget2Team: sTeam,
                    games: updatedGames,
                    standings: standings
                )
            }
            let hasLive = resolved.roundGames.contains { $0.status == .live }
            let refreshMins = hasLive ? 5 : 15
            let nextUpdate = Calendar.current.date(byAdding: .minute, value: refreshMins, to: Date()) ?? Date().addingTimeInterval(Double(refreshMins * 60))
            completion(Timeline(entries: [CourtsideWidgetEntry(date: Date(), snapshot: resolved)], policy: .after(nextUpdate)))
        }.resume()
    }

    static func loadBestLocalSnapshot() -> WidgetSharedSnapshot {
        if let shared = CourtsideLiveEngine.loadWidgetSnapshot(), !shared.roundGames.isEmpty {
            return shared
        }
        if let parsed = decodeBundledFallback() {
            let pTeam = parsed.teams.first { CourtsideAnalytics.canonicalClubId($0.id) == "MUN" } ?? parsed.teams[0]
            return CourtsideLiveEngine.buildWidgetSnapshot(
                seasonCode: parsed.seasonCode,
                activeRound: parsed.activeRound,
                language: .en,
                themeMode: .light,
                primaryTeam: pTeam,
                games: parsed.games,
                standings: parsed.teams
            )
        }
        let fallbackTeamA = EuroLeagueTeam(id: "OLY", code: "OLY", name: "Olympiacos Piraeus", city: "Piraeus", country: "Greece", arena: "SEF", wins: 11, losses: 3)
        let fallbackTeamB = EuroLeagueTeam(id: "PAN", code: "PAN", name: "Panathinaikos AKTOR Athens", city: "Athens", country: "Greece", arena: "OAKA", wins: 10, losses: 4)
        let sampleGame = EuroLeagueGame(
            id: "E2026_150", gameCode: 150, seasonCode: "E2026", round: 15,
            homeTeam: fallbackTeamA, awayTeam: fallbackTeamB, venueName: "SEF",
            tipOffEpochMillis: Int64(Date().addingTimeInterval(86_400).timeIntervalSince1970 * 1000),
            status: .upcoming
        )
        return WidgetSharedSnapshot(
            seasonCode: "E2026", activeRound: 15, languageCode: "en", themeModeCode: "light",
            primaryTeamId: "OLY", spotlightGame: sampleGame, roundGames: [sampleGame], topStandings: [fallbackTeamA, fallbackTeamB]
        )
    }

    private static func decodeBundledFallback() -> (seasonCode: String, activeRound: Int, teams: [EuroLeagueTeam], players: [PlayerProfile], games: [EuroLeagueGame])? {
        let candidates: [URL?] = [
            Bundle.main.url(forResource: "euroleague_live_snapshot", withExtension: "json"),
            Bundle.main.resourceURL?.appendingPathComponent("euroleague_live_snapshot.json"),
            Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/euroleague_live_snapshot.json")
        ]
        for url in candidates.compactMap({ $0 }) {
            if let data = try? Data(contentsOf: url),
               let decoded = try? CourtsideLiveEngine.decodeBundledSnapshot(data) {
                return decoded
            }
        }
        return nil
    }
}

private func widgetGameDeepLink(_ game: EuroLeagueGame?) -> URL {
    if let g = game {
        let encodedId = g.id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? g.id
        if let url = URL(string: "courtside://game/\(encodedId)?round=\(g.round)") {
            return url
        }
    }
    return URL(string: "courtside://myteam")!
}

// MARK: - Widget Club Crest Helper

private struct WidgetCrestView: View {
    let team: EuroLeagueTeam
    var size: CGFloat = 24

    var body: some View {
        Group {
            let resName = team.localLogoResName.isEmpty ? "club_logo_\(team.id.lowercased())" : team.localLogoResName
            let url = Bundle.main.url(forResource: resName, withExtension: "png")
                ?? Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/\(resName).png")
            if let img = Self.loadDownsampledCrest(from: url, targetPt: size) {
                Image(nsImage: img)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
            } else {
                ZStack {
                    Circle().fill(Color.orange.opacity(0.85))
                    Text(team.code)
                        .font(.system(size: size * 0.34, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                }
            }
        }
        .frame(width: size, height: size)
    }

    private static func loadDownsampledCrest(from url: URL, targetPt: CGFloat) -> NSImage? {
        guard let src = NSImage(contentsOf: url) else { return nil }
        let maxPx = max(32, Int(ceil(targetPt * 2.0)))
        if Int(src.size.width) <= maxPx && Int(src.size.height) <= maxPx {
            return src
        }
        let targetSize = NSSize(width: targetPt, height: targetPt)
        let small = NSImage(size: targetSize)
        small.lockFocus()
        NSGraphicsContext.current?.imageInterpolation = .high
        src.draw(in: NSRect(origin: .zero, size: targetSize), from: .zero, operation: .copy, fraction: 1.0)
        small.unlockFocus()
        return small
    }
}

// MARK: - Matchday Widget Views (Small, Medium, Large)

private struct CourtsideMatchdayWidgetView: View {
    let entry: CourtsideWidgetEntry
    var useSecondaryClub: Bool = false
    @Environment(\.widgetFamily) private var family

    private var lang: AppLanguage { AppLanguage.fromCode(entry.snapshot.languageCode) }
    private var strings: CourtsideStrings { CourtsideTranslations.forLanguage(lang) }
    private var orange: Color { Color(red: 1.0, green: 0.40, blue: 0.0) }
    private var madeGreen: Color { Color(red: 0.04, green: 0.78, blue: 0.44) }
    private var liveRed: Color { Color(red: 0.94, green: 0.24, blue: 0.30) }

    var body: some View {
        switch family {
        case .systemSmall:
            smallSpotlightBody
        case .systemLarge:
            largeMatchdayAndStandingsBody
        default:
            mediumMatchdayBody
        }
    }

    private var activeSpotlightGame: EuroLeagueGame? {
        if useSecondaryClub {
            return entry.snapshot.secondarySpotlightGame ?? entry.snapshot.spotlightGame ?? entry.snapshot.roundGames.first
        }
        return entry.snapshot.spotlightGame ?? entry.snapshot.roundGames.first
    }

    private var smallSpotlightBody: some View {
        let game = activeSpotlightGame
        let deepUrl = widgetGameDeepLink(game)
        let headerTitle: String = {
            if useSecondaryClub, let code = entry.snapshot.secondaryTeamCode, !code.isEmpty {
                return "Courtside • \(code)"
            }
            return "Courtside"
        }()

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                Image(systemName: "basketball.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(orange)
                Text(headerTitle)
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .lineLimit(1)
                Spacer()
                if let g = game {
                    Text(g.status == .live ? "🔴 Q\(g.currentQuarter)" : "R\(g.round)")
                        .font(.system(size: 9.5, weight: .black, design: .rounded))
                        .foregroundStyle(g.status == .live ? liveRed : .secondary)
                }
            }

            if let g = game {
                Spacer(minLength: 2)
                HStack {
                    VStack(spacing: 3) {
                        WidgetCrestView(team: g.homeTeam, size: 30)
                        Text(g.homeTeam.code)
                            .font(.system(size: 11, weight: .black, design: .rounded))
                    }
                    Spacer()
                    VStack(spacing: 2) {
                        if g.status == .upcoming {
                            Text("VS")
                                .font(.system(size: 16, weight: .black, design: .rounded))
                                .foregroundStyle(orange)
                        } else {
                            Text("\(g.homeScore):\(g.awayScore)")
                                .font(.system(size: 17, weight: .black, design: .rounded))
                        }
                        Text(g.status == .live ? g.remainingClock : (g.status == .final_ ? strings.statusFinal : ""))
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(g.status == .live ? liveRed : .secondary)
                    }
                    Spacer()
                    VStack(spacing: 3) {
                        WidgetCrestView(team: g.awayTeam, size: 30)
                        Text(g.awayTeam.code)
                            .font(.system(size: 11, weight: .black, design: .rounded))
                    }
                }
                Spacer(minLength: 2)
                if g.status == .upcoming && g.tipOffEpochMillis > 0 {
                    Text("📅 \(CourtsideLiveEngine.formatTipOffDateTime(g.tipOffEpochMillis, language: lang))")
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(orange)
                } else {
                    Text(g.venueName)
                        .font(.system(size: 9.5, weight: .medium))
                        .lineLimit(1)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .widgetURL(deepUrl)
    }

    private var mediumMatchdayBody: some View {
        HStack(spacing: 12) {
            // Left: Featured My Club / Live Game
            smallSpotlightBody
                .frame(maxWidth: .infinity)

            Divider()

            // Right: Compact Matchday Scoreboard (up to 4 games)
            VStack(alignment: .leading, spacing: 5) {
                Text("\(strings.roundPrefix) \(entry.snapshot.activeRound)")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .foregroundStyle(orange)

                ForEach(Array(entry.snapshot.roundGames.prefix(4))) { g in
                    Link(destination: widgetGameDeepLink(g)) {
                        compactGameRow(g)
                    }
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var largeMatchdayAndStandingsBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("EuroLeague Courtside • \(strings.roundPrefix) \(entry.snapshot.activeRound)", systemImage: "basketball.fill")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundStyle(orange)
                Spacer()
                Text(entry.snapshot.seasonCode)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 5) {
                ForEach(Array(entry.snapshot.roundGames.prefix(5))) { g in
                    Link(destination: widgetGameDeepLink(g)) {
                        HStack(spacing: 8) {
                            WidgetCrestView(team: g.homeTeam, size: 18)
                            Text(g.homeTeam.code)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .frame(width: 32, alignment: .leading)
                            Text("vs")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(.secondary)
                            WidgetCrestView(team: g.awayTeam, size: 18)
                            Text(g.awayTeam.code)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .frame(width: 32, alignment: .leading)
                            Spacer()
                            if g.status == .upcoming {
                                Text(CourtsideLiveEngine.formatTipOffDateTime(g.tipOffEpochMillis, language: lang))
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundStyle(orange)
                                    .lineLimit(1)
                            } else {
                                Text("\(g.homeScore) : \(g.awayScore)")
                                    .font(.system(size: 11, weight: .black, design: .monospaced))
                                    .foregroundStyle(g.status == .live ? liveRed : .primary)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                }
            }

            Divider()

            Link(destination: URL(string: "courtside://standings")!) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(strings.navStandings.uppercased())
                        .font(.system(size: 9.5, weight: .black))
                        .foregroundStyle(.secondary)

                    ForEach(Array(entry.snapshot.topStandings.prefix(4).enumerated()), id: \.element.id) { idx, club in
                        HStack(spacing: 6) {
                            Text("#\(idx + 1)")
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundStyle(madeGreen)
                                .frame(width: 22, alignment: .leading)
                            WidgetCrestView(team: club, size: 16)
                            Text(club.name)
                                .font(.system(size: 10.5, weight: .semibold))
                                .lineLimit(1)
                            Spacer()
                            Text("\(club.wins)W–\(club.losses)L")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                        }
                    }
                }
            }
        }
    }

    private func compactGameRow(_ g: EuroLeagueGame) -> some View {
        HStack(spacing: 4) {
            WidgetCrestView(team: g.homeTeam, size: 14)
            Text(g.homeTeam.code)
                .font(.system(size: 10, weight: .bold, design: .rounded))
            Text(g.status == .upcoming ? "vs" : "\(g.homeScore):\(g.awayScore)")
                .font(.system(size: 9.5, weight: .black, design: .monospaced))
                .foregroundStyle(g.status == .live ? liveRed : .secondary)
            Text(g.awayTeam.code)
                .font(.system(size: 10, weight: .bold, design: .rounded))
            WidgetCrestView(team: g.awayTeam, size: 14)
            Spacer(minLength: 2)
            if g.status == .upcoming {
                let shortTime = CourtsideLiveEngine.formatTipOffDateTime(g.tipOffEpochMillis, language: lang)
                    .components(separatedBy: "•").last?.trimmingCharacters(in: .whitespaces) ?? ""
                Text(shortTime)
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(orange)
            }
        }
    }
}

// MARK: - Standings Widget View (Medium & Large)

private struct CourtsideStandingsWidgetView: View {
    let entry: CourtsideWidgetEntry
    @Environment(\.widgetFamily) private var family

    private var lang: AppLanguage { AppLanguage.fromCode(entry.snapshot.languageCode) }
    private var strings: CourtsideStrings { CourtsideTranslations.forLanguage(lang) }
    private var orange: Color { Color(red: 1.0, green: 0.40, blue: 0.0) }
    private var madeGreen: Color { Color(red: 0.04, green: 0.78, blue: 0.44) }

    var body: some View {
        let count = family == .systemLarge ? 8 : 4
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("EuroLeague \(strings.navStandings)", systemImage: "trophy.fill")
                    .font(.system(size: 11.5, weight: .black, design: .rounded))
                    .foregroundStyle(orange)
                Spacer()
                Text("R\(entry.snapshot.activeRound)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            ForEach(Array(entry.snapshot.topStandings.prefix(count).enumerated()), id: \.element.id) { idx, club in
                HStack(spacing: 8) {
                    Text("\(idx + 1)")
                        .font(.system(size: 10.5, weight: .black, design: .monospaced))
                        .foregroundStyle(idx < 6 ? madeGreen : orange)
                        .frame(width: 18, alignment: .leading)
                    WidgetCrestView(team: club, size: 17)
                    Text(club.name)
                        .font(.system(size: 11, weight: .bold))
                        .lineLimit(1)
                    Spacer()
                    Text("\(club.wins)–\(club.losses)")
                        .font(.system(size: 10.5, weight: .black, design: .monospaced))
                    Text(club.pointDiff >= 0 ? "+\(club.pointDiff)" : "\(club.pointDiff)")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .frame(width: 38, alignment: .trailing)
                }
            }
            Spacer(minLength: 0)
        }
        .widgetURL(URL(string: "courtside://standings"))
    }
}

// MARK: - WidgetKit Bundle Entry Point

struct CourtsideMatchdayWidget: Widget {
    let kind: String = "CourtsideMatchdayWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CourtsideTimelineProvider()) { entry in
            CourtsideMatchdayWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Courtside Live & Matchday")
        .description("Live EuroLeague scores, upcoming game dates & tip-off times, and your club spotlight.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct CourtsideStandingsWidget: Widget {
    let kind: String = "CourtsideStandingsWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CourtsideTimelineProvider()) { entry in
            CourtsideStandingsWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("EuroLeague Standings")
        .description("Top EuroLeague Regular Season clubs, records, and point differential.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

struct CourtsideSecondaryClubWidget: Widget {
    let kind: String = "CourtsideSecondaryClubWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CourtsideTimelineProvider()) { entry in
            CourtsideMatchdayWidgetView(entry: entry, useSecondaryClub: true)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Courtside 2nd Club Spotlight")
        .description("Pin a second EuroLeague club side-by-side on your Desktop (configurable in Settings ⌘,).")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct EuroLeagueCourtsideWidgets: WidgetBundle {
    var body: some Widget {
        CourtsideMatchdayWidget()
        CourtsideSecondaryClubWidget()
        CourtsideStandingsWidget()
    }
}
