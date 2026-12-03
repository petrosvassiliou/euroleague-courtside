# 🏀 EuroLeague Courtside 2.0

**EuroLeague Courtside 2.0** ist eine vollständig native Multi-Plattform-Suite im modernen **Courtside UI Broadcast- & Liquid-Glass-Design** für **macOS (`SwiftUI` + `WidgetKit`, `.dmg` / `.zip`)**, **Googlebook OS (Desktop/Laptop)**, **Android-Tablets**, **Foldables (Falt-Handys)** und **Smartphones** (`.apk` / `.aab`).

[![Latest Release](https://img.shields.io/github/v/release/petrosvassiliou/euroleague-courtside?color=FF6600&label=Release%20v2.0.2%20%E2%80%A2%20macOS%20%26%20Android&logo=github&logoColor=white)](https://github.com/petrosvassiliou/euroleague-courtside/releases/latest)

---

## 📸 High-Resolution Screenshots (`2560 × 1640` Retina)

### 1. Mein Team Hub (Standard-Startansicht – immer beim App-Start)
Beim Öffnen der App startet **EuroLeague Courtside** ausnahmslos im **Mein Team Hub** (`CourtsideDestination.MY_TEAM`) mit Vereins-Umschalter (alle 20 EuroLeague-Clubs inkl. offizieller Wappen), **Nächster Tip-Off Countdown** (`Tage & Stunden`), direktem **Google Kalender / `.ics` Saison-Export** sowie dem live verifizierten **Aktiven Kader** sortiert nach **PIR**.

![Mein Team Hub – Standard-Startansicht](docs/screenshots/01-my-team-hub.png)

---

### 2. Live Match-Center, Half-Court Shot-Chart & PIR-Boxscore
Zweispaltiges Broadcast-Split-View (`ListDetailPaneScaffold`): Links die Spieltags-Übersicht (alle **38 Spieltage / 380 Spiele**) mit Schnellsuche, `[LIVE | Q4 01:42]`-Badges und Viertel-Matrix; rechts gleichzeitig das **Dual-Tone-Scoreboard**, das interaktive **Half-Court Shot-Chart** (`Made` in `#00E676`, `Missed` in `#FF3B5C`) und der sortierbare **Spieler-Boxscore** mit offizieller EuroLeague-**PIR**-Berechnung.

![Live Match-Center & Half-Court Shot-Chart](docs/screenshots/02-live-match-center.png)

---

### 3. EuroLeague Tabelle & Playoff / Play-In Bracket
Echtzeit-Projektion des **Final Four**, der **Playoff-Viertelfinals** (`#1–#6`, grün markiert) und des **Play-In Showdowns** (`#7–#10`, orange markiert) auf Basis der realen Regular-Season-Direktvergleiche neben der vollständigen EuroLeague-Tabelle.

![Playoff & Play-In Bracket sowie EuroLeague Tabelle](docs/screenshots/03-standings-playoff-bracket.png)

---

### 4. Team-Analytics, 5-Achsen-Radar & Saison-Leader
Frei wählbarer Head-to-Head-Teamvergleich (**Team A** in Orange vs. **Team B** in Grün) mit 8 visuellen Statistik-Vergleichsbalken (`S-N`, `PPG`, `OPPG`, `+/- Diff`, `OFF RTG`, `DEF RTG`, `3P%`, `2P% • REB%`), beschriftetem **5-Achsen-Radar-Chart** (Compose `Canvas`) und den aktuellen **PIR-Saison-Leadern**.

![Team-Analytics, 5-Achsen-Radar & Saison-Leader](docs/screenshots/04-analytics-radar-comparison.png)

---

### 5. 6-Sprachen-Lokalisierung & Push-Notification-Studio
Komplette Live-Lokalisierung in **6 Sprachen (`🇬🇧 EN`, `🇩🇪 DE`, `🇫🇷 FR`, `🇮🇹 IT`, `🇪🇸 ES`, `🇬🇷 EL`)** für das gesamte UI sowie alle System-Benachrichtigungen (**Tip-Off-Alarm**, **Halbzeit-/Endergebnisse**, **Crunch-Time Close-Game-Alert**) inklusive sofortigem **Test-Push-Button**.

![Einstellungen, 6-Sprachen-Umschalter & Push-Notification-Studio](docs/screenshots/05-settings-6-languages-push-studio.png)

---

## ✨ Features & Architektur

### 1. Daylight Light Mode (Standard) & Obsidian Dark Mode + Offizielle Vereinswappen
- **Zwei Live-Themes (`CourtsideTheme.kt`):** Heller, kontrastreicher **Daylight Light Mode** als Standardansicht sowie umschaltbarer **Obsidian Broadcast Dark Mode (`#0E0E11` / `#17171C`)** mit warmem EuroLeague-Orange-Akzent (`#FF6600`), Dual-Tone-Verlaufs-Bannern und synchronisiertem Android-Widget.
- **Immer „My Team“ beim Start:** Kaltstart, Prozess-Wiederherstellung, Warmstart aus dem Hintergrund und Launcher-Aufrufe öffnen zuverlässig den **Mein Team Hub** (Tipps auf Spiel-Benachrichtigungen öffnen direkt das betreffende Live-Spiel im Match-Center).
- **Alle EuroLeague-Clubs** mit ihren offiziellen Primär-, Sekundär- und Akzentfarben sowie offiziellen Vereinswappen (`CourtsideClubCrest` in `CourtsideTheme.kt`).
- **Touch- & Desktop-Ergonomie:** Garantierte `48.dp` Touch-Targets kombiniert mit Maus-Hover-Effekten (`Modifier.hoverable()`), `PointerIcon.Hand`, Rechtsklick-Kontextmenü (`isSecondaryPressed`) und Hintergrund-Tastatur-Shortcuts (`Ctrl/Cmd + 1–5`, `F`, `R`, `←`/`→`).

### 2. Adaptives Multi-Device-Layout & Foldables
- **Desktop & Expanded Screens (Googlebook OS):** Linke Broadcast-Sidebar (`CourtsideLeftSidebar`) + mehrspaltiges Dual-Pane Split-View (`ListDetailPaneScaffold`).
- **Foldables (`BookPosture` & `TableTopPosture`):** Automatische Scharnier-Erkennung über Jetpack `WindowInfoTracker` (`FoldingFeature`).
- **Smartphones (`COMPACT`):** Abgedunkelte `NavigationBar` am unteren Bildschirmrand.

### 3. Live-Match-Center, Play-by-Play, Momentum-Chart & Spieler-Scouting (`v1.8.0`)
- **Split-View Match-Center (`MatchCenterScreen.kt`):**
  - Links: Live-Spielkarten mit `[LIVE | Q4 01:42]`-Badge, Vereinswappen und `Q1 Q2 Q3 Q4`-Matrix über alle 38 Spieltage.
  - Rechts (gleichzeitig sichtbar): Dual-Tone-Scoreboard + umschaltbares **Half-Court Shot-Chart** (`Made` in `#00E676`, `Missed` in `#FF3B5C`) & **Game-Flow / Momentum-Chart** (Führungsverlauf & Führungswechsel via Compose `Canvas`) + sortierbare **`Player boxscore ⌄`**-Tabelle & **Live Play-by-Play-Feed** (`live.euroleague.net/api/PlaybyPlay` inkl. Viertel- & Crunch-Time-Filter).
- **Interaktive Spieler-Scouting-Karten (`PlayerProfileDialog.kt`):** Klick auf jeden beliebigen Spieler in **Mein Team**, **Tabellen-Teamseiten**, **Boxscore / Play-by-Play** oder **Analytics** öffnet das Scouting-Profil mit Headshot, Saison-Schnitt, Wurfquoten (`2P%`, `3P%`, `FT%`), PIR-Formkurve und dem rundenweisen **EuroLeague Spiel-Logbuch**.
- **Team-Radar-Vergleich:** Nativ mit Compose `Canvas` gezeichnetes, beschriftetes 5-Achsen-Radar-Chart (`OFF`, `DEF`, `3P%`, `2P%`, `REB%`).

### 4. Zwei Native Kalender-Export-Wege & Native macOS- / Android-Widgets (`v2.0.0`)
1. **Google Kalender & Apple Kalender System-Integration:** `Intent(Intent.ACTION_INSERT)` mit `CalendarContract.Events.CONTENT_URI` unter Android sowie direkter `.ics`-Kalenderimport unter macOS inkl. Arena als `EVENT_LOCATION` und 30-Minuten-Reminder.
2. **RFC 5545 `.ics` Saison-Generator:** Erzeugt eine standardkonforme `.ics`-Datei inkl. `VALARM` (`-PT30M`) für alle Saisonspiele des Lieblingsteams.
3. **Native OS-Widgets (`WidgetKit` unter macOS & `AppWidgetProvider` unter Android):** Zwei eigenständige, zu 100 % systemnative Widgets auf beiden Plattformen (**`Courtside Live & Matchday`** in Small/Medium/Large sowie **`EuroLeague Standings`** mit Top-8 Playoff/Play-In-Zonen), lokalisiert in allen 6 Sprachen mit `courtside://` Deep-Links.
4. **macOS Liquid Glass (`v2.0.0`):** Native macOS-App (`EuroLeague Courtside.app` / `.dmg`) mit `NavigationSplitView`, macOS-Einstellungsfenster (`⌘,`), **Menüleisten-Live-Ticker (`NSStatusItem`)**, direktem Toolbar-Sprachmenü und 1-Klick-Selbst-Updater.

### 5. Spielspezifische & Favoriten-Benachrichtigungen + Sperrbildschirm-Tracker in 6 Sprachen
- **Per-Game Reminders (`Q1`, `Halbzeit`, `Q3`, `Crunch-Time`, `Endergebnis`):** Direkt auf jeder Spielkarte (`🔔`) oder über die 1-Tap-Schnellleiste im Match-Center lassen sich Erinnerungen individuell pro Partie aktivieren – unabhängig von den Favoriten-Clubs.
- **Android Sperrbildschirm Live-Game-Tracker:** Fortlaufende Live-Spielstand-Benachrichtigung auf dem Sperrbildschirm während laufender Spiele der Favoriten oder erinnerter Partien.
- Automatische Hintergrund-Auswertung & deduplizierter Versand für **Tip-Off-Alarme** (15 Min. vor Spielbeginn via `WorkManager`), **Viertel-/Halbzeit-/Endergebnisse** und **Crunch-Time Close-Game-Alerts** (Q4 `< 3:00` Restzeit bei `<= 5` Punkten Differenz) inkl. direktem **Deep-Link ins Live-Spiel** – vollständig lokalisiert in `EN`, `DE`, `FR`, `IT`, `ES` und `EL`.
- Play-Protect-konformer **In-App-Updater** (`CourtsideAppUpdateManager.kt` / `CourtsideLiveEngine.swift`) mit optionalem **Beta- & Pre-Release-Kanal** sowie integriertem **Test-Push-Button** im Einstellungs-Tab.

---

## 🛠️ Tech-Stack
- **Android & Googlebook OS:** 100 % Kotlin, Jetpack Compose, Material 3 Adaptive (`ListDetailPaneScaffold`), Jetpack WindowManager (`androidx.window:window`), Native Android `AppWidgetProvider` (`CourtsideAppWidgetProvider` & `CourtsideStandingsWidgetProvider`)
- **macOS (`14.0+`):** Native Swift 6, SwiftUI & AppKit (`Liquid Glass`), Native `WidgetKit` App Extension (`EuroLeagueCourtsideWidget.appex`), `NSStatusItem` Menüleisten-Ticker
- **Architektur & Persistenz:** Clean Architecture, MVVM / MVI (`CourtsideViewModel`), Room Database v2 & Offline Gamecast Cache v2, Jetpack DataStore, Retrofit + Kotlinx Serialization / `URLSession`
- **CI/CD:** Paralleler GitHub Actions Workflow (`.github/workflows/android-build.yml`) führt bei jedem Push automatisch die Unit-Tests auf Ubuntu & macOS aus, baut die signierten Android-Artefakte (`.apk`, `.aab`) sowie die macOS-Pakete (`.dmg`, `.zip`) und veröffentlicht sie unter [GitHub Releases](https://github.com/petrosvassiliou/euroleague-courtside/releases).
