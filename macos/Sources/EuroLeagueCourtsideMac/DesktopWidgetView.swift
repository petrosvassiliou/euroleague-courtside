import SwiftUI
import AppKit
import CourtsideCore

// MARK: - Floating Liquid Glass Desktop Live Scoreboard Widget (NSPanel • ⌘⇧W)

@MainActor
final class DesktopWidgetController {
    static let shared = DesktopWidgetController()

    private var panel: NSPanel?

    var isVisible: Bool {
        panel?.isVisible == true
    }

    func toggle(vm: CourtsideViewModel) {
        if isVisible {
            hide(vm: vm)
        } else {
            show(vm: vm)
        }
    }

    func show(vm: CourtsideViewModel) {
        if panel == nil {
            let p = NSPanel(
                contentRect: frameForSizeMode(vm.desktopWidgetSizeMode, origin: nil),
                styleMask: [.titled, .closable, .fullSizeContentView, .nonactivatingPanel, .utilityWindow],
                backing: .buffered,
                defer: false
            )
            p.titleVisibility = .hidden
            p.titlebarAppearsTransparent = true
            p.isMovableByWindowBackground = true
            p.isFloatingPanel = vm.desktopWidgetPinnedOnTop
            p.level = vm.desktopWidgetPinnedOnTop ? .floating : .normal
            p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            p.isOpaque = false
            p.backgroundColor = .clear
            p.hasShadow = true
            p.standardWindowButton(.closeButton)?.isHidden = true
            p.standardWindowButton(.miniaturizeButton)?.isHidden = true
            p.standardWindowButton(.zoomButton)?.isHidden = true

            let host = NSHostingView(rootView: DesktopWidgetContainerView())
            p.contentView = host
            self.panel = p
        }
        updatePanelGeometryAndLevel(vm: vm)
        panel?.orderFront(nil)
        vm.isDesktopWidgetVisible = true
    }

    func hide(vm: CourtsideViewModel) {
        panel?.orderOut(nil)
        vm.isDesktopWidgetVisible = false
    }

    func updatePanelGeometryAndLevel(vm: CourtsideViewModel) {
        guard let p = panel else { return }
        p.isFloatingPanel = vm.desktopWidgetPinnedOnTop
        p.level = vm.desktopWidgetPinnedOnTop ? .floating : .normal
        let target = frameForSizeMode(vm.desktopWidgetSizeMode, origin: p.frame.origin)
        if abs(p.frame.width - target.width) > 2 || abs(p.frame.height - target.height) > 2 {
            p.setFrame(target, display: true, animate: true)
        }
    }

    private func frameForSizeMode(_ mode: Int, origin: CGPoint?) -> NSRect {
        let size: NSSize
        switch mode {
        case 0: size = NSSize(width: 310, height: 215)   // Small
        case 2: size = NSSize(width: 450, height: 445)   // Large
        default: size = NSSize(width: 450, height: 255)  // Medium
        }
        if let origin {
            let newY = origin.y + ((panel?.frame.height ?? size.height) - size.height)
            return NSRect(origin: CGPoint(x: origin.x, y: newY), size: size)
        }
        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 100, y: 100, width: 1440, height: 900)
        return NSRect(
            x: screen.maxX - size.width - 28,
            y: screen.maxY - size.height - 28,
            width: size.width,
            height: size.height
        )
    }
}

struct DesktopWidgetContainerView: View {
    @ObservedObject private var vm = CourtsideViewModel.shared

    var body: some View {
        DesktopLiveWidgetView(vm: vm)
            .environment(\.glassPalette, vm.palette)
            .environment(\.colorScheme, vm.themeMode.isLight ? .light : .dark)
    }
}

struct DesktopLiveWidgetView: View {
    @ObservedObject var vm: CourtsideViewModel
    @Environment(\.glassPalette) private var palette

    private var spotlightGame: EuroLeagueGame? {
        let pCanon = CourtsideAnalytics.canonicalClubId(vm.primaryTeam.id)
        let clubGames = vm.games.filter {
            CourtsideAnalytics.canonicalClubId($0.homeTeam.id) == pCanon ||
            CourtsideAnalytics.canonicalClubId($0.awayTeam.id) == pCanon
        }
        return clubGames.first(where: { $0.status == .live })
            ?? vm.games.first(where: { $0.status == .live })
            ?? clubGames.first(where: { $0.round == vm.activeRound })
            ?? clubGames.first(where: { $0.status == .upcoming })
            ?? vm.games.first(where: { $0.round == vm.activeRound })
    }

    private var roundGames: [EuroLeagueGame] {
        vm.games
            .filter { $0.status == .live || $0.round == vm.activeRound }
            .sorted { ($0.status == .live ? 0 : 1, $0.tipOffEpochMillis, $0.gameCode) < ($1.status == .live ? 0 : 1, $1.tipOffEpochMillis, $1.gameCode) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Native macOS Widget Control Strip
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: "basketball.fill")
                        .foregroundStyle(palette.euroLeagueOrange)
                        .font(.system(size: 12, weight: .bold))
                    Text("Courtside")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .singleLinePill()
                        .foregroundStyle(palette.primaryText)
                }

                Spacer(minLength: 4)

                Picker("", selection: Binding(
                    get: { vm.desktopWidgetSizeMode },
                    set: { vm.setDesktopWidgetSizeMode($0) }
                )) {
                    Text("S").tag(0)
                    Text("M").tag(1)
                    Text("L").tag(2)
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .controlSize(.mini)
                .frame(width: 78)

                Toggle(isOn: Binding(
                    get: { vm.desktopWidgetPinnedOnTop },
                    set: { vm.setDesktopWidgetPinned($0) }
                )) {
                    Image(systemName: vm.desktopWidgetPinnedOnTop ? "pin.fill" : "pin")
                        .font(.system(size: 10, weight: .bold))
                }
                .toggleStyle(.button)
                .controlSize(.small)
                .help("Keep Desktop Widget Floating Above Windows")

                Button {
                    Task { await vm.triggerLiveSync(silent: false) }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 10, weight: .bold))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help(vm.strings.liveSyncButton)

                Button {
                    DesktopWidgetController.shared.hide(vm: vm)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            Divider().opacity(0.35)

            if vm.desktopWidgetSizeMode == 0 {
                smallSpotlightContent
            } else if vm.desktopWidgetSizeMode == 1 {
                HStack(spacing: 12) {
                    smallSpotlightContent
                        .frame(maxWidth: .infinity)
                    Divider().opacity(0.35)
                    compactMatchdayColumn(limit: 4)
                        .frame(maxWidth: .infinity)
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        smallSpotlightContent
                            .frame(maxWidth: .infinity)
                        Divider().opacity(0.35)
                        compactMatchdayColumn(limit: 4)
                            .frame(maxWidth: .infinity)
                    }
                    Divider().opacity(0.35)
                    topStandingsMiniTable
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .liquidGlassCard(cornerRadius: 22, isSelected: true, accentGlow: palette.euroLeagueOrange)
        .padding(4)
    }

    private var smallSpotlightContent: some View {
        Group {
            if let g = spotlightGame {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(g.status == .live ? "🔴 LIVE Q\(g.currentQuarter) \(g.remainingClock)" : "\(vm.strings.roundPrefix) \(g.round)")
                            .font(.system(size: 10, weight: .black, design: .rounded))
                            .singleLinePill()
                            .foregroundStyle(g.status == .live ? palette.neonMissedRed : palette.euroLeagueOrange)
                        Spacer()
                        Text(vm.primaryTeam.code)
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.mutedText)
                    }

                    Spacer(minLength: 0)

                    HStack {
                        VStack(spacing: 4) {
                            ClubCrestView(team: g.homeTeam, size: 34)
                            Text(g.homeTeam.code)
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(palette.primaryText)
                        }
                        Spacer()
                        VStack(spacing: 3) {
                            Text(g.status == .upcoming ? "VS" : "\(g.homeScore) : \(g.awayScore)")
                                .font(.system(size: 20, weight: .black, design: .rounded))
                                .singleLinePill()
                                .foregroundStyle(palette.primaryText)
                            if g.status == .final_ {
                                Text(vm.strings.statusFinal)
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(palette.neonMadeGreen)
                            }
                        }
                        Spacer()
                        VStack(spacing: 4) {
                            ClubCrestView(team: g.awayTeam, size: 34)
                            Text(g.awayTeam.code)
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(palette.primaryText)
                        }
                    }

                    Spacer(minLength: 0)

                    if g.status == .upcoming && g.tipOffEpochMillis > 0 {
                        Label(
                            CourtsideLiveEngine.formatTipOffDateTime(g.tipOffEpochMillis, language: vm.language),
                            systemImage: "calendar.badge.clock"
                        )
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(palette.euroLeagueOrange)
                    } else {
                        Text(g.venueName)
                            .font(.system(size: 10, weight: .medium))
                            .lineLimit(1)
                            .foregroundStyle(palette.secondaryText)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    openGameInMainWindow(g)
                }
            }
        }
    }

    private func compactMatchdayColumn(limit: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(vm.strings.roundPrefix) \(vm.activeRound)")
                .font(.system(size: 10.5, weight: .black, design: .rounded))
                .foregroundStyle(palette.euroLeagueOrange)

            ForEach(Array(roundGames.prefix(limit))) { g in
                HStack(spacing: 5) {
                    ClubCrestView(team: g.homeTeam, size: 15)
                    Text(g.homeTeam.code)
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.primaryText)
                    Text(g.status == .upcoming ? "vs" : "\(g.homeScore):\(g.awayScore)")
                        .font(.system(size: 10, weight: .black, design: .monospaced))
                        .foregroundStyle(g.status == .live ? palette.neonMissedRed : palette.secondaryText)
                    Text(g.awayTeam.code)
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.primaryText)
                    ClubCrestView(team: g.awayTeam, size: 15)
                    Spacer(minLength: 2)
                    if g.status == .upcoming {
                        Text(CourtsideLiveEngine.formatTipOffDateTime(g.tipOffEpochMillis, language: vm.language, includeTime: false))
                            .font(.system(size: 9.5, weight: .semibold))
                            .lineLimit(1)
                            .foregroundStyle(palette.euroLeagueOrange)
                    }
                }
                .padding(.vertical, 2)
                .contentShape(Rectangle())
                .onTapGesture {
                    openGameInMainWindow(g)
                }
            }
            Spacer(minLength: 0)
        }
    }

    private var topStandingsMiniTable: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(vm.strings.navStandings.uppercased())
                .font(.system(size: 9.5, weight: .black))
                .foregroundStyle(palette.mutedText)

            ForEach(Array(vm.standings.prefix(5).enumerated()), id: \.element.id) { idx, club in
                HStack(spacing: 7) {
                    Text("#\(idx + 1)")
                        .font(.system(size: 10, weight: .black, design: .monospaced))
                        .foregroundStyle(palette.neonMadeGreen)
                        .frame(width: 22, alignment: .leading)
                    ClubCrestView(team: club, size: 16)
                    Text(club.name)
                        .font(.system(size: 11, weight: .semibold))
                        .lineLimit(1)
                        .foregroundStyle(palette.primaryText)
                    Spacer()
                    Text("\(club.wins)W–\(club.losses)L")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.secondaryText)
                    Text(club.pointDiff >= 0 ? "+\(club.pointDiff)" : "\(club.pointDiff)")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(club.pointDiff >= 0 ? palette.neonMadeGreen : palette.neonMissedRed)
                        .frame(width: 36, alignment: .trailing)
                }
            }
        }
    }

    private func openGameInMainWindow(_ g: EuroLeagueGame) {
        NSApplication.shared.activate(ignoringOtherApps: true)
        NSApplication.shared.windows.first { $0.canBecomeMain }?.makeKeyAndOrderFront(nil)
        vm.openGameInMatchCenter(gameId: g.id, round: g.round)
    }
}
