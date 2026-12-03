package com.euroleague.courtside.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.hoverable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsHoveredAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.KeyboardArrowDown
import androidx.compose.material.icons.filled.MoreHoriz
import androidx.compose.material.icons.filled.NotificationsActive
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.adaptive.ExperimentalMaterial3AdaptiveApi
import androidx.compose.material3.adaptive.layout.AnimatedPane
import androidx.compose.material3.adaptive.layout.ListDetailPaneScaffold
import androidx.compose.material3.adaptive.layout.ListDetailPaneScaffoldRole
import androidx.compose.material3.adaptive.navigation.rememberListDetailPaneScaffoldNavigator
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.PointerEventPass
import androidx.compose.ui.input.pointer.PointerIcon
import androidx.compose.ui.input.pointer.isSecondaryPressed
import androidx.compose.ui.input.pointer.pointerHoverIcon
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.euroleague.courtside.data.repository.EuroLeagueGame
import com.euroleague.courtside.data.repository.EuroLeagueMockRepository
import com.euroleague.courtside.data.repository.EuroLeagueTeam
import com.euroleague.courtside.data.repository.GameStatus
import com.euroleague.courtside.data.repository.PlayerBoxscoreStat
import com.euroleague.courtside.data.repository.ShotAttempt
import com.euroleague.courtside.i18n.LocalCourtsideStrings
import com.euroleague.courtside.ui.theme.CourtsideDesignTokens
import com.euroleague.courtside.notifications.EuroLeagueNotificationManager
import com.euroleague.courtside.notifications.GameReminderType
import com.euroleague.courtside.util.CalendarExportHelper
import kotlinx.coroutines.launch

enum class BoxscoreSortColumn {
    PTS, REB, AST, STL, BLK, PIR
}

/**
 * Courtside UI Design Split-View (`ListDetailPaneScaffold`):
 * - Links: "EuroLeagues" Header mit Search-Pill + Broadcast-Spielkarten (`[LIVE | Q4 01:42]`, Vereins-Wappen links/rechts, `Q1 Q2 Q3 Q4 PIR`-Matrix in der Mitte).
 * - Rechts (gleichzeitig sichtbar ohne versteckte Tabs):
 *   1. Dual-Tone Gradient Scoreboard (`FC Bayern Munich 84 vs 82 Panathinaikos Athens`)
 *   2. Glowing Half-Court Shot-Chart (`Made` grüne Leuchtkreise, `Missed` rote Kreuze)
 *   3. `Player boxscore ⌄` mit leuchtend orangener `PIR`-Spalte (`#FF6600`).
 */
@OptIn(ExperimentalMaterial3AdaptiveApi::class, ExperimentalLayoutApi::class)
@Composable
fun MatchCenterScreen(
    games: List<EuroLeagueGame>,
    selectedRound: Int,
    syncStatus: String = "",
    filterOnlyFavorites: Boolean,
    favoriteTeamIds: Set<String>,
    hingeInBookPosture: Boolean,
    isCompact: Boolean = false,
    useFoldableHeader: Boolean = false,
    notificationManager: EuroLeagueNotificationManager,
    onPreviousRound: () -> Unit,
    onNextRound: () -> Unit,
    onSelectRound: (Int) -> Unit = {},
    onToggleFavoriteFilter: () -> Unit,
    onTriggerLiveRefresh: () -> Unit,
    onLiveScoreTick: () -> Unit = onTriggerLiveRefresh,
    onRefreshSelectedGameStats: (EuroLeagueGame) -> Unit = {},
    onOpenTeamStats: (String) -> Unit,
    deepLinkGameId: String? = null,
    onConsumeDeepLinkGame: () -> Unit = {},
    onClickPlayerRef: (playerId: String, playerName: String, teamId: String) -> Unit = { _, _, _ -> },
    gameRemindersMap: Map<String, Set<GameReminderType>> = emptyMap(),
    onUpdateGameReminders: (EuroLeagueGame, Set<GameReminderType>) -> Unit = { _, _ -> },
    onOpenGameRemindersDialog: (EuroLeagueGame) -> Unit = {}
) {
    val context = LocalContext.current
    val strings = LocalCourtsideStrings.current
    val scope = rememberCoroutineScope()
    val navigator = rememberListDetailPaneScaffoldNavigator<String>()
    var searchQuery by rememberSaveable { mutableStateOf("") }
    var showRoundDropdown by remember { mutableStateOf(false) }
    var filterOnlyLive by rememberSaveable { mutableStateOf(false) }

    BackHandler(enabled = navigator.canNavigateBack()) {
        scope.launch {
            navigator.navigateBack()
        }
    }

    val currentGames by androidx.compose.runtime.rememberUpdatedState(games)

    // Automatischer Echtzeit-Live-Score-Ticker: 5 Sekunden Taktung bei aktiven Live-Spielen (20s im Ruhemodus)
    androidx.compose.runtime.LaunchedEffect(Unit) {
        onLiveScoreTick()
        while (true) {
            val nowMs = System.currentTimeMillis()
            val hasActiveLiveWindow = currentGames.any { g ->
                g.status == GameStatus.LIVE ||
                    (g.status == GameStatus.UPCOMING &&
                        g.tipOffEpochMillis in (nowMs - 4 * 3_600_000L)..(nowMs + 20 * 60_000L))
            }
            kotlinx.coroutines.delay(if (hasActiveLiveWindow) 5_000L else 20_000L)
            onLiveScoreTick()
        }
    }

    val liveGames = remember(games) {
        games.filter { it.status == GameStatus.LIVE }
            .sortedWith(
                compareByDescending<EuroLeagueGame> { it.isCloseGameFourthQuarter }
                    .thenByDescending { it.currentQuarter }
            )
    }

    val roundFinalGames = remember(games, selectedRound) {
        games.filter { it.round == selectedRound && it.status == GameStatus.FINAL }
    }

    val tickerGames = remember(liveGames, roundFinalGames) {
        val liveIds = liveGames.map { it.id }.toSet()
        liveGames + roundFinalGames.filter { it.id !in liveIds }
    }

    androidx.compose.runtime.LaunchedEffect(liveGames.size) {
        if (liveGames.isEmpty() && filterOnlyLive) {
            filterOnlyLive = false
        }
    }

    val availableRounds = remember(games) {
        val roundsFromGames = games.map { it.round }.distinct().sorted()
        if (roundsFromGames.size >= 10) roundsFromGames else (1..38).toList()
    }

    val filteredGames = remember(games, selectedRound, filterOnlyFavorites, filterOnlyLive, favoriteTeamIds, searchQuery) {
        val q = searchQuery.trim().lowercase()
        val basePool = when {
            filterOnlyLive -> games.filter { it.status == GameStatus.LIVE }
            q.isEmpty() -> games.filter { it.round == selectedRound }
            else -> games
        }
        val favAndSearchFiltered = basePool.filter { game ->
            val matchesFav = !filterOnlyFavorites ||
                    favoriteTeamIds.contains(game.homeTeam.id) ||
                    favoriteTeamIds.contains(game.awayTeam.id) ||
                    favoriteTeamIds.contains(game.homeTeam.code) ||
                    favoriteTeamIds.contains(game.awayTeam.code)
            val matchesSearch = q.isEmpty() ||
                    game.homeTeam.name.lowercase().contains(q) ||
                    game.awayTeam.name.lowercase().contains(q) ||
                    game.homeTeam.code.lowercase().contains(q) ||
                    game.awayTeam.code.lowercase().contains(q) ||
                    game.homeTeam.city.lowercase().contains(q) ||
                    game.awayTeam.city.lowercase().contains(q)
            matchesFav && matchesSearch
        }
        val resolvedList = if (q.isEmpty() && filterOnlyFavorites && favAndSearchFiltered.isEmpty()) {
            basePool
        } else {
            favAndSearchFiltered
        }
        // Sortiere laufende LIVE-Spiele immer ganz nach oben, damit Live-Scores sofort im Fokus stehen
        resolvedList.sortedWith(
            compareBy<EuroLeagueGame> {
                when (it.status) {
                    GameStatus.LIVE -> 0
                    GameStatus.FINAL -> 1
                    GameStatus.UPCOMING -> 2
                }
            }.thenByDescending { it.isCloseGameFourthQuarter }
        )
    }

    var activeGameId by rememberSaveable {
        mutableStateOf(
            liveGames.firstOrNull()?.id
                ?: filteredGames.firstOrNull()?.id
                ?: games.firstOrNull()?.id.orEmpty()
        )
    }

    androidx.compose.runtime.LaunchedEffect(selectedRound, filterOnlyLive, filteredGames.size) {
        if (filteredGames.isNotEmpty() && filteredGames.none { it.id == activeGameId }) {
            activeGameId = filteredGames.first().id
        }
    }

    val selectedGame = filteredGames.find { it.id == activeGameId }
        ?: games.find { it.id == activeGameId }
        ?: filteredGames.firstOrNull()
        ?: games.firstOrNull()

    androidx.compose.runtime.LaunchedEffect(deepLinkGameId) {
        if (!deepLinkGameId.isNullOrBlank()) {
            activeGameId = deepLinkGameId
            if (isCompact) {
                navigator.navigateTo(ListDetailPaneScaffoldRole.Detail, deepLinkGameId)
            }
            onConsumeDeepLinkGame()
        }
    }

    val latestSelectedGame by androidx.compose.runtime.rememberUpdatedState(selectedGame)

    androidx.compose.runtime.LaunchedEffect(selectedGame?.id, selectedGame?.status) {
        val initial = latestSelectedGame
        if (initial != null) {
            onRefreshSelectedGameStats(initial)
            while (latestSelectedGame?.status == GameStatus.LIVE) {
                kotlinx.coroutines.delay(5_000L)
                latestSelectedGame?.let { onRefreshSelectedGameStats(it) }
            }
        }
    }

    ListDetailPaneScaffold(
        directive = navigator.scaffoldDirective,
        value = navigator.scaffoldValue,
        modifier = Modifier
            .fillMaxSize()
            .background(CourtsideDesignTokens.ShellObsidian)
            .padding(if (isCompact) 12.dp else 16.dp),
        listPane = {
            AnimatedPane {
                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(end = if (isCompact) 0.dp else 12.dp)
                ) {
                    // Clean Header + Wide Search Box (full-width search on phone & foldable header mode, side-by-side on wide desktop)
                    if (isCompact || useFoldableHeader) {
                        Column(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(bottom = 10.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            if (isCompact && !useFoldableHeader) {
                                Text(
                                    text = strings.matchCenterTitle,
                                    style = MaterialTheme.typography.titleLarge,
                                    fontWeight = FontWeight.ExtraBold,
                                    color = CourtsideDesignTokens.PrimaryText
                                )
                            }
                            OutlinedTextField(
                                value = searchQuery,
                                onValueChange = { searchQuery = it },
                                placeholder = {
                                    Text(
                                        text = "${strings.searchPlaceholder}…",
                                        fontSize = 13.sp,
                                        color = CourtsideDesignTokens.MutedText,
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis
                                    )
                                },
                                leadingIcon = {
                                    Icon(
                                        Icons.Default.Search,
                                        contentDescription = strings.searchPlaceholder,
                                        tint = CourtsideDesignTokens.EuroLeagueOrange,
                                        modifier = Modifier.size(18.dp)
                                    )
                                },
                                trailingIcon = if (searchQuery.isNotEmpty()) {
                                    {
                                        Text(
                                            text = "✕",
                                            color = CourtsideDesignTokens.MutedText,
                                            fontWeight = FontWeight.Bold,
                                            fontSize = 14.sp,
                                            modifier = Modifier
                                                .clickable { searchQuery = "" }
                                                .padding(8.dp)
                                        )
                                    }
                                } else null,
                                singleLine = true,
                                textStyle = MaterialTheme.typography.bodyMedium.copy(
                                    color = CourtsideDesignTokens.PrimaryText,
                                    fontSize = 13.sp
                                ),
                                shape = RoundedCornerShape(14.dp),
                                colors = OutlinedTextFieldDefaults.colors(
                                    focusedContainerColor = CourtsideDesignTokens.PillSurface,
                                    unfocusedContainerColor = CourtsideDesignTokens.PillSurface,
                                    focusedBorderColor = CourtsideDesignTokens.EuroLeagueOrange,
                                    unfocusedBorderColor = CourtsideDesignTokens.SubtleGlassBorder,
                                    focusedTextColor = CourtsideDesignTokens.PrimaryText,
                                    unfocusedTextColor = CourtsideDesignTokens.PrimaryText
                                ),
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .height(50.dp)
                            )
                        }
                    } else {
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(bottom = 10.dp),
                            horizontalArrangement = Arrangement.spacedBy(14.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text(
                                text = strings.matchCenterTitle,
                                style = MaterialTheme.typography.titleLarge,
                                fontWeight = FontWeight.ExtraBold,
                                color = CourtsideDesignTokens.PrimaryText
                            )

                            OutlinedTextField(
                                value = searchQuery,
                                onValueChange = { searchQuery = it },
                                placeholder = {
                                    Text(
                                        text = "${strings.searchPlaceholder}…",
                                        fontSize = 13.sp,
                                        color = CourtsideDesignTokens.MutedText,
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis
                                    )
                                },
                                leadingIcon = {
                                    Icon(
                                        Icons.Default.Search,
                                        contentDescription = strings.searchPlaceholder,
                                        tint = CourtsideDesignTokens.EuroLeagueOrange,
                                        modifier = Modifier.size(18.dp)
                                    )
                                },
                                trailingIcon = if (searchQuery.isNotEmpty()) {
                                    {
                                        Text(
                                            text = "✕",
                                            color = CourtsideDesignTokens.MutedText,
                                            fontWeight = FontWeight.Bold,
                                            fontSize = 14.sp,
                                            modifier = Modifier
                                                .clickable { searchQuery = "" }
                                                .padding(8.dp)
                                        )
                                    }
                                } else null,
                                singleLine = true,
                                textStyle = MaterialTheme.typography.bodyMedium.copy(
                                    color = CourtsideDesignTokens.PrimaryText,
                                    fontSize = 13.sp
                                ),
                                shape = RoundedCornerShape(12.dp),
                                colors = OutlinedTextFieldDefaults.colors(
                                    focusedContainerColor = CourtsideDesignTokens.PillSurface,
                                    unfocusedContainerColor = CourtsideDesignTokens.PillSurface,
                                    focusedBorderColor = CourtsideDesignTokens.EuroLeagueOrange,
                                    unfocusedBorderColor = CourtsideDesignTokens.SubtleGlassBorder,
                                    focusedTextColor = CourtsideDesignTokens.PrimaryText,
                                    unfocusedTextColor = CourtsideDesignTokens.PrimaryText
                                ),
                                modifier = Modifier
                                    .weight(1f)
                                    .height(52.dp)
                            )
                        }
                    }

                    // Round Switcher Bar (1..38) + Live Filter & Favorites Filter Pills
                    FlowRow(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(bottom = 10.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            Surface(
                                color = CourtsideDesignTokens.PillSurface,
                                shape = RoundedCornerShape(8.dp),
                                modifier = Modifier
                                    .border(1.dp, CourtsideDesignTokens.SubtleGlassBorder, RoundedCornerShape(8.dp))
                                    .clickable {
                                        filterOnlyLive = false
                                        onPreviousRound()
                                    }
                                    .pointerHoverIcon(PointerIcon.Hand)
                            ) {
                                Text(
                                    text = "◀",
                                    color = CourtsideDesignTokens.PrimaryText,
                                    fontSize = 12.sp,
                                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp)
                                )
                            }

                            Box {
                                Surface(
                                    color = Color(0x26FF6600),
                                    shape = RoundedCornerShape(8.dp),
                                    modifier = Modifier
                                        .border(1.dp, Color(0x88FF6600), RoundedCornerShape(8.dp))
                                        .clickable { showRoundDropdown = true }
                                        .pointerHoverIcon(PointerIcon.Hand)
                                ) {
                                    Row(
                                        verticalAlignment = Alignment.CenterVertically,
                                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp)
                                    ) {
                                        Text(
                                            text = "${strings.roundPrefix} $selectedRound",
                                            color = CourtsideDesignTokens.EuroLeagueOrange,
                                            fontWeight = FontWeight.ExtraBold,
                                            fontSize = 13.sp
                                        )
                                        Spacer(modifier = Modifier.width(4.dp))
                                        Icon(
                                            Icons.Default.KeyboardArrowDown,
                                            contentDescription = null,
                                            tint = CourtsideDesignTokens.EuroLeagueOrange,
                                            modifier = Modifier.size(16.dp)
                                        )
                                    }
                                }

                                DropdownMenu(
                                    expanded = showRoundDropdown,
                                    onDismissRequest = { showRoundDropdown = false },
                                    modifier = Modifier
                                        .background(CourtsideDesignTokens.PillSurface)
                                        .height(360.dp)
                                ) {
                                    availableRounds.forEach { rnd ->
                                        val roundGames = games.filter { it.round == rnd }
                                        val hasLiveInRound = roundGames.any { it.status == GameStatus.LIVE }
                                        val isPlayedRound = roundGames.any { it.status == GameStatus.FINAL }
                                        DropdownMenuItem(
                                            text = {
                                                Row(
                                                    modifier = Modifier.fillMaxWidth(),
                                                    horizontalArrangement = Arrangement.SpaceBetween,
                                                    verticalAlignment = Alignment.CenterVertically
                                                ) {
                                                    Text(
                                                        text = "${strings.roundPrefix} $rnd",
                                                        color = if (rnd == selectedRound) CourtsideDesignTokens.EuroLeagueOrange else CourtsideDesignTokens.PrimaryText,
                                                        fontWeight = if (rnd == selectedRound) FontWeight.ExtraBold else FontWeight.Medium,
                                                        fontSize = 13.sp
                                                    )
                                                    Spacer(modifier = Modifier.width(12.dp))
                                                    Text(
                                                        text = when {
                                                            hasLiveInRound -> "● ${strings.statusLive}"
                                                            isPlayedRound -> strings.statusFinal
                                                            else -> strings.statusUpcoming
                                                        },
                                                        color = when {
                                                            hasLiveInRound -> Color(0xFFFF4500)
                                                            isPlayedRound -> CourtsideDesignTokens.NeonMadeGreen
                                                            else -> CourtsideDesignTokens.MutedText
                                                        },
                                                        fontSize = 10.sp,
                                                        fontWeight = FontWeight.Bold
                                                    )
                                                }
                                            },
                                            onClick = {
                                                showRoundDropdown = false
                                                filterOnlyLive = false
                                                onSelectRound(rnd)
                                            }
                                        )
                                    }
                                }
                            }

                            Surface(
                                color = CourtsideDesignTokens.PillSurface,
                                shape = RoundedCornerShape(8.dp),
                                modifier = Modifier
                                    .border(1.dp, CourtsideDesignTokens.SubtleGlassBorder, RoundedCornerShape(8.dp))
                                    .clickable {
                                        filterOnlyLive = false
                                        onNextRound()
                                    }
                                    .pointerHoverIcon(PointerIcon.Hand)
                            ) {
                                Text(
                                    text = "▶",
                                    color = CourtsideDesignTokens.PrimaryText,
                                    fontSize = 12.sp,
                                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp)
                                )
                            }
                        }

                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            if (liveGames.isNotEmpty()) {
                                Surface(
                                    color = if (filterOnlyLive) Color(0x38FF4500) else CourtsideDesignTokens.PillSurface,
                                    shape = RoundedCornerShape(8.dp),
                                    modifier = Modifier
                                        .border(
                                            1.dp,
                                            if (filterOnlyLive) Color(0xFFFF4500) else Color(0x66FF4500),
                                            RoundedCornerShape(8.dp)
                                        )
                                        .clickable { filterOnlyLive = !filterOnlyLive }
                                        .pointerHoverIcon(PointerIcon.Hand)
                                ) {
                                    Text(
                                        text = "${strings.filterLiveOnly} (${liveGames.size})",
                                        color = if (filterOnlyLive) Color(0xFFFF5E00) else Color(0xFFFF8A50),
                                        fontSize = 11.sp,
                                        fontWeight = FontWeight.ExtraBold,
                                        modifier = Modifier.padding(horizontal = 9.dp, vertical = 6.dp)
                                    )
                                }
                            }

                            Surface(
                                color = if (filterOnlyFavorites) Color(0x33FF6600) else CourtsideDesignTokens.PillSurface,
                                shape = RoundedCornerShape(8.dp),
                                modifier = Modifier
                                    .border(
                                        1.dp,
                                        if (filterOnlyFavorites) CourtsideDesignTokens.EuroLeagueOrange else CourtsideDesignTokens.SubtleGlassBorder,
                                        RoundedCornerShape(8.dp)
                                    )
                                    .clickable { onToggleFavoriteFilter() }
                                    .pointerHoverIcon(PointerIcon.Hand)
                            ) {
                                Text(
                                    text = if (filterOnlyFavorites) strings.filterFavorites else strings.filterAllGames,
                                    color = if (filterOnlyFavorites) CourtsideDesignTokens.EuroLeagueOrange else CourtsideDesignTokens.SecondaryText,
                                    fontSize = 11.sp,
                                    fontWeight = FontWeight.Bold,
                                    modifier = Modifier.padding(horizontal = 9.dp, vertical = 6.dp)
                                )
                            }
                        }
                    }

                    // Live & Final Scores Ticker Strip direkt auf dem EuroLeague-Screen
                    if (tickerGames.isNotEmpty()) {
                        LiveScoresTickerStrip(
                            tickerGames = tickerGames,
                            activeLiveCount = liveGames.size,
                            selectedGameId = selectedGame?.id,
                            onSelectLiveGame = { tickerGame ->
                                activeGameId = tickerGame.id
                                if (!filterOnlyLive && selectedRound != tickerGame.round) {
                                    onSelectRound(tickerGame.round)
                                }
                                onRefreshSelectedGameStats(tickerGame)
                                scope.launch {
                                    navigator.navigateTo(ListDetailPaneScaffoldRole.Detail, tickerGame.id)
                                }
                            },
                            onManualLiveTick = onLiveScoreTick,
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(bottom = 10.dp)
                        )
                    }

                    LazyColumn(
                        verticalArrangement = Arrangement.spacedBy(12.dp),
                        modifier = Modifier.fillMaxSize()
                    ) {
                        items(filteredGames, key = { it.id }) { game ->
                            MatchSummaryCard(
                                game = game,
                                isSelected = game.id == selectedGame?.id,
                                activeReminders = gameRemindersMap[game.id].orEmpty(),
                                onSelect = {
                                    activeGameId = game.id
                                    onRefreshSelectedGameStats(game)
                                    scope.launch {
                                        navigator.navigateTo(ListDetailPaneScaffoldRole.Detail, game.id)
                                    }
                                },
                                onExportCalendar = {
                                    CalendarExportHelper.exportSingleGameToNativeCalendar(context, game)
                                },
                                onScheduleTipOffAlarm = {
                                    notificationManager.scheduleTipOffAlarm(game, strings.language)
                                },
                                onOpenReminders = {
                                    onOpenGameRemindersDialog(game)
                                },
                                onOpenTeamStats = onOpenTeamStats
                            )
                        }
                    }
                }
            }
        },
        detailPane = {
            AnimatedPane {
                if (selectedGame != null) {
                    val selectedReminders = gameRemindersMap[selectedGame.id].orEmpty()
                    MatchDetailPane(
                        game = selectedGame,
                        isCompact = isCompact,
                        showBackButton = navigator.canNavigateBack(),
                        onBackToGames = {
                            scope.launch {
                                navigator.navigateBack()
                            }
                        },
                        onExportCalendar = {
                            CalendarExportHelper.exportSingleGameToNativeCalendar(context, selectedGame)
                        },
                        onTriggerCloseGameAlert = {
                            when (selectedGame.status) {
                                GameStatus.FINAL -> notificationManager.sendHalftimeOrFinalNotification(
                                    game = selectedGame,
                                    isFinal = true,
                                    language = strings.language
                                )
                                GameStatus.UPCOMING -> notificationManager.scheduleTipOffAlarm(
                                    game = selectedGame,
                                    language = strings.language
                                )
                                GameStatus.LIVE -> {
                                    if (selectedGame.isCloseGameFourthQuarter) {
                                        notificationManager.evaluateAndSendCloseGameAlert(selectedGame, strings.language)
                                    } else {
                                        notificationManager.sendInstantTestPushNotification(selectedGame, strings.language)
                                    }
                                }
                            }
                        },
                        onOpenTeamStats = onOpenTeamStats,
                        onClickPlayerRef = onClickPlayerRef,
                        activeReminders = selectedReminders,
                        onToggleReminder = { type ->
                            val next = if (type in selectedReminders) {
                                selectedReminders - type
                            } else {
                                selectedReminders + type
                            }
                            onUpdateGameReminders(selectedGame, next)
                        },
                        onToggleAllReminders = {
                            val all = GameReminderType.entries.toSet()
                            val next = if (selectedReminders.size == all.size) emptySet() else all
                            onUpdateGameReminders(selectedGame, next)
                        },
                        onOpenRemindersDialog = {
                            onOpenGameRemindersDialog(selectedGame)
                        }
                    )
                }
            }
        }
    )
}

/**
 * Kompakter Live- & Endergebnis-Ticker am oberen Rand des "EuroLeague"-Screens:
 * Zeigt laufende Partien in Echtzeit (Spielstand, Viertel, Restzeit, Crunch-Time-Status)
 * sowie beendete Spiele des Spieltags mit offiziellem Endergebnis (`FINAL`).
 */
@Composable
private fun LiveScoresTickerStrip(
    tickerGames: List<EuroLeagueGame>,
    activeLiveCount: Int,
    selectedGameId: String?,
    onSelectLiveGame: (EuroLeagueGame) -> Unit,
    onManualLiveTick: () -> Unit,
    modifier: Modifier = Modifier
) {
    val strings = LocalCourtsideStrings.current
    val hasActiveLive = activeLiveCount > 0
    val finalCount = tickerGames.count { it.status == GameStatus.FINAL }
    Column(
        modifier = modifier
            .clip(RoundedCornerShape(14.dp))
            .background(CourtsideDesignTokens.ElevatedSurface)
            .border(
                1.dp,
                if (hasActiveLive) Color(0x55FF4500) else Color(0x4400E676),
                RoundedCornerShape(14.dp)
            )
            .padding(horizontal = 10.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                Box(
                    modifier = Modifier
                        .size(8.dp)
                        .clip(CircleShape)
                        .background(if (hasActiveLive) Color(0xFFFF4500) else CourtsideDesignTokens.NeonMadeGreen)
                )
                Text(
                    text = strings.liveScoresHeader,
                    color = CourtsideDesignTokens.PrimaryText,
                    fontWeight = FontWeight.ExtraBold,
                    fontSize = 11.sp
                )
                if (hasActiveLive) {
                    Surface(
                        color = Color(0x33FF4500),
                        shape = RoundedCornerShape(6.dp)
                    ) {
                        Text(
                            text = "$activeLiveCount ${strings.statusLive}",
                            color = CourtsideDesignTokens.EuroLeagueOrange,
                            fontWeight = FontWeight.ExtraBold,
                            fontSize = 10.sp,
                            modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp)
                        )
                    }
                }
                if (finalCount > 0) {
                    Surface(
                        color = Color(0x2600E676),
                        shape = RoundedCornerShape(6.dp)
                    ) {
                        Text(
                            text = "$finalCount ${strings.statusFinal}",
                            color = CourtsideDesignTokens.NeonMadeGreen,
                            fontWeight = FontWeight.ExtraBold,
                            fontSize = 10.sp,
                            modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp)
                        )
                    }
                }
            }

            Surface(
                color = Color(0x28FF6600),
                shape = RoundedCornerShape(6.dp),
                modifier = Modifier
                    .border(1.dp, Color(0x88FF6600), RoundedCornerShape(6.dp))
                    .clickable { onManualLiveTick() }
                    .pointerHoverIcon(PointerIcon.Hand)
            ) {
                Text(
                    text = strings.liveTickButton,
                    color = CourtsideDesignTokens.EuroLeagueOrange,
                    fontWeight = FontWeight.ExtraBold,
                    fontSize = 10.sp,
                    modifier = Modifier.padding(horizontal = 8.dp, vertical = 3.dp)
                )
            }
        }

        LazyRow(
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            modifier = Modifier.fillMaxWidth()
        ) {
            items(tickerGames, key = { "ticker_${it.id}" }) { game ->
                val isSelected = game.id == selectedGameId
                val isLive = game.status == GameStatus.LIVE
                Surface(
                    color = if (isSelected) CourtsideDesignTokens.CardSelectedBase else CourtsideDesignTokens.CardSurface,
                    shape = RoundedCornerShape(10.dp),
                    modifier = Modifier
                        .width(156.dp)
                        .border(
                            width = if (isSelected) 1.5.dp else 1.dp,
                            color = when {
                                isSelected -> CourtsideDesignTokens.EuroLeagueOrange
                                isLive -> Color(0x66FF4500)
                                else -> CourtsideDesignTokens.SubtleGlassBorder
                            },
                            shape = RoundedCornerShape(10.dp)
                        )
                        .clickable { onSelectLiveGame(game) }
                        .pointerHoverIcon(PointerIcon.Hand)
                ) {
                    Column(
                        modifier = Modifier.padding(horizontal = 9.dp, vertical = 7.dp),
                        verticalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            val statusLabel = when (game.status) {
                                GameStatus.LIVE -> "● Q${game.currentQuarter} ${game.remainingClock}"
                                GameStatus.FINAL -> if (game.quarters.otHome != null) {
                                    "${strings.statusFinal} (OT)"
                                } else {
                                    strings.statusFinal
                                }
                                GameStatus.UPCOMING -> strings.statusUpcoming
                            }
                            val statusColor = when (game.status) {
                                GameStatus.LIVE -> Color(0xFFFF5E00)
                                GameStatus.FINAL -> CourtsideDesignTokens.NeonMadeGreen
                                GameStatus.UPCOMING -> CourtsideDesignTokens.MutedText
                            }
                            Text(
                                text = statusLabel,
                                color = statusColor,
                                fontWeight = FontWeight.ExtraBold,
                                fontSize = 10.sp
                            )
                            Text(
                                text = if (game.isCloseGameFourthQuarter) "🔥 Q4" else "R${game.round}",
                                color = if (game.isCloseGameFourthQuarter) Color(0xFFFFB300) else CourtsideDesignTokens.MutedText,
                                fontWeight = FontWeight.Bold,
                                fontSize = 9.sp
                            )
                        }

                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(5.dp)
                            ) {
                                com.euroleague.courtside.ui.theme.CourtsideClubCrest(
                                    team = game.homeTeam,
                                    size = 16.dp
                                )
                                Text(
                                    text = game.homeTeam.code,
                                    color = CourtsideDesignTokens.PrimaryText,
                                    fontWeight = FontWeight.Bold,
                                    fontSize = 11.sp
                                )
                            }
                            Text(
                                text = game.homeScore.toString(),
                                color = if (game.homeScore >= game.awayScore) CourtsideDesignTokens.PrimaryText else CourtsideDesignTokens.MutedText,
                                fontWeight = FontWeight.ExtraBold,
                                fontSize = 12.sp
                            )
                        }

                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(5.dp)
                            ) {
                                com.euroleague.courtside.ui.theme.CourtsideClubCrest(
                                    team = game.awayTeam,
                                    size = 16.dp
                                )
                                Text(
                                    text = game.awayTeam.code,
                                    color = CourtsideDesignTokens.PrimaryText,
                                    fontWeight = FontWeight.Bold,
                                    fontSize = 11.sp
                                )
                            }
                            Text(
                                text = game.awayScore.toString(),
                                color = if (game.awayScore >= game.homeScore) CourtsideDesignTokens.PrimaryText else CourtsideDesignTokens.MutedText,
                                fontWeight = FontWeight.ExtraBold,
                                fontSize = 12.sp
                            )
                        }
                    }
                }
            }
        }
    }
}

private fun formatTipOffDateTime(epochMillis: Long): String {
    return runCatching {
        val formatter = java.time.format.DateTimeFormatter.ofPattern("dd.MM.yyyy • HH:mm")
            .withZone(java.time.ZoneId.systemDefault())
        formatter.format(java.time.Instant.ofEpochMilli(epochMillis))
    }.getOrDefault("")
}

/**
 * Broadcast-Spielkarte im Courtside UI Design:
 * - Oben links: `[LIVE | R10 • Q4 01:42]`, `[ENDE | R10 • 05.11.2026]` bzw. `[GEPLANT | R11 • 12.11.2026 • 19:30]`
 * - Mitte:
 *   - Bei gespielten/laufenden Spielen: Großes Ergebnis (`84 : 82`) + echte Viertelwerte (`Q1 Q2 Q3 Q4`) mit Hervorhebung des aktiven Live-Viertels
 *   - Bei geplanten Spielen (`UPCOMING`): Tip-Off Uhrzeit, Arena & aktuelle Saisonbilanzen (`S-N`) statt künstlicher `0 0 0 0` Werte!
 */
@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun MatchSummaryCard(
    game: EuroLeagueGame,
    isSelected: Boolean,
    activeReminders: Set<GameReminderType> = emptySet(),
    onSelect: () -> Unit,
    onExportCalendar: () -> Unit,
    onScheduleTipOffAlarm: () -> Unit,
    onOpenReminders: () -> Unit = {},
    onOpenTeamStats: (String) -> Unit
) {
    val strings = LocalCourtsideStrings.current
    val interactionSource = remember { MutableInteractionSource() }
    val isHovered by interactionSource.collectIsHoveredAsState()
    var showContextMenu by remember { mutableStateOf(false) }

    val borderColor = when {
        isSelected -> CourtsideDesignTokens.EuroLeagueOrange
        isHovered -> Color(0xFFFF9E40)
        game.status == GameStatus.LIVE -> Color(0x88FF4500)
        else -> CourtsideDesignTokens.SubtleGlassBorder
    }

    val formattedDate = remember(game.tipOffEpochMillis) { formatTipOffDateTime(game.tipOffEpochMillis) }

    Box {
        Card(
            colors = CardDefaults.cardColors(
                containerColor = if (isSelected) CourtsideDesignTokens.CardSelectedBase else CourtsideDesignTokens.CardSurface
            ),
            shape = RoundedCornerShape(18.dp),
            modifier = Modifier
                .fillMaxWidth()
                .border(
                    width = if (isSelected || isHovered || game.status == GameStatus.LIVE) 1.5.dp else 1.dp,
                    color = borderColor,
                    shape = RoundedCornerShape(18.dp)
                )
                .hoverable(interactionSource)
                .pointerHoverIcon(PointerIcon.Hand)
                .pointerInput(game.id) {
                    awaitPointerEventScope {
                        while (true) {
                            val event = awaitPointerEvent(PointerEventPass.Main)
                            if (event.buttons.isSecondaryPressed) {
                                showContextMenu = true
                            }
                        }
                    }
                }
                .combinedClickable(
                    onClick = onSelect,
                    onLongClick = { showContextMenu = true }
                )
        ) {
            Column(modifier = Modifier.padding(14.dp)) {
                // Top Row: Status + Round + Date/Clock Pill + Crunch Time Badge + Three Dots Menu Button
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Row(
                        modifier = Modifier.weight(1f),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        val pillBorderColor = when (game.status) {
                            GameStatus.LIVE -> Color(0x99FF5E00)
                            GameStatus.FINAL -> Color(0x8800E676)
                            GameStatus.UPCOMING -> Color(0xFF3A3A42)
                        }
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            modifier = Modifier
                                .weight(1f, fill = false)
                                .background(CourtsideDesignTokens.ElevatedSurface, RoundedCornerShape(8.dp))
                                .border(1.dp, pillBorderColor, RoundedCornerShape(8.dp))
                                .padding(2.dp)
                        ) {
                            val statusBadgeText = when (game.status) {
                                GameStatus.LIVE -> "● ${strings.statusLive}"
                                GameStatus.FINAL -> if (game.quarters.otHome != null) {
                                    "${strings.statusFinal} (OT)"
                                } else {
                                    strings.statusFinal
                                }
                                GameStatus.UPCOMING -> strings.statusUpcoming
                            }
                            val badgeColor = when (game.status) {
                                GameStatus.LIVE -> Color(0xFFFF4500)
                                GameStatus.FINAL -> Color(0xFF00875A)
                                GameStatus.UPCOMING -> Color(0xFF3A3A42)
                            }
                            Surface(
                                color = badgeColor,
                                shape = RoundedCornerShape(6.dp)
                            ) {
                                Text(
                                    text = statusBadgeText,
                                    color = Color.White,
                                    fontWeight = FontWeight.ExtraBold,
                                    fontSize = 10.sp,
                                    maxLines = 1,
                                    softWrap = false,
                                    modifier = Modifier.padding(horizontal = 7.dp, vertical = 2.dp)
                                )
                            }
                            val metaDetail = when (game.status) {
                                GameStatus.LIVE -> "R${game.round} • Q${game.currentQuarter} ${game.remainingClock}"
                                else -> "R${game.round} • $formattedDate"
                            }
                            Text(
                                text = metaDetail,
                                color = CourtsideDesignTokens.SecondaryText,
                                fontWeight = FontWeight.SemiBold,
                                fontSize = 11.sp,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis,
                                modifier = Modifier.padding(horizontal = 8.dp, vertical = 2.dp)
                            )
                        }

                        if (game.isCloseGameFourthQuarter) {
                            Surface(
                                color = Color(0x33FFB300),
                                shape = RoundedCornerShape(6.dp),
                                modifier = Modifier.border(1.dp, Color(0x88FFB300), RoundedCornerShape(6.dp))
                            ) {
                                Text(
                                    text = strings.crunchTimeBadge,
                                    color = Color(0xFFFFB300),
                                    fontWeight = FontWeight.ExtraBold,
                                    fontSize = 9.sp,
                                    modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp)
                                )
                            }
                        }
                    }

                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        GameReminderBellPill(
                            activeReminders = activeReminders,
                            onClick = onOpenReminders
                        )
                        IconButton(
                            onClick = { showContextMenu = true },
                            modifier = Modifier.size(28.dp)
                        ) {
                            Icon(
                                Icons.Default.MoreHoriz,
                                contentDescription = "Menu",
                                tint = CourtsideDesignTokens.MutedText
                            )
                        }
                    }
                }

                Spacer(modifier = Modifier.height(10.dp))

                // 3-Column Broadcast Layout: Home Crest | Score & Quarters / Tip-Off Info | Away Crest
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    ClubCrestColumn(
                        team = game.homeTeam,
                        modifier = Modifier.weight(3.3f)
                    )

                    val q = game.quarters
                    Column(
                        modifier = Modifier
                            .weight(4.4f)
                            .padding(horizontal = 6.dp),
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        if (game.status == GameStatus.UPCOMING) {
                            // Unplayed scheduled game: Show VS, Season Records & Arena instead of 0-0-0-0
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(8.dp)
                            ) {
                                Text(
                                    text = "${game.homeTeam.wins}${strings.winLetter}-${game.homeTeam.losses}${strings.lossLetter}",
                                    color = CourtsideDesignTokens.SecondaryText,
                                    fontWeight = FontWeight.Bold,
                                    fontSize = 12.sp
                                )
                                Text(
                                    text = "VS",
                                    color = CourtsideDesignTokens.EuroLeagueOrange,
                                    fontWeight = FontWeight.ExtraBold,
                                    fontSize = 16.sp
                                )
                                Text(
                                    text = "${game.awayTeam.wins}${strings.winLetter}-${game.awayTeam.losses}${strings.lossLetter}",
                                    color = CourtsideDesignTokens.SecondaryText,
                                    fontWeight = FontWeight.Bold,
                                    fontSize = 12.sp
                                )
                            }
                            Spacer(modifier = Modifier.height(4.dp))
                            Text(
                                text = game.homeTeam.arena,
                                color = CourtsideDesignTokens.MutedText,
                                fontSize = 11.sp,
                                textAlign = TextAlign.Center
                            )
                        } else {
                            // Played or Live game: Show Score prominently + Q1 Q2 Q3 Q4 (+ OT) breakdown
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(8.dp)
                            ) {
                                Text(
                                    text = game.homeScore.toString(),
                                    color = if (game.homeScore >= game.awayScore) CourtsideDesignTokens.PrimaryText else CourtsideDesignTokens.MutedText,
                                    fontWeight = FontWeight.ExtraBold,
                                    fontSize = 20.sp
                                )
                                Text(
                                    text = ":",
                                    color = CourtsideDesignTokens.EuroLeagueOrange,
                                    fontWeight = FontWeight.ExtraBold,
                                    fontSize = 18.sp
                                )
                                Text(
                                    text = game.awayScore.toString(),
                                    color = if (game.awayScore >= game.homeScore) CourtsideDesignTokens.PrimaryText else CourtsideDesignTokens.MutedText,
                                    fontWeight = FontWeight.ExtraBold,
                                    fontSize = 20.sp
                                )
                            }

                            val hasOvertime = q.otHome != null && q.otAway != null
                            val quarterHeaders = if (hasOvertime) listOf("Q1", "Q2", "Q3", "Q4", "OT") else listOf("Q1", "Q2", "Q3", "Q4")
                            val homePartials = if (hasOvertime) listOf(q.q1Home, q.q2Home, q.q3Home, q.q4Home, q.otHome ?: 0) else listOf(q.q1Home, q.q2Home, q.q3Home, q.q4Home)
                            val awayPartials = if (hasOvertime) listOf(q.q1Away, q.q2Away, q.q3Away, q.q4Away, q.otAway ?: 0) else listOf(q.q1Away, q.q2Away, q.q3Away, q.q4Away)
                            val hasQuarters = (homePartials.sum() + awayPartials.sum()) > 0
                            if (hasQuarters) {
                                Spacer(modifier = Modifier.height(6.dp))
                                Row(modifier = Modifier.fillMaxWidth()) {
                                    quarterHeaders.forEachIndexed { idx, col ->
                                        val isActiveQ = game.status == GameStatus.LIVE && (idx + 1) == game.currentQuarter
                                        Text(
                                            text = col,
                                            color = if (isActiveQ) CourtsideDesignTokens.EuroLeagueOrange else CourtsideDesignTokens.MutedText,
                                            fontWeight = if (isActiveQ) FontWeight.ExtraBold else FontWeight.Normal,
                                            fontSize = 10.sp,
                                            textAlign = TextAlign.Center,
                                            modifier = Modifier.weight(1f)
                                        )
                                    }
                                }
                                Row(modifier = Modifier.fillMaxWidth()) {
                                    homePartials.forEachIndexed { idx, v ->
                                        val isActiveQ = game.status == GameStatus.LIVE && (idx + 1) == game.currentQuarter
                                        val isFutureLiveQ = game.status == GameStatus.LIVE && (idx + 1) > game.currentQuarter && v == 0
                                        Text(
                                            text = if (isFutureLiveQ) "–" else v.toString(),
                                            color = if (isActiveQ) CourtsideDesignTokens.EuroLeagueOrange else CourtsideDesignTokens.PrimaryText,
                                            fontWeight = FontWeight.Bold,
                                            fontSize = 11.sp,
                                            textAlign = TextAlign.Center,
                                            modifier = Modifier.weight(1f)
                                        )
                                    }
                                }
                                Row(modifier = Modifier.fillMaxWidth()) {
                                    awayPartials.forEachIndexed { idx, v ->
                                        val isActiveQ = game.status == GameStatus.LIVE && (idx + 1) == game.currentQuarter
                                        val isFutureLiveQ = game.status == GameStatus.LIVE && (idx + 1) > game.currentQuarter && v == 0
                                        Text(
                                            text = if (isFutureLiveQ) "–" else v.toString(),
                                            color = if (isActiveQ) CourtsideDesignTokens.EuroLeagueOrange else CourtsideDesignTokens.MutedText,
                                            fontWeight = if (isActiveQ) FontWeight.Bold else FontWeight.Medium,
                                            fontSize = 11.sp,
                                            textAlign = TextAlign.Center,
                                            modifier = Modifier.weight(1f)
                                        )
                                    }
                                }
                            }
                        }
                    }

                    ClubCrestColumn(
                        team = game.awayTeam,
                        modifier = Modifier.weight(3.3f)
                    )
                }
            }
        }

        DropdownMenu(
            expanded = showContextMenu,
            onDismissRequest = { showContextMenu = false }
        ) {
            DropdownMenuItem(
                text = { Text(strings.contextExportCalendar) },
                leadingIcon = { Icon(Icons.Default.CalendarMonth, contentDescription = null) },
                onClick = {
                    showContextMenu = false
                    onExportCalendar()
                }
            )
            DropdownMenuItem(
                text = { Text(strings.gameRemindersTitle) },
                leadingIcon = { Icon(Icons.Default.NotificationsActive, contentDescription = null) },
                onClick = {
                    showContextMenu = false
                    onOpenReminders()
                }
            )
            DropdownMenuItem(
                text = { Text(strings.contextScheduleTipOff) },
                leadingIcon = { Icon(Icons.Default.NotificationsActive, contentDescription = null) },
                onClick = {
                    showContextMenu = false
                    onScheduleTipOffAlarm()
                }
            )
            DropdownMenuItem(
                text = { Text("${game.homeTeam.name} • ${strings.contextOpenTeamStatsSuffix}") },
                onClick = {
                    showContextMenu = false
                    onOpenTeamStats(game.homeTeam.id)
                }
            )
        }
    }
}

@Composable
private fun ClubCrestColumn(
    team: EuroLeagueTeam,
    modifier: Modifier = Modifier
) {
    Column(
        modifier = modifier,
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        com.euroleague.courtside.ui.theme.CourtsideClubCrest(
            team = team,
            size = 42.dp
        )
        Spacer(modifier = Modifier.height(6.dp))
        Text(
            text = team.name,
            color = CourtsideDesignTokens.SecondaryText,
            fontSize = 11.sp,
            lineHeight = 14.sp,
            fontWeight = FontWeight.SemiBold,
            textAlign = TextAlign.Center
        )
    }
}

/**
 * Rechte Split-View-Spalte im Courtside UI Design:
 * - Bei gespielten/laufenden Spielen:
 *   1. Dual-Tone Gradient Scoreboard Header
 *   2. Glowing Half-Court Shot-Chart
 *   3. `Player boxscore ⌄` mit leuchtend orangener `PIR`-Spalte
 * - Bei geplanten Spielen (`UPCOMING`):
 *   1. Dual-Tone Matchup Banner mit Tip-Off Datum & Uhrzeit
 *   2. Direkter Team-Statistik-Vorbericht (`PPG`, `OPPG`, `OFF RTG`, `DEF RTG`, `3P%`, `2P%`, `REB%`)
 */
@Composable
private fun MatchDetailPane(
    game: EuroLeagueGame,
    isCompact: Boolean = false,
    showBackButton: Boolean = false,
    onBackToGames: () -> Unit = {},
    onExportCalendar: () -> Unit,
    onTriggerCloseGameAlert: () -> Unit,
    onOpenTeamStats: (String) -> Unit = {},
    onClickPlayerRef: (String, String, String) -> Unit = { _, _, _ -> },
    activeReminders: Set<GameReminderType> = emptySet(),
    onToggleReminder: (GameReminderType) -> Unit = {},
    onToggleAllReminders: () -> Unit = {},
    onOpenRemindersDialog: () -> Unit = {}
) {
    val strings = LocalCourtsideStrings.current
    var sortColumn by rememberSaveable { mutableStateOf(BoxscoreSortColumn.PIR) }
    var sortAscending by rememberSaveable { mutableStateOf(false) }
    var showMomentumChart by rememberSaveable { mutableStateOf(false) }
    var showPlayByPlay by rememberSaveable { mutableStateOf(false) }
    var pbpQuarterFilter by rememberSaveable(game.id) { mutableStateOf(0) }
    var pbpClutchOnly by rememberSaveable(game.id) { mutableStateOf(false) }

    val allPlayByPlay = remember(game.id, game.playByPlay, game.homeScore, game.awayScore, game.status) {
        game.playByPlay.ifEmpty { EuroLeagueMockRepository.buildFallbackPlayByPlayForGame(game) }
    }
    val hasOvertimePlays = remember(game, allPlayByPlay) {
        game.currentQuarter >= 5 || (game.quarters.otHome ?: 0) > 0 || allPlayByPlay.any { it.quarter >= 5 }
    }
    val filteredPlayByPlay = remember(allPlayByPlay, pbpQuarterFilter, pbpClutchOnly) {
        val base = when {
            pbpClutchOnly -> allPlayByPlay.filter { it.isClutchPlay }
            pbpQuarterFilter in 1..5 -> allPlayByPlay.filter { it.quarter == pbpQuarterFilter }
            else -> allPlayByPlay
        }
        base.asReversed()
    }

    val combinedPlayers = remember(game.boxscoreHome, game.boxscoreAway, sortColumn, sortAscending) {
        val all = game.boxscoreHome + game.boxscoreAway
        val comparator = when (sortColumn) {
            BoxscoreSortColumn.PTS -> compareBy<PlayerBoxscoreStat> { it.points }
            BoxscoreSortColumn.REB -> compareBy { it.totalRebounds }
            BoxscoreSortColumn.AST -> compareBy { it.assists }
            BoxscoreSortColumn.STL -> compareBy { it.steals }
            BoxscoreSortColumn.BLK -> compareBy { it.blocks }
            BoxscoreSortColumn.PIR -> compareBy { it.pir }
        }
        if (sortAscending) all.sortedWith(comparator) else all.sortedWith(comparator.reversed())
    }

    if (isCompact || showBackButton) {
        // Smartphone Single-Pane Detail: Zurück-Leiste + einheitlicher vertikaler Scroll-Feed für Scoreboard, Shot-Chart & kompletten Boxscore
        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            verticalArrangement = Arrangement.spacedBy(12.dp),
            contentPadding = PaddingValues(bottom = 16.dp)
        ) {
            if (showBackButton) {
                item {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Surface(
                            color = CourtsideDesignTokens.CardSurface,
                            shape = RoundedCornerShape(10.dp),
                            modifier = Modifier
                                .border(1.dp, Color(0xAAFF6600), RoundedCornerShape(10.dp))
                                .clickable { onBackToGames() }
                                .pointerHoverIcon(PointerIcon.Hand)
                        ) {
                            Text(
                                text = "← ${strings.matchCenterTitle}",
                                color = CourtsideDesignTokens.PrimaryText,
                                fontWeight = FontWeight.Bold,
                                fontSize = 12.sp,
                                modifier = Modifier.padding(horizontal = 14.dp, vertical = 8.dp)
                            )
                        }
                        Text(
                            text = "${strings.roundPrefix} ${game.round}",
                            color = CourtsideDesignTokens.EuroLeagueOrange,
                            fontWeight = FontWeight.ExtraBold,
                            fontSize = 12.sp
                        )
                    }
                }
            }

            item {
                DualToneScoreboardBanner(
                    game = game,
                    isCompact = true,
                    onExportCalendar = onExportCalendar,
                    onTriggerCloseGameAlert = onTriggerCloseGameAlert
                )
            }

            item {
                GameRemindersQuickStrip(
                    activeReminders = activeReminders,
                    onToggleReminder = onToggleReminder,
                    onToggleAll = onToggleAllReminders,
                    onOpenDialog = onOpenRemindersDialog
                )
            }

            if (game.status == GameStatus.UPCOMING) {
                item {
                    val home = game.homeTeam
                    val away = game.awayTeam
                    val previewRows = listOf(
                        Triple("${strings.winsColumn}-${strings.lossesColumn}", "${home.wins}-${home.losses}", "${away.wins}-${away.losses}"),
                        Triple("PPG", "${home.ppg}", "${away.ppg}"),
                        Triple("OPPG", "${home.oppg}", "${away.oppg}"),
                        Triple("OFF RTG", "${home.offensiveRating}", "${away.offensiveRating}"),
                        Triple("DEF RTG", "${home.defensiveRating}", "${away.defensiveRating}"),
                        Triple("3P%", "${home.threePointPct}%", "${away.threePointPct}%"),
                        Triple("2P%", "${home.twoPointPct}%", "${away.twoPointPct}%"),
                        Triple("REB%", "${home.reboundRate}%", "${away.reboundRate}%")
                    )
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(18.dp))
                            .background(CourtsideDesignTokens.ElevatedSurface)
                            .border(1.dp, CourtsideDesignTokens.SubtleGlassBorder, RoundedCornerShape(18.dp))
                            .padding(14.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Text(
                            text = "${home.arena} • ${home.city}",
                            color = CourtsideDesignTokens.EuroLeagueOrange,
                            fontWeight = FontWeight.Bold,
                            fontSize = 12.sp
                        )
                        Text(
                            text = formatTipOffDateTime(game.tipOffEpochMillis),
                            color = CourtsideDesignTokens.SecondaryText,
                            fontWeight = FontWeight.SemiBold,
                            fontSize = 11.sp
                        )
                        HorizontalDivider(color = CourtsideDesignTokens.SubtleGlassBorder)
                        previewRows.forEach { (label, valH, valA) ->
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .background(CourtsideDesignTokens.PillSurface, RoundedCornerShape(10.dp))
                                    .padding(horizontal = 12.dp, vertical = 9.dp),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text(valH, color = CourtsideDesignTokens.PrimaryText, fontWeight = FontWeight.ExtraBold, fontSize = 13.sp, modifier = Modifier.weight(1f))
                                Text(label, color = CourtsideDesignTokens.EuroLeagueOrange, fontWeight = FontWeight.Bold, fontSize = 11.sp, textAlign = TextAlign.Center, modifier = Modifier.weight(1.2f))
                                Text(valA, color = CourtsideDesignTokens.PrimaryText, fontWeight = FontWeight.ExtraBold, fontSize = 13.sp, textAlign = TextAlign.End, modifier = Modifier.weight(1f))
                            }
                        }
                    }
                }
            } else {
                item {
                    CourtVisualModeToggle(
                        showMomentum = showMomentumChart,
                        onSelectMomentum = { showMomentumChart = it },
                        modifier = Modifier.fillMaxWidth()
                    )
                }

                item {
                    if (showMomentumChart) {
                        GameFlowMomentumCard(
                            game = game,
                            events = allPlayByPlay,
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(216.dp)
                        )
                    } else {
                        InteractiveCourtShotChart(
                            shots = game.shots,
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(216.dp)
                        )
                    }
                }

                item {
                    BoxscorePlayByPlayModeToggle(
                        showPlayByPlay = showPlayByPlay,
                        playCount = allPlayByPlay.size,
                        onSelectPlayByPlay = { showPlayByPlay = it },
                        modifier = Modifier.fillMaxWidth()
                    )
                }

                if (showPlayByPlay) {
                    item {
                        PlayByPlayFilterBar(
                            selectedQuarter = pbpQuarterFilter,
                            hasOvertime = hasOvertimePlays,
                            clutchOnly = pbpClutchOnly,
                            onSelectQuarter = { q ->
                                pbpClutchOnly = false
                                pbpQuarterFilter = q
                            },
                            onToggleClutchOnly = { pbpClutchOnly = !pbpClutchOnly }
                        )
                    }

                    itemsIndexed(filteredPlayByPlay, key = { _, ev -> "m_pbp_${ev.id}" }) { _, ev ->
                        PlayByPlayEventRow(
                            event = ev,
                            game = game,
                            onClickPlayer = onClickPlayerRef
                        )
                    }
                } else {
                    item {
                        Column(modifier = Modifier.fillMaxWidth()) {
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(vertical = 4.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text(
                                    text = strings.playerColumn,
                                    modifier = Modifier.weight(2.7f),
                                    color = CourtsideDesignTokens.MutedText,
                                    fontSize = 11.sp
                                )
                                BoxscoreSortColumn.entries.forEach { col ->
                                    val isPir = col == BoxscoreSortColumn.PIR
                                    Text(
                                        text = if (isPir) "PIR ⌄" else col.name,
                                        modifier = Modifier
                                            .weight(1f)
                                            .clickable {
                                                if (sortColumn == col) sortAscending = !sortAscending
                                                else {
                                                    sortColumn = col
                                                    sortAscending = false
                                                }
                                            },
                                        textAlign = if (isPir) TextAlign.End else TextAlign.Center,
                                        color = if (isPir || sortColumn == col) CourtsideDesignTokens.EuroLeagueOrange else CourtsideDesignTokens.MutedText,
                                        fontWeight = if (isPir || sortColumn == col) FontWeight.Bold else FontWeight.Medium,
                                        fontSize = 11.sp
                                    )
                                }
                            }
                            HorizontalDivider(color = CourtsideDesignTokens.SubtleGlassBorder)
                        }
                    }

                    itemsIndexed(combinedPlayers, key = { index, item -> "m_${item.teamId}_${item.playerId}_$index" }) { index, row ->
                        Column(modifier = Modifier.fillMaxWidth()) {
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clickable { onClickPlayerRef(row.playerId, row.playerName, row.teamId) }
                                    .pointerHoverIcon(PointerIcon.Hand)
                                    .padding(vertical = 6.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text(
                                    text = "${index + 1}. #${row.jerseyNumber} ${row.playerName}",
                                    modifier = Modifier.weight(3.1f).padding(end = 4.dp),
                                    color = CourtsideDesignTokens.SecondaryText,
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.Medium
                                )
                                StatValueCell(row.points.toString(), Modifier.weight(1f))
                                StatValueCell(row.totalRebounds.toString(), Modifier.weight(1f))
                                StatValueCell(row.assists.toString(), Modifier.weight(1f))
                                StatValueCell(row.steals.toString(), Modifier.weight(1f))
                                StatValueCell(row.blocks.toString(), Modifier.weight(1f))
                                Text(
                                    text = row.pir.toString(),
                                    modifier = Modifier.weight(1f),
                                    textAlign = TextAlign.End,
                                    color = CourtsideDesignTokens.EuroLeagueOrange,
                                    fontWeight = FontWeight.ExtraBold,
                                    fontSize = 12.sp
                                )
                            }
                            HorizontalDivider(color = CourtsideDesignTokens.DividerSubtle)
                        }
                    }
                }
            }
        }
    } else {
        Column(
            modifier = Modifier.fillMaxSize(),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            // 1. Top Dual-Tone Gradient Scoreboard Banner + Per-Game Reminders Bar
            DualToneScoreboardBanner(
                game = game,
                onExportCalendar = onExportCalendar,
                onTriggerCloseGameAlert = onTriggerCloseGameAlert
            )

            GameRemindersQuickStrip(
                activeReminders = activeReminders,
                onToggleReminder = onToggleReminder,
                onToggleAll = onToggleAllReminders,
                onOpenDialog = onOpenRemindersDialog
            )

            if (game.status == GameStatus.UPCOMING) {
                // Vorbericht & Direkter Team-Vergleich für geplante Spiele (keine erfundenen Boxscores!)
                UpcomingMatchPreviewCard(
                    game = game,
                    onExportCalendar = onExportCalendar,
                    onOpenTeamStats = onOpenTeamStats,
                    modifier = Modifier
                        .fillMaxWidth()
                        .weight(1f)
                )
            } else {
                // 2. Visual Mode Switcher + Shot Chart / Game Flow Momentum Curve
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .weight(1.08f),
                    verticalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    CourtVisualModeToggle(
                        showMomentum = showMomentumChart,
                        onSelectMomentum = { showMomentumChart = it },
                        modifier = Modifier.fillMaxWidth()
                    )
                    if (showMomentumChart) {
                        GameFlowMomentumCard(
                            game = game,
                            events = allPlayByPlay,
                            modifier = Modifier
                                .fillMaxWidth()
                                .weight(1f)
                        )
                    } else {
                        InteractiveCourtShotChart(
                            shots = game.shots,
                            modifier = Modifier
                                .fillMaxWidth()
                                .weight(1f)
                        )
                    }
                }

                // 3. Sleek Player Boxscore / Live Play-by-Play Feed
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .weight(1.05f),
                    verticalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    BoxscorePlayByPlayModeToggle(
                        showPlayByPlay = showPlayByPlay,
                        playCount = allPlayByPlay.size,
                        onSelectPlayByPlay = { showPlayByPlay = it },
                        modifier = Modifier.fillMaxWidth()
                    )

                    if (showPlayByPlay) {
                        PlayByPlayFilterBar(
                            selectedQuarter = pbpQuarterFilter,
                            hasOvertime = hasOvertimePlays,
                            clutchOnly = pbpClutchOnly,
                            onSelectQuarter = { q ->
                                pbpClutchOnly = false
                                pbpQuarterFilter = q
                            },
                            onToggleClutchOnly = { pbpClutchOnly = !pbpClutchOnly }
                        )

                        LazyColumn(modifier = Modifier.fillMaxSize()) {
                            itemsIndexed(filteredPlayByPlay, key = { _, ev -> "d_pbp_${ev.id}" }) { _, ev ->
                                PlayByPlayEventRow(
                                    event = ev,
                                    game = game,
                                    onClickPlayer = onClickPlayerRef
                                )
                            }
                        }
                    } else {
                        SortableBoxscoreTable(
                            stats = combinedPlayers,
                            sortColumn = sortColumn,
                            sortAscending = sortAscending,
                            onSortChange = { col ->
                                if (sortColumn == col) sortAscending = !sortAscending
                                else {
                                    sortColumn = col
                                    sortAscending = false
                                }
                            },
                            onClickPlayer = { row ->
                                onClickPlayerRef(row.playerId, row.playerName, row.teamId)
                            }
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun UpcomingMatchPreviewCard(
    game: EuroLeagueGame,
    onExportCalendar: () -> Unit,
    onOpenTeamStats: (String) -> Unit,
    modifier: Modifier = Modifier
) {
    val strings = LocalCourtsideStrings.current
    val home = game.homeTeam
    val away = game.awayTeam
    val ppgH = home.ppg
    val ppgA = away.ppg
    val oppgH = home.oppg
    val oppgA = away.oppg

    val rows = listOf(
        Triple("${strings.winsColumn}-${strings.lossesColumn}", "${home.wins}-${home.losses}", "${away.wins}-${away.losses}"),
        Triple("PPG", "$ppgH", "$ppgA"),
        Triple("OPPG", "$oppgH", "$oppgA"),
        Triple("OFF RTG", "${home.offensiveRating}", "${away.offensiveRating}"),
        Triple("DEF RTG", "${home.defensiveRating}", "${away.defensiveRating}"),
        Triple("3P%", "${home.threePointPct}%", "${away.threePointPct}%"),
        Triple("2P%", "${home.twoPointPct}%", "${away.twoPointPct}%"),
        Triple("REB%", "${home.reboundRate}%", "${away.reboundRate}%")
    )

    Column(
        modifier = modifier
            .clip(RoundedCornerShape(18.dp))
            .background(CourtsideDesignTokens.ElevatedSurface)
            .border(1.dp, CourtsideDesignTokens.SubtleGlassBorder, RoundedCornerShape(18.dp))
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(
                text = "${home.arena} • ${home.city}",
                color = CourtsideDesignTokens.EuroLeagueOrange,
                fontWeight = FontWeight.Bold,
                fontSize = 13.sp
            )
            Text(
                text = formatTipOffDateTime(game.tipOffEpochMillis),
                color = CourtsideDesignTokens.SecondaryText,
                fontWeight = FontWeight.SemiBold,
                fontSize = 12.sp
            )
        }

        HorizontalDivider(color = CourtsideDesignTokens.SubtleGlassBorder)

        LazyColumn(
            verticalArrangement = Arrangement.spacedBy(10.dp),
            modifier = Modifier.weight(1f)
        ) {
            items(rows) { (label, valH, valA) ->
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .background(CourtsideDesignTokens.PillSurface, RoundedCornerShape(10.dp))
                        .padding(horizontal = 14.dp, vertical = 10.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = valH,
                        color = CourtsideDesignTokens.PrimaryText,
                        fontWeight = FontWeight.ExtraBold,
                        fontSize = 14.sp,
                        modifier = Modifier.weight(1f)
                    )
                    Text(
                        text = label,
                        color = CourtsideDesignTokens.EuroLeagueOrange,
                        fontWeight = FontWeight.Bold,
                        fontSize = 12.sp,
                        textAlign = TextAlign.Center,
                        modifier = Modifier.weight(1.2f)
                    )
                    Text(
                        text = valA,
                        color = CourtsideDesignTokens.PrimaryText,
                        fontWeight = FontWeight.ExtraBold,
                        fontSize = 14.sp,
                        textAlign = TextAlign.End,
                        modifier = Modifier.weight(1f)
                    )
                }
            }
        }
    }
}

@Composable
private fun DualToneScoreboardBanner(
    game: EuroLeagueGame,
    isCompact: Boolean = false,
    onExportCalendar: () -> Unit,
    onTriggerCloseGameAlert: () -> Unit
) {
    val strings = LocalCourtsideStrings.current
    BoxWithConstraints(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(18.dp))
            .background(
                Brush.horizontalGradient(
                    colors = listOf(
                        game.homeTeam.primaryColor.copy(alpha = CourtsideDesignTokens.BannerClubAlpha),
                        CourtsideDesignTokens.BannerCenterSurface,
                        game.awayTeam.primaryColor.copy(alpha = CourtsideDesignTokens.BannerClubAlpha)
                    )
                )
            )
            .border(1.dp, CourtsideDesignTokens.SubtleGlassBorder, RoundedCornerShape(18.dp))
            .clickable { onExportCalendar() }
            .padding(horizontal = if (isCompact) 12.dp else 16.dp, vertical = 12.dp)
    ) {
        val stackClubCrestAboveName = isCompact || maxWidth < 480.dp
        Column(
            modifier = Modifier.fillMaxWidth(),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Surface(
                color = if (game.status == GameStatus.LIVE) Color(0x24FF4500) else CourtsideDesignTokens.ElevatedSurface,
                shape = RoundedCornerShape(6.dp),
                modifier = Modifier
                    .border(
                        width = 1.dp,
                        color = if (game.status == GameStatus.LIVE) Color(0x99FF5E00) else Color.Transparent,
                        shape = RoundedCornerShape(6.dp)
                    )
                    .clickable { onTriggerCloseGameAlert() }
            ) {
                val topPillText = when (game.status) {
                    GameStatus.LIVE -> {
                        val base = "● ${strings.statusLive} • R${game.round} • Q${game.currentQuarter} ${game.remainingClock}"
                        if (game.isCloseGameFourthQuarter) "$base • ${strings.crunchTimeBadge}" else base
                    }
                    GameStatus.FINAL -> "${strings.statusFinal} • ${strings.roundPrefix.uppercase()} ${game.round} • ${formatTipOffDateTime(game.tipOffEpochMillis)}"
                    GameStatus.UPCOMING -> "${strings.statusUpcoming} • ${strings.roundPrefix.uppercase()} ${game.round} • ${formatTipOffDateTime(game.tipOffEpochMillis)}"
                }
                Text(
                    text = topPillText,
                    color = if (game.status == GameStatus.LIVE) CourtsideDesignTokens.EuroLeagueOrange else CourtsideDesignTokens.SecondaryText,
                    fontSize = if (isCompact) 10.sp else 11.sp,
                    fontWeight = FontWeight.Bold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 3.dp)
                )
            }

            Spacer(modifier = Modifier.height(10.dp))

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                if (stackClubCrestAboveName) {
                    Column(
                        horizontalAlignment = Alignment.CenterHorizontally,
                        modifier = Modifier.weight(1f)
                    ) {
                        com.euroleague.courtside.ui.theme.CourtsideClubCrest(
                            team = game.homeTeam,
                            size = 38.dp
                        )
                        Spacer(modifier = Modifier.height(5.dp))
                        Text(
                            text = game.homeTeam.name,
                            color = CourtsideDesignTokens.PrimaryText,
                            fontWeight = FontWeight.Bold,
                            fontSize = 11.5.sp,
                            lineHeight = 14.sp,
                            textAlign = TextAlign.Center,
                            maxLines = 2,
                            overflow = TextOverflow.Ellipsis
                        )
                    }
                } else {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(10.dp),
                        modifier = Modifier.weight(1f)
                    ) {
                        com.euroleague.courtside.ui.theme.CourtsideClubCrest(
                            team = game.homeTeam,
                            size = 38.dp
                        )
                        Text(
                            text = game.homeTeam.name,
                            color = CourtsideDesignTokens.PrimaryText,
                            fontWeight = FontWeight.SemiBold,
                            fontSize = 13.sp,
                            lineHeight = 15.sp,
                            maxLines = 2,
                            overflow = TextOverflow.Ellipsis
                        )
                    }
                }

                if (game.status == GameStatus.UPCOMING) {
                    Column(
                        horizontalAlignment = Alignment.CenterHorizontally,
                        modifier = Modifier.padding(horizontal = 8.dp)
                    ) {
                        Text(
                            text = "VS",
                            color = CourtsideDesignTokens.EuroLeagueOrange,
                            fontWeight = FontWeight.ExtraBold,
                            fontSize = if (isCompact) 17.sp else 20.sp
                        )
                        Text(
                            text = "${game.homeTeam.wins}-${game.homeTeam.losses}  |  ${game.awayTeam.wins}-${game.awayTeam.losses}",
                            color = CourtsideDesignTokens.SecondaryText,
                            fontSize = if (isCompact) 10.sp else 11.sp,
                            fontWeight = FontWeight.SemiBold
                        )
                    }
                } else {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(if (isCompact) 6.dp else 8.dp),
                        modifier = Modifier.padding(horizontal = 8.dp)
                    ) {
                        Text(
                            text = game.homeScore.toString(),
                            color = CourtsideDesignTokens.PrimaryText,
                            fontWeight = FontWeight.ExtraBold,
                            fontSize = if (isCompact) 22.sp else 27.sp
                        )
                        Text(
                            text = ":",
                            color = CourtsideDesignTokens.EuroLeagueOrange,
                            fontWeight = FontWeight.Bold,
                            fontSize = if (isCompact) 18.sp else 20.sp
                        )
                        Text(
                            text = game.awayScore.toString(),
                            color = CourtsideDesignTokens.PrimaryText,
                            fontWeight = FontWeight.ExtraBold,
                            fontSize = if (isCompact) 22.sp else 27.sp
                        )
                    }
                }

                if (stackClubCrestAboveName) {
                    Column(
                        horizontalAlignment = Alignment.CenterHorizontally,
                        modifier = Modifier.weight(1f)
                    ) {
                        com.euroleague.courtside.ui.theme.CourtsideClubCrest(
                            team = game.awayTeam,
                            size = 38.dp
                        )
                        Spacer(modifier = Modifier.height(5.dp))
                        Text(
                            text = game.awayTeam.name,
                            color = CourtsideDesignTokens.PrimaryText,
                            fontWeight = FontWeight.Bold,
                            fontSize = 11.5.sp,
                            lineHeight = 14.sp,
                            textAlign = TextAlign.Center,
                            maxLines = 2,
                            overflow = TextOverflow.Ellipsis
                        )
                    }
                } else {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.End,
                        modifier = Modifier.weight(1f)
                    ) {
                        Text(
                            text = game.awayTeam.name,
                            color = CourtsideDesignTokens.PrimaryText,
                            fontWeight = FontWeight.SemiBold,
                            fontSize = 13.sp,
                            lineHeight = 15.sp,
                            textAlign = TextAlign.End,
                            maxLines = 2,
                            overflow = TextOverflow.Ellipsis,
                            modifier = Modifier.weight(1f, fill = false)
                        )
                        Spacer(modifier = Modifier.width(10.dp))
                        com.euroleague.courtside.ui.theme.CourtsideClubCrest(
                            team = game.awayTeam,
                            size = 38.dp
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun ClubCrestBadgeSmall(team: EuroLeagueTeam) {
    com.euroleague.courtside.ui.theme.CourtsideClubCrest(
        team = team,
        size = 38.dp
    )
}

/**
 * Glowing Half-Court Shot-Chart (`Canvas`) im Courtside UI Design:
 * - Warmes orangenes Leuchten links & smaragdgrünes Leuchten rechts
 * - Leuchtend grüne Kreise (`#00E676`) für `Made` und rote Kreuze (`#FF3B5C`) für `Missed`.
 */
@Composable
private fun InteractiveCourtShotChart(
    shots: List<ShotAttempt>,
    modifier: Modifier = Modifier
) {
    val strings = LocalCourtsideStrings.current
    Column(
        modifier = modifier
            .clip(RoundedCornerShape(18.dp))
            .background(CourtsideDesignTokens.ElevatedSurface)
            .border(1.dp, CourtsideDesignTokens.SubtleGlassBorder, RoundedCornerShape(18.dp))
            .padding(12.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Box(modifier = Modifier.weight(1f).fillMaxWidth()) {
            Canvas(modifier = Modifier.fillMaxSize()) {
                val w = size.width
                val h = size.height

                // Left Orange Ambient Glow & Right Emerald Ambient Glow
                drawCircle(
                    brush = Brush.radialGradient(
                        colors = listOf(Color(0x38FF5E00), Color.Transparent),
                        center = Offset(w * 0.15f, h * 0.45f),
                        radius = w * 0.45f
                    ),
                    center = Offset(w * 0.15f, h * 0.45f),
                    radius = w * 0.45f
                )
                drawCircle(
                    brush = Brush.radialGradient(
                        colors = listOf(Color(0x3000D26E), Color.Transparent),
                        center = Offset(w * 0.85f, h * 0.45f),
                        radius = w * 0.45f
                    ),
                    center = Offset(w * 0.85f, h * 0.45f),
                    radius = w * 0.45f
                )

                val lineColor = CourtsideDesignTokens.ChartGridStrong
                drawRect(color = lineColor, style = Stroke(width = 2f))

                // Outer & Inner Key
                val keyW = w * 0.28f
                val keyH = h * 0.56f
                drawRect(
                    color = lineColor,
                    topLeft = Offset((w - keyW) / 2f, 0f),
                    size = Size(keyW, keyH),
                    style = Stroke(width = 2f)
                )

                val innerW = w * 0.18f
                drawRect(
                    color = lineColor,
                    topLeft = Offset((w - innerW) / 2f, 0f),
                    size = Size(innerW, keyH),
                    style = Stroke(width = 2f)
                )

                // Free-throw circle
                drawCircle(
                    color = lineColor,
                    radius = innerW / 2f,
                    center = Offset(w / 2f, keyH),
                    style = Stroke(width = 2f)
                )

                // Orange Hoop at Top Center
                val hoopCenter = Offset(w / 2f, h * 0.10f)
                drawCircle(
                    color = CourtsideDesignTokens.EuroLeagueOrange,
                    radius = 9f,
                    center = hoopCenter,
                    style = Stroke(width = 3.5f)
                )

                // 3-Point Arc
                val arcW = w * 0.78f
                val arcH = h * 0.78f
                drawArc(
                    color = lineColor,
                    startAngle = 12f,
                    sweepAngle = 156f,
                    useCenter = false,
                    topLeft = Offset((w - arcW) / 2f, -arcH * 0.22f),
                    size = Size(arcW, arcH),
                    style = Stroke(width = 2.2f)
                )

                // Plot Shots: Neon Green Glowing Circle (Made) vs Red Cross 'X' (Missed)
                shots.forEach { shot ->
                    val pos = Offset(shot.courtX * w, shot.courtY * h)
                    if (shot.made) {
                        drawCircle(
                            color = Color(0x4400E676),
                            radius = 16f,
                            center = pos
                        )
                        drawCircle(
                            color = CourtsideDesignTokens.NeonMadeGreen,
                            radius = 9f,
                            center = pos,
                            style = Stroke(width = 3f)
                        )
                        drawCircle(
                            color = CourtsideDesignTokens.NeonMadeGreen,
                            radius = 3.5f,
                            center = pos
                        )
                    } else {
                        val r = 7f
                        drawLine(
                            color = CourtsideDesignTokens.NeonMissedRed,
                            start = Offset(pos.x - r, pos.y - r),
                            end = Offset(pos.x + r, pos.y + r),
                            strokeWidth = 3f
                        )
                        drawLine(
                            color = CourtsideDesignTokens.NeonMissedRed,
                            start = Offset(pos.x + r, pos.y - r),
                            end = Offset(pos.x - r, pos.y + r),
                            strokeWidth = 3f
                        )
                    }
                }
            }
        }

        Spacer(modifier = Modifier.height(8.dp))

        Row(
            horizontalArrangement = Arrangement.spacedBy(20.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Box(
                    modifier = Modifier
                        .size(10.dp)
                        .clip(CircleShape)
                        .border(2.dp, CourtsideDesignTokens.NeonMadeGreen, CircleShape)
                )
                Spacer(modifier = Modifier.width(6.dp))
                Text(strings.shotMade, color = CourtsideDesignTokens.SecondaryText, fontSize = 12.sp)
            }
            Row(verticalAlignment = Alignment.CenterVertically) {
                Box(
                    modifier = Modifier
                        .size(10.dp)
                        .clip(CircleShape)
                        .border(2.dp, CourtsideDesignTokens.NeonMissedRed, CircleShape)
                )
                Spacer(modifier = Modifier.width(6.dp))
                Text(strings.shotMissed, color = CourtsideDesignTokens.SecondaryText, fontSize = 12.sp)
            }
        }
    }
}

/**
 * Minimalistische, dunkle Boxscore-Tabelle mit orangener PIR-Spalte rechts (`#FF6600`).
 */
@Composable
private fun SortableBoxscoreTable(
    stats: List<PlayerBoxscoreStat>,
    sortColumn: BoxscoreSortColumn,
    sortAscending: Boolean,
    onSortChange: (BoxscoreSortColumn) -> Unit,
    onClickPlayer: (PlayerBoxscoreStat) -> Unit = {}
) {
    val strings = LocalCourtsideStrings.current
    Column(modifier = Modifier.fillMaxSize()) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(vertical = 4.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(
                text = strings.playerColumn,
                modifier = Modifier.weight(3.8f),
                color = CourtsideDesignTokens.MutedText,
                fontSize = 11.5.sp
            )
            BoxscoreSortColumn.entries.forEach { col ->
                val isPir = col == BoxscoreSortColumn.PIR
                Text(
                    text = if (isPir) "PIR ⌄" else col.name,
                    modifier = Modifier
                        .weight(if (isPir) 1.05f else 0.85f)
                        .clickable { onSortChange(col) }
                        .pointerHoverIcon(PointerIcon.Hand),
                    textAlign = if (isPir) TextAlign.End else TextAlign.Center,
                    color = if (isPir || sortColumn == col) CourtsideDesignTokens.EuroLeagueOrange else CourtsideDesignTokens.MutedText,
                    fontWeight = if (isPir || sortColumn == col) FontWeight.Bold else FontWeight.Medium,
                    fontSize = 11.sp,
                    maxLines = 1
                )
            }
        }

        HorizontalDivider(color = CourtsideDesignTokens.SubtleGlassBorder)

        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(bottom = 16.dp)
        ) {
            itemsIndexed(stats, key = { index, item -> "${item.teamId}_${item.playerId}_$index" }) { index, row ->
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clickable { onClickPlayer(row) }
                        .pointerHoverIcon(PointerIcon.Hand)
                        .padding(vertical = 7.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = "${index + 1}. #${row.jerseyNumber} ${row.playerName}",
                        modifier = Modifier.weight(3.8f).padding(end = 4.dp),
                        color = CourtsideDesignTokens.SecondaryText,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Medium,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                    StatValueCell(row.points.toString(), Modifier.weight(0.85f))
                    StatValueCell(row.totalRebounds.toString(), Modifier.weight(0.85f))
                    StatValueCell(row.assists.toString(), Modifier.weight(0.85f))
                    StatValueCell(row.steals.toString(), Modifier.weight(0.85f))
                    StatValueCell(row.blocks.toString(), Modifier.weight(0.85f))
                    Text(
                        text = row.pir.toString(),
                        modifier = Modifier.weight(1.05f),
                        textAlign = TextAlign.End,
                        color = CourtsideDesignTokens.EuroLeagueOrange,
                        fontWeight = FontWeight.ExtraBold,
                        fontSize = 12.sp
                    )
                }
                HorizontalDivider(color = CourtsideDesignTokens.DividerSubtle)
            }
        }
    }
}

@Composable
private fun StatValueCell(value: String, modifier: Modifier = Modifier) {
    Text(
        text = value,
        modifier = modifier,
        textAlign = TextAlign.Center,
        color = CourtsideDesignTokens.SecondaryText,
        fontSize = 12.sp
    )
}
