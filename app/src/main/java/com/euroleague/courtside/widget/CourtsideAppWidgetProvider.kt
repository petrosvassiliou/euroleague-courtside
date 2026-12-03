package com.euroleague.courtside.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import com.euroleague.courtside.MainActivity
import com.euroleague.courtside.R
import com.euroleague.courtside.data.repository.EuroLeagueGame
import com.euroleague.courtside.data.repository.EuroLeagueMockRepository
import com.euroleague.courtside.data.repository.EuroLeagueTeam
import com.euroleague.courtside.data.repository.GameStatus
import com.euroleague.courtside.i18n.AppLanguage
import com.euroleague.courtside.i18n.CourtsideTranslations
import com.euroleague.courtside.i18n.formatTipOffCountdown
import com.euroleague.courtside.notifications.DailyEuroLeagueSyncWorker
import com.euroleague.courtside.notifications.DailySyncWorkerEntryPoint
import com.euroleague.courtside.notifications.EuroLeagueNotificationManager
import dagger.hilt.android.EntryPointAccessors
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale

data class WidgetMatchupState(
    val gameId: String,
    val round: Int,
    val isLive: Boolean,
    val isFinal: Boolean,
    val badgeText: String,
    val homeTeam: EuroLeagueTeam,
    val awayTeam: EuroLeagueTeam,
    val centerPrimaryText: String,
    val centerSecondaryText: String,
    val footerArenaText: String,
    val roundSummaryLines: List<String> = emptyList()
)

/**
 * Native Android Home-Screen, Lock-Screen & Desktop Widget (`AppWidgetProvider`):
 * Displays My Club's live scoreboard or upcoming tip-off date, local start time & countdown,
 * and dynamically expands to show the active round scoreboard when resized taller.
 */
class CourtsideAppWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        appWidgetIds.forEach { widgetId ->
            renderWidget(context, appWidgetManager, widgetId)
        }
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        super.onDeleted(context, appWidgetIds)
        appWidgetIds.forEach { clearPinnedClubForWidget(context, it) }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        renderWidget(context, appWidgetManager, appWidgetId, newOptions)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_REFRESH_WIDGET) {
            val req = OneTimeWorkRequestBuilder<DailyEuroLeagueSyncWorker>().build()
            WorkManager.getInstance(context).enqueue(req)
            updateAllWidgets(context)
        }
    }

    companion object {
        const val ACTION_REFRESH_WIDGET = "com.euroleague.courtside.ACTION_REFRESH_WIDGET"

        fun formatLocalizedTipOff(
            epochMillis: Long,
            language: AppLanguage,
            zoneId: ZoneId = ZoneId.systemDefault()
        ): String {
            if (epochMillis <= 0L) return ""
            return runCatching {
                val locale = Locale.forLanguageTag(language.code)
                val fmt = DateTimeFormatter.ofPattern("EEE d MMM • HH:mm", locale).withZone(zoneId)
                fmt.format(Instant.ofEpochMilli(epochMillis))
            }.getOrDefault("")
        }

        fun buildWidgetMatchupState(
            primaryTeam: EuroLeagueTeam,
            games: List<EuroLeagueGame>,
            activeRound: Int,
            language: AppLanguage,
            nowMillis: Long = System.currentTimeMillis()
        ): WidgetMatchupState {
            val strings = CourtsideTranslations.forLanguage(language)
            val primaryCanon = EuroLeagueMockRepository.canonicalClubId(primaryTeam.id)
            val teamGames = games.filter { g ->
                EuroLeagueMockRepository.canonicalClubId(g.homeTeam.id) == primaryCanon ||
                    EuroLeagueMockRepository.canonicalClubId(g.awayTeam.id) == primaryCanon
            }.sortedWith(
                compareBy<EuroLeagueGame> { it.round }
                    .thenBy { it.tipOffEpochMillis }
                    .thenBy { it.gameCode }
            )

            val targetGame = teamGames.firstOrNull { it.status == GameStatus.LIVE }
                ?: teamGames.firstOrNull { it.round >= activeRound && it.status == GameStatus.UPCOMING }
                ?: teamGames.firstOrNull { it.round == activeRound }
                ?: teamGames.firstOrNull { it.status == GameStatus.UPCOMING }
                ?: teamGames.lastOrNull()
                ?: games.firstOrNull { it.status == GameStatus.LIVE }
                ?: games.first()

            val isLive = targetGame.status == GameStatus.LIVE
            val isFinal = targetGame.status == GameStatus.FINAL
            val qTag = if (targetGame.currentQuarter >= 5) "OT" else "Q${targetGame.currentQuarter}"

            val badge = when {
                isLive -> "● ${strings.statusLive} • $qTag ${targetGame.remainingClock}"
                isFinal -> strings.statusFinal
                else -> strings.nextTipOffBadge
            }

            val centerPrimary = when {
                isLive || isFinal -> "${targetGame.homeScore} : ${targetGame.awayScore}"
                else -> {
                    val rem = (targetGame.tipOffEpochMillis - nowMillis).coerceAtLeast(0L)
                    strings.formatTipOffCountdown(rem)
                }
            }

            val formattedTipOff = formatLocalizedTipOff(targetGame.tipOffEpochMillis, language)
            val centerSecondary = if (!isLive && !isFinal && formattedTipOff.isNotBlank()) {
                "R${targetGame.round} • $formattedTipOff"
            } else {
                "${strings.roundPrefix} ${targetGame.round}"
            }

            val footerArena = "${targetGame.homeTeam.arena} • ${targetGame.homeTeam.city}"

            val otherRoundGames = games
                .filter { (it.status == GameStatus.LIVE || it.round == targetGame.round) && it.id != targetGame.id }
                .sortedWith(
                    compareBy<EuroLeagueGame> { if (it.status == GameStatus.LIVE) 0 else 1 }
                        .thenBy { it.tipOffEpochMillis }
                        .thenBy { it.gameCode }
                )
                .take(3)
                .map { g ->
                    when (g.status) {
                        GameStatus.LIVE -> "🔴 Q${g.currentQuarter} ${g.remainingClock}  ${g.homeTeam.code} ${g.homeScore}:${g.awayScore} ${g.awayTeam.code}"
                        GameStatus.FINAL -> "FT  ${g.homeTeam.code} ${g.homeScore}:${g.awayScore} ${g.awayTeam.code}"
                        GameStatus.UPCOMING -> {
                            val dt = formatLocalizedTipOff(g.tipOffEpochMillis, language)
                            "📅 $dt  •  ${g.homeTeam.code} vs ${g.awayTeam.code}"
                        }
                    }
                }

            return WidgetMatchupState(
                gameId = targetGame.id,
                round = targetGame.round,
                isLive = isLive,
                isFinal = isFinal,
                badgeText = badge,
                homeTeam = targetGame.homeTeam,
                awayTeam = targetGame.awayTeam,
                centerPrimaryText = centerPrimary,
                centerSecondaryText = centerSecondary,
                footerArenaText = footerArena,
                roundSummaryLines = otherRoundGames
            )
        }

        fun updateAllWidgets(context: Context) {
            runCatching {
                val manager = AppWidgetManager.getInstance(context)
                val component = ComponentName(context, CourtsideAppWidgetProvider::class.java)
                val ids = manager.getAppWidgetIds(component)
                if (ids.isNotEmpty()) {
                    ids.forEach { id -> renderWidget(context, manager, id) }
                }
            }
            CourtsideStandingsWidgetProvider.updateStandingsWidgets(context)
        }

        private const val WIDGET_PINS_PREFS = "courtside_widget_club_pins"

        fun setPinnedClubForWidget(context: Context, appWidgetId: Int, clubId: String?) {
            val sp = context.applicationContext.getSharedPreferences(WIDGET_PINS_PREFS, Context.MODE_PRIVATE)
            if (clubId.isNullOrBlank()) {
                sp.edit().remove("club_$appWidgetId").apply()
            } else {
                sp.edit().putString("club_$appWidgetId", clubId).apply()
            }
        }

        fun getPinnedClubForWidget(context: Context, appWidgetId: Int): String? {
            val sp = context.applicationContext.getSharedPreferences(WIDGET_PINS_PREFS, Context.MODE_PRIVATE)
            return sp.getString("club_$appWidgetId", null)?.takeIf { it.isNotBlank() }
        }

        fun clearPinnedClubForWidget(context: Context, appWidgetId: Int) {
            val sp = context.applicationContext.getSharedPreferences(WIDGET_PINS_PREFS, Context.MODE_PRIVATE)
            sp.edit().remove("club_$appWidgetId").apply()
        }

        fun refreshSingleWidget(context: Context, appWidgetId: Int) {
            runCatching {
                val manager = AppWidgetManager.getInstance(context)
                renderWidget(context, manager, appWidgetId)
            }
        }

        fun requestPinCourtsideWidget(context: Context): Boolean {
            return runCatching {
                val manager = AppWidgetManager.getInstance(context)
                if (!manager.isRequestPinAppWidgetSupported) return false
                val provider = ComponentName(context, CourtsideAppWidgetProvider::class.java)
                manager.requestPinAppWidget(provider, null, null)
            }.getOrDefault(false)
        }

        private fun renderWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
            explicitOptions: Bundle? = null
        ) {
            runCatching {
                val appCtx = context.applicationContext
                val entryPoint = EntryPointAccessors.fromApplication(
                    appCtx,
                    DailySyncWorkerEntryPoint::class.java
                )
                val mockRepo = entryPoint.mockRepository()
                val prefs = entryPoint.preferencesDataStore()

                if (mockRepo.games.value.size < 20) {
                    runCatching {
                        val raw = appCtx.assets.open("euroleague_live_snapshot.json")
                            .bufferedReader()
                            .use { it.readText() }
                        entryPoint.offlineFirstRepository().applySnapshotJsonString(raw, isLiveNetwork = false)
                    }
                }

                val savedTeamId = prefs.getSavedPrimaryTeamImmediate() ?: mockRepo.selectedTeamId.value
                val pinnedTeamId = getPinnedClubForWidget(appCtx, appWidgetId)
                val effectiveTeamId = pinnedTeamId ?: savedTeamId
                val language = prefs.getSavedLanguageImmediate() ?: mockRepo.appLanguageFlow.value
                val isLight = prefs.getSavedThemeModeImmediate().isLight
                val primaryTeam = mockRepo.findTeam(effectiveTeamId) ?: mockRepo.findTeam(savedTeamId) ?: mockRepo.teams.first()

                val state = buildWidgetMatchupState(
                    primaryTeam = primaryTeam,
                    games = mockRepo.games.value,
                    activeRound = mockRepo.activeRoundFlow.value,
                    language = language
                )

                val options = explicitOptions ?: appWidgetManager.getAppWidgetOptions(appWidgetId)
                val minHeightDp = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 120)
                val showExpandedRows = minHeightDp >= 195 && state.roundSummaryLines.isNotEmpty()

                val views = RemoteViews(context.packageName, R.layout.widget_courtside_hub)
                views.setInt(
                    R.id.widget_root,
                    "setBackgroundResource",
                    if (isLight) R.drawable.widget_bg_light else R.drawable.widget_bg_obsidian
                )
                val primaryTxt = if (isLight) 0xFF0F172A.toInt() else 0xFFFFFFFF.toInt()
                val secondaryTxt = if (isLight) 0xFF334155.toInt() else 0xFFD1D5DB.toInt()
                val mutedTxt = if (isLight) 0xFF64748B.toInt() else 0xFF9CA3AF.toInt()

                views.setTextViewText(R.id.widget_brand_title, primaryTeam.name.uppercase())
                views.setTextColor(R.id.widget_brand_title, secondaryTxt)
                views.setTextViewText(R.id.widget_status_badge, state.badgeText)
                views.setInt(
                    R.id.widget_status_badge,
                    "setBackgroundResource",
                    if (state.isLive) R.drawable.widget_badge_live else R.drawable.widget_badge_orange
                )
                views.setTextColor(
                    R.id.widget_status_badge,
                    if (state.isLive) 0xFFE11D48.toInt() else 0xFFEA580C.toInt()
                )

                views.setImageViewResource(R.id.widget_home_logo, resolveClubDrawable(context, state.homeTeam))
                views.setImageViewResource(R.id.widget_away_logo, resolveClubDrawable(context, state.awayTeam))
                views.setTextViewText(R.id.widget_home_code, state.homeTeam.code)
                views.setTextColor(R.id.widget_home_code, primaryTxt)
                views.setTextViewText(R.id.widget_home_record, "${state.homeTeam.wins}-${state.homeTeam.losses}")
                views.setTextColor(R.id.widget_home_record, mutedTxt)
                views.setTextViewText(R.id.widget_away_code, state.awayTeam.code)
                views.setTextColor(R.id.widget_away_code, primaryTxt)
                views.setTextViewText(R.id.widget_away_record, "${state.awayTeam.wins}-${state.awayTeam.losses}")
                views.setTextColor(R.id.widget_away_record, mutedTxt)

                views.setTextViewText(R.id.widget_center_primary, state.centerPrimaryText)
                views.setTextViewText(R.id.widget_center_secondary, state.centerSecondaryText)
                views.setTextColor(R.id.widget_center_secondary, if (!state.isLive && !state.isFinal) 0xFFEA580C.toInt() else mutedTxt)
                views.setTextViewText(R.id.widget_footer_arena, state.footerArenaText)
                views.setTextColor(R.id.widget_footer_arena, mutedTxt)

                views.setViewVisibility(
                    R.id.widget_expanded_round_container,
                    if (showExpandedRows) View.VISIBLE else View.GONE
                )
                if (showExpandedRows) {
                    val rowIds = listOf(R.id.widget_round_row_1, R.id.widget_round_row_2, R.id.widget_round_row_3)
                    rowIds.forEachIndexed { idx, resId ->
                        val line = state.roundSummaryLines.getOrNull(idx)
                        if (line != null) {
                            views.setViewVisibility(resId, View.VISIBLE)
                            views.setTextViewText(resId, line)
                            views.setTextColor(resId, secondaryTxt)
                        } else {
                            views.setViewVisibility(resId, View.GONE)
                        }
                    }
                }

                // Always deep-link straight to the spotlight game in Match Center
                val openAppIntent = Intent(context, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                    putExtra(EuroLeagueNotificationManager.EXTRA_DEEP_LINK_GAME_ID, state.gameId)
                    putExtra(EuroLeagueNotificationManager.EXTRA_DEEP_LINK_ROUND, state.round)
                }
                val openPendingIntent = PendingIntent.getActivity(
                    context,
                    appWidgetId + 8000,
                    openAppIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(R.id.widget_root, openPendingIntent)

                val refreshIntent = Intent(context, CourtsideAppWidgetProvider::class.java).apply {
                    action = ACTION_REFRESH_WIDGET
                }
                val refreshPending = PendingIntent.getBroadcast(
                    context,
                    appWidgetId + 9000,
                    refreshIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(R.id.widget_refresh_btn, refreshPending)

                appWidgetManager.updateAppWidget(appWidgetId, views)
            }
        }

        internal fun resolveClubDrawable(context: Context, team: EuroLeagueTeam): Int {
            val candidates = listOf(
                team.localLogoResName,
                "club_logo_${team.id.lowercase()}",
                "club_logo_${team.code.lowercase()}"
            ).filter { it.isNotBlank() }.distinct()
            for (name in candidates) {
                val id = context.resources.getIdentifier(name, "drawable", context.packageName)
                if (id != 0) return id
            }
            return R.drawable.club_logo_mun
        }
    }
}
