import Foundation

public struct CourtsideStrings: Sendable {
    public let language: AppLanguage
    public let navMyTeam: String
    public let navMatchday: String
    public let navStandings: String
    public let navAnalytics: String
    public let navSettings: String
    public let liveSyncButton: String
    public let searchPlaceholder: String
    public let roundPrefix: String
    public let filterFavorites: String
    public let filterAllGames: String
    public let filterLiveOnly: String
    public let statusLive: String
    public let statusFinal: String
    public let statusUpcoming: String
    public let crunchTimeBadge: String
    public let myTeamHubTitle: String
    public let nextTipOffBadge: String
    public let exportAppleCalendarButton: String
    public let exportSeasonIcsButton: String
    public let activeRosterHeader: String
    public let verifyRosterButton: String
    public let injuryFit: String
    public let injuryQuestionable: String
    public let injuryOut: String
    public let shotChartTab: String
    public let momentumTab: String
    public let playByPlayTab: String
    public let clutchFilterLabel: String
    public let playerBoxscoreHeader: String
    public let standingsHeader: String
    public let backToStandingsButton: String
    public let last3GamesHeader: String
    public let next3GamesHeader: String
    public let setAsMyTeamButton: String
    public let seasonLeadersHeader: String
    public let teamComparisonHeader: String
    public let playoffProjectionHeader: String
    public let gameRemindersTitle: String
    public let gameRemindersSubtitle: String
    public let reminderQ1Label: String
    public let reminderHalftimeLabel: String
    public let reminderQ3Label: String
    public let reminderCrunchTimeLabel: String
    public let reminderFinalScoreLabel: String
    public let enableAllRemindersLabel: String
    public let clearRemindersLabel: String
    public let languageSectionTitle: String
    public let themeSectionTitle: String
    public let lightModeLabel: String
    public let darkModeLabel: String
    public let menuBarTrackerTitle: String
    public let menuBarTrackerSubtitle: String
    public let notificationChannelsTitle: String
    public let tipOffChannelTitle: String
    public let scoresChannelTitle: String
    public let closeGameChannelTitle: String
    public let sendTestPushButton: String
    public let updateSectionTitle: String
    public let betaUpdateChannelTitle: String
    public let checkForUpdatesButton: String
    public let upToDateLabel: String
    public let onboardingWelcomeTitle: String
    public let onboardingWelcomeSubtitle: String
    public let onboardingPickClubTitle: String
    public let onboardingAlertsTitle: String
    public let onboardingFinishButton: String
    public let replayOnboardingButton: String
    public let playerProfileTitle: String
    public let seasonAveragesHeader: String
    public let shootingSplitsHeader: String
    public let gameLogHeader: String

    public func localizedReminderTitle(_ type: GameReminderType) -> String {
        switch type {
        case .q1Result: return reminderQ1Label
        case .halftimeResult: return reminderHalftimeLabel
        case .q3Result: return reminderQ3Label
        case .crunchTime: return reminderCrunchTimeLabel
        case .finalScore: return reminderFinalScoreLabel
        }
    }

    public func localizedInjuryLabel(_ status: InjuryStatus) -> String {
        switch status {
        case .fit: return injuryFit
        case .questionable: return injuryQuestionable
        case .out: return injuryOut
        }
    }

    // MARK: - Clean Icon-Free Menu Labels (prevents duplicate emoji + SF Symbol in macOS menus)

    public var cleanGameRemindersLabel: String {
        gameRemindersTitle.replacingOccurrences(of: "🔔 ", with: "")
    }

    public var cleanSetAsMyTeamLabel: String {
        setAsMyTeamButton.replacingOccurrences(of: "★ ", with: "")
    }

    public var cleanShotChartLabel: String {
        shotChartTab.replacingOccurrences(of: "🎯 ", with: "")
    }

    public var cleanMomentumLabel: String {
        momentumTab.replacingOccurrences(of: "📈 ", with: "")
    }

    public var cleanPlayByPlayLabel: String {
        playByPlayTab.replacingOccurrences(of: "⚡ ", with: "")
    }

    // MARK: - Match Center, Standings, Analytics & Settings Extended Localization

    public var openMatchCenterButton: String {
        switch language {
        case .en: return "Match Center"
        case .de: return "Match-Center"
        case .fr: return "Centre du Match"
        case .it: return "Match Center"
        case .es: return "Centro del Partido"
        case .el: return "Κέντρο Αγώνα"
        }
    }

    public var viewMatchDetailsAction: String {
        switch language {
        case .en: return "View Match & Live Stats"
        case .de: return "Spiel & Live-Statistiken öffnen"
        case .fr: return "Voir le Match & Stats en Direct"
        case .it: return "Apri Partita & Statistiche Live"
        case .es: return "Ver Partido y Estadísticas en Vivo"
        case .el: return "Προβολή Αγώνα & Στατιστικών"
        }
    }

    public var refreshMatchLiveAction: String {
        switch language {
        case .en: return "Refresh Live Match Stats"
        case .de: return "Live-Spielstatistiken aktualisieren"
        case .fr: return "Actualiser les Stats du Match"
        case .it: return "Aggiorna Statistiche Partita Live"
        case .es: return "Actualizar Estadísticas en Vivo"
        case .el: return "Ανανέωση Στατιστικών Αγώνα"
        }
    }

    public var allQuartersFilterLabel: String {
        switch language {
        case .en: return "ALL"
        case .de: return "ALLE"
        case .fr: return "TOUS"
        case .it: return "TUTTI"
        case .es: return "TODOS"
        case .el: return "ΟΛΑ"
        }
    }

    public var clickShotMarkerHint: String {
        switch language {
        case .en: return "Click any shot marker to inspect shooter"
        case .de: return "Auf Wurf-Punkt klicken für Schützen-Details"
        case .fr: return "Cliquez sur un tir pour voir le tireur"
        case .it: return "Clicca su un tiro per i dettagli del tiratore"
        case .es: return "Haz clic en un tiro para ver el tirador"
        case .el: return "Κλικ σε σημείο σουτ για στοιχεία παίκτη"
        }
    }

    public var maxLeadLabel: String {
        switch language {
        case .en: return "Max Lead"
        case .de: return "Max. Führung"
        case .fr: return "Écart Max"
        case .it: return "Max Vantaggio"
        case .es: return "Máx. Ventaja"
        case .el: return "Μεγ. Προβάδισμα"
        }
    }

    public var leadChangesLabel: String {
        switch language {
        case .en: return "Lead Changes"
        case .de: return "Führungswechsel"
        case .fr: return "Changements de leader"
        case .it: return "Cambi di vantaggio"
        case .es: return "Cambios de ventaja"
        case .el: return "Εναλλαγές προβαδίσματος"
        }
    }

    public var emptyPlayByPlayMessage: String {
        switch language {
        case .en: return "No Play-by-Play events recorded for this filter yet."
        case .de: return "Noch keine Play-by-Play-Aktionen für diesen Filter vorhanden."
        case .fr: return "Aucune action enregistrée pour ce filtre pour le moment."
        case .it: return "Nessuna azione registrata per questo filtro al momento."
        case .es: return "Aún no hay jugadas registradas para este filtro."
        case .el: return "Δεν υπάρχουν ακόμα καταγεγραμμένες φάσεις για αυτό το φίλτρο."
        }
    }

    public var emptyBoxscoreMessage: String {
        switch language {
        case .en: return "Boxscore becomes available at Tip-Off."
        case .de: return "Boxscore ist ab Spielbeginn (Tip-Off) verfügbar."
        case .fr: return "La feuille de stats sera disponible dès l'entre-deux."
        case .it: return "Il tabellino sarà disponibile dalla palla a due."
        case .es: return "Las estadísticas estarán disponibles al inicio del partido."
        case .el: return "Τα στατιστικά παικτών εμφανίζονται με το τζάμπολ."
        }
    }

    public var playerColumnTitle: String {
        switch language {
        case .en: return "Player"
        case .de: return "Spieler"
        case .fr: return "Joueur"
        case .it: return "Giocatore"
        case .es: return "Jugador"
        case .el: return "Παίκτης"
        }
    }

    public var clubColumnTitle: String {
        switch language {
        case .en: return "Club"
        case .de: return "Verein"
        case .fr: return "Club"
        case .it: return "Club"
        case .es: return "Club"
        case .el: return "Ομάδα"
        }
    }

    public var formColumnTitle: String {
        switch language {
        case .en: return "Form"
        case .de: return "Form"
        case .fr: return "Forme"
        case .it: return "Forma"
        case .es: return "Racha"
        case .el: return "Φόρμα"
        }
    }

    public var standingsZonesSubtitle: String {
        switch language {
        case .en: return "Top 6 Quarterfinals • 7–10 Play-In • Click any row for Club Hub"
        case .de: return "Top 6 Viertelfinale • 7–10 Play-In • Zeile klicken für Vereins-Zentrale"
        case .fr: return "Top 6 Playoffs • 7–10 Play-In • Cliquez sur un club pour ses détails"
        case .it: return "Top 6 Playoff • 7–10 Play-In • Clicca su una riga per la scheda club"
        case .es: return "Top 6 Playoffs • 7–10 Play-In • Haz clic en un club para ver detalles"
        case .el: return "1–6 Playoffs • 7–10 Play-In • Κλικ σε ομάδα για πλήρη καρτέλα"
        }
    }

    public func rosterSubtitle(_ count: Int) -> String {
        switch language {
        case .en: return "\(count) EuroLeague Players • Click any player for Scouting Card & Game Log"
        case .de: return "\(count) EuroLeague-Spieler • Klick auf Spieler für Scouting-Karte & Spiel-Log"
        case .fr: return "\(count) joueurs EuroLeague • Cliquez sur un joueur pour sa fiche scouting"
        case .it: return "\(count) giocatori EuroLeague • Clicca su un giocatore per la scheda scouting"
        case .es: return "\(count) jugadores EuroLeague • Haz clic en un jugador para su ficha scouting"
        case .el: return "\(count) Παίκτες EuroLeague • Κλικ σε παίκτη για κάρτα scouting & αγώνες"
        }
    }

    public var doneButtonLabel: String {
        switch language {
        case .en: return "Done"
        case .de: return "Fertig"
        case .fr: return "Terminé"
        case .it: return "Fine"
        case .es: return "Listo"
        case .el: return "Τέλος"
        }
    }

    public var openWindowMenuLabel: String {
        switch language {
        case .en: return "Open Courtside Window"
        case .de: return "Courtside-Fenster öffnen"
        case .fr: return "Ouvrir la fenêtre Courtside"
        case .it: return "Apri finestra Courtside"
        case .es: return "Abrir ventana de Courtside"
        case .el: return "Άνοιγμα παραθύρου Courtside"
        }
    }

    public var quitAppMenuLabel: String {
        switch language {
        case .en: return "Quit EuroLeague Courtside"
        case .de: return "EuroLeague Courtside beenden"
        case .fr: return "Quitter EuroLeague Courtside"
        case .it: return "Esci da EuroLeague Courtside"
        case .es: return "Salir de EuroLeague Courtside"
        case .el: return "Τερματισμός EuroLeague Courtside"
        }
    }

    public var languageFieldLabel: String {
        switch language {
        case .en: return "Language"
        case .de: return "Sprache"
        case .fr: return "Langue"
        case .it: return "Lingua"
        case .es: return "Idioma"
        case .el: return "Γλώσσα"
        }
    }

    public var appearanceFieldLabel: String {
        switch language {
        case .en: return "Appearance"
        case .de: return "Darstellung"
        case .fr: return "Apparence"
        case .it: return "Aspetto"
        case .es: return "Apariencia"
        case .el: return "Εμφάνιση"
        }
    }

    public var widgetsSectionTitle: String {
        switch language {
        case .en: return "macOS Desktop & Notification Center Widgets"
        case .de: return "macOS Schreibtisch- & Mitteilungszentrale-Widgets"
        case .fr: return "Widgets Bureau & Centre de notifications macOS"
        case .it: return "Widget Scrivania e Centro Notifiche macOS"
        case .es: return "Widgets de Escritorio y Centro de notificaciones macOS"
        case .el: return "Widgets Επιφάνειας Εργασίας & Κέντρου Ειδοποιήσεων macOS"
        }
    }

    public var addWidgetFieldLabel: String {
        switch language {
        case .en: return "Add Native Widget"
        case .de: return "Widget hinzufügen"
        case .fr: return "Ajouter un Widget"
        case .it: return "Aggiungi Widget"
        case .es: return "Añadir Widget"
        case .el: return "Προσθήκη Widget"
        }
    }

    public var addWidgetHintText: String {
        switch language {
        case .en: return "Right-click Desktop → Edit Widgets… → EuroLeague Courtside"
        case .de: return "Rechtsklick auf Schreibtisch → Widgets bearbeiten… → EuroLeague Courtside"
        case .fr: return "Clic droit sur le Bureau → Modifier les widgets… → EuroLeague Courtside"
        case .it: return "Clic destro sulla Scrivania → Modifica widget… → EuroLeague Courtside"
        case .es: return "Clic derecho en el Escritorio → Editar widgets… → EuroLeague Courtside"
        case .el: return "Δεξί κλικ στην Επιφάνεια Εργασίας → Επεξεργασία widgets… → EuroLeague Courtside"
        }
    }

    public var availableWidgetsFieldLabel: String {
        switch language {
        case .en: return "Available Widgets"
        case .de: return "Verfügbare Widgets"
        case .fr: return "Widgets disponibles"
        case .it: return "Widget disponibili"
        case .es: return "Widgets disponibles"
        case .el: return "Διαθέσιμα Widgets"
        }
    }

    public var refreshWidgetsButtonLabel: String {
        switch language {
        case .en: return "Refresh Widgets"
        case .de: return "Widgets aktualisieren"
        case .fr: return "Actualiser les widgets"
        case .it: return "Aggiorna widget"
        case .es: return "Actualizar widgets"
        case .el: return "Ανανέωση Widgets"
        }
    }

    public var installInAppsForWidgetsLabel: String {
        switch language {
        case .en: return "Install in /Applications to Enable Widgets"
        case .de: return "In /Applications installieren für Widgets"
        case .fr: return "Installer dans /Applications pour les widgets"
        case .it: return "Installa in /Applications per attivare i widget"
        case .es: return "Instalar en /Applications para activar widgets"
        case .el: return "Εγκατάσταση στο /Applications για Widgets"
        }
    }

    public var installedVersionFieldLabel: String {
        switch language {
        case .en: return "Installed Version"
        case .de: return "Installierte Version"
        case .fr: return "Version installée"
        case .it: return "Versione installata"
        case .es: return "Versión instalada"
        case .el: return "Εγκατεστημένη έκδοση"
        }
    }

    public var statusFieldLabel: String {
        switch language {
        case .en: return "Status"
        case .de: return "Status"
        case .fr: return "État"
        case .it: return "Stato"
        case .es: return "Estado"
        case .el: return "Κατάσταση"
        }
    }

    public var checkingUpdatesLabel: String {
        switch language {
        case .en: return "Checking GitHub Releases…"
        case .de: return "Suche auf GitHub Releases…"
        case .fr: return "Vérification sur GitHub Releases…"
        case .it: return "Controllo GitHub Releases…"
        case .es: return "Comprobando GitHub Releases…"
        case .el: return "Έλεγχος στο GitHub Releases…"
        }
    }

    public var updateAvailablePrefix: String {
        switch language {
        case .en: return "Update Available"
        case .de: return "Update verfügbar"
        case .fr: return "Mise à jour disponible"
        case .it: return "Aggiornamento disponibile"
        case .es: return "Actualización disponible"
        case .el: return "Διαθέσιμη ενημέρωση"
        }
    }

    public var updateAndRelaunchPrefix: String {
        switch language {
        case .en: return "Update & Relaunch"
        case .de: return "Aktualisieren & Neu starten"
        case .fr: return "Mettre à jour & Relancer"
        case .it: return "Aggiorna e Riavvia"
        case .es: return "Actualizar y Reiniciar"
        case .el: return "Ενημέρωση & Επανεκκίνηση"
        }
    }

    public var updatingNowLabel: String {
        switch language {
        case .en: return "Updating…"
        case .de: return "Aktualisiere…"
        case .fr: return "Mise à jour…"
        case .it: return "Aggiornamento…"
        case .es: return "Actualizando…"
        case .el: return "Ενημέρωση…"
        }
    }

    public var statPpgLabel: String {
        switch language {
        case .en: return "Points Per Game (PPG)"
        case .de: return "Punkte pro Spiel (PPG)"
        case .fr: return "Points par Match (PPG)"
        case .it: return "Punti a Partita (PPG)"
        case .es: return "Puntos por Partido (PPG)"
        case .el: return "Πόντοι ανά Αγώνα (PPG)"
        }
    }

    public var statOrtgLabel: String {
        switch language {
        case .en: return "Offensive Rating (ORtg)"
        case .de: return "Offensiv-Rating (ORtg)"
        case .fr: return "Efficacité Offensive (ORtg)"
        case .it: return "Offensive Rating (ORtg)"
        case .es: return "Rating Ofensivo (ORtg)"
        case .el: return "Επιθετική Αξιολόγηση (ORtg)"
        }
    }

    public var statDrtgLabel: String {
        switch language {
        case .en: return "Defensive Rating (Lower = Better)"
        case .de: return "Defensiv-Rating (Niedriger = Besser)"
        case .fr: return "Efficacité Défensive (Bas = Mieux)"
        case .it: return "Defensive Rating (Più basso = Meglio)"
        case .es: return "Rating Defensivo (Menor = Mejor)"
        case .el: return "Αμυντική Αξιολόγηση (Χαμηλότερο = Καλύτερο)"
        }
    }

    public var statThreePtPctLabel: String {
        switch language {
        case .en: return "3-Point %"
        case .de: return "Dreierquote (3P%)"
        case .fr: return "Réussite à 3 Points (%)"
        case .it: return "Percentuale da 3 Punti (%)"
        case .es: return "Acierto en Triples (3P%)"
        case .el: return "Ποσοστό Τριπόντων (3P%)"
        }
    }

    public var statTwoPtPctLabel: String {
        switch language {
        case .en: return "2-Point %"
        case .de: return "Zweierquote (2P%)"
        case .fr: return "Réussite à 2 Points (%)"
        case .it: return "Percentuale da 2 Punti (%)"
        case .es: return "Acierto de 2 Puntos (2P%)"
        case .el: return "Ποσοστό Διπόντων (2P%)"
        }
    }

    public var statReboundRateLabel: String {
        switch language {
        case .en: return "Rebound Rate %"
        case .de: return "Rebound-Quote %"
        case .fr: return "Taux de Rebonds %"
        case .it: return "Percentuale Rimbalzi %"
        case .es: return "Tasa de Rebotes %"
        case .el: return "Ποσοστό Ριμπάουντ %"
        }
    }

    // MARK: - v2.1 Features: Widget Pinning, Live Scorebug, Player H2H, Playoff Simulator & ⌘K Quick Jump

    public var widgetPinClub1Label: String {
        switch language {
        case .en: return "Primary Widget Club"
        case .de: return "Primärer Widget-Verein"
        case .fr: return "Club du Widget Principal"
        case .it: return "Club Widget Principale"
        case .es: return "Club del Widget Principal"
        case .el: return "Ομάδα Κύριου Widget"
        }
    }

    public var widgetPinClub2Label: String {
        switch language {
        case .en: return "2nd Club Widget (Side-by-Side)"
        case .de: return "2. Vereins-Widget (Nebeneinander)"
        case .fr: return "2e Widget Club (Côte à côte)"
        case .it: return "2° Widget Club (Affiancato)"
        case .es: return "2.º Widget de Club (En paralelo)"
        case .el: return "2ο Widget Ομάδας (Δίπλα-δίπλα)"
        }
    }

    public var widgetFollowMyTeamOption: String {
        switch language {
        case .en: return "Follow My Team (Auto)"
        case .de: return "Mein Team folgen (Auto)"
        case .fr: return "Suivre Mon Équipe (Auto)"
        case .it: return "Segui La Mia Squadra (Auto)"
        case .es: return "Seguir a Mi Equipo (Auto)"
        case .el: return "Ακολούθησε την Ομάδα Μου (Αυτόματα)"
        }
    }

    public var secondaryWidgetDisplayName: String {
        switch language {
        case .en: return "Courtside 2nd Club Spotlight"
        case .de: return "Courtside 2. Vereins-Spotlight"
        case .fr: return "Courtside 2e Club en Direct"
        case .it: return "Courtside 2° Club Live"
        case .es: return "Courtside 2.º Club en Vivo"
        case .el: return "Courtside 2η Ομάδα Live"
        }
    }

    public var secondaryWidgetDescription: String {
        switch language {
        case .en: return "Pin a second EuroLeague club side-by-side on your Desktop."
        case .de: return "Zweiten EuroLeague-Verein nebeneinander auf dem Schreibtisch anpinnen."
        case .fr: return "Épinglez un deuxième club EuroLeague sur votre Bureau."
        case .it: return "Fissa un secondo club EuroLeague sulla Scrivania."
        case .es: return "Fija un segundo club de EuroLeague en tu Escritorio."
        case .el: return "Καρφιτσώστε δεύτερη ομάδα EuroLeague στην Επιφάνεια Εργασίας."
        }
    }

    public var popOutScorebugButton: String {
        switch language {
        case .en: return "Live Scorebug"
        case .de: return "Live-Scorebug"
        case .fr: return "Mini-Score Live"
        case .it: return "Mini-Score Live"
        case .es: return "Mini-Marcador Live"
        case .el: return " Μίνι Σκορ Live"
        }
    }

    public var closeScorebugButton: String {
        switch language {
        case .en: return "Close Scorebug"
        case .de: return "Scorebug schließen"
        case .fr: return "Fermer Mini-Score"
        case .it: return "Chiudi Mini-Score"
        case .es: return "Cerrar Mini-Marcador"
        case .el: return "Κλείσιμο Μίνι Σκορ"
        }
    }

    public var lastPlayPrefix: String {
        switch language {
        case .en: return "Last Play"
        case .de: return "Letzte Aktion"
        case .fr: return "Dernière action"
        case .it: return "Ultima azione"
        case .es: return "Última jugada"
        case .el: return "Τελευταία φάση"
        }
    }

    public var playerComparisonHeader: String {
        switch language {
        case .en: return "Player-vs-Player Scouting Studio (H2H)"
        case .de: return "Spieler-gegen-Spieler Scouting-Vergleich (H2H)"
        case .fr: return "Duel Scouting Joueur contre Joueur (H2H)"
        case .it: return "Confronto Scouting Giocatore vs Giocatore (H2H)"
        case .es: return "Duelo Scouting Jugador vs Jugador (H2H)"
        case .el: return "Σύγκριση Παικτών Πρόσωπο με Πρόσωπο (H2H)"
        }
    }

    public var comparePlayerInH2HButton: String {
        switch language {
        case .en: return "Compare in Player H2H"
        case .de: return "Im Spieler-H2H vergleichen"
        case .fr: return "Comparer en Duel H2H"
        case .it: return "Confronta in H2H Giocatori"
        case .es: return "Comparar en Duelo H2H"
        case .el: return "Σύγκριση στο H2H Παικτών"
        }
    }

    public var recentPirFormLabel: String {
        switch language {
        case .en: return "Recent 5-Game PIR Form"
        case .de: return "PIR-Form (Letzte 5 Spiele)"
        case .fr: return "Forme PIR (5 derniers matchs)"
        case .it: return "Forma PIR (Ultime 5 gare)"
        case .es: return "Forma PIR (Últimos 5 partidos)"
        case .el: return "Φόρμα PIR (Τελευταίοι 5 Αγώνες)"
        }
    }

    public var playoffSimulatorHeader: String {
        switch language {
        case .en: return "Interactive Playoff & Play-In Simulator"
        case .de: return "Interaktiver Playoff- & Play-In-Simulator"
        case .fr: return "Simulateur Interactif Playoffs & Play-In"
        case .it: return "Simulatore Interattivo Playoff & Play-In"
        case .es: return "Simulador Interactivo de Playoffs y Play-In"
        case .el: return "Διαδραστικός Προσομοιωτής Playoffs & Play-In"
        }
    }

    public var playoffSimulatorSubtitle: String {
        switch language {
        case .en: return "Click winners on upcoming games to simulate H2H tiebreakers, Top-6 seeds & Play-In matchups"
        case .de: return "Sieger kommender Spiele anklicken, um H2H-Tiebreaker, Top-6-Plätze & Play-In live zu simulieren"
        case .fr: return "Cliquez sur les vainqueurs à venir pour simuler le classement H2H, le Top 6 et le Play-In"
        case .it: return "Clicca sui vincitori delle prossime gare per simulare classifica H2H, Top 6 e Play-In"
        case .es: return "Elige ganadores de próximos partidos para simular desempates H2H, Top 6 y Play-In"
        case .el: return "Επιλέξτε νικητές επόμενων αγώνων για ζωντανή προσομοίωση ισοβαθμιών, 6άδας & Play-In"
        }
    }

    public var autoFillFavoritesSimulatorButton: String {
        switch language {
        case .en: return "Auto-Pick Higher Seeds"
        case .de: return "Favoriten automatisch tippen"
        case .fr: return "Simuler favoris classement"
        case .it: return "Simula favoriti classifica"
        case .es: return "Autocompletar favoritos"
        case .el: return "Αυτόματη επιλογή φαβορί"
        }
    }

    public var resetSimulatorButton: String {
        switch language {
        case .en: return "Reset"
        case .de: return "Zurücksetzen"
        case .fr: return "Réinitialiser"
        case .it: return "Ripristina"
        case .es: return "Reiniciar"
        case .el: return "Επαναφορά"
        }
    }

    public func simulatedPicksBadge(_ count: Int) -> String {
        switch language {
        case .en: return "\(count) Simulated"
        case .de: return "\(count) Simuliert"
        case .fr: return "\(count) Simulés"
        case .it: return "\(count) Simulati"
        case .es: return "\(count) Simulados"
        case .el: return "\(count) Προβλέψεις"
        }
    }

    public var playInShowdownHeader: String {
        switch language {
        case .en: return "Play-In Showdown (#7–#10)"
        case .de: return "Play-In Showdown (#7–#10)"
        case .fr: return "Play-In Showdown (#7–#10)"
        case .it: return "Play-In Showdown (#7–#10)"
        case .es: return "Play-In Showdown (#7–#10)"
        case .el: return "Αγώνες Play-In (#7–#10)"
        }
    }

    public var quickJumpButtonLabel: String {
        switch language {
        case .en: return "Quick Jump"
        case .de: return "Schnellsuche"
        case .fr: return "Accès Rapide"
        case .it: return " Ricerca Rapida"
        case .es: return "Salto Rápido"
        case .el: return "Γρήγορη Αναζήτηση"
        }
    }

    public var quickJumpPlaceholder: String {
        switch language {
        case .en: return "Search 343 players, 20 clubs, games or tools (⌘K)…"
        case .de: return "343 Spieler, 20 Vereine, Spiele oder Tools suchen (⌘K)…"
        case .fr: return "Rechercher 343 joueurs, 20 clubs, matchs ou outils (⌘K)…"
        case .it: return "Cerca 343 giocatori, 20 club, partite o strumenti (⌘K)…"
        case .es: return "Buscar 343 jugadores, 20 clubes, partidos o herramientas (⌘K)…"
        case .el: return "Αναζήτηση 343 παικτών, 20 ομάδων, αγώνων ή εργαλείων (⌘K)…"
        }
    }

    public var quickJumpEmptyMessage: String {
        switch language {
        case .en: return "No matching players, clubs, or games found."
        case .de: return "Keine passenden Spieler, Vereine oder Spiele gefunden."
        case .fr: return "Aucun joueur, club ou match correspondant."
        case .it: return "Nessun giocatore, club o partita trovata."
        case .es: return "No se encontraron jugadores, clubes ni partidos."
        case .el: return "Δεν βρέθηκαν παίκτες, ομάδες ή αγώνες."
        }
    }
}

public enum CourtsideTranslations {
    public static func forLanguage(_ lang: AppLanguage) -> CourtsideStrings {
        switch lang {
        case .en: return en
        case .de: return de
        case .fr: return fr
        case .it: return it
        case .es: return es
        case .el: return el
        }
    }

    public static let en = CourtsideStrings(
        language: .en,
        navMyTeam: "My Team",
        navMatchday: "Match Center",
        navStandings: "Standings",
        navAnalytics: "Analytics",
        navSettings: "Settings",
        liveSyncButton: "⚡ Live Sync",
        searchPlaceholder: "Search clubs or arenas…",
        roundPrefix: "Round",
        filterFavorites: "★ Favorites",
        filterAllGames: "All Games",
        filterLiveOnly: "● Live",
        statusLive: "LIVE",
        statusFinal: "FINAL",
        statusUpcoming: "UPCOMING",
        crunchTimeBadge: "🔥 CRUNCH TIME",
        myTeamHubTitle: "My Team Hub",
        nextTipOffBadge: "NEXT TIP-OFF",
        exportAppleCalendarButton: "Add to Calendar",
        exportSeasonIcsButton: "Export Season .ics",
        activeRosterHeader: "Active Club Roster",
        verifyRosterButton: "✓ Verify Live Roster",
        injuryFit: "Available",
        injuryQuestionable: "Questionable (GTD)",
        injuryOut: "Out (Injured)",
        shotChartTab: "🎯 Shot Chart",
        momentumTab: "📈 Game Flow",
        playByPlayTab: "⚡ Play-by-Play",
        clutchFilterLabel: "🔥 Clutch",
        playerBoxscoreHeader: "Player Boxscore",
        standingsHeader: "EuroLeague Regular Season Standings",
        backToStandingsButton: "← Back to Standings",
        last3GamesHeader: "Last 3 Games",
        next3GamesHeader: "Next 3 Upcoming Games",
        setAsMyTeamButton: "★ Set as My Team",
        seasonLeadersHeader: "EuroLeague Season Leaders",
        teamComparisonHeader: "Head-to-Head Team Comparison",
        playoffProjectionHeader: "Projected Playoff Series (H2H)",
        gameRemindersTitle: "🔔 Game Reminders",
        gameRemindersSubtitle: "macOS notifications for key moments of this game",
        reminderQ1Label: "1st Quarter Result",
        reminderHalftimeLabel: "Halftime Result",
        reminderQ3Label: "3rd Quarter Result",
        reminderCrunchTimeLabel: "Crunch Time (Q4 ≤ 3:00)",
        reminderFinalScoreLabel: "Final Score",
        enableAllRemindersLabel: "Enable All",
        clearRemindersLabel: "Clear All",
        languageSectionTitle: "Language (6 EuroLeague Languages)",
        themeSectionTitle: "Liquid Glass Appearance (Light & Dark)",
        lightModeLabel: "☀️ Daylight Liquid Glass (Default)",
        darkModeLabel: "🌙 Obsidian Liquid Glass",
        menuBarTrackerTitle: "🏀 macOS Menu Bar Live Scoreboard",
        menuBarTrackerSubtitle: "Keep live EuroLeague scores & armed game reminders right in your macOS menu bar",
        notificationChannelsTitle: "macOS Game-Night Notifications",
        tipOffChannelTitle: "Tip-Off Alert (15 min before)",
        scoresChannelTitle: "Quarter, Halftime & Final Scores",
        closeGameChannelTitle: "Crunch-Time Alert (Q4 ≤ 3:00, ≤ 5 pts)",
        sendTestPushButton: "🔔 Send Instant macOS Test Notification",
        updateSectionTitle: "macOS App Updates (GitHub Releases)",
        betaUpdateChannelTitle: "Include Beta & Pre-Release Builds",
        checkForUpdatesButton: "🔄 Check for Updates",
        upToDateLabel: "✓ Up to date",
        onboardingWelcomeTitle: "Welcome to EuroLeague Courtside 2.0 for macOS",
        onboardingWelcomeSubtitle: "Liquid Glass edition • Choose your club, appearance, and live alerts.",
        onboardingPickClubTitle: "1. Choose Your Club (My Team)",
        onboardingAlertsTitle: "2. Menu Bar Live Ticker & Notifications",
        onboardingFinishButton: "Enter Courtside →",
        replayOnboardingButton: "✨ Open Welcome & Club Setup",
        playerProfileTitle: "Player Scouting Card",
        seasonAveragesHeader: "Season Averages",
        shootingSplitsHeader: "Shooting Splits",
        gameLogHeader: "EuroLeague Game Log"
    )

    public static let de = CourtsideStrings(
        language: .de,
        navMyTeam: "Mein Team",
        navMatchday: "Spieltag",
        navStandings: "Tabelle",
        navAnalytics: "Statistiken",
        navSettings: "Einstellungen",
        liveSyncButton: "⚡ Live-Sync",
        searchPlaceholder: "Verein oder Arena suchen…",
        roundPrefix: "Spieltag",
        filterFavorites: "★ Favoriten",
        filterAllGames: "Alle Spiele",
        filterLiveOnly: "● Live",
        statusLive: "LIVE",
        statusFinal: "ENDE",
        statusUpcoming: "GEPLANT",
        crunchTimeBadge: "🔥 CRUNCH-TIME",
        myTeamHubTitle: "Mein Team Zentrale",
        nextTipOffBadge: "NÄCHSTER TIP-OFF",
        exportAppleCalendarButton: "Zum Kalender hinzufügen",
        exportSeasonIcsButton: "Saison .ics Export",
        activeRosterHeader: "Aktiver Kader & Verletztenliste",
        verifyRosterButton: "✓ Kader live prüfen",
        injuryFit: "Einsatzbereit",
        injuryQuestionable: "Fraglich (GTD)",
        injuryOut: "Verletzt (Out)",
        shotChartTab: "🎯 Wurf-Karte",
        momentumTab: "📈 Spielverlauf",
        playByPlayTab: "⚡ Play-by-Play",
        clutchFilterLabel: "🔥 Clutch",
        playerBoxscoreHeader: "Spieler-Boxscore",
        standingsHeader: "EuroLeague Hauptrunden-Tabelle",
        backToStandingsButton: "← Zurück zur Tabelle",
        last3GamesHeader: "Letzte 3 Spiele",
        next3GamesHeader: "Nächste 3 Spiele",
        setAsMyTeamButton: "★ Als Mein Team wählen",
        seasonLeadersHeader: "EuroLeague Saison-Spitzenreiter",
        teamComparisonHeader: "Direkter Team-Vergleich",
        playoffProjectionHeader: "Playoff-Projektion (Direkter Vergleich)",
        gameRemindersTitle: "🔔 Spiel-Erinnerungen",
        gameRemindersSubtitle: "macOS-Mitteilungen für wichtige Momente dieses Spiels",
        reminderQ1Label: "1. Viertel Ergebnis",
        reminderHalftimeLabel: "Halbzeit-Ergebnis",
        reminderQ3Label: "3. Viertel Ergebnis",
        reminderCrunchTimeLabel: "Crunch-Time (Q4 ≤ 3:00)",
        reminderFinalScoreLabel: "Endergebnis",
        enableAllRemindersLabel: "Alle aktivieren",
        clearRemindersLabel: "Alle löschen",
        languageSectionTitle: "Sprache (6 EuroLeague-Sprachen)",
        themeSectionTitle: "Liquid Glass Darstellung (Hell & Dunkel)",
        lightModeLabel: "☀️ Daylight Liquid Glass (Standard)",
        darkModeLabel: "🌙 Obsidian Liquid Glass",
        menuBarTrackerTitle: "🏀 macOS Menüleisten Live-Scoreboard",
        menuBarTrackerSubtitle: "Zeigt laufende EuroLeague-Spielstände & aktive Alarme direkt in der macOS-Menüleiste",
        notificationChannelsTitle: "macOS Spieltags-Mitteilungen",
        tipOffChannelTitle: "Tip-Off-Alarm (15 Min. vorher)",
        scoresChannelTitle: "Viertel-, Halbzeit- & Endergebnisse",
        closeGameChannelTitle: "Crunch-Time-Alarm (Q4 ≤ 3:00, ≤ 5 Pkt.)",
        sendTestPushButton: "🔔 Sofortige macOS Test-Mitteilung senden",
        updateSectionTitle: "macOS App-Updates (GitHub Releases)",
        betaUpdateChannelTitle: "Beta- & Vorab-Versionen einbeziehen",
        checkForUpdatesButton: "🔄 Nach Updates suchen",
        upToDateLabel: "✓ Aktuellste Version installiert",
        onboardingWelcomeTitle: "Willkommen bei EuroLeague Courtside 2.0 für macOS",
        onboardingWelcomeSubtitle: "Liquid Glass Edition • Wähle deinen Club, das Design und Live-Alarme.",
        onboardingPickClubTitle: "1. Wähle deinen Verein (Mein Team)",
        onboardingAlertsTitle: "2. Menüleisten-Ticker & Mitteilungen",
        onboardingFinishButton: "Courtside starten →",
        replayOnboardingButton: "✨ Willkommens- & Club-Setup öffnen",
        playerProfileTitle: "Spieler-Scouting-Karte",
        seasonAveragesHeader: "Saisonschnitt",
        shootingSplitsHeader: "Wurfquoten",
        gameLogHeader: "EuroLeague Spiel-Logbuch"
    )

    public static let fr = CourtsideStrings(
        language: .fr,
        navMyTeam: "Mon Équipe",
        navMatchday: "Matchs",
        navStandings: "Classement",
        navAnalytics: "Stats",
        navSettings: "Réglages",
        liveSyncButton: "⚡ Sync Direct",
        searchPlaceholder: "Rechercher un club…",
        roundPrefix: "Journée",
        filterFavorites: "★ Favoris",
        filterAllGames: "Tous les matchs",
        filterLiveOnly: "● Direct",
        statusLive: "EN DIRECT",
        statusFinal: "TERMINÉ",
        statusUpcoming: "À VENIR",
        crunchTimeBadge: "🔥 CRUNCH TIME",
        myTeamHubTitle: "Espace Mon Club",
        nextTipOffBadge: "PROCHAIN ENTRE-DEUX",
        exportAppleCalendarButton: "Ajouter au Calendrier",
        exportSeasonIcsButton: "Exporter Saison .ics",
        activeRosterHeader: "Effectif Actif & Infirmerie",
        verifyRosterButton: "✓ Vérifier l'effectif",
        injuryFit: "Disponible",
        injuryQuestionable: "Incertain (GTD)",
        injuryOut: "Forfait (Blessé)",
        shotChartTab: "🎯 Carte des Tirs",
        momentumTab: "📈 Dynamique",
        playByPlayTab: "⚡ Action par Action",
        clutchFilterLabel: "🔥 Clutch",
        playerBoxscoreHeader: "Feuille de Stats",
        standingsHeader: "Classement Saison Régulière EuroLeague",
        backToStandingsButton: "← Retour au Classement",
        last3GamesHeader: "3 Derniers Matchs",
        next3GamesHeader: "3 Prochains Matchs",
        setAsMyTeamButton: "★ Définir comme Mon Équipe",
        seasonLeadersHeader: "Leaders de la Saison EuroLeague",
        teamComparisonHeader: "Comparaison Face-à-Face",
        playoffProjectionHeader: "Séries éliminatoires projetées (H2H)",
        gameRemindersTitle: "🔔 Rappels du Match",
        gameRemindersSubtitle: "Notifications macOS pour les moments clés de ce match",
        reminderQ1Label: "Score 1er Quart-Temps",
        reminderHalftimeLabel: "Score à la Mi-Temps",
        reminderQ3Label: "Score 3e Quart-Temps",
        reminderCrunchTimeLabel: "Crunch Time (Q4 ≤ 3:00)",
        reminderFinalScoreLabel: "Score Final",
        enableAllRemindersLabel: "Tout activer",
        clearRemindersLabel: "Tout effacer",
        languageSectionTitle: "Langue (6 langues EuroLeague)",
        themeSectionTitle: "Apparence Liquid Glass (Clair & Sombre)",
        lightModeLabel: "☀️ Liquid Glass Clair (Défaut)",
        darkModeLabel: "🌙 Liquid Glass Sombre",
        menuBarTrackerTitle: "🏀 Score en Direct dans la Barre des Menus",
        menuBarTrackerSubtitle: "Affiche les scores EuroLeague en direct dans la barre des menus macOS",
        notificationChannelsTitle: "Notifications macOS Soir de Match",
        tipOffChannelTitle: "Alerte Entre-deux (15 min avant)",
        scoresChannelTitle: "Scores Quart-Temps, Mi-Temps & Final",
        closeGameChannelTitle: "Alerte Crunch-Time (Q4 ≤ 3:00, ≤ 5 pts)",
        sendTestPushButton: "🔔 Envoyer une notification test macOS",
        updateSectionTitle: "Mises à jour macOS (GitHub Releases)",
        betaUpdateChannelTitle: "Inclure les versions Bêta",
        checkForUpdatesButton: "🔄 Vérifier les mises à jour",
        upToDateLabel: "✓ Version à jour",
        onboardingWelcomeTitle: "Bienvenue sur EuroLeague Courtside 2.0 pour macOS",
        onboardingWelcomeSubtitle: "Édition Liquid Glass • Choisissez votre club, votre thème et vos alertes.",
        onboardingPickClubTitle: "1. Choisissez votre club (Mon Équipe)",
        onboardingAlertsTitle: "2. Barre des menus & Notifications",
        onboardingFinishButton: "Entrer sur le parquet →",
        replayOnboardingButton: "✨ Ouvrir l'accueil & configuration",
        playerProfileTitle: "Fiche Scouting Joueur",
        seasonAveragesHeader: "Moyennes Saison",
        shootingSplitsHeader: "Pourcentages aux Tirs",
        gameLogHeader: "Journal des Matchs EuroLeague"
    )

    public static let it = CourtsideStrings(
        language: .it,
        navMyTeam: "La Mia Squadra",
        navMatchday: "Partite",
        navStandings: "Classifica",
        navAnalytics: "Statistiche",
        navSettings: "Impostazioni",
        liveSyncButton: "⚡ Sync Live",
        searchPlaceholder: "Cerca club o arena…",
        roundPrefix: "Giornata",
        filterFavorites: "★ Preferiti",
        filterAllGames: "Tutte le gare",
        filterLiveOnly: "● Live",
        statusLive: "LIVE",
        statusFinal: "FINALE",
        statusUpcoming: "IN PROGRAMMA",
        crunchTimeBadge: "🔥 CRUNCH TIME",
        myTeamHubTitle: "Hub La Mia Squadra",
        nextTipOffBadge: "PROSSIMA PALLA A DUE",
        exportAppleCalendarButton: "Aggiungi a Calendario",
        exportSeasonIcsButton: "Esporta Stagione .ics",
        activeRosterHeader: "Roster Attivo & Infortuni",
        verifyRosterButton: "✓ Verifica Roster Live",
        injuryFit: "Disponibile",
        injuryQuestionable: "In dubbio (GTD)",
        injuryOut: "Indisponibile",
        shotChartTab: "🎯 Mappa Tiri",
        momentumTab: "📈 Inerzia Gara",
        playByPlayTab: "⚡ Azione per Azione",
        clutchFilterLabel: "🔥 Clutch",
        playerBoxscoreHeader: "Tabellino Giocatori",
        standingsHeader: "Classifica Regular Season EuroLeague",
        backToStandingsButton: "← Torna alla Classifica",
        last3GamesHeader: "Ultime 3 Partite",
        next3GamesHeader: "Prossime 3 Partite",
        setAsMyTeamButton: "★ Imposta come La Mia Squadra",
        seasonLeadersHeader: "Leader Stagionali EuroLeague",
        teamComparisonHeader: "Confronto Diretto Squadre",
        playoffProjectionHeader: "Serie Playoff Proiettate (H2H)",
        gameRemindersTitle: "🔔 Promemoria Partita",
        gameRemindersSubtitle: "Notifiche macOS per i momenti chiave di questa gara",
        reminderQ1Label: "Risultato 1° Quarto",
        reminderHalftimeLabel: "Risultato Intervallo",
        reminderQ3Label: "Risultato 3° Quarto",
        reminderCrunchTimeLabel: "Crunch Time (Q4 ≤ 3:00)",
        reminderFinalScoreLabel: "Risultato Finale",
        enableAllRemindersLabel: "Attiva tutti",
        clearRemindersLabel: "Cancella tutti",
        languageSectionTitle: "Lingua (6 lingue EuroLeague)",
        themeSectionTitle: "Aspetto Liquid Glass (Chiaro & Scuro)",
        lightModeLabel: "☀️ Liquid Glass Chiaro (Predefinito)",
        darkModeLabel: "🌙 Liquid Glass Scuro",
        menuBarTrackerTitle: "🏀 Tabellino Live nella Barra dei Menu",
        menuBarTrackerSubtitle: "Mostra i punteggi EuroLeague in tempo reale nella barra dei menu macOS",
        notificationChannelsTitle: "Notifiche macOS Serata Gara",
        tipOffChannelTitle: "Avviso Palla a Due (15 min prima)",
        scoresChannelTitle: "Punteggi Quarti, Intervallo e Finale",
        closeGameChannelTitle: "Avviso Crunch-Time (Q4 ≤ 3:00, ≤ 5 pt)",
        sendTestPushButton: "🔔 Invia notifica di prova macOS",
        updateSectionTitle: "Aggiornamenti macOS (GitHub Releases)",
        betaUpdateChannelTitle: "Includi versioni Beta",
        checkForUpdatesButton: "🔄 Controlla aggiornamenti",
        upToDateLabel: "✓ Versione aggiornata",
        onboardingWelcomeTitle: "Benvenuto in EuroLeague Courtside 2.0 per macOS",
        onboardingWelcomeSubtitle: "Edizione Liquid Glass • Scegli il tuo club, il tema e gli avvisi live.",
        onboardingPickClubTitle: "1. Scegli il tuo Club (La Mia Squadra)",
        onboardingAlertsTitle: "2. Barra dei menu e Notifiche",
        onboardingFinishButton: "Entra in Courtside →",
        replayOnboardingButton: "✨ Apri configurazione iniziale",
        playerProfileTitle: "Scheda Scouting Giocatore",
        seasonAveragesHeader: "Medie Stagionali",
        shootingSplitsHeader: "Percentuali al Tiro",
        gameLogHeader: "Registro Partite EuroLeague"
    )

    public static let es = CourtsideStrings(
        language: .es,
        navMyTeam: "Mi Equipo",
        navMatchday: "Jornada",
        navStandings: "Clasificación",
        navAnalytics: "Estadísticas",
        navSettings: "Ajustes",
        liveSyncButton: "⚡ Sync en Vivo",
        searchPlaceholder: "Buscar club o pabellón…",
        roundPrefix: "Jornada",
        filterFavorites: "★ Favoritos",
        filterAllGames: "Todos",
        filterLiveOnly: "● En Vivo",
        statusLive: "EN VIVO",
        statusFinal: "FINAL",
        statusUpcoming: "PRÓXIMO",
        crunchTimeBadge: "🔥 CRUNCH TIME",
        myTeamHubTitle: "Centro Mi Equipo",
        nextTipOffBadge: "PRÓXIMO SALTO INICIAL",
        exportAppleCalendarButton: "Añadir al Calendario",
        exportSeasonIcsButton: "Exportar Temporada .ics",
        activeRosterHeader: "Plantilla Activa y Parte Médico",
        verifyRosterButton: "✓ Verificar Plantilla",
        injuryFit: "Disponible",
        injuryQuestionable: "Duda (GTD)",
        injuryOut: "Baja (Lesionado)",
        shotChartTab: "🎯 Mapa de Tiros",
        momentumTab: "📈 Ritmo de Partido",
        playByPlayTab: "⚡ Jugada a Jugada",
        clutchFilterLabel: "🔥 Clutch",
        playerBoxscoreHeader: "Estadísticas de Jugadores",
        standingsHeader: "Clasificación Liga Regular EuroLeague",
        backToStandingsButton: "← Volver a Clasificación",
        last3GamesHeader: "Últimos 3 Partidos",
        next3GamesHeader: "Próximos 3 Partidos",
        setAsMyTeamButton: "★ Elegir como Mi Equipo",
        seasonLeadersHeader: "Líderes de la Temporada EuroLeague",
        teamComparisonHeader: "Comparación Cara a Cara",
        playoffProjectionHeader: "Series de Playoffs Proyectadas (H2H)",
        gameRemindersTitle: "🔔 Recordatorios del Partido",
        gameRemindersSubtitle: "Notificaciones de macOS para momentos clave de este partido",
        reminderQ1Label: "Resultado 1.er Cuarto",
        reminderHalftimeLabel: "Resultado al Descanso",
        reminderQ3Label: "Resultado 3.er Cuarto",
        reminderCrunchTimeLabel: "Crunch Time (Q4 ≤ 3:00)",
        reminderFinalScoreLabel: "Marcador Final",
        enableAllRemindersLabel: "Activar todos",
        clearRemindersLabel: "Borrar todos",
        languageSectionTitle: "Idioma (6 idiomas EuroLeague)",
        themeSectionTitle: "Apariencia Liquid Glass (Claro y Oscuro)",
        lightModeLabel: "☀️ Liquid Glass Claro (Predeterminado)",
        darkModeLabel: "🌙 Liquid Glass Oscuro",
        menuBarTrackerTitle: "🏀 Marcador en Vivo en la Barra de Menús",
        menuBarTrackerSubtitle: "Muestra marcadores EuroLeague en tiempo real en la barra de menús de macOS",
        notificationChannelsTitle: "Notificaciones macOS Día de Partido",
        tipOffChannelTitle: "Alerta de Inicio (15 min antes)",
        scoresChannelTitle: "Marcadores por Cuarto, Descanso y Final",
        closeGameChannelTitle: "Alerta Crunch-Time (Q4 ≤ 3:00, ≤ 5 pts)",
        sendTestPushButton: "🔔 Enviar notificación de prueba macOS",
        updateSectionTitle: "Actualizaciones macOS (GitHub Releases)",
        betaUpdateChannelTitle: "Incluir versiones Beta",
        checkForUpdatesButton: "🔄 Buscar actualizaciones",
        upToDateLabel: "✓ Versión actualizada",
        onboardingWelcomeTitle: "Bienvenido a EuroLeague Courtside 2.0 para macOS",
        onboardingWelcomeSubtitle: "Edición Liquid Glass • Elige tu club, apariencia y alertas en vivo.",
        onboardingPickClubTitle: "1. Elige tu Club (Mi Equipo)",
        onboardingAlertsTitle: "2. Barra de menús y Notificaciones",
        onboardingFinishButton: "Entrar a Courtside →",
        replayOnboardingButton: "✨ Abrir configuración inicial",
        playerProfileTitle: "Ficha Scouting del Jugador",
        seasonAveragesHeader: "Promedios de Temporada",
        shootingSplitsHeader: "Porcentajes de Tiro",
        gameLogHeader: "Registro de Partidos EuroLeague"
    )

    public static let el = CourtsideStrings(
        language: .el,
        navMyTeam: "Η Ομάδα Μου",
        navMatchday: "Αγώνες",
        navStandings: "Βαθμολογία",
        navAnalytics: "Στατιστικά",
        navSettings: "Ρυθμίσεις",
        liveSyncButton: "⚡ Live Sync",
        searchPlaceholder: "Αναζήτηση ομάδας ή γηπέδου…",
        roundPrefix: "Αγωνιστική",
        filterFavorites: "★ Αγαπημένα",
        filterAllGames: "Όλοι οι αγώνες",
        filterLiveOnly: "● Live",
        statusLive: "LIVE",
        statusFinal: "ΤΕΛΙΚΟ",
        statusUpcoming: "ΠΡΟΣΕΧΩΣ",
        crunchTimeBadge: "🔥 CRUNCH TIME",
        myTeamHubTitle: "Κέντρο Ομάδας",
        nextTipOffBadge: "ΕΠΟΜΕΝΟ ΤΖΑΜΠΟΛ",
        exportAppleCalendarButton: "Προσθήκη στο Ημερολόγιο",
        exportSeasonIcsButton: "Εξαγωγή Σεζόν .ics",
        activeRosterHeader: "Ενεργό Ρόστερ & Ιατρικό Δελτίο",
        verifyRosterButton: "✓ Έλεγχος Ρόστερ Live",
        injuryFit: "Διαθέσιμος",
        injuryQuestionable: "Αμφίβολος (GTD)",
        injuryOut: "Εκτός (Τραυματίας)",
        shotChartTab: "🎯 Χάρτης Σουτ",
        momentumTab: "📈 Ροή Αγώνα",
        playByPlayTab: "⚡ Φάση προς Φάση",
        clutchFilterLabel: "🔥 Clutch",
        playerBoxscoreHeader: "Στατιστικά Παικτών",
        standingsHeader: "Βαθμολογία Κανονικής Περιόδου EuroLeague",
        backToStandingsButton: "← Πίσω στη Βαθμολογία",
        last3GamesHeader: "Τελευταίοι 3 Αγώνες",
        next3GamesHeader: "Επόμενοι 3 Αγώνες",
        setAsMyTeamButton: "★ Ορισμός ως Η Ομάδα Μου",
        seasonLeadersHeader: "Κορυφαίοι της Σεζόν EuroLeague",
        teamComparisonHeader: "Σύγκριση Ομάδων (H2H)",
        playoffProjectionHeader: "Προβλεπόμενα Ζευγάρια Playoffs",
        gameRemindersTitle: "🔔 Υπενθυμίσεις Αγώνα",
        gameRemindersSubtitle: "Ειδοποιήσεις macOS για τις κρίσιμες στιγμές του αγώνα",
        reminderQ1Label: "Αποτέλεσμα 1ης Περιόδου",
        reminderHalftimeLabel: "Αποτέλεσμα Ημιχρόνου",
        reminderQ3Label: "Αποτέλεσμα 3ης Περιόδου",
        reminderCrunchTimeLabel: "Crunch Time (Q4 ≤ 3:00)",
        reminderFinalScoreLabel: "Τελικό Σκορ",
        enableAllRemindersLabel: "Ενεργοποίηση όλων",
        clearRemindersLabel: "Καθαρισμός",
        languageSectionTitle: "Γλώσσα (6 Γλώσσες EuroLeague)",
        themeSectionTitle: "Εμφάνιση Liquid Glass (Φωτεινό & Σκοτεινό)",
        lightModeLabel: "☀️ Daylight Liquid Glass (Προεπιλογή)",
        darkModeLabel: "🌙 Obsidian Liquid Glass",
        menuBarTrackerTitle: "🏀 Live Σκορ στη Γραμμή Μενού macOS",
        menuBarTrackerSubtitle: "Ζωντανά σκορ EuroLeague & υπενθυμίσεις στη γραμμή μενού macOS",
        notificationChannelsTitle: "Ειδοποιήσεις macOS Αγωνιστικής",
        tipOffChannelTitle: "Ειδοποίηση Τζάμπολ (15 λεπτά πριν)",
        scoresChannelTitle: "Σκορ Περιόδων, Ημιχρόνου & Τελικό",
        closeGameChannelTitle: "Ειδοποίηση Crunch-Time (Q4 ≤ 3:00, ≤ 5 π.)",
        sendTestPushButton: "🔔 Αποστολή Δοκιμαστικής Ειδοποίησης macOS",
        updateSectionTitle: "Ενημερώσεις macOS (GitHub Releases)",
        betaUpdateChannelTitle: "Συμπερίληψη εκδόσεων Beta",
        checkForUpdatesButton: "🔄 Έλεγχος για Ενημερώσεις",
        upToDateLabel: "✓ Έχετε την τελευταία έκδοση",
        onboardingWelcomeTitle: "Καλωσορίσατε στο EuroLeague Courtside 2.0 για macOS",
        onboardingWelcomeSubtitle: "Έκδοση Liquid Glass • Επιλέξτε ομάδα, θέμα και ζωντανές ειδοποιήσεις.",
        onboardingPickClubTitle: "1. Επιλέξτε την Ομάδα σας",
        onboardingAlertsTitle: "2. Γραμμή Μενού & Ειδοποιήσεις",
        onboardingFinishButton: "Είσοδος στο Courtside →",
        replayOnboardingButton: "✨ Άνοιγμα οδηγού καλωσορίσματος",
        playerProfileTitle: "Κάρτα Scouting Παίκτη",
        seasonAveragesHeader: "Μέσοι Όροι Σεζόν",
        shootingSplitsHeader: "Ποσοστά Ευστοχίας",
        gameLogHeader: "Αρχείο Αγώνων EuroLeague"
    )
}
