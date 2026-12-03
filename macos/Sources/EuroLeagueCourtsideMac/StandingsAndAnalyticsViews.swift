import SwiftUI
import CourtsideCore

// MARK: - TAB 3 (⌘3): OFFICIAL EUROLEAGUE STANDINGS & CLUB DETAIL VIEW

private struct RankedClubRow: Identifiable {
    let rank: Int
    let club: EuroLeagueTeam
    var id: String { club.id }
}

struct StandingsMacView: View {
    @ObservedObject var vm: CourtsideViewModel
    @Environment(\.glassPalette) private var palette

    private var rankedStandings: [RankedClubRow] {
        vm.standings.enumerated().map { RankedClubRow(rank: $0.offset + 1, club: $0.element) }
    }

    var body: some View {
        if let detailTeam = vm.selectedStandingsTeam {
            standingsTeamDetailView(detailTeam)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(vm.strings.standingsHeader)
                        .font(.system(size: 19, weight: .black, design: .rounded))
                        .foregroundStyle(palette.primaryText)
                    Spacer()
                    Text(vm.strings.standingsZonesSubtitle)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.mutedText)
                }

                Table(rankedStandings, selection: Binding(
                    get: { vm.selectedStandingsRowId },
                    set: { selId in
                        vm.selectedStandingsRowId = selId
                        if let selId, let match = rankedStandings.first(where: { $0.id == selId }) {
                            vm.selectedStandingsTeam = match.club
                            vm.selectedStandingsRowId = nil
                        }
                    }
                )) {
                    TableColumn("#") { row in
                        let zoneColor: Color = row.rank <= 6 ? palette.neonMadeGreen : (row.rank <= 10 ? palette.euroLeagueOrange : palette.mutedText)
                        Text("\(row.rank)")
                            .font(.system(size: 12, weight: .black, design: .monospaced))
                            .foregroundStyle(zoneColor)
                    }
                    .width(30)

                    TableColumn(vm.strings.clubColumnTitle) { row in
                        let isMyClub = CourtsideAnalytics.canonicalClubId(row.club.id) == CourtsideAnalytics.canonicalClubId(vm.primaryTeam.id)
                        HStack(spacing: 9) {
                            ClubCrestView(team: row.club, size: 22)
                            Text(row.club.name)
                                .font(.system(size: 12.5, weight: isMyClub ? .black : .semibold))
                                .foregroundStyle(isMyClub ? palette.euroLeagueOrange : palette.primaryText)
                                .lineLimit(1)
                        }
                    }
                    .width(min: 200, ideal: 260)

                    TableColumn("GP") { row in
                        Text("\(row.club.gamesPlayed)")
                            .font(.system(size: 11.5, design: .monospaced))
                    }
                    .width(38)

                    TableColumn("W") { row in
                        Text("\(row.club.wins)")
                            .font(.system(size: 12, weight: .black, design: .monospaced))
                            .foregroundStyle(palette.neonMadeGreen)
                    }
                    .width(36)

                    TableColumn("L") { row in
                        Text("\(row.club.losses)")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(palette.neonMissedRed)
                    }
                    .width(36)

                    TableColumn("PF") { row in
                        Text("\(row.club.pointsFor)")
                            .font(.system(size: 11.5, design: .monospaced))
                    }
                    .width(50)

                    TableColumn("PA") { row in
                        Text("\(row.club.pointsAgainst)")
                            .font(.system(size: 11.5, design: .monospaced))
                    }
                    .width(50)

                    TableColumn("DIFF") { row in
                        Text(row.club.pointDiff >= 0 ? "+\(row.club.pointDiff)" : "\(row.club.pointDiff)")
                            .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(row.club.pointDiff >= 0 ? palette.neonMadeGreen : palette.neonMissedRed)
                    }
                    .width(54)

                    TableColumn("ORTG") { row in
                        Text(String(format: "%.1f", row.club.offensiveRating))
                            .font(.system(size: 11.5, design: .monospaced))
                    }
                    .width(54)

                    TableColumn(vm.strings.formColumnTitle) { row in
                        HStack(spacing: 3) {
                            ForEach(Array(row.club.streak.enumerated()), id: \.offset) { _, s in
                                Text(s)
                                    .font(.system(size: 9, weight: .black))
                                    .foregroundStyle(.white)
                                    .frame(width: 16, height: 16)
                                    .background(s == "W" ? palette.neonMadeGreen : palette.neonMissedRed, in: Circle())
                            }
                        }
                    }
                    .width(102)
                }
                .alternatingRowBackgrounds(.enabled)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .padding(18)
        }
    }

    private func standingsTeamDetailView(_ team: EuroLeagueTeam) -> some View {
        let (last3, next3) = CourtsideAnalytics.resolveTeamLastAndUpcomingGames(team: team, games: vm.games)
        let clubPlayers = vm.players
            .filter { CourtsideAnalytics.canonicalClubId($0.teamId) == CourtsideAnalytics.canonicalClubId(team.id) }
            .sorted { $0.pir > $1.pir }

        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Button {
                        vm.selectedStandingsTeam = nil
                    } label: {
                        Label(
                            vm.strings.backToStandingsButton.replacingOccurrences(of: "← ", with: ""),
                            systemImage: "chevron.left"
                        )
                        .singleLinePill()
                    }
                    .buttonStyle(.bordered)
                    .fixedSize(horizontal: true, vertical: false)

                    Spacer()

                    Button {
                        vm.selectPrimaryTeam(team.id)
                        vm.showToast("★ \(team.name) → \(vm.strings.navMyTeam)")
                    } label: {
                        Label(
                            vm.strings.setAsMyTeamButton.replacingOccurrences(of: "★ ", with: ""),
                            systemImage: "star.fill"
                        )
                        .singleLinePill()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(palette.euroLeagueOrange)
                    .fixedSize(horizontal: true, vertical: false)
                }

                HStack(spacing: 14) {
                    ClubCrestView(team: team, size: 54)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(team.name)
                            .font(.system(size: 22, weight: .black, design: .rounded))
                            .foregroundStyle(palette.primaryText)
                        Text("\(team.wins)W–\(team.losses)L • \(team.arena), \(team.city)")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(palette.secondaryText)
                    }
                    Spacer()
                }
                .padding(16)
                .liquidGlassCard(cornerRadius: 18, isSelected: true, accentGlow: Color(hex: team.primaryColorHex))

                HStack(alignment: .top, spacing: 16) {
                    miniScheduleColumn(title: vm.strings.last3GamesHeader, games: last3)
                    miniScheduleColumn(title: vm.strings.next3GamesHeader, games: next3)
                }

                Text("\(vm.strings.activeRosterHeader) (\(clubPlayers.count))")
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundStyle(palette.primaryText)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 315), spacing: 10)], spacing: 10) {
                    ForEach(clubPlayers) { p in
                        HStack(spacing: 10) {
                            PlayerHeadshotAvatar(playerName: p.name, headshotUrl: p.headshotUrl, clubColorHex: team.primaryColorHex, size: 42)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("#\(p.number) \(p.name)")
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundStyle(palette.primaryText)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text(String(format: "%.1f PTS • %.1f REB • %.1f AST • %.1f PIR", p.ppg, p.rpg, p.apg, p.pir))
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(palette.secondaryText)
                            }
                            .layoutPriority(1)
                            Spacer(minLength: 4)
                        }
                        .padding(10)
                        .liquidGlassCard(cornerRadius: 12, interactive: true)
                        .onTapGesture {
                            vm.selectedPlayerProfile = p
                        }
                    }
                }
            }
            .padding(20)
        }
    }

    private func miniScheduleColumn(title: String, games: [EuroLeagueGame]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 14, weight: .black, design: .rounded))
                .foregroundStyle(palette.primaryText)

            ForEach(games) { g in
                HStack {
                    Text("R\(g.round)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.euroLeagueOrange)
                        .frame(width: 34, alignment: .leading)
                    ClubCrestView(team: g.homeTeam, size: 20)
                    Text("\(g.homeTeam.code) vs \(g.awayTeam.code)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(palette.primaryText)
                    ClubCrestView(team: g.awayTeam, size: 20)
                    Spacer()
                    if g.status == .final_ {
                        Text("\(g.homeScore):\(g.awayScore)")
                            .font(.system(size: 12, weight: .black, design: .monospaced))
                            .singleLinePill()
                            .foregroundStyle(palette.secondaryText)
                    } else if g.status == .live {
                        Text("🔴 \(g.homeScore):\(g.awayScore)")
                            .font(.system(size: 12, weight: .black, design: .monospaced))
                            .singleLinePill()
                            .foregroundStyle(palette.neonMissedRed)
                    } else {
                        Text(CourtsideLiveEngine.formatTipOffDateTime(g.tipOffEpochMillis, language: vm.language))
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .singleLinePill()
                            .foregroundStyle(palette.euroLeagueOrange)
                    }
                }
                .padding(10)
                .liquidGlassCard(cornerRadius: 12, interactive: true)
                .onTapGesture {
                    vm.selectedStandingsTeam = nil
                    vm.openGameInMatchCenter(gameId: g.id, round: g.round)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - TAB 4 (⌘4): SEASON LEADERS, HEAD-TO-HEAD TEAM COMPARISON & PLAYOFF SERIES

struct AnalyticsMacView: View {
    @ObservedObject var vm: CourtsideViewModel
    @Environment(\.glassPalette) private var palette

    private var topPlayers: [PlayerProfile] {
        let sorted: [PlayerProfile]
        switch vm.leaderMetric {
        case 1: sorted = vm.players.sorted { $0.ppg > $1.ppg }
        case 2: sorted = vm.players.sorted { $0.rpg > $1.rpg }
        case 3: sorted = vm.players.sorted { $0.apg > $1.apg }
        default: sorted = vm.players.sorted { $0.pir > $1.pir }
        }
        return Array(sorted.prefix(12))
    }

    private var teamA: EuroLeagueTeam {
        vm.standings.first { CourtsideAnalytics.canonicalClubId($0.id) == CourtsideAnalytics.canonicalClubId(vm.comparisonTeamAId) }
            ?? vm.primaryTeam
    }

    private var teamB: EuroLeagueTeam {
        vm.standings.first { CourtsideAnalytics.canonicalClubId($0.id) == CourtsideAnalytics.canonicalClubId(vm.comparisonTeamBId) }
            ?? vm.standings.dropFirst().first ?? vm.primaryTeam
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // 1. Season Leaders
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(vm.strings.seasonLeadersHeader)
                            .font(.system(size: 19, weight: .black, design: .rounded))
                            .foregroundStyle(palette.primaryText)
                        Spacer()
                        Picker("", selection: $vm.leaderMetric) {
                            Text("PIR").tag(0)
                            Text("PPG").tag(1)
                            Text("RPG").tag(2)
                            Text("APG").tag(3)
                        }
                        .labelsHidden()
                        .pickerStyle(.segmented)
                        .fixedSize(horizontal: true, vertical: false)
                    }

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: 12)], spacing: 12) {
                        ForEach(Array(topPlayers.enumerated()), id: \.element.id) { (idx, p) in
                            let club = vm.standings.first { CourtsideAnalytics.canonicalClubId($0.id) == CourtsideAnalytics.canonicalClubId(p.teamId) }
                            let valStr: String = {
                                switch vm.leaderMetric {
                                case 1: return String(format: "%.1f PTS", p.ppg)
                                case 2: return String(format: "%.1f REB", p.rpg)
                                case 3: return String(format: "%.1f AST", p.apg)
                                default: return String(format: "%.1f PIR", p.pir)
                                }
                            }()
                            HStack(spacing: 10) {
                                Text("#\(idx + 1)")
                                    .font(.system(size: 12, weight: .black, design: .rounded))
                                    .foregroundStyle(palette.euroLeagueOrange)
                                    .lineLimit(1)
                                    .fixedSize(horizontal: true, vertical: false)
                                    .frame(minWidth: 28, alignment: .leading)
                                PlayerHeadshotAvatar(
                                    playerName: p.name,
                                    headshotUrl: p.headshotUrl,
                                    clubColorHex: club?.primaryColorHex ?? 0xFFFF6600,
                                    size: 40
                                )
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(p.name)
                                        .font(.system(size: 12.5, weight: .bold))
                                        .foregroundStyle(palette.primaryText)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text("\(club?.code ?? p.teamId) • \(p.position)")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(palette.mutedText)
                                }
                                .layoutPriority(1)
                                Spacer(minLength: 6)
                                Text(valStr)
                                    .font(.system(size: 13, weight: .black, design: .rounded))
                                    .foregroundStyle(palette.neonMadeGreen)
                                    .lineLimit(1)
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                            .padding(11)
                            .liquidGlassCard(cornerRadius: 13, interactive: true)
                            .onTapGesture {
                                vm.selectedPlayerProfile = p
                            }
                        }
                    }
                }

                // 2. Head-to-Head Team Comparison & Playoff Projection Split
                HStack(alignment: .top, spacing: 16) {
                    teamComparisonStudio
                        .frame(maxWidth: .infinity)
                    playoffSeriesCard
                        .frame(width: 360)
                }
            }
            .padding(20)
        }
    }

    private var teamComparisonStudio: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(vm.strings.teamComparisonHeader)
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                Spacer()
                Picker("", selection: $vm.comparisonTeamAId) {
                    ForEach(vm.standings) { t in Text(t.code).tag(t.id) }
                }
                .labelsHidden()
                .frame(width: 85)
                Text("vs").font(.system(size: 11, weight: .bold)).foregroundStyle(palette.mutedText)
                Picker("", selection: $vm.comparisonTeamBId) {
                    ForEach(vm.standings) { t in Text(t.code).tag(t.id) }
                }
                .labelsHidden()
                .frame(width: 85)
            }

            HStack {
                HStack(spacing: 8) {
                    ClubCrestView(team: teamA, size: 30)
                    Text(teamA.name).font(.system(size: 13, weight: .black)).foregroundStyle(palette.primaryText)
                }
                Spacer()
                HStack(spacing: 8) {
                    Text(teamB.name).font(.system(size: 13, weight: .black)).foregroundStyle(palette.primaryText)
                    ClubCrestView(team: teamB, size: 30)
                }
            }

            comparisonBar(label: vm.strings.statPpgLabel, a: teamA.ppg, b: teamB.ppg)
            comparisonBar(label: vm.strings.statOrtgLabel, a: teamA.offensiveRating, b: teamB.offensiveRating)
            comparisonBar(label: vm.strings.statDrtgLabel, a: teamA.defensiveRating, b: teamB.defensiveRating, lowerBetter: true)
            comparisonBar(label: vm.strings.statThreePtPctLabel, a: teamA.threePointPct, b: teamB.threePointPct)
            comparisonBar(label: vm.strings.statTwoPtPctLabel, a: teamA.twoPointPct, b: teamB.twoPointPct)
            comparisonBar(label: vm.strings.statReboundRateLabel, a: teamA.reboundRate, b: teamB.reboundRate)
        }
        .padding(16)
        .liquidGlassCard(cornerRadius: 18)
    }

    private func comparisonBar(label: String, a: Double, b: Double, lowerBetter: Bool = false) -> some View {
        let aWins = lowerBetter ? (a <= b) : (a >= b)
        let sum = max(1.0, a + b)
        let ratioA = CGFloat(a / sum)

        return VStack(spacing: 4) {
            HStack {
                Text(String(format: "%.1f", a))
                    .font(.system(size: 12, weight: .black, design: .monospaced))
                    .foregroundStyle(aWins ? palette.neonMadeGreen : palette.secondaryText)
                Spacer()
                Text(label)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(palette.mutedText)
                Spacer()
                Text(String(format: "%.1f", b))
                    .font(.system(size: 12, weight: .black, design: .monospaced))
                    .foregroundStyle(!aWins ? palette.neonMadeGreen : palette.secondaryText)
            }
            GeometryReader { g in
                HStack(spacing: 3) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(hex: teamA.primaryColorHex))
                        .frame(width: max(12, g.size.width * ratioA - 2))
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(hex: teamB.primaryColorHex))
                }
            }
            .frame(height: 7)
        }
    }

    private var playoffSeriesCard: some View {
        let series = CourtsideAnalytics.buildPlayoffBracket(standings: vm.standings, games: vm.games)
        return VStack(alignment: .leading, spacing: 10) {
            Text(vm.strings.playoffProjectionHeader)
                .font(.system(size: 15, weight: .black, design: .rounded))
                .foregroundStyle(palette.primaryText)

            ForEach(series) { s in
                HStack {
                    Text(s.seriesLabel)
                        .font(.system(size: 10, weight: .black))
                        .foregroundStyle(palette.euroLeagueOrange)
                        .frame(width: 36, alignment: .leading)
                    ClubCrestView(team: s.homeTeam, size: 20)
                    Text("#\(s.highSeedRank) \(s.homeTeam.code)")
                        .font(.system(size: 11, weight: .bold))
                    Spacer()
                    Text("\(s.homeWins) – \(s.awayWins)")
                        .font(.system(size: 11, weight: .black, design: .monospaced))
                        .foregroundStyle(palette.secondaryText)
                    Spacer()
                    Text("#\(s.lowSeedRank) \(s.awayTeam.code)")
                        .font(.system(size: 11, weight: .bold))
                    ClubCrestView(team: s.awayTeam, size: 20)
                }
                .foregroundStyle(palette.primaryText)
                .padding(10)
                .background(palette.pillSurface.opacity(0.65), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            }
        }
        .padding(16)
        .liquidGlassCard(cornerRadius: 18)
    }
}
