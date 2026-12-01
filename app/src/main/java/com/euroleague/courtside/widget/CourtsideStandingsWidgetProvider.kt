package com.euroleague.courtside.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import com.euroleague.courtside.MainActivity
import com.euroleague.courtside.R
import com.euroleague.courtside.data.repository.EuroLeagueTeam
import com.euroleague.courtside.i18n.AppLanguage
import com.euroleague.courtside.i18n.CourtsideTranslations
import com.euroleague.courtside.notifications.DailyEuroLeagueSyncWorker
import com.euroleague.courtside.notifications.DailySyncWorkerEntryPoint
import dagger.hilt.android.EntryPointAccessors

data class StandingsWidgetRowState(
    val rank: Int,
    val team: EuroLeagueTeam,
    val recordAndDiffText: String
)

/**
 * Native Android Home-Screen & Desktop Standings Widget (`AppWidgetProvider`):
 * Mirrors macOS `CourtsideStandingsWidget` (`WidgetKit`), displaying the Top 5 EuroLeague
 * Regular Season clubs with official crests, W–L records, and regulation point differential.
 */
class CourtsideStandingsWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        appWidgetIds.forEach { id -> renderStandingsWidget(context, appWidgetManager, id) }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_REFRESH_STANDINGS_WIDGET) {
            val req = OneTimeWorkRequestBuilder<DailyEuroLeagueSyncWorker>().build()
            WorkManager.getInstance(context).enqueue(req)
            CourtsideAppWidgetProvider.updateAllWidgets(context)
        }
    }

    companion object {
        const val ACTION_REFRESH_STANDINGS_WIDGET = "com.euroleague.courtside.ACTION_REFRESH_STANDINGS_WIDGET"

        fun buildTopStandingsRows(standings: List<EuroLeagueTeam>, limit: Int = 5): List<StandingsWidgetRowState> {
            return standings.take(limit).mapIndexed { index, club ->
                val diffStr = if (club.pointDiff >= 0) "+${club.pointDiff}" else "${club.pointDiff}"
                StandingsWidgetRowState(
                    rank = index + 1,
                    team = club,
                    recordAndDiffText = "${club.wins}–${club.losses} ($diffStr)"
                )
            }
        }

        fun updateStandingsWidgets(context: Context) {
            runCatching {
                val manager = AppWidgetManager.getInstance(context)
                val component = ComponentName(context, CourtsideStandingsWidgetProvider::class.java)
                val ids = manager.getAppWidgetIds(component)
                if (ids.isNotEmpty()) {
                    ids.forEach { id -> renderStandingsWidget(context, manager, id) }
                }
            }
        }

        fun requestPinStandingsWidget(context: Context): Boolean {
            return runCatching {
                val manager = AppWidgetManager.getInstance(context)
                if (!manager.isRequestPinAppWidgetSupported) return false
                val provider = ComponentName(context, CourtsideStandingsWidgetProvider::class.java)
                manager.requestPinAppWidget(provider, null, null)
            }.getOrDefault(false)
        }

        private fun renderStandingsWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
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

                val language: AppLanguage = prefs.getSavedLanguageImmediate() ?: mockRepo.appLanguageFlow.value
                val strings = CourtsideTranslations.forLanguage(language)
                val isLight = prefs.getSavedThemeModeImmediate().isLight
                val activeRound = mockRepo.activeRoundFlow.value
                val sortedStandings = mockRepo.getStandings()
                val rows = buildTopStandingsRows(sortedStandings, limit = 5)

                val views = RemoteViews(context.packageName, R.layout.widget_courtside_standings)
                views.setInt(
                    R.id.widget_standings_root,
                    "setBackgroundResource",
                    if (isLight) R.drawable.widget_bg_light else R.drawable.widget_bg_obsidian
                )

                val primaryTxt = if (isLight) 0xFF0F172A.toInt() else 0xFFFFFFFF.toInt()
                val secondaryTxt = if (isLight) 0xFF334155.toInt() else 0xFFD1D5DB.toInt()

                views.setTextViewText(R.id.widget_standings_header, "EUROLEAGUE • ${strings.navStandings.uppercase()}")
                views.setTextViewText(R.id.widget_standings_round, "R$activeRound")

                val slotIds = listOf(
                    Triple(R.id.ws_rank_1, R.id.ws_logo_1, R.id.ws_name_1 to R.id.ws_rec_1),
                    Triple(R.id.ws_rank_2, R.id.ws_logo_2, R.id.ws_name_2 to R.id.ws_rec_2),
                    Triple(R.id.ws_rank_3, R.id.ws_logo_3, R.id.ws_name_3 to R.id.ws_rec_3),
                    Triple(R.id.ws_rank_4, R.id.ws_logo_4, R.id.ws_name_4 to R.id.ws_rec_4),
                    Triple(R.id.ws_rank_5, R.id.ws_logo_5, R.id.ws_name_5 to R.id.ws_rec_5)
                )

                slotIds.forEachIndexed { idx, (rankId, logoId, nameAndRec) ->
                    val row = rows.getOrNull(idx) ?: return@forEachIndexed
                    views.setTextViewText(rankId, "#${row.rank}")
                    views.setImageViewResource(logoId, CourtsideAppWidgetProvider.resolveClubDrawable(context, row.team))
                    views.setTextViewText(nameAndRec.first, row.team.name)
                    views.setTextColor(nameAndRec.first, primaryTxt)
                    views.setTextViewText(nameAndRec.second, row.recordAndDiffText)
                    views.setTextColor(nameAndRec.second, secondaryTxt)
                }

                val openAppIntent = Intent(context, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                }
                val openPendingIntent = PendingIntent.getActivity(
                    context,
                    appWidgetId + 8500,
                    openAppIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(R.id.widget_standings_root, openPendingIntent)

                val refreshIntent = Intent(context, CourtsideStandingsWidgetProvider::class.java).apply {
                    action = ACTION_REFRESH_STANDINGS_WIDGET
                }
                val refreshPending = PendingIntent.getBroadcast(
                    context,
                    appWidgetId + 9500,
                    refreshIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(R.id.widget_standings_refresh, refreshPending)

                appWidgetManager.updateAppWidget(appWidgetId, views)
            }
        }
    }
}
