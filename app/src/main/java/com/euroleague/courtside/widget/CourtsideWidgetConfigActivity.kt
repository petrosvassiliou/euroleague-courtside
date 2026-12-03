package com.euroleague.courtside.widget

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.RadioButton
import androidx.compose.material3.RadioButtonDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.euroleague.courtside.i18n.AppLanguage
import com.euroleague.courtside.i18n.CourtsideTranslations
import com.euroleague.courtside.notifications.DailySyncWorkerEntryPoint
import com.euroleague.courtside.ui.theme.CourtsideClubCrest
import com.euroleague.courtside.ui.theme.CourtsideDesignTokens
import com.euroleague.courtside.ui.theme.EuroLeagueCourtsideTheme
import dagger.hilt.android.EntryPointAccessors

class CourtsideWidgetConfigActivity : ComponentActivity() {

    private var appWidgetId: Int = AppWidgetManager.INVALID_APPWIDGET_ID

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        setResult(Activity.RESULT_CANCELED)
        appWidgetId = intent?.extras?.getInt(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID
        ) ?: AppWidgetManager.INVALID_APPWIDGET_ID

        if (appWidgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
            finish()
            return
        }

        val entryPoint = EntryPointAccessors.fromApplication(
            applicationContext,
            DailySyncWorkerEntryPoint::class.java
        )
        val mockRepo = entryPoint.mockRepository()
        val prefs = entryPoint.preferencesDataStore()

        if (mockRepo.games.value.size < 20) {
            runCatching {
                val raw = assets.open("euroleague_live_snapshot.json").bufferedReader().use { it.readText() }
                kotlinx.coroutines.runBlocking {
                    entryPoint.offlineFirstRepository().applySnapshotJsonString(raw, isLiveNetwork = false)
                }
            }
        }

        val themeMode = prefs.getSavedThemeModeImmediate()
        val language = prefs.getSavedLanguageImmediate() ?: AppLanguage.EN
        val strings = CourtsideTranslations.forLanguage(language)
        val existingPin = CourtsideAppWidgetProvider.getPinnedClubForWidget(this, appWidgetId) ?: ""
        val clubs = mockRepo.teamsFlow.value.ifEmpty { mockRepo.teams }

        val titleText = when (language) {
            AppLanguage.DE -> "Widget-Verein auswählen"
            AppLanguage.FR -> "Choisir le Club du Widget"
            AppLanguage.IT -> "Scegli il Club del Widget"
            AppLanguage.ES -> "Elegir Club del Widget"
            AppLanguage.EL -> "Επιλογή Ομάδας Widget"
            else -> "Choose Widget Club"
        }
        val autoFollowText = when (language) {
            AppLanguage.DE -> "Mein Team folgen (Automatisch)"
            AppLanguage.FR -> "Suivre Mon Équipe (Auto)"
            AppLanguage.IT -> "Segui La Mia Squadra (Auto)"
            AppLanguage.ES -> "Seguir a Mi Equipo (Auto)"
            AppLanguage.EL -> "Ακολούθησε την Ομάδα Μου (Αυτόματα)"
            else -> "Follow My Team (Auto)"
        }
        val applyText = when (language) {
            AppLanguage.DE -> "Widget speichern"
            AppLanguage.FR -> "Enregistrer le Widget"
            AppLanguage.IT -> "Salva Widget"
            AppLanguage.ES -> "Guardar Widget"
            AppLanguage.EL -> "Αποθήκευση Widget"
            else -> "Save Widget"
        }

        setContent {
            EuroLeagueCourtsideTheme(activeTeam = clubs.first(), themeMode = themeMode) {
                var selectedClubId by remember { mutableStateOf(existingPin) }

                Surface(
                    modifier = Modifier.fillMaxSize(),
                    color = CourtsideDesignTokens.ShellObsidian
                ) {
                    Column(
                        modifier = Modifier
                            .fillMaxSize()
                            .padding(20.dp)
                    ) {
                        Text(
                            text = "🏀 $titleText",
                            color = CourtsideDesignTokens.PrimaryText,
                            fontWeight = FontWeight.ExtraBold,
                            fontSize = 20.sp
                        )
                        Spacer(modifier = Modifier.height(4.dp))
                        Text(
                            text = strings.navMyTeam,
                            color = CourtsideDesignTokens.SecondaryText,
                            fontSize = 13.sp
                        )
                        Spacer(modifier = Modifier.height(14.dp))

                        LazyColumn(
                            modifier = Modifier.weight(1f),
                            verticalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            item(key = "auto_follow") {
                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .background(CourtsideDesignTokens.CardSurface, RoundedCornerShape(12.dp))
                                        .border(
                                            width = if (selectedClubId.isEmpty()) 2.dp else 1.dp,
                                            color = if (selectedClubId.isEmpty()) CourtsideDesignTokens.EuroLeagueOrange else CourtsideDesignTokens.SubtleGlassBorder,
                                            shape = RoundedCornerShape(12.dp)
                                        )
                                        .clickable { selectedClubId = "" }
                                        .padding(horizontal = 14.dp, vertical = 12.dp),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    RadioButton(
                                        selected = selectedClubId.isEmpty(),
                                        onClick = { selectedClubId = "" },
                                        colors = RadioButtonDefaults.colors(selectedColor = CourtsideDesignTokens.EuroLeagueOrange)
                                    )
                                    Spacer(modifier = Modifier.width(8.dp))
                                    Text(
                                        text = "★ $autoFollowText",
                                        color = CourtsideDesignTokens.PrimaryText,
                                        fontWeight = FontWeight.Bold,
                                        fontSize = 14.sp
                                    )
                                }
                            }

                            items(clubs, key = { it.id }) { club ->
                                val isSel = selectedClubId == club.id
                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .background(CourtsideDesignTokens.CardSurface, RoundedCornerShape(12.dp))
                                        .border(
                                            width = if (isSel) 2.dp else 1.dp,
                                            color = if (isSel) CourtsideDesignTokens.EuroLeagueOrange else CourtsideDesignTokens.SubtleGlassBorder,
                                            shape = RoundedCornerShape(12.dp)
                                        )
                                        .clickable { selectedClubId = club.id }
                                        .padding(horizontal = 14.dp, vertical = 10.dp),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    RadioButton(
                                        selected = isSel,
                                        onClick = { selectedClubId = club.id },
                                        colors = RadioButtonDefaults.colors(selectedColor = CourtsideDesignTokens.EuroLeagueOrange)
                                    )
                                    Spacer(modifier = Modifier.width(6.dp))
                                    CourtsideClubCrest(team = club, size = 28.dp)
                                    Spacer(modifier = Modifier.width(10.dp))
                                    Column(modifier = Modifier.weight(1f)) {
                                        Text(
                                            text = club.name,
                                            color = CourtsideDesignTokens.PrimaryText,
                                            fontWeight = FontWeight.SemiBold,
                                            fontSize = 14.sp
                                        )
                                        Text(
                                            text = "${club.code} • ${club.wins}W–${club.losses}L",
                                            color = CourtsideDesignTokens.SecondaryText,
                                            fontSize = 11.sp
                                        )
                                    }
                                }
                            }
                        }

                        Spacer(modifier = Modifier.height(14.dp))
                        Button(
                            onClick = {
                                CourtsideAppWidgetProvider.setPinnedClubForWidget(
                                    this@CourtsideWidgetConfigActivity,
                                    appWidgetId,
                                    selectedClubId.ifBlank { null }
                                )
                                CourtsideAppWidgetProvider.refreshSingleWidget(
                                    this@CourtsideWidgetConfigActivity,
                                    appWidgetId
                                )
                                val resultValue = Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                                setResult(Activity.RESULT_OK, resultValue)
                                finish()
                            },
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(48.dp),
                            shape = RoundedCornerShape(12.dp),
                            colors = ButtonDefaults.buttonColors(containerColor = CourtsideDesignTokens.EuroLeagueOrange)
                        ) {
                            Text(text = applyText, fontWeight = FontWeight.ExtraBold, fontSize = 15.sp)
                        }
                    }
                }
            }
        }
    }
}
