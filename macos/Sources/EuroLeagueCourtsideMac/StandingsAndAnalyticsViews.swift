import SwiftUI
import CourtsideCore

// MARK: - TAB 3 (⌘3): OFFICIAL EUROLEAGUE STANDINGS & CLUB DETAIL VIEW

private struct RankedClubRow: Identifiable {
    let rank: Int
    let seedDelta: Int
    let club: EuroLeagueTeam
    var id: String { club.id }
}

struct StandingsMacView: View {
    @ObservedObject var vm: CourtsideViewModel
    @Environment(\.glassPalette) private var palette

    private var simOutcome: CourtsideAnalytics.PlayoffSimulationResult {
        CourtsideAnalytics.simulatePlayoffRace(
            teams: vm.teams,
            games: vm.games,
            simulatedWinners: vm.simulatedWinners
        )
    }

    private var rankedStandings: [RankedClubRow] {
        let outcome = simOutcome
        return outcome.simulatedStandings.enumerated().map { idx, club in
            let delta = outcome.seedDeltas[CourtsideAnalytics.canonicalClubId(club.id)] ?? 0
            return RankedClubRow(rank: idx + 1, seedDelta: delta, club: club)
        }
    }

    var body: some View {
        if let detailTeam = vm.selectedStandingsTeam {
            standingsTeamDetailView(detailTeam)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Text(vm.strings.standingsHeader)
                        .font(.system(size: 19, weight: .black, design: .rounded))
                        .foregroundStyle(palette.primaryText)

                    if !vm.simulatedWinners.isEmpty {
                        Text(vm.strings.simulatedPicksBadge(vm.simulatedWinners.count))
                            .font(.system(size: 10.5, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(palette.euroLeagueOrange, in: Capsule())
                    }

                    Spacer()

                    Text(vm.strings.standingsZonesSubtitle)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.mutedText)
                        .lineLimit(1)

                    Toggle(isOn: $vm.showPlayoffSimulator) {
                        Label(vm.strings.playoffSimulatorHeader, systemImage: "wand.and.stars")
                            .singleLinePill()
                    }
                    .toggleStyle(.button)
                    .controlSize(.small)
                    .tint(palette.euroLeagueOrange)
                    .fixedSize(horizontal: true, vertical: false)
                }

                if vm.showPlayoffSimulator {
                    playoffSimulatorPanel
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
                        HStack(spacing: 3) {
                            Text("\(row.rank)")
                                .font(.system(size: 12, weight: .black, design: .monospaced))
                                .foregroundStyle(zoneColor)
                            if row.seedDelta > 0 {
                                Text("▲\(row.seedDelta)")
                                    .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                    .foregroundStyle(palette.neonMadeGreen)
                            } else if row.seedDelta < 0 {
                                Text("▼\(abs(row.seedDelta))")
                                    .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                    .foregroundStyle(palette.neonMissedRed)
                            }
                        }
                    }
                    .width(50)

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

    private var playoffSimulatorPanel: some View {
        let upcomingRounds = Array(Set(vm.games.filter { $0.status != .final_ }.map(\.round))).sorted()
        let activeSimRound = upcomingRounds.contains(vm.simulatorRound) ? vm.simulatorRound : (upcomingRounds.first ?? vm.activeRound)
        let roundGames = vm.games.filter { $0.round == activeSimRound && $0.status != .final_ }
        let outcome = simOutcome

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("🔮 \(vm.strings.playoffSimulatorHeader)")
                        .font(.system(size: 13.5, weight: .black, design: .rounded))
                        .foregroundStyle(palette.primaryText)
                    Text(vm.strings.playoffSimulatorSubtitle)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(palette.secondaryText)
                }
                Spacer()

                if !upcomingRounds.isEmpty {
                    Picker("", selection: Binding(
                        get: { activeSimRound },
                        set: { vm.simulatorRound = $0 }
                    )) {
                        ForEach(upcomingRounds, id: \.self) { rnd in
                            Text("\(vm.strings.roundPrefix) \(rnd)").tag(rnd)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 125)
                }

                Button {
                    vm.autoPickHigherSeedsInSimulator()
                } label: {
                    Label(vm.strings.autoFillFavoritesSimulatorButton, systemImage: "sparkles")
                        .singleLinePill()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .fixedSize(horizontal: true, vertical: false)

                if !vm.simulatedWinners.isEmpty {
                    Button {
                        vm.resetPlayoffSimulator()
                    } label: {
                        Label(vm.strings.resetSimulatorButton, systemImage: "arrow.counterclockwise")
                            .singleLinePill()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .tint(palette.neonMissedRed)
                    .fixedSize(horizontal: true, vertical: false)
                }
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 225), spacing: 8)], spacing: 8) {
                ForEach(roundGames) { g in
                    let picked = vm.simulatedWinners[g.id]
                    let homePicked = picked == g.homeTeam.id
                    let awayPicked = picked == g.awayTeam.id
                    HStack(spacing: 6) {
                        Button {
                            vm.toggleSimulatedWinner(game: g, winnerId: g.homeTeam.id)
                        } label: {
                            HStack(spacing: 5) {
                                ClubCrestView(team: g.homeTeam, size: 18)
                                Text(g.homeTeam.code)
                                    .font(.system(size: 11, weight: .black, design: .rounded))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(homePicked ? palette.euroLeagueOrange : palette.pillSurface, in: RoundedRectangle(cornerRadius: 8))
                            .foregroundStyle(homePicked ? .white : palette.primaryText)
                        }
                        .buttonStyle(.plain)

                        Text("vs")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(palette.mutedText)

                        Button {
                            vm.toggleSimulatedWinner(game: g, winnerId: g.awayTeam.id)
                        } label: {
                            HStack(spacing: 5) {
                                Text(g.awayTeam.code)
                                    .font(.system(size: 11, weight: .black, design: .rounded))
                                ClubCrestView(team: g.awayTeam, size: 18)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(awayPicked ? palette.euroLeagueOrange : palette.pillSurface, in: RoundedRectangle(cornerRadius: 8))
                            .foregroundStyle(awayPicked ? .white : palette.primaryText)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(6)
                    .background(palette.pillSurface.opacity(0.45), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }

            HStack(spacing: 8) {
                ForEach(outcome.quarterfinals) { qf in
                    HStack(spacing: 5) {
                        Text(qf.seriesLabel)
                            .font(.system(size: 9.5, weight: .black))
                            .foregroundStyle(palette.neonMadeGreen)
                        Text("#\(qf.highSeedRank) \(qf.homeTeam.code) vs #\(qf.lowSeedRank) \(qf.awayTeam.code)")
                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.primaryText)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(palette.pillSurface, in: Capsule())
                }
                ForEach(outcome.playInMatchups) { pi in
                    HStack(spacing: 5) {
                        Text(pi.seriesLabel)
                            .font(.system(size: 9.5, weight: .black))
                            .foregroundStyle(palette.euroLeagueOrange)
                        Text("#\(pi.highSeedRank) \(pi.homeTeam.code) vs #\(pi.lowSeedRank) \(pi.awayTeam.code)")
                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.primaryText)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(palette.pillSurface, in: Capsule())
                }
                Spacer(minLength: 0)
            }
        }
        .padding(14)
        .liquidGlassCard(cornerRadius: 16, isSelected: !vm.simulatedWinners.isEmpty, accentGlow: palette.euroLeagueOrange)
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

                // 2. Player-vs-Player Head-to-Head Scouting Studio (Radar + Splits + 5-Game Form)
                playerComparisonStudio

                // 3. Head-to-Head Team Comparison & Playoff Projection Split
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

    private var playerA: PlayerProfile {
        let sorted = vm.players.sorted { $0.pir > $1.pir }
        return vm.players.first { $0.id == vm.comparisonPlayerAId }
            ?? sorted.first
            ?? PlayerProfile(id: "p1", teamId: "OLY", number: 14, name: "Sasha Vezenkov", position: "F", nationality: "BGR", heightCm: 206, ppg: 20.4, rpg: 6.8, apg: 2.1, pir: 23.9)
    }

    private var playerB: PlayerProfile {
        let sorted = vm.players.sorted { $0.pir > $1.pir }
        return vm.players.first { $0.id == vm.comparisonPlayerBId }
            ?? sorted.dropFirst().first
            ?? playerA
    }

    private var playerComparisonStudio: some View {
        let sortedPlayers = vm.players.sorted { $0.pir > $1.pir }
        let pA = playerA
        let pB = playerB
        let profA = CourtsideAnalytics.computePlayerRadarProfile(player: pA, games: vm.games)
        let profB = CourtsideAnalytics.computePlayerRadarProfile(player: pB, games: vm.games)
        let clubA = vm.standings.first { CourtsideAnalytics.canonicalClubId($0.id) == CourtsideAnalytics.canonicalClubId(pA.teamId) }
        let clubB = vm.standings.first { CourtsideAnalytics.canonicalClubId($0.id) == CourtsideAnalytics.canonicalClubId(pB.teamId) }

        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Text(vm.strings.playerComparisonHeader)
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundStyle(palette.primaryText)

                Spacer()

                Picker("", selection: $vm.comparisonPlayerAId) {
                    ForEach(sortedPlayers) { p in
                        Text("\(p.name) (\(p.teamId))").tag(p.id)
                    }
                }
                .labelsHidden()
                .frame(width: 205)

                Text("vs")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.mutedText)

                Picker("", selection: $vm.comparisonPlayerBId) {
                    ForEach(sortedPlayers) { p in
                        Text("\(p.name) (\(p.teamId))").tag(p.id)
                    }
                }
                .labelsHidden()
                .frame(width: 205)
            }

            HStack(alignment: .center, spacing: 20) {
                // Left: 5-Axis Player Scouting Radar Canvas
                VStack(spacing: 6) {
                    playerRadarCanvas(axesA: profA.axes, axesB: profB.axes)
                        .frame(width: 215, height: 215)

                    HStack(spacing: 12) {
                        HStack(spacing: 5) {
                            Circle().fill(palette.euroLeagueOrange).frame(width: 8, height: 8)
                            Text(pA.name)
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(palette.primaryText)
                        }
                        HStack(spacing: 5) {
                            Circle().fill(palette.neonMadeGreen).frame(width: 8, height: 8)
                            Text(pB.name)
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(palette.primaryText)
                        }
                    }
                }

                // Right: Head-to-Head Bio, Stat Bars & 5-Game Form
                VStack(spacing: 10) {
                    HStack {
                        HStack(spacing: 9) {
                            PlayerHeadshotAvatar(playerName: pA.name, headshotUrl: pA.headshotUrl, clubColorHex: clubA?.primaryColorHex ?? 0xFFFF6600, size: 42)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(pA.name)
                                    .font(.system(size: 13.5, weight: .black))
                                    .foregroundStyle(palette.euroLeagueOrange)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text("\(clubA?.code ?? pA.teamId) • #\(pA.number) • \(pA.position) • \(pA.heightCm) cm")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(palette.mutedText)
                            }
                        }
                        Spacer()
                        HStack(spacing: 9) {
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(pB.name)
                                    .font(.system(size: 13.5, weight: .black))
                                    .foregroundStyle(palette.neonMadeGreen)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text("\(clubB?.code ?? pB.teamId) • #\(pB.number) • \(pB.position) • \(pB.heightCm) cm")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(palette.mutedText)
                            }
                            PlayerHeadshotAvatar(playerName: pB.name, headshotUrl: pB.headshotUrl, clubColorHex: clubB?.primaryColorHex ?? 0xFF00C853, size: 42)
                        }
                    }

                    playerStatBar(label: "PIR", a: pA.pir, b: pB.pir)
                    playerStatBar(label: "PPG", a: pA.ppg, b: pB.ppg)
                    playerStatBar(label: "RPG", a: pA.rpg, b: pB.rpg)
                    playerStatBar(label: "APG", a: pA.apg, b: pB.apg)
                    playerStatBar(label: "3P%", a: profA.threePtPct, b: profB.threePtPct, suffix: "%")
                    playerStatBar(label: "2P%", a: profA.twoPtPct, b: profB.twoPtPct, suffix: "%")

                    HStack {
                        HStack(spacing: 4) {
                            ForEach(Array(profA.recentPirForm.enumerated()), id: \.offset) { _, val in
                                Text("\(val)")
                                    .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                    .foregroundStyle(palette.euroLeagueOrange)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(palette.pillSurface, in: Capsule())
                            }
                        }
                        Spacer()
                        Text(vm.strings.recentPirFormLabel)
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(palette.mutedText)
                        Spacer()
                        HStack(spacing: 4) {
                            ForEach(Array(profB.recentPirForm.enumerated()), id: \.offset) { _, val in
                                Text("\(val)")
                                    .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                    .foregroundStyle(palette.neonMadeGreen)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(palette.pillSurface, in: Capsule())
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(16)
        .liquidGlassCard(cornerRadius: 18)
    }

    private func playerRadarCanvas(axesA: [Double], axesB: [Double]) -> some View {
        let labels = ["PPG", "PIR", "APG", "RPG", "3P%"]
        return Canvas { ctx, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) * 0.36
            let count = 5

            func point(index: Int, fraction: Double) -> CGPoint {
                let angle = -Double.pi / 2.0 + (2.0 * Double.pi * Double(index)) / Double(count)
                return CGPoint(
                    x: center.x + CGFloat(cos(angle) * Double(radius) * fraction),
                    y: center.y + CGFloat(sin(angle) * Double(radius) * fraction)
                )
            }

            // Concentric pentagon grid rings
            for ring in [0.33, 0.66, 1.0] {
                var ringPath = Path()
                for i in 0..<count {
                    let pt = point(index: i, fraction: ring)
                    if i == 0 { ringPath.move(to: pt) } else { ringPath.addLine(to: pt) }
                }
                ringPath.closeSubpath()
                ctx.stroke(ringPath, with: .color(palette.mutedText.opacity(0.26)), lineWidth: 1)
            }

            // Axis spokes + labels
            for i in 0..<count {
                var spoke = Path()
                spoke.move(to: center)
                spoke.addLine(to: point(index: i, fraction: 1.0))
                ctx.stroke(spoke, with: .color(palette.mutedText.opacity(0.22)), lineWidth: 1)

                let labelPt = point(index: i, fraction: 1.24)
                ctx.draw(
                    Text(labels[i]).font(.system(size: 9.5, weight: .black, design: .rounded)).foregroundStyle(palette.secondaryText),
                    at: labelPt
                )
            }

            func polygon(values: [Double]) -> Path {
                var p = Path()
                for i in 0..<min(count, values.count) {
                    let pt = point(index: i, fraction: values[i])
                    if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                }
                p.closeSubpath()
                return p
            }

            let polyA = polygon(values: axesA)
            ctx.fill(polyA, with: .color(palette.euroLeagueOrange.opacity(0.24)))
            ctx.stroke(polyA, with: .color(palette.euroLeagueOrange), lineWidth: 2.2)

            let polyB = polygon(values: axesB)
            ctx.fill(polyB, with: .color(palette.neonMadeGreen.opacity(0.22)))
            ctx.stroke(polyB, with: .color(palette.neonMadeGreen), lineWidth: 2.2)
        }
    }

    private func playerStatBar(label: String, a: Double, b: Double, suffix: String = "") -> some View {
        let aWins = a >= b
        let sum = max(0.1, a + b)
        let ratioA = CGFloat(a / sum)

        return VStack(spacing: 3) {
            HStack {
                Text(String(format: "%.1f%@", a, suffix))
                    .font(.system(size: 11.5, weight: .black, design: .monospaced))
                    .foregroundStyle(aWins ? palette.euroLeagueOrange : palette.secondaryText)
                Spacer()
                Text(label)
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(palette.mutedText)
                Spacer()
                Text(String(format: "%.1f%@", b, suffix))
                    .font(.system(size: 11.5, weight: .black, design: .monospaced))
                    .foregroundStyle(!aWins ? palette.neonMadeGreen : palette.secondaryText)
            }
            GeometryReader { g in
                HStack(spacing: 3) {
                    RoundedRectangle(cornerRadius: 3.5)
                        .fill(palette.euroLeagueOrange)
                        .frame(width: max(10, g.size.width * ratioA - 2))
                    RoundedRectangle(cornerRadius: 3.5)
                        .fill(palette.neonMadeGreen)
                }
            }
            .frame(height: 6)
        }
    }

    private var playoffSeriesCard: some View {
        let sim = CourtsideAnalytics.simulatePlayoffRace(teams: vm.teams, games: vm.games, simulatedWinners: vm.simulatedWinners)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(vm.strings.playoffProjectionHeader)
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                Spacer()
                Button {
                    vm.selectedStandingsTeam = nil
                    vm.showPlayoffSimulator = true
                    vm.selectedTab = .standings
                } label: {
                    Image(systemName: "wand.and.stars")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .tint(palette.euroLeagueOrange)
                .help(vm.strings.playoffSimulatorHeader)
            }

            ForEach(sim.quarterfinals) { s in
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

            if !sim.playInMatchups.isEmpty {
                Text(vm.strings.playInShowdownHeader)
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .foregroundStyle(palette.mutedText)
                    .padding(.top, 2)

                ForEach(sim.playInMatchups) { s in
                    HStack {
                        Text(s.seriesLabel)
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(palette.neonMadeGreen)
                            .frame(width: 36, alignment: .leading)
                        ClubCrestView(team: s.homeTeam, size: 18)
                        Text("#\(s.highSeedRank) \(s.homeTeam.code)")
                            .font(.system(size: 11, weight: .bold))
                        Spacer()
                        Text("vs")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(palette.mutedText)
                        Spacer()
                        Text("#\(s.lowSeedRank) \(s.awayTeam.code)")
                            .font(.system(size: 11, weight: .bold))
                        ClubCrestView(team: s.awayTeam, size: 18)
                    }
                    .foregroundStyle(palette.primaryText)
                    .padding(8)
                    .background(palette.pillSurface.opacity(0.45), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
        }
        .padding(16)
        .liquidGlassCard(cornerRadius: 18)
    }
}
