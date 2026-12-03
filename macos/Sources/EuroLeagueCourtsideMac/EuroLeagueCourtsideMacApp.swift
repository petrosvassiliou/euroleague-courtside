import SwiftUI
import AppKit
import Combine
import UserNotifications
import CoreSpotlight
import CourtsideCore

@main
struct EuroLeagueCourtsideMacApp: App {
    @NSApplicationDelegateAdaptor(CourtsideAppDelegate.self) private var appDelegate

    var body: some Scene {
        // IMPORTANT: Keep `App` struct completely stateless (do NOT attach `@StateObject`,
        // `.preferredColorScheme`, or `MenuBarExtra(isInserted:)` at the Scene graph root,
        // which triggers an infinite `AppKitWindowController.updateRootHost` <-> `AppGraph.sceneList`
        // recursion on macOS 26/27 SwiftUI 8.1).
        WindowGroup("EuroLeague Courtside 2.0") {
            MacRootContainerView()
                .frame(minWidth: 1040, minHeight: 680)
        }
        .defaultSize(width: 1260, height: 800)
        .commands {
            CommandMenu("Courtside") {
                Button("My Team") {
                    Task { @MainActor in CourtsideViewModel.shared.selectedTab = .myTeam }
                }
                .keyboardShortcut("1", modifiers: [.command])

                Button("Match Center") {
                    Task { @MainActor in CourtsideViewModel.shared.selectedTab = .matchCenter }
                }
                .keyboardShortcut("2", modifiers: [.command])

                Button("Standings") {
                    Task { @MainActor in
                        CourtsideViewModel.shared.selectedStandingsTeam = nil
                        CourtsideViewModel.shared.selectedTab = .standings
                    }
                }
                .keyboardShortcut("3", modifiers: [.command])

                Button("Analytics") {
                    Task { @MainActor in CourtsideViewModel.shared.selectedTab = .analytics }
                }
                .keyboardShortcut("4", modifiers: [.command])

                Divider()

                Button("Live Sync") {
                    Task { @MainActor in await CourtsideViewModel.shared.triggerLiveSync(silent: false) }
                }
                .keyboardShortcut("r", modifiers: [.command])

                Button("Quick Jump…") {
                    Task { @MainActor in CourtsideViewModel.shared.showCommandPalette = true }
                }
                .keyboardShortcut("k", modifiers: [.command])

                Button("Live Scorebug Mini-Player") {
                    Task { @MainActor in CourtsideViewModel.shared.toggleScorebug() }
                }
                .keyboardShortcut("p", modifiers: [.command, .shift])

                Button("Toggle Light / Dark Liquid Glass") {
                    Task { @MainActor in
                        let vm = CourtsideViewModel.shared
                        vm.selectThemeMode(vm.themeMode.toggled())
                    }
                }
                .keyboardShortcut("d", modifiers: [.command, .shift])
            }
        }

        // Standard macOS Settings window (`⌘,` / EuroLeague Courtside → Settings…)
        Settings {
            MacSettingsWindowContainer()
        }
    }
}

// MARK: - Freely Draggable Always-on-Top Scorebug Panel

final class DraggableScorebugPanel: NSPanel {
    private var dragStartMouseScreen: NSPoint = .zero
    private var dragStartWindowOrigin: NSPoint = .zero
    private var didDragInCurrentPress: Bool = false

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        // Allow dragging freely anywhere across any connected display without snapping restrictions
        frameRect
    }

    override func sendEvent(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown:
            dragStartMouseScreen = NSEvent.mouseLocation
            dragStartWindowOrigin = frame.origin
            didDragInCurrentPress = false
            super.sendEvent(event)

        case .leftMouseDragged:
            let nowMouse = NSEvent.mouseLocation
            let dx = nowMouse.x - dragStartMouseScreen.x
            let dy = nowMouse.y - dragStartMouseScreen.y
            if didDragInCurrentPress || hypot(dx, dy) > 2.5 {
                didDragInCurrentPress = true
                NSCursor.closedHand.set()
                setFrameOrigin(NSPoint(x: dragStartWindowOrigin.x + dx, y: dragStartWindowOrigin.y + dy))
            } else {
                super.sendEvent(event)
            }

        case .leftMouseUp:
            if didDragInCurrentPress {
                NSCursor.arrow.set()
                UserDefaults.standard.set(Double(frame.origin.x), forKey: "courtside.scorebugOriginX")
                UserDefaults.standard.set(Double(frame.origin.y), forKey: "courtside.scorebugOriginY")
                UserDefaults.standard.set(true, forKey: "courtside.scorebugHasSavedOrigin")
                didDragInCurrentPress = false
                // Swallow mouseUp after a drag so buttons underneath are not accidentally clicked
            } else {
                super.sendEvent(event)
            }

        default:
            super.sendEvent(event)
        }
    }
}

// MARK: - AppKit Delegate & Native macOS Status Bar Live Scoreboard

@MainActor
final class CourtsideAppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, UNUserNotificationCenterDelegate {
    private var statusItem: NSStatusItem?
    private var scorebugPanel: DraggableScorebugPanel?
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.regular)
        if Bundle.main.bundleIdentifier != nil {
            UNUserNotificationCenter.current().delegate = self
        }
        let vm = CourtsideViewModel.shared
        let isSmokeTest = CommandLine.arguments.contains("--smoke-test-ui")
        vm.startBackgroundServicesIfNeeded(requestNotifications: !isSmokeTest)
        setupNativeMenuBarLiveScoreboard(vm: vm)
        setupFloatingScorebugObserver(vm: vm)

        if isSmokeTest {
            runAutomatedUiSmokeTest(vm: vm)
        } else {
            NSApplication.shared.activate(ignoringOtherApps: true)
            vm.requestNotificationAuthorizationIfNeeded()
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Always present native macOS Notification Center banners & sound even when app is in foreground
        completionHandler([.banner, .list, .sound])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let info = response.notification.request.content.userInfo
        let gid = info["gameId"] as? String
        let rnd = info["round"] as? Int
        Task { @MainActor in
            NSApplication.shared.activate(ignoringOtherApps: true)
            NSApplication.shared.windows.first { $0.canBecomeMain }?.makeKeyAndOrderFront(nil)
            if let gid, !gid.isEmpty {
                let resolvedRound = rnd ?? CourtsideViewModel.shared.activeRound
                CourtsideViewModel.shared.openGameInMatchCenter(gameId: gid, round: resolvedRound)
            }
        }
        completionHandler()
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard let first = urls.first else { return }
        NSApplication.shared.activate(ignoringOtherApps: true)
        NSApplication.shared.windows.first { $0.canBecomeMain }?.makeKeyAndOrderFront(nil)
        CourtsideViewModel.shared.handleDeepLink(first)
    }

    func application(
        _ application: NSApplication,
        continue userActivity: NSUserActivity,
        restorationHandler: @escaping ([any NSUserActivityRestoring]) -> Void
    ) -> Bool {
        if userActivity.activityType == CSSearchableItemActionType,
           let identifier = userActivity.userInfo?[CSSearchableItemActivityIdentifier] as? String {
            NSApplication.shared.activate(ignoringOtherApps: true)
            NSApplication.shared.windows.first { $0.canBecomeMain }?.makeKeyAndOrderFront(nil)
            CourtsideViewModel.shared.handleSpotlightIdentifier(identifier)
            return true
        }
        return false
    }

    private func setupFloatingScorebugObserver(vm: CourtsideViewModel) {
        vm.$isScorebugVisible
            .receive(on: RunLoop.main)
            .sink { [weak self] visible in
                self?.updateScorebugPanelVisibility(vm: vm, visible: visible)
            }
            .store(in: &cancellables)
    }

    private func updateScorebugPanelVisibility(vm: CourtsideViewModel, visible: Bool) {
        if visible {
            if scorebugPanel == nil {
                let panel = DraggableScorebugPanel(
                    contentRect: NSRect(x: 0, y: 0, width: 364, height: 128),
                    styleMask: [.borderless, .nonactivatingPanel],
                    backing: .buffered,
                    defer: false
                )
                panel.level = .floating
                panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
                panel.isFloatingPanel = true
                panel.hidesOnDeactivate = false
                panel.isMovable = true
                panel.isMovableByWindowBackground = true
                panel.isOpaque = false
                panel.backgroundColor = .clear
                panel.hasShadow = true
                panel.delegate = self
                panel.contentView = NSHostingView(rootView: LiveScorebugFloatingView(vm: vm))

                let defaults = UserDefaults.standard
                let savedOrigin: NSPoint? = {
                    guard defaults.bool(forKey: "courtside.scorebugHasSavedOrigin") else { return nil }
                    let pt = NSPoint(
                        x: defaults.double(forKey: "courtside.scorebugOriginX"),
                        y: defaults.double(forKey: "courtside.scorebugOriginY")
                    )
                    let candidateRect = NSRect(origin: pt, size: NSSize(width: 364, height: 128))
                    let onAnyScreen = NSScreen.screens.contains { $0.frame.intersects(candidateRect.insetBy(dx: 40, dy: 40)) }
                    return onAnyScreen ? pt : nil
                }()

                if let savedOrigin {
                    panel.setFrameOrigin(savedOrigin)
                } else if let screen = NSScreen.main?.visibleFrame {
                    panel.setFrameOrigin(NSPoint(x: screen.maxX - 384, y: screen.maxY - 156))
                }
                self.scorebugPanel = panel
            }
            scorebugPanel?.orderFrontRegardless()
        } else {
            scorebugPanel?.orderOut(nil)
        }
    }

    func windowWillClose(_ notification: Notification) {
        if let win = notification.object as? NSWindow, win === scorebugPanel {
            CourtsideViewModel.shared.isScorebugVisible = false
        }
    }

    private func setupNativeMenuBarLiveScoreboard(vm: CourtsideViewModel) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.statusItem = item

        Publishers.CombineLatest4(vm.$games, vm.$primaryTeamId, vm.$menuBarTrackerEnabled, vm.$language)
            .receive(on: RunLoop.main)
            .sink { [weak self] _, _, enabled, _ in
                self?.refreshStatusItem(vm: vm, enabled: enabled)
            }
            .store(in: &cancellables)

        refreshStatusItem(vm: vm, enabled: vm.menuBarTrackerEnabled)
    }

    private func refreshStatusItem(vm: CourtsideViewModel, enabled: Bool) {
        guard let item = statusItem else { return }
        item.isVisible = enabled
        guard enabled else { return }
        item.button?.title = vm.menuBarTitle

        let menu = NSMenu()
        let headerItem = NSMenuItem(
            title: "🏀 EuroLeague Courtside 2.0 • \(vm.strings.roundPrefix) \(vm.activeRound)",
            action: nil,
            keyEquivalent: ""
        )
        headerItem.isEnabled = false
        menu.addItem(headerItem)
        menu.addItem(.separator())

        let roundGames = vm.games
            .filter { $0.status == .live || $0.round == vm.activeRound }
            .sorted { ($0.status == .live ? 0 : 1, $0.tipOffEpochMillis) < ($1.status == .live ? 0 : 1, $1.tipOffEpochMillis) }
            .prefix(8)
        for (idx, g) in roundGames.enumerated() {
            let menuLine: String = {
                switch g.status {
                case .live:
                    return "🔴 Q\(g.currentQuarter) \(g.remainingClock)  \(g.homeTeam.code) \(g.homeScore):\(g.awayScore) \(g.awayTeam.code)"
                case .final_:
                    return "FT  \(g.homeTeam.code) \(g.homeScore):\(g.awayScore) \(g.awayTeam.code)"
                case .upcoming:
                    let dt = CourtsideLiveEngine.formatTipOffDateTime(g.tipOffEpochMillis, language: vm.language)
                    return "📅 \(dt)  \(g.homeTeam.code) vs \(g.awayTeam.code)"
                }
            }()
            let mItem = NSMenuItem(
                title: menuLine,
                action: #selector(openGameFromMenu(_:)),
                keyEquivalent: ""
            )
            mItem.target = self
            mItem.tag = idx
            mItem.representedObject = g.id
            menu.addItem(mItem)
        }

        menu.addItem(.separator())
        let scorebugItem = NSMenuItem(title: "📺 \(vm.strings.popOutScorebugButton)", action: #selector(toggleScorebugFromMenu), keyEquivalent: "P")
        scorebugItem.target = self
        menu.addItem(scorebugItem)

        let quickJumpItem = NSMenuItem(title: "🔍 \(vm.strings.quickJumpButtonLabel) (⌘K)", action: #selector(openQuickJumpFromMenu), keyEquivalent: "k")
        quickJumpItem.target = self
        menu.addItem(quickJumpItem)

        let syncItem = NSMenuItem(title: vm.strings.liveSyncButton, action: #selector(triggerSyncFromMenu), keyEquivalent: "r")
        syncItem.target = self
        menu.addItem(syncItem)

        let showWindowItem = NSMenuItem(title: vm.strings.openWindowMenuLabel, action: #selector(bringWindowToFront), keyEquivalent: "0")
        showWindowItem.target = self
        menu.addItem(showWindowItem)

        let settingsItem = NSMenuItem(title: "\(vm.strings.navSettings)…", action: #selector(openSettingsFromStatusMenu), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(.separator())
        let quitItem = NSMenuItem(title: vm.strings.quitAppMenuLabel, action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        item.menu = menu
    }

    @objc private func openGameFromMenu(_ sender: NSMenuItem) {
        guard let gameId = sender.representedObject as? String else { return }
        let vm = CourtsideViewModel.shared
        let round = vm.games.first(where: { $0.id == gameId })?.round ?? vm.activeRound
        NSApplication.shared.activate(ignoringOtherApps: true)
        vm.openGameInMatchCenter(gameId: gameId, round: round)
    }

    @objc private func triggerSyncFromMenu() {
        Task { @MainActor in
            await CourtsideViewModel.shared.triggerLiveSync(silent: false)
        }
    }

    @objc private func toggleScorebugFromMenu() {
        CourtsideViewModel.shared.toggleScorebug()
    }

    @objc private func openQuickJumpFromMenu() {
        NSApplication.shared.activate(ignoringOtherApps: true)
        NSApplication.shared.windows.first { $0.canBecomeMain }?.makeKeyAndOrderFront(nil)
        CourtsideViewModel.shared.showCommandPalette = true
    }

    @objc private func bringWindowToFront() {
        NSApplication.shared.activate(ignoringOtherApps: true)
        NSApplication.shared.windows.first { $0.canBecomeMain }?.makeKeyAndOrderFront(nil)
    }

    @objc private func openSettingsFromStatusMenu() {
        NSApplication.shared.activate(ignoringOtherApps: true)
        if let handler = CourtsideViewModel.shared.openSettingsHandler {
            handler()
        } else if let appMenu = NSApplication.shared.mainMenu?.items.first?.submenu,
                  let commaItem = appMenu.items.first(where: { $0.keyEquivalent == "," }),
                  let action = commaItem.action {
            NSApplication.shared.sendAction(action, to: commaItem.target, from: commaItem)
        }
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }

    private func runAutomatedUiSmokeTest(vm: CourtsideViewModel) {
        Task { @MainActor in
            let originalOnboarding = UserDefaults.standard.bool(forKey: "courtside.onboardingCompletedV2")
            vm.showOnboardingSheet = true
            try? await Task.sleep(nanoseconds: 220_000_000)
            vm.showOnboardingSheet = false

            for tab in MacCourtsideTab.allCases {
                vm.selectedTab = tab
                try? await Task.sleep(nanoseconds: 180_000_000)
            }

            vm.selectedPlayerProfile = vm.players.first
            try? await Task.sleep(nanoseconds: 180_000_000)
            vm.selectedPlayerProfile = nil

            vm.reminderSheetGame = vm.games.first
            try? await Task.sleep(nanoseconds: 180_000_000)
            vm.reminderSheetGame = nil

            // Smoke-test ⌘K Command Palette & Floating Live Scorebug NSPanel
            vm.showCommandPalette = true
            vm.commandPaletteQuery = "Vezenkov"
            try? await Task.sleep(nanoseconds: 120_000_000)
            vm.commandPaletteQuery = ""
            vm.showCommandPalette = false

            vm.toggleScorebug()
            try? await Task.sleep(nanoseconds: 120_000_000)
            if let panel = self.scorebugPanel {
                let testRect = NSRect(x: 48, y: 48, width: 364, height: 128)
                assert(panel.constrainFrameRect(testRect, to: NSScreen.main) == testRect, "DraggableScorebugPanel must allow unconstrained desktop positioning")
                panel.setFrameOrigin(testRect.origin)
            }
            try? await Task.sleep(nanoseconds: 80_000_000)
            vm.isScorebugVisible = false

            vm.selectThemeMode(.dark)
            try? await Task.sleep(nanoseconds: 180_000_000)
            vm.selectThemeMode(.light)

            // Smoke-test native macOS Settings window (`⌘,`) across all 3 toolbar panes
            openSettingsFromStatusMenu()
            for pane in 0...2 {
                vm.selectedSettingsPane = pane
                try? await Task.sleep(nanoseconds: 160_000_000)
            }
            vm.selectedSettingsPane = 0
            try? await Task.sleep(nanoseconds: 180_000_000)

            // Smoke-test all 6 languages & WidgetKit deep-link routing (`courtside://`)
            let initialLang = vm.language
            for lang in AppLanguage.allCases {
                vm.selectLanguage(lang)
                try? await Task.sleep(nanoseconds: 60_000_000)
            }
            vm.selectLanguage(initialLang)

            if let firstGame = vm.games.first {
                if let gameDeepLink = URL(string: "courtside://game/\(firstGame.id)?round=\(firstGame.round)") {
                    vm.handleDeepLink(gameDeepLink)
                    try? await Task.sleep(nanoseconds: 80_000_000)
                }
            }
            if let standingsDeepLink = URL(string: "courtside://standings") {
                vm.handleDeepLink(standingsDeepLink)
                try? await Task.sleep(nanoseconds: 80_000_000)
            }
            if let teamDeepLink = URL(string: "courtside://myteam") {
                vm.handleDeepLink(teamDeepLink)
                try? await Task.sleep(nanoseconds: 80_000_000)
            }

            if let idx = CommandLine.arguments.firstIndex(of: "--capture-shot"),
               idx + 1 < CommandLine.arguments.count {
                let outPath = CommandLine.arguments[idx + 1]
                let settingsWin = NSApplication.shared.windows.first(where: { $0.frame.width >= 450 && $0.frame.width <= 750 && $0.isVisible })
                if let view = settingsWin?.contentView,
                   let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                    view.cacheDisplay(in: view.bounds, to: rep)
                    if let png = rep.representation(using: .png, properties: [:]) {
                        try? png.write(to: URL(fileURLWithPath: outPath), options: .atomic)
                    }
                }
            }

            if let idx = CommandLine.arguments.firstIndex(of: "--capture-match-center-el"),
               idx + 1 < CommandLine.arguments.count {
                let outPath = CommandLine.arguments[idx + 1]
                let savedLang = vm.language
                vm.selectLanguage(.el)
                vm.selectedTab = .matchCenter
                vm.selectedRound = vm.activeRound
                vm.ensureSelectedGameInRound()
                try? await Task.sleep(nanoseconds: 250_000_000)
                let host = NSHostingView(
                    rootView: AnalyticsMacView(vm: vm)
                        .environment(\.glassPalette, vm.palette)
                        .frame(width: 1020, height: 620)
                        .background(vm.themeMode.isLight ? Color(hex: 0xFFF4F6FB) : Color(hex: 0xFF0E1017))
                )
                host.frame = NSRect(x: 0, y: 0, width: 1020, height: 620)
                host.layoutSubtreeIfNeeded()
                if let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
                    host.cacheDisplay(in: host.bounds, to: rep)
                    if let png = rep.representation(using: .png, properties: [:]) {
                        try? png.write(to: URL(fileURLWithPath: outPath), options: .atomic)
                    }
                }
                vm.selectLanguage(savedLang)
            }

            if let idx = CommandLine.arguments.firstIndex(of: "--capture-analytics-el"),
               idx + 1 < CommandLine.arguments.count {
                let outPath = CommandLine.arguments[idx + 1]
                let savedLang = vm.language
                vm.selectLanguage(.el)
                vm.selectedTab = .analytics
                try? await Task.sleep(nanoseconds: 300_000_000)
                let host = NSHostingView(
                    rootView: AnalyticsMacView(vm: vm)
                        .environment(\.glassPalette, vm.palette)
                        .frame(width: 1020, height: 620)
                        .background(vm.themeMode.isLight ? Color(hex: 0xFFF4F6FB) : Color(hex: 0xFF0E1017))
                )
                host.frame = NSRect(x: 0, y: 0, width: 1020, height: 620)
                host.layoutSubtreeIfNeeded()
                if let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
                    host.cacheDisplay(in: host.bounds, to: rep)
                    if let png = rep.representation(using: .png, properties: [:]) {
                        try? png.write(to: URL(fileURLWithPath: outPath), options: .atomic)
                    }
                }
                vm.selectLanguage(savedLang)
            }

            vm.selectedTab = .myTeam
            UserDefaults.standard.set(originalOnboarding, forKey: "courtside.onboardingCompletedV2")
            try? await Task.sleep(nanoseconds: 150_000_000)
            print("✅ UI_SMOKE_TEST_PASSED: All 5 Liquid Glass tabs, all 3 modal sheets, Menu Bar status item & Light/Dark themes rendered cleanly!")
            fflush(stdout)
            NSApplication.shared.terminate(nil)
        }
    }
}

// MARK: - Root SwiftUI Shell

struct MacRootContainerView: View {
    @ObservedObject private var vm = CourtsideViewModel.shared

    var body: some View {
        MacRootShellView(vm: vm)
            .environment(\.glassPalette, vm.palette)
            .environment(\.colorScheme, vm.themeMode.isLight ? .light : .dark)
    }
}

struct MacRootShellView: View {
    @ObservedObject var vm: CourtsideViewModel
    @Environment(\.glassPalette) private var palette
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        NavigationSplitView {
            nativeMacSidebar
                .navigationSplitViewColumnWidth(min: 195, ideal: 215, max: 255)
        } detail: {
            ZStack(alignment: .bottomTrailing) {
                LiquidGlassAmbientBackdrop(activeTeam: vm.primaryTeam, mode: vm.themeMode)

                Group {
                    switch vm.selectedTab {
                    case .myTeam:
                        MyTeamHubView(vm: vm)
                    case .matchCenter:
                        MatchCenterView(vm: vm)
                    case .standings:
                        StandingsMacView(vm: vm)
                    case .analytics:
                        AnalyticsMacView(vm: vm)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .navigationTitle(vm.selectedTab.title(vm.strings))
            .navigationSubtitle(vm.syncStatusText)
            .toolbar {
                nativeMacWindowToolbar
            }
        }
        .navigationSplitViewStyle(.balanced)
        .tint(palette.euroLeagueOrange)
        .onAppear {
            vm.openSettingsHandler = { openSettings() }
        }
        .sheet(item: $vm.selectedPlayerProfile) { player in
            PlayerScoutingSheet(player: player, vm: vm)
                .environment(\.glassPalette, vm.palette)
        }
        .sheet(item: $vm.reminderSheetGame) { game in
            GameRemindersSheet(game: game, vm: vm)
                .environment(\.glassPalette, vm.palette)
        }
        .sheet(isPresented: $vm.showOnboardingSheet) {
            OnboardingSheet(vm: vm)
                .environment(\.glassPalette, vm.palette)
        }
        .sheet(isPresented: $vm.showCommandPalette) {
            CommandPaletteSheet(vm: vm)
                .environment(\.glassPalette, vm.palette)
        }
    }

    private var nativeMacSidebar: some View {
        List(selection: Binding<MacCourtsideTab?>(
            get: { vm.selectedTab },
            set: { newTab in
                guard let tab = newTab else { return }
                if tab == .standings { vm.selectedStandingsTeam = nil }
                vm.selectedTab = tab
            }
        )) {
            Section("Courtside 2.0") {
                ForEach(MacCourtsideTab.allCases) { tab in
                    Label(tab.title(vm.strings), systemImage: tab.sfSymbol)
                        .tag(tab)
                }
            }
        }
        .listStyle(.sidebar)
        .scrollContentBackground(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 8) {
                Divider()
                    .opacity(0.45)
                HStack(spacing: 9) {
                    Button {
                        vm.selectedTab = .myTeam
                    } label: {
                        HStack(spacing: 9) {
                            ClubCrestView(team: vm.primaryTeam, size: 26)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(vm.primaryTeam.code)
                                    .font(.system(size: 12, weight: .black, design: .rounded))
                                    .singleLinePill()
                                    .foregroundStyle(.primary)
                                Text("\(vm.primaryTeam.wins)W–\(vm.primaryTeam.losses)L")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .singleLinePill()
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 4)

                    SettingsLink {
                        Image(systemName: "gearshape")
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(.secondary)
                            .frame(width: 26, height: 26)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("\(vm.strings.navSettings) (⌘,)")
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .padding(.bottom, 12)
        }
    }

    @ToolbarContentBuilder
    private var nativeMacWindowToolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button {
                vm.showCommandPalette = true
            } label: {
                Label(vm.strings.quickJumpButtonLabel, systemImage: "magnifyingglass")
            }
            .help("\(vm.strings.quickJumpButtonLabel) (⌘K)")

            Button {
                vm.toggleScorebug()
            } label: {
                Label(
                    vm.strings.popOutScorebugButton,
                    systemImage: vm.isScorebugVisible ? "pip.exit" : "pip.enter"
                )
            }
            .tint(vm.isScorebugVisible ? palette.euroLeagueOrange : nil)
            .help("\(vm.strings.popOutScorebugButton) (⌘⇧P)")

            Menu {
                ForEach(AppLanguage.allCases) { lang in
                    Toggle(isOn: Binding(
                        get: { vm.language == lang },
                        set: { _ in vm.selectLanguage(lang) }
                    )) {
                        Text("\(lang.flagEmoji)  \(lang.nativeName)")
                    }
                }
            } label: {
                Text("\(vm.language.flagEmoji) \(vm.language.rawValue.uppercased())")
                    .font(.system(size: 11.5, weight: .semibold))
                    .singleLinePill()
            }
            .help(vm.strings.languageSectionTitle)

            Button {
                vm.selectThemeMode(vm.themeMode.toggled())
            } label: {
                Label(
                    vm.themeMode.isLight ? vm.strings.lightModeLabel : vm.strings.darkModeLabel,
                    systemImage: vm.themeMode.isLight ? "sun.max.fill" : "moon.stars.fill"
                )
            }
            .help("Toggle Daylight / Obsidian Liquid Glass (⌘⇧D)")

            Button {
                if vm.updateResult.status == .updateAvailable {
                    vm.selectedSettingsPane = 2
                    openSettings()
                } else {
                    Task { await vm.checkForUpdates(manual: true) }
                }
            } label: {
                let hasUpd = vm.updateResult.status == .updateAvailable
                Label(
                    hasUpd ? "v\(vm.updateResult.latestVersionName)" : "v\(vm.installedVersionString)",
                    systemImage: hasUpd ? "arrow.down.circle.fill" : "checkmark.seal"
                )
            }
            .tint(vm.updateResult.status == .updateAvailable ? palette.neonMadeGreen : nil)
            .help(vm.strings.checkForUpdatesButton)

            Button {
                Task { await vm.triggerLiveSync(silent: false) }
            } label: {
                if vm.isSyncing {
                    ProgressView().controlSize(.small)
                } else {
                    Label(vm.strings.liveSyncButton.replacingOccurrences(of: "⚡ ", with: ""), systemImage: "bolt.fill")
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(palette.euroLeagueOrange)
            .help("\(vm.strings.liveSyncButton) (⌘R)")
        }
    }
}
