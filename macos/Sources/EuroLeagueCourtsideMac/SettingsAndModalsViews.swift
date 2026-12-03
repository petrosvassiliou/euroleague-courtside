import SwiftUI
import AppKit
import CourtsideCore

// MARK: - NATIVE MACOS SETTINGS WINDOW (⌘, — EuroLeague Courtside → Settings…)

struct MacSettingsWindowContainer: View {
    @ObservedObject private var vm = CourtsideViewModel.shared

    var body: some View {
        MacSettingsWindowView(vm: vm)
            .environment(\.glassPalette, vm.palette)
            .environment(\.colorScheme, vm.themeMode.isLight ? .light : .dark)
    }
}

struct MacSettingsWindowView: View {
    @ObservedObject var vm: CourtsideViewModel
    @Environment(\.glassPalette) private var palette

    private var generalTabTitle: String {
        switch vm.language {
        case .en: return "General"
        case .de: return "Allgemein"
        case .fr: return "Général"
        case .it: return "Generali"
        case .es: return "General"
        case .el: return "Γενικά"
        }
    }

    private var notificationsTabTitle: String {
        switch vm.language {
        case .en: return "Notifications"
        case .de: return "Mitteilungen"
        case .fr: return "Notifications"
        case .it: return "Notifiche"
        case .es: return "Notificaciones"
        case .el: return "Ειδοποιήσεις"
        }
    }

    private var updatesTabTitle: String {
        switch vm.language {
        case .en: return "Updates"
        case .de: return "Updates"
        case .fr: return "Mises à jour"
        case .it: return "Aggiornamenti"
        case .es: return "Actualizaciones"
        case .el: return "Ενημερώσεις"
        }
    }

    var body: some View {
        TabView(selection: $vm.selectedSettingsPane) {
            generalSettingsPane
                .tabItem {
                    Label(generalTabTitle, systemImage: "gearshape")
                }
                .tag(0)

            notificationsSettingsPane
                .tabItem {
                    Label(notificationsTabTitle, systemImage: "bell.badge")
                }
                .tag(1)

            updatesSettingsPane
                .tabItem {
                    Label(updatesTabTitle, systemImage: "arrow.triangle.2.circlepath")
                }
                .tag(2)
        }
        .frame(width: 590, height: 490)
    }

    // MARK: Tab 1 — General (My Club, Language, Appearance, Onboarding)

    private var generalSettingsPane: some View {
        Form {
            Section(vm.strings.navMyTeam) {
                Picker(selection: Binding(
                    get: { vm.primaryTeam.id },
                    set: { vm.selectPrimaryTeam($0) }
                )) {
                    ForEach(vm.standings) { club in
                        Text("\(club.name) (\(club.code))").tag(club.id)
                    }
                } label: {
                    HStack(spacing: 8) {
                        ClubCrestView(team: vm.primaryTeam, size: 20)
                        Text(vm.strings.navMyTeam)
                    }
                }

                LabeledContent("") {
                    Button {
                        NSApplication.shared.activate(ignoringOtherApps: true)
                        NSApplication.shared.windows.first { $0.canBecomeMain }?.makeKeyAndOrderFront(nil)
                        vm.showOnboardingSheet = true
                    } label: {
                        Text(vm.strings.replayOnboardingButton)
                            .singleLinePill()
                    }
                }
            }

            Section(vm.strings.languageSectionTitle) {
                Picker(selection: Binding(
                    get: { vm.language },
                    set: { vm.selectLanguage($0) }
                )) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text("\(lang.flagEmoji)  \(lang.nativeName)").tag(lang)
                    }
                } label: {
                    Label(vm.strings.languageFieldLabel, systemImage: "globe")
                }
            }

            Section(vm.strings.themeSectionTitle) {
                Picker(selection: Binding(
                    get: { vm.themeMode },
                    set: { vm.selectThemeMode($0) }
                )) {
                    Text(vm.strings.lightModeLabel).tag(AppThemeMode.light)
                    Text(vm.strings.darkModeLabel).tag(AppThemeMode.dark)
                } label: {
                    Label(vm.strings.appearanceFieldLabel, systemImage: "paintbrush")
                }
                .pickerStyle(.inline)
            }

            Section(vm.strings.widgetsSectionTitle) {
                LabeledContent(vm.strings.addWidgetFieldLabel) {
                    Text(vm.strings.addWidgetHintText)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.secondary)
                }

                LabeledContent(vm.strings.availableWidgetsFieldLabel) {
                    Text("Courtside Live & Matchday (S, M, L) • EuroLeague Standings (M, L)")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                }

                LabeledContent("") {
                    HStack(spacing: 8) {
                        Button {
                            vm.reloadNativeMacWidgets()
                        } label: {
                            Label(vm.strings.refreshWidgetsButtonLabel, systemImage: "arrow.clockwise")
                                .singleLinePill()
                        }

                        if !vm.isInstalledInApplicationsFolder {
                            Button {
                                vm.moveBundleToApplicationsAndRelaunch()
                            } label: {
                                Label(vm.strings.installInAppsForWidgetsLabel, systemImage: "folder.badge.plus")
                                    .singleLinePill()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(palette.euroLeagueOrange)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    // MARK: Tab 2 — Notifications & Menu Bar Scoreboard

    private var notificationsSettingsPane: some View {
        Form {
            Section(vm.strings.menuBarTrackerTitle) {
                Toggle(isOn: Binding(
                    get: { vm.menuBarTrackerEnabled },
                    set: { vm.setMenuBarTracker($0) }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(vm.strings.menuBarTrackerTitle)
                            .font(.system(size: 13, weight: .semibold))
                        Text(vm.strings.menuBarTrackerSubtitle)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section(vm.strings.notificationChannelsTitle) {
                Toggle(
                    "\(vm.strings.tipOffChannelTitle) (\(vm.primaryTeam.code))",
                    isOn: Binding(
                        get: { vm.tipOffEnabled },
                        set: { vm.updateNotificationChannels(tipOff: $0, htFinal: vm.halftimeFinalEnabled, closeGame: vm.closeGameAlertEnabled) }
                    )
                )

                Toggle(
                    vm.strings.scoresChannelTitle,
                    isOn: Binding(
                        get: { vm.halftimeFinalEnabled },
                        set: { vm.updateNotificationChannels(tipOff: vm.tipOffEnabled, htFinal: $0, closeGame: vm.closeGameAlertEnabled) }
                    )
                )

                Toggle(
                    vm.strings.closeGameChannelTitle,
                    isOn: Binding(
                        get: { vm.closeGameAlertEnabled },
                        set: { vm.updateNotificationChannels(tipOff: vm.tipOffEnabled, htFinal: vm.halftimeFinalEnabled, closeGame: $0) }
                    )
                )

                LabeledContent("") {
                    Button {
                        vm.sendInstantTestNotification()
                    } label: {
                        Text(vm.strings.sendTestPushButton)
                            .singleLinePill()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(palette.euroLeagueOrange)
                }
            }
        }
        .formStyle(.grouped)
    }

    // MARK: Tab 3 — Software Update (GitHub Releases)

    private var updatesSettingsPane: some View {
        let statusLine: String = {
            switch vm.updateResult.status {
            case .checking: return vm.strings.checkingUpdatesLabel
            case .updateAvailable: return "🚀 \(vm.strings.updateAvailablePrefix): v\(vm.updateResult.latestVersionName)"
            case .error: return "⚠️ \(vm.updateResult.errorMessage ?? "Unreachable")"
            default: return "\(vm.strings.upToDateLabel) (v\(vm.installedVersionString))"
            }
        }()

        return Form {
            Section(vm.strings.updateSectionTitle) {
                LabeledContent(vm.strings.installedVersionFieldLabel) {
                    Text("v\(vm.installedVersionString) (Build \(CourtsideLiveEngine.currentBuildNumber))")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.euroLeagueOrange)
                }

                Toggle(
                    vm.strings.betaUpdateChannelTitle,
                    isOn: Binding(
                        get: { vm.betaUpdatesEnabled },
                        set: { vm.setBetaUpdates($0) }
                    )
                )

                LabeledContent(vm.strings.statusFieldLabel) {
                    HStack(spacing: 6) {
                        if vm.updateResult.status == .checking {
                            ProgressView().controlSize(.small)
                        }
                        Text(statusLine)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(vm.updateResult.status == .error ? palette.neonMissedRed : palette.neonMadeGreen)
                    }
                }

                LabeledContent("") {
                    HStack(spacing: 8) {
                        Button {
                            Task { await vm.checkForUpdates(manual: true) }
                        } label: {
                            Text(vm.strings.checkForUpdatesButton)
                                .singleLinePill()
                        }

                        if vm.updateResult.status == .updateAvailable {
                            Button {
                                Task { await vm.installAndRelaunchMacUpdate() }
                            } label: {
                                Text(vm.isInstallingUpdate ? "⏳ \(vm.strings.updatingNowLabel)" : "⚡ \(vm.strings.updateAndRelaunchPrefix) v\(vm.updateResult.latestVersionName)")
                                    .singleLinePill()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(palette.neonMadeGreen)

                            if let dmgUrl = URL(string: vm.updateResult.macDownloadUrl.isEmpty ? vm.updateResult.htmlUrl : vm.updateResult.macDownloadUrl) {
                                Button(".dmg") {
                                    NSWorkspace.shared.open(dmgUrl)
                                }
                            }
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - GLOBAL MODAL 1: PLAYER SCOUTING CARD & GAME LOG SHEET

struct PlayerScoutingSheet: View {
    let player: PlayerProfile
    @ObservedObject var vm: CourtsideViewModel
    @Environment(\.glassPalette) private var palette

    var body: some View {
        let club = vm.standings.first { CourtsideAnalytics.canonicalClubId($0.id) == CourtsideAnalytics.canonicalClubId(player.teamId) }
        let summary = CourtsideAnalytics.buildPlayerScoutingSummary(player: player, games: vm.games)

        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                PlayerHeadshotAvatar(
                    playerName: player.name,
                    headshotUrl: player.headshotUrl,
                    clubColorHex: club?.primaryColorHex ?? 0xFFFF6600,
                    size: 72
                )
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        if let club {
                            ClubCrestView(team: club, size: 20)
                            Text(club.name)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(palette.secondaryText)
                        }
                        Text("• #\(player.number) • \(player.position)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(palette.euroLeagueOrange)
                    }
                    Text(player.name)
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundStyle(palette.primaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("\(player.heightCm) cm • \(player.nationality) • \(vm.strings.localizedInjuryLabel(player.injuryStatus))")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.neonMadeGreen)
                }
                Spacer()
                Button {
                    vm.selectedPlayerProfile = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(palette.mutedText)
                }
                .buttonStyle(.plain)
            }

            // Season Averages + Shooting Splits
            HStack(spacing: 10) {
                scoutingMetricBox(label: "PPG", value: String(format: "%.1f", player.ppg))
                scoutingMetricBox(label: "RPG", value: String(format: "%.1f", player.rpg))
                scoutingMetricBox(label: "APG", value: String(format: "%.1f", player.apg))
                scoutingMetricBox(label: "PIR", value: String(format: "%.1f", player.pir))
                scoutingMetricBox(label: "2P%", value: String(format: "%.1f%%", summary.twoPtPct))
                scoutingMetricBox(label: "3P%", value: String(format: "%.1f%%", summary.threePtPct))
                scoutingMetricBox(label: "FT%", value: String(format: "%.1f%%", summary.ftPct))
            }

            Text("\(vm.strings.gameLogHeader) (\(summary.gamesLogged))")
                .font(.system(size: 14, weight: .black, design: .rounded))
                .foregroundStyle(palette.primaryText)

            ScrollView {
                VStack(spacing: 5) {
                    ForEach(summary.gameLog) { row in
                        HStack {
                            Text("R\(row.round)")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(palette.euroLeagueOrange)
                                .frame(width: 36, alignment: .leading)
                            Text("\(row.isHome ? "vs" : "@") \(row.opponentCode)")
                                .font(.system(size: 12, weight: .bold))
                                .frame(width: 80, alignment: .leading)
                            Text("\(row.teamWon ? "W" : "L") \(row.scoreText)")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(row.teamWon ? palette.neonMadeGreen : palette.neonMissedRed)
                                .frame(width: 82, alignment: .leading)
                            Text(row.minutes).frame(width: 48)
                            Text("\(row.points) PTS").fontWeight(.black).frame(width: 58)
                            Text("\(row.rebounds) REB").frame(width: 56)
                            Text("\(row.assists) AST").frame(width: 56)
                            Spacer()
                            Text("PIR \(row.pir)")
                                .font(.system(size: 11, weight: .black))
                                .foregroundStyle(palette.euroLeagueOrange)
                        }
                        .font(.system(size: 11))
                        .foregroundStyle(palette.primaryText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(palette.pillSurface, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .onTapGesture {
                            vm.openGameInMatchCenter(gameId: row.gameId, round: row.round)
                        }
                    }
                }
            }
            .frame(maxHeight: 230)
        }
        .padding(22)
        .frame(width: 620)
        .background(palette.mode.isLight ? Color(red: 0.96, green: 0.97, blue: 0.99) : Color(red: 0.08, green: 0.09, blue: 0.13))
    }

    private func scoutingMetricBox(label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(label).font(.system(size: 9, weight: .bold)).foregroundStyle(palette.mutedText)
            Text(value).font(.system(size: 13, weight: .black, design: .rounded)).foregroundStyle(palette.primaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(palette.pillSurface, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

// MARK: - GLOBAL MODAL 2: PER-GAME REMINDERS SHEET

struct GameRemindersSheet: View {
    let game: EuroLeagueGame
    @ObservedObject var vm: CourtsideViewModel
    @Environment(\.glassPalette) private var palette

    var body: some View {
        let active = vm.perGameReminders[game.id] ?? []
        let allOn = active.count == GameReminderType.allCases.count

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                ClubCrestView(team: game.homeTeam, size: 28)
                Text("\(game.homeTeam.code) vs \(game.awayTeam.code) • \(vm.strings.roundPrefix) \(game.round)")
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                ClubCrestView(team: game.awayTeam, size: 28)
                Spacer()
                Button {
                    vm.reminderSheetGame = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(palette.mutedText)
                }
                .buttonStyle(.plain)
            }

            if game.tipOffEpochMillis > 0 {
                HStack(spacing: 5) {
                    Image(systemName: "calendar.badge.clock")
                    Text("\(CourtsideLiveEngine.formatTipOffDateTime(game.tipOffEpochMillis, language: vm.language)) • \(game.venueName)")
                }
                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                .foregroundStyle(palette.euroLeagueOrange)
            }

            Text(vm.strings.gameRemindersSubtitle)
                .font(.system(size: 12))
                .foregroundStyle(palette.secondaryText)

            ForEach(GameReminderType.allCases) { type in
                let isOn = active.contains(type)
                HStack {
                    Text(type.shortBadge)
                        .font(.system(size: 10, weight: .black))
                        .foregroundStyle(palette.euroLeagueOrange)
                        .frame(width: 42, alignment: .leading)
                    Text(vm.strings.localizedReminderTitle(type))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(palette.primaryText)
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { isOn },
                        set: { _ in vm.toggleSingleReminder(for: game, type: type) }
                    ))
                    .labelsHidden()
                    .toggleStyle(.switch)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(palette.pillSurface, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            HStack(spacing: 10) {
                Button {
                    vm.updateReminders(for: game, reminders: allOn ? [] : Set(GameReminderType.allCases))
                } label: {
                    Text(allOn ? vm.strings.clearRemindersLabel : vm.strings.enableAllRemindersLabel)
                        .singleLinePill()
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                Spacer()

                Button {
                    vm.reminderSheetGame = nil
                } label: {
                    Text(vm.strings.doneButtonLabel)
                        .singleLinePill()
                }
                .buttonStyle(.borderedProminent)
                .tint(palette.euroLeagueOrange)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 440)
        .background(palette.mode.isLight ? Color(red: 0.96, green: 0.97, blue: 0.99) : Color(red: 0.08, green: 0.09, blue: 0.13))
    }
}

// MARK: - GLOBAL MODAL 3: FIRST-RUN WELCOME & CLUB SETUP ONBOARDING

struct OnboardingSheet: View {
    @ObservedObject var vm: CourtsideViewModel
    @Environment(\.glassPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "basketball.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(palette.euroLeagueOrange)
                VStack(alignment: .leading, spacing: 2) {
                    Text(vm.strings.onboardingWelcomeTitle)
                        .font(.system(size: 19, weight: .black, design: .rounded))
                        .foregroundStyle(palette.primaryText)
                    Text(vm.strings.onboardingWelcomeSubtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(palette.secondaryText)
                }
                Spacer()
                ClubCrestView(team: vm.primaryTeam, size: 38)
            }

            HStack(spacing: 6) {
                ForEach(AppLanguage.allCases) { lang in
                    Button {
                        vm.selectLanguage(lang)
                    } label: {
                        Text("\(lang.flagEmoji) \(lang.rawValue.uppercased())")
                            .font(.system(size: 11, weight: vm.language == lang ? .black : .semibold))
                            .singleLinePill()
                            .foregroundStyle(vm.language == lang ? palette.euroLeagueOrange : palette.secondaryText)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(palette.pillSurface, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .fixedSize(horizontal: true, vertical: false)
                }
                Spacer()
                Button {
                    vm.selectThemeMode(vm.themeMode.toggled())
                } label: {
                    Text(vm.themeMode.isLight ? "☀️ Light" : "🌙 Dark")
                        .font(.system(size: 11, weight: .black))
                        .singleLinePill()
                        .foregroundStyle(palette.euroLeagueOrange)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(palette.pillSurface, in: Capsule())
                }
                .buttonStyle(.plain)
                .fixedSize(horizontal: true, vertical: false)
            }

            Text(vm.strings.onboardingPickClubTitle)
                .font(.system(size: 13, weight: .black))
                .foregroundStyle(palette.primaryText)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 95), spacing: 8)], spacing: 8) {
                ForEach(vm.standings) { club in
                    let selected = CourtsideAnalytics.canonicalClubId(club.id) == CourtsideAnalytics.canonicalClubId(vm.primaryTeam.id)
                    Button {
                        vm.selectPrimaryTeam(club.id)
                    } label: {
                        HStack(spacing: 6) {
                            ClubCrestView(team: club, size: 20)
                            Text(club.code)
                                .font(.system(size: 11, weight: selected ? .black : .semibold))
                                .foregroundStyle(selected ? palette.euroLeagueOrange : palette.primaryText)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(selected ? palette.euroLeagueOrange.opacity(0.18) : palette.pillSurface, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            Toggle(isOn: Binding(get: { vm.menuBarTrackerEnabled }, set: { vm.setMenuBarTracker($0) })) {
                Text(vm.strings.menuBarTrackerTitle)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(palette.primaryText)
            }
            .toggleStyle(.switch)

            Button {
                vm.completeOnboarding()
            } label: {
                Text(vm.strings.onboardingFinishButton)
                    .font(.system(size: 14, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(palette.euroLeagueOrange, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(22)
        .frame(width: 600)
        .background(palette.mode.isLight ? Color(red: 0.96, green: 0.97, blue: 0.99) : Color(red: 0.08, green: 0.09, blue: 0.13))
    }
}
