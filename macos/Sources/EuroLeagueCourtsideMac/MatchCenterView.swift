import SwiftUI
import CourtsideCore

struct MatchCenterView: View {
    @ObservedObject var vm: CourtsideViewModel
    @Environment(\.glassPalette) private var palette

    private var filteredRoundGames: [EuroLeagueGame] {
        let favCanon = Set(vm.favoriteTeamIds.union([vm.primaryTeamId]).map { CourtsideAnalytics.canonicalClubId($0) })
        let q = vm.matchSearchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return vm.games.filter { g in
            if vm.matchFilterMode == 2 {
                if g.status != .live { return false }
            } else if g.round != vm.selectedRound {
                return false
            }
            if vm.matchFilterMode == 1 {
                let inv = favCanon.contains(CourtsideAnalytics.canonicalClubId(g.homeTeam.id)) ||
                    favCanon.contains(CourtsideAnalytics.canonicalClubId(g.awayTeam.id))
                if !inv { return false }
            }
            if !q.isEmpty {
                let hay = "\(g.homeTeam.name) \(g.homeTeam.code) \(g.awayTeam.name) \(g.awayTeam.code) \(g.venueName)".lowercased()
                if !hay.contains(q) { return false }
            }
            return true
        }
        .sorted { lhs, rhs in
            let lPri = lhs.status == .live ? 0 : 1
            let rPri = rhs.status == .live ? 0 : 1
            if lPri != rPri { return lPri < rPri }
            if lhs.tipOffEpochMillis != rhs.tipOffEpochMillis {
                return lhs.tipOffEpochMillis < rhs.tipOffEpochMillis
            }
            return lhs.gameCode < rhs.gameCode
        }
    }

    private var selectedGame: EuroLeagueGame? {
        if let id = vm.selectedGameId, let match = vm.games.first(where: { $0.id == id }) {
            return match
        }
        return filteredRoundGames.first ?? vm.games.first(where: { $0.round == vm.selectedRound })
    }

    var body: some View {
        VStack(spacing: 12) {
            // Native macOS Matchday Control Bar (ControlGroup + Segmented Picker; Search lives in native Toolbar)
            HStack(spacing: 14) {
                roundSelectorControls
                filterSegmentedPicker
                Spacer(minLength: 8)
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)

            // Master-Detail Split View
            HStack(alignment: .top, spacing: 16) {
                // Left: Matchday Scoreboard Column
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(filteredRoundGames) { game in
                            matchScoreCard(game)
                        }
                    }
                    .padding(.vertical, 2)
                }
                .frame(width: 330)

                // Right: Full Gamecast Inspector (Reminders Strip + Court/Momentum/PBP + Boxscores)
                if let game = selectedGame {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            gamecastHeaderCard(game)
                            perGameRemindersQuickStrip(game)
                            courtMomentumPlayByPlayCard(game)
                            boxscoreCard(game)
                        }
                        .padding(.bottom, 18)
                    }
                    .frame(maxWidth: .infinity)
                    .task(id: game.id) {
                        await vm.refreshSelectedGameFullGamecast(game)
                    }
                } else {
                    Spacer()
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 12)
        }
        .searchable(text: $vm.matchSearchQuery, placement: .toolbar, prompt: vm.strings.searchPlaceholder)
    }

    private var roundSelectorControls: some View {
        HStack(spacing: 6) {
            Button {
                vm.selectedRound = max(1, vm.selectedRound - 1)
                vm.ensureSelectedGameInRound()
            } label: {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(.bordered)
            .controlSize(.regular)

            Picker("", selection: $vm.selectedRound) {
                ForEach(1...38, id: \.self) { rnd in
                    Text("\(vm.strings.roundPrefix) \(rnd)").tag(rnd)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .frame(minWidth: 145, idealWidth: 160, maxWidth: 180)
            .fixedSize(horizontal: true, vertical: false)
            .onChange(of: vm.selectedRound) { _, _ in
                vm.ensureSelectedGameInRound()
            }

            Button {
                vm.selectedRound = min(38, vm.selectedRound + 1)
                vm.ensureSelectedGameInRound()
            } label: {
                Image(systemName: "chevron.right")
            }
            .buttonStyle(.bordered)
            .controlSize(.regular)
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private var filterSegmentedPicker: some View {
        Picker("", selection: $vm.matchFilterMode) {
            Text(vm.strings.filterAllGames).tag(0)
            Text(vm.strings.filterFavorites).tag(1)
            Text(vm.strings.filterLiveOnly).tag(2)
        }
        .labelsHidden()
        .pickerStyle(.segmented)
        .fixedSize(horizontal: true, vertical: false)
    }

    private func matchScoreCard(_ game: EuroLeagueGame) -> some View {
        let isSelected = selectedGame?.id == game.id
        let activeReminders = vm.perGameReminders[game.id] ?? []
        let formattedTipOff = CourtsideLiveEngine.formatTipOffDateTime(
            game.tipOffEpochMillis,
            language: vm.language,
            includeTime: game.status != .final_
        )

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                if game.isCloseGameFourthQuarter {
                    Text(vm.strings.crunchTimeBadge)
                        .font(.system(size: 9, weight: .black))
                        .singleLinePill()
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(palette.neonMissedRed, in: Capsule())
                } else {
                    let statusBadge: String = {
                        switch game.status {
                        case .live: return "🔴 Q\(game.currentQuarter) \(game.remainingClock)"
                        case .final_: return game.quarters.otHome != nil ? "\(vm.strings.statusFinal) (OT)" : vm.strings.statusFinal
                        case .upcoming: return vm.strings.statusUpcoming
                        }
                    }()
                    Text(statusBadge)
                        .font(.system(size: 9.5, weight: .black))
                        .singleLinePill()
                        .foregroundStyle(
                            game.status == .live ? .white : (game.status == .final_ ? palette.neonMadeGreen : palette.secondaryText)
                        )
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2.5)
                        .background(
                            game.status == .live
                                ? palette.neonMissedRed
                                : (game.status == .final_ ? palette.neonMadeGreen.opacity(0.14) : palette.pillSurface),
                            in: Capsule()
                        )
                }

                if game.status != .live && game.tipOffEpochMillis > 0 {
                    HStack(spacing: 3) {
                        if game.status == .upcoming {
                            Image(systemName: "calendar")
                                .font(.system(size: 9, weight: .bold))
                        }
                        Text(formattedTipOff)
                            .font(.system(size: 10.5, weight: game.status == .upcoming ? .bold : .semibold, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .foregroundStyle(game.status == .upcoming ? palette.euroLeagueOrange : palette.mutedText)
                }

                Spacer(minLength: 4)

                Button {
                    vm.reminderSheetGame = game
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: activeReminders.isEmpty ? "bell" : "bell.badge.fill")
                        if !activeReminders.isEmpty {
                            Text("\(activeReminders.count)")
                        }
                    }
                    .singleLinePill()
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
                .tint(activeReminders.isEmpty ? nil : palette.euroLeagueOrange)
                .fixedSize(horizontal: true, vertical: false)
            }

            HStack {
                ClubCrestView(team: game.homeTeam, size: 24)
                Text(game.homeTeam.name)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)
                Spacer()
                Text(game.status == .upcoming ? "–" : "\(game.homeScore)")
                    .font(.system(size: 14, weight: .black, design: .rounded))
                    .foregroundStyle(game.status == .upcoming ? palette.mutedText : palette.primaryText)
            }

            HStack {
                ClubCrestView(team: game.awayTeam, size: 24)
                Text(game.awayTeam.name)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)
                Spacer()
                Text(game.status == .upcoming ? "–" : "\(game.awayScore)")
                    .font(.system(size: 14, weight: .black, design: .rounded))
                    .foregroundStyle(game.status == .upcoming ? palette.mutedText : palette.primaryText)
            }
        }
        .padding(12)
        .liquidGlassCard(
            cornerRadius: 15,
            isSelected: isSelected,
            accentGlow: game.status == .live ? palette.neonMissedRed : palette.euroLeagueOrange,
            interactive: true
        )
        .onTapGesture {
            vm.selectedGameId = game.id
            vm.inspectedShot = nil
        }
        .contextMenu {
            if !isSelected {
                Button {
                    vm.selectAndRefreshGameInMatchCenter(game, showFeedbackToast: true)
                } label: {
                    Label(vm.strings.viewMatchDetailsAction, systemImage: "sportscourt")
                }
            }

            Button {
                vm.selectAndRefreshGameInMatchCenter(game, showFeedbackToast: true)
            } label: {
                Label(vm.strings.refreshMatchLiveAction, systemImage: "arrow.triangle.2.circlepath")
            }

            Button {
                vm.toggleScorebug(for: game)
            } label: {
                Label(vm.strings.popOutScorebugButton, systemImage: "pip.enter")
            }

            Divider()

            Button {
                vm.selectAndRefreshGameInMatchCenter(game, courtTab: 0)
            } label: {
                Label(vm.strings.cleanShotChartLabel, systemImage: "scope")
            }

            Button {
                vm.selectAndRefreshGameInMatchCenter(game, courtTab: 1)
            } label: {
                Label(vm.strings.cleanMomentumLabel, systemImage: "chart.xyaxis.line")
            }

            Button {
                vm.selectAndRefreshGameInMatchCenter(game, courtTab: 2)
            } label: {
                Label(vm.strings.cleanPlayByPlayLabel, systemImage: "list.bullet.bolt")
            }

            Divider()

            Button {
                vm.exportSingleGameToAppleCalendar(game)
            } label: {
                Label(vm.strings.exportAppleCalendarButton, systemImage: "calendar.badge.plus")
            }

            Button {
                vm.reminderSheetGame = game
            } label: {
                Label(vm.strings.cleanGameRemindersLabel, systemImage: "bell.badge")
            }

            Divider()

            Button {
                vm.selectPrimaryTeam(game.homeTeam.id)
            } label: {
                Label("\(vm.strings.cleanSetAsMyTeamLabel) (\(game.homeTeam.code))", systemImage: "star")
            }

            Button {
                vm.selectPrimaryTeam(game.awayTeam.id)
            } label: {
                Label("\(vm.strings.cleanSetAsMyTeamLabel) (\(game.awayTeam.code))", systemImage: "star")
            }
        }
    }

    private func gamecastHeaderCard(_ game: EuroLeagueGame) -> some View {
        let q = game.quarters
        let formattedFullDate = CourtsideLiveEngine.formatTipOffDateTime(
            game.tipOffEpochMillis,
            language: vm.language,
            includeTime: true
        )
        return VStack(spacing: 12) {
            HStack(spacing: 12) {
                HStack(spacing: 10) {
                    ClubCrestView(team: game.homeTeam, size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(game.homeTeam.name)
                            .font(.system(size: 14.5, weight: .black, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .foregroundStyle(palette.primaryText)
                        Text("\(game.homeTeam.wins)W–\(game.homeTeam.losses)L")
                            .font(.system(size: 11, weight: .semibold))
                            .singleLinePill()
                            .foregroundStyle(palette.mutedText)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 4) {
                    Text(game.status == .upcoming ? "VS" : "\(game.homeScore) : \(game.awayScore)")
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .singleLinePill()
                        .foregroundStyle(palette.primaryText)

                    if game.status == .upcoming && game.tipOffEpochMillis > 0 {
                        HStack(spacing: 4) {
                            Image(systemName: "calendar.badge.clock")
                                .font(.system(size: 10, weight: .bold))
                            Text(formattedFullDate)
                                .font(.system(size: 11, weight: .black, design: .rounded))
                                .singleLinePill()
                        }
                        .foregroundStyle(palette.euroLeagueOrange)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(palette.euroLeagueOrange.opacity(0.14), in: Capsule())
                    } else if game.status == .live {
                        Text("🔴 Q\(game.currentQuarter) • \(game.remainingClock)")
                            .font(.system(size: 11, weight: .bold))
                            .singleLinePill()
                            .foregroundStyle(palette.neonMissedRed)
                    } else if game.tipOffEpochMillis > 0 {
                        Text(CourtsideLiveEngine.formatTipOffDateTime(game.tipOffEpochMillis, language: vm.language, includeTime: false))
                            .font(.system(size: 11, weight: .bold))
                            .singleLinePill()
                            .foregroundStyle(palette.secondaryText)
                    }
                }
                .fixedSize(horizontal: true, vertical: false)

                HStack(spacing: 10) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(game.awayTeam.name)
                            .font(.system(size: 14.5, weight: .black, design: .rounded))
                            .multilineTextAlignment(.trailing)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .foregroundStyle(palette.primaryText)
                        Text("\(game.awayTeam.wins)W–\(game.awayTeam.losses)L")
                            .font(.system(size: 11, weight: .semibold))
                            .singleLinePill()
                            .foregroundStyle(palette.mutedText)
                    }
                    ClubCrestView(team: game.awayTeam, size: 44)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }

            if game.status != .upcoming {
                HStack(spacing: 14) {
                    Text("\(vm.strings.roundPrefix) \(game.round) • \(game.venueName)")
                        .font(.system(size: 11, weight: .semibold))
                        .lineLimit(1)
                        .foregroundStyle(palette.mutedText)
                    Spacer(minLength: 8)
                    Text("Q1 \(q.q1Home):\(q.q1Away)")
                    Text("Q2 \(q.q2Home):\(q.q2Away)")
                    Text("Q3 \(q.q3Home):\(q.q3Away)")
                    Text("Q4 \(q.q4Home):\(q.q4Away)")
                    if let otH = q.otHome, let otA = q.otAway {
                        Text("OT \(otH):\(otA)")
                            .foregroundStyle(palette.euroLeagueOrange)
                    }
                    Button {
                        vm.toggleScorebug(for: game)
                    } label: {
                        Label(vm.strings.popOutScorebugButton, systemImage: "pip.enter")
                            .singleLinePill()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .tint(palette.euroLeagueOrange)
                    .fixedSize(horizontal: true, vertical: false)
                }
                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                .foregroundStyle(palette.secondaryText)
            } else {
                HStack(spacing: 10) {
                    Text("\(vm.strings.roundPrefix) \(game.round) • \(game.venueName)")
                        .font(.system(size: 11, weight: .semibold))
                        .lineLimit(1)
                        .foregroundStyle(palette.secondaryText)
                    Spacer(minLength: 8)
                    Button {
                        vm.toggleScorebug(for: game)
                    } label: {
                        Label(vm.strings.popOutScorebugButton, systemImage: "pip.enter")
                            .singleLinePill()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .fixedSize(horizontal: true, vertical: false)
                    Button {
                        vm.exportSingleGameToAppleCalendar(game)
                    } label: {
                        Label(vm.strings.exportAppleCalendarButton, systemImage: "calendar.badge.plus")
                            .singleLinePill()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .fixedSize(horizontal: true, vertical: false)
                }
            }
        }
        .padding(16)
        .liquidGlassCard(cornerRadius: 18, isSelected: true, accentGlow: Color(hex: game.homeTeam.primaryColorHex))
    }

    private func perGameRemindersQuickStrip(_ game: EuroLeagueGame) -> some View {
        let active = vm.perGameReminders[game.id] ?? []
        let allSelected = active.count == GameReminderType.allCases.count

        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                remindersLabelButton(game: game, active: active)
                remindersBadgesRow(game: game, active: active)
                Spacer(minLength: 6)
                remindersToggleAllButton(game: game, allSelected: allSelected)
            }

            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 8) {
                    remindersLabelButton(game: game, active: active)
                    Spacer(minLength: 6)
                    remindersToggleAllButton(game: game, allSelected: allSelected)
                }
                remindersBadgesRow(game: game, active: active)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .liquidGlassCard(cornerRadius: 14)
    }

    private func remindersLabelButton(game: EuroLeagueGame, active: Set<GameReminderType>) -> some View {
        Button {
            vm.reminderSheetGame = game
        } label: {
            Label(
                vm.strings.gameRemindersTitle.replacingOccurrences(of: "🔔 ", with: ""),
                systemImage: active.isEmpty ? "bell" : "bell.badge.fill"
            )
            .font(.system(size: 11.5, weight: .bold))
            .singleLinePill()
        }
        .buttonStyle(.borderless)
        .tint(active.isEmpty ? palette.secondaryText : palette.euroLeagueOrange)
        .fixedSize(horizontal: true, vertical: false)
    }

    private func remindersBadgesRow(game: EuroLeagueGame, active: Set<GameReminderType>) -> some View {
        HStack(spacing: 6) {
            ForEach(GameReminderType.allCases) { type in
                let isOn = active.contains(type)
                Toggle(isOn: Binding(
                    get: { isOn },
                    set: { _ in vm.toggleSingleReminder(for: game, type: type) }
                )) {
                    Text(type.shortBadge)
                        .singleLinePill()
                }
                .toggleStyle(.button)
                .controlSize(.small)
                .tint(type == .crunchTime ? palette.neonMissedRed : palette.euroLeagueOrange)
                .fixedSize(horizontal: true, vertical: false)
            }
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private func remindersToggleAllButton(game: EuroLeagueGame, allSelected: Bool) -> some View {
        Button {
            vm.updateReminders(
                for: game,
                reminders: allSelected ? [] : Set(GameReminderType.allCases)
            )
        } label: {
            Text(allSelected ? vm.strings.clearRemindersLabel : vm.strings.enableAllRemindersLabel)
                .singleLinePill()
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .fixedSize(horizontal: true, vertical: false)
    }

    private func courtMomentumPlayByPlayCard(_ game: EuroLeagueGame) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    courtPrimarySegmentedPicker
                    Spacer(minLength: 8)
                    courtQuarterAndClutchControls
                }

                VStack(alignment: .leading, spacing: 8) {
                    courtPrimarySegmentedPicker
                    if vm.activeCourtTab != 1 {
                        courtQuarterAndClutchControls
                    }
                }
            }

            if vm.activeCourtTab == 0 {
                fibaShotChartCanvas(game)
            } else if vm.activeCourtTab == 1 {
                leadMomentumCanvas(game)
            } else {
                playByPlayListView(game)
            }
        }
        .padding(16)
        .liquidGlassCard(cornerRadius: 18)
    }

    private var courtPrimarySegmentedPicker: some View {
        Picker("", selection: $vm.activeCourtTab) {
            Text(vm.strings.shotChartTab).tag(0)
            Text(vm.strings.momentumTab).tag(1)
            Text(vm.strings.playByPlayTab).tag(2)
        }
        .labelsHidden()
        .pickerStyle(.segmented)
        .fixedSize(horizontal: true, vertical: false)
    }

    private var courtQuarterAndClutchControls: some View {
        HStack(spacing: 8) {
            if vm.activeCourtTab != 1 {
                Picker("", selection: $vm.selectedQuarterFilter) {
                    Text(vm.strings.allQuartersFilterLabel).tag(0)
                    Text("Q1").tag(1)
                    Text("Q2").tag(2)
                    Text("Q3").tag(3)
                    Text("Q4").tag(4)
                    Text("OT").tag(5)
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .controlSize(.small)
                .fixedSize(horizontal: true, vertical: false)
            }

            if vm.activeCourtTab == 2 {
                Toggle(isOn: $vm.clutchOnlyPbp) {
                    Text(vm.strings.clutchFilterLabel)
                        .singleLinePill()
                }
                .toggleStyle(.button)
                .controlSize(.small)
                .tint(palette.neonMissedRed)
                .fixedSize(horizontal: true, vertical: false)
            }
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private func fibaShotChartCanvas(_ game: EuroLeagueGame) -> some View {
        let visibleShots = game.shots.filter { vm.selectedQuarterFilter == 0 || $0.quarter == vm.selectedQuarterFilter }
        let madeCount = visibleShots.filter(\.isMade).count

        return VStack(alignment: .leading, spacing: 8) {
            GeometryReader { geo in
                ZStack {
                    Canvas { ctx, size in
                        let lineColor = palette.mode.isLight ? Color.slateLineLight : Color.white.opacity(0.24)
                        let stroke = StrokeStyle(lineWidth: 1.5)

                        // Outer court boundary
                        let border = Path(CGRect(x: 8, y: 8, width: size.width - 16, height: size.height - 16))
                        ctx.stroke(border, with: .color(lineColor), style: stroke)

                        // Paint / Key
                        let keyW = size.width * 0.32
                        let keyH = size.height * 0.42
                        let keyRect = CGRect(x: (size.width - keyW) / 2, y: 8, width: keyW, height: keyH)
                        ctx.stroke(Path(keyRect), with: .color(lineColor), style: stroke)

                        // Free-throw circle
                        let ftRadius = keyW * 0.36
                        let ftCircle = Path(ellipseIn: CGRect(
                            x: size.width / 2 - ftRadius,
                            y: 8 + keyH - ftRadius,
                            width: ftRadius * 2,
                            height: ftRadius * 2
                        ))
                        ctx.stroke(ftCircle, with: .color(lineColor), style: stroke)

                        // Hoop
                        let hoopCenter = CGPoint(x: size.width / 2, y: 28)
                        let hoop = Path(ellipseIn: CGRect(x: hoopCenter.x - 7, y: hoopCenter.y - 7, width: 14, height: 14))
                        ctx.stroke(hoop, with: .color(palette.euroLeagueOrange), style: StrokeStyle(lineWidth: 2.2))

                        // FIBA 3-Point Arc
                        var arc = Path()
                        let arcR = min(size.width * 0.42, size.height * 0.68)
                        arc.addArc(center: hoopCenter, radius: arcR, startAngle: .degrees(12), endAngle: .degrees(168), clockwise: false)
                        ctx.stroke(arc, with: .color(lineColor), style: stroke)

                        // Plot Shots
                        for shot in visibleShots {
                            let pt = CGPoint(
                                x: 14 + CGFloat(shot.courtX) * (size.width - 28),
                                y: 18 + CGFloat(shot.courtY) * (size.height - 32)
                            )
                            let r: CGFloat = shot.isThreePointer ? 6.2 : 5.2
                            let dot = Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
                            if shot.isMade {
                                ctx.fill(dot, with: .color(palette.neonMadeGreen.opacity(0.88)))
                            } else {
                                ctx.stroke(dot, with: .color(palette.neonMissedRed.opacity(0.85)), style: StrokeStyle(lineWidth: 2))
                            }
                        }
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { loc in
                    let nearest = visibleShots.min(by: { a, b in
                        let ax = 14 + CGFloat(a.courtX) * (geo.size.width - 28)
                        let ay = 18 + CGFloat(a.courtY) * (geo.size.height - 32)
                        let bx = 14 + CGFloat(b.courtX) * (geo.size.width - 28)
                        let by = 18 + CGFloat(b.courtY) * (geo.size.height - 32)
                        return hypot(ax - loc.x, ay - loc.y) < hypot(bx - loc.x, by - loc.y)
                    })
                    vm.inspectedShot = nearest
                }
            }
            .frame(height: 245)
            .background(palette.pillSurface.opacity(0.55), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            HStack {
                Label("\(madeCount)/\(visibleShots.count) FG", systemImage: "target")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.neonMadeGreen)

                if let s = vm.inspectedShot {
                    Text("• \(s.playerName) (\(s.isThreePointer ? "3PT" : "2PT") \(s.isMade ? "MADE" : "MISS") • Q\(s.quarter))")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.primaryText)
                } else {
                    Text("• \(vm.strings.clickShotMarkerHint)")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.mutedText)
                }
                Spacer()
            }
        }
    }

    private func leadMomentumCanvas(_ game: EuroLeagueGame) -> some View {
        let summary = CourtsideAnalytics.computeLeadMomentum(game: game)
        let maxAbs = CGFloat(max(8, max(summary.maxHomeLead, summary.maxAwayLead) + 2))
        let homeColor = Color(hex: game.homeTeam.primaryColorHex)
        let awayColor = Color(hex: game.awayTeam.primaryColorHex)

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 16) {
                Text("\(game.homeTeam.code) \(vm.strings.maxLeadLabel): +\(summary.maxHomeLead)")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(homeColor)
                Text("\(game.awayTeam.code) \(vm.strings.maxLeadLabel): +\(summary.maxAwayLead)")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(awayColor)
                Spacer()
                Text("\(vm.strings.leadChangesLabel): \(summary.leadChanges)")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundStyle(palette.euroLeagueOrange)
            }

            Canvas { ctx, size in
                let midY = size.height / 2
                var zeroLine = Path()
                zeroLine.move(to: CGPoint(x: 0, y: midY))
                zeroLine.addLine(to: CGPoint(x: size.width, y: midY))
                ctx.stroke(zeroLine, with: .color(palette.mutedText.opacity(0.4)), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

                guard summary.points.count >= 2 else { return }
                let maxMin = max(40.0, summary.points.last?.minute ?? 40.0)
                var line = Path()
                for (i, p) in summary.points.enumerated() {
                    let x = CGFloat(p.minute / maxMin) * size.width
                    let y = midY - (CGFloat(p.homeLead) / maxAbs) * (size.height * 0.44)
                    if i == 0 { line.move(to: CGPoint(x: x, y: y)) }
                    else { line.addLine(to: CGPoint(x: x, y: y)) }
                }
                ctx.stroke(line, with: .color(palette.euroLeagueOrange), style: StrokeStyle(lineWidth: 2.6, lineJoin: .round))
            }
            .frame(height: 200)
            .padding(10)
            .background(palette.pillSurface.opacity(0.55), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private func playByPlayListView(_ game: EuroLeagueGame) -> some View {
        let events = game.playByPlay
            .filter { vm.selectedQuarterFilter == 0 || $0.quarter == vm.selectedQuarterFilter }
            .filter { !vm.clutchOnlyPbp || $0.isClutchPlay }
            .reversed()

        return Group {
            if events.isEmpty {
                Text(vm.strings.emptyPlayByPlayMessage)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(palette.mutedText)
                    .padding(.vertical, 24)
                    .frame(maxWidth: .infinity)
            } else {
                VStack(spacing: 6) {
                    ForEach(Array(events.prefix(60))) { ev in
                        HStack(spacing: 10) {
                            Text("Q\(ev.quarter) \(ev.clock)")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(palette.mutedText)
                                .frame(width: 68, alignment: .leading)

                            Text(ev.category.badgeLabel)
                                .font(.system(size: 9, weight: .black))
                                .foregroundStyle(ev.pointsScored > 0 ? palette.neonMadeGreen : palette.euroLeagueOrange)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(palette.pillSurface, in: Capsule())

                            VStack(alignment: .leading, spacing: 1) {
                                if !ev.playerName.isEmpty {
                                    Text(ev.playerName)
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(palette.primaryText)
                                }
                                Text(ev.description)
                                    .font(.system(size: 11))
                                    .foregroundStyle(palette.secondaryText)
                            }
                            Spacer()
                            Text("\(ev.homeScore):\(ev.awayScore)")
                                .font(.system(size: 12, weight: .black, design: .monospaced))
                                .foregroundStyle(palette.primaryText)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(palette.pillSurface.opacity(0.6), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .onTapGesture {
                            if !ev.playerName.isEmpty,
                               let prof = vm.resolvePlayerProfile(playerId: ev.playerId, playerName: ev.playerName, teamId: ev.teamId) {
                                vm.selectedPlayerProfile = prof
                            }
                        }
                    }
                }
            }
        }
    }

    private func boxscoreCard(_ game: EuroLeagueGame) -> some View {
        let rows = (vm.selectedBoxscoreSide == 0 ? game.boxscoreHome : game.boxscoreAway)
            .sorted { $0.pir > $1.pir }
        let activeTeam = vm.selectedBoxscoreSide == 0 ? game.homeTeam : game.awayTeam

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(vm.strings.playerBoxscoreHeader)
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                Spacer()
                Picker("", selection: $vm.selectedBoxscoreSide) {
                    Text(game.homeTeam.code).tag(0)
                    Text(game.awayTeam.code).tag(1)
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .fixedSize(horizontal: true, vertical: false)
            }

            if rows.isEmpty {
                Text(vm.strings.emptyBoxscoreMessage)
                    .font(.system(size: 12))
                    .foregroundStyle(palette.mutedText)
                    .padding(.vertical, 12)
            } else {
                Table(rows, selection: Binding(
                    get: { vm.selectedBoxscorePlayerId },
                    set: { selId in
                        vm.selectedBoxscorePlayerId = selId
                        if let selId,
                           let r = rows.first(where: { $0.id == selId }),
                           let prof = vm.resolvePlayerProfile(playerId: r.playerId, playerName: r.playerName, teamId: activeTeam.id) {
                            vm.selectedPlayerProfile = prof
                            vm.selectedBoxscorePlayerId = nil
                        }
                    }
                )) {
                    TableColumn("#") { r in
                        Text("#\(r.jerseyNumber)")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.euroLeagueOrange)
                    }
                    .width(34)

                    TableColumn(vm.strings.playerColumnTitle) { r in
                        Text(r.playerName)
                            .font(.system(size: 12, weight: .bold))
                            .fixedSize(horizontal: false, vertical: true)
                            .help(r.playerName)
                    }
                    .width(min: 205, ideal: 245, max: 360)

                    TableColumn("MIN") { r in
                        Text(r.minutes)
                            .font(.system(size: 11, design: .monospaced))
                    }
                    .width(46)

                    TableColumn("PTS") { r in
                        Text("\(r.points)")
                            .font(.system(size: 11.5, weight: .black, design: .monospaced))
                    }
                    .width(36)

                    TableColumn("REB") { r in
                        Text("\(r.totalRebounds)")
                            .font(.system(size: 11, design: .monospaced))
                    }
                    .width(36)

                    TableColumn("AST") { r in
                        Text("\(r.assists)")
                            .font(.system(size: 11, design: .monospaced))
                    }
                    .width(36)

                    TableColumn("2P") { r in
                        Text("\(r.twoPtMade)/\(r.twoPtAttempted)")
                            .font(.system(size: 11, design: .monospaced))
                    }
                    .width(44)

                    TableColumn("3P") { r in
                        Text("\(r.threePtMade)/\(r.threePtAttempted)")
                            .font(.system(size: 11, design: .monospaced))
                    }
                    .width(44)

                    TableColumn("FT") { r in
                        Text("\(r.ftMade)/\(r.ftAttempted)")
                            .font(.system(size: 11, design: .monospaced))
                    }
                    .width(44)

                    TableColumn("PIR") { r in
                        Text("\(r.pir)")
                            .font(.system(size: 12, weight: .black, design: .monospaced))
                            .foregroundStyle(palette.euroLeagueOrange)
                    }
                    .width(42)
                }
                .alternatingRowBackgrounds(.enabled)
                .frame(height: CGFloat(max(220, min(390, rows.count * 28 + 38))))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .padding(16)
        .liquidGlassCard(cornerRadius: 18)
    }
}

private extension Color {
    static let slateLineLight = Color(red: 0.35, green: 0.42, blue: 0.54).opacity(0.45)
}
