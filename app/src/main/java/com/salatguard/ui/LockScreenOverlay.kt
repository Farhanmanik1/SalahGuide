package com.salatguard.ui

import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.basicMarquee
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Warning
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.salatguard.domain.model.HadithRepository
import com.salatguard.domain.model.LockState
import com.salatguard.domain.model.PrayerName
import com.salatguard.util.TimeUtils

/**
 * Full-screen lock overlay drawn via SYSTEM_ALERT_WINDOW.
 *
 * Timer starts immediately. To bypass, the user must read and confirm
 * a sincere oath — no passcode required.
 */
@Composable
fun LockScreenOverlay(
    viewModel: LockViewModel,
    prayerName: PrayerName,
    onDismissRequest: () -> Unit
) {
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()
    var showOathDialog by remember { mutableStateOf(false) }

    LaunchedEffect(prayerName) {
        viewModel.startLock(prayerName)
    }

    // Auto-dismiss when timer finishes
    LaunchedEffect(uiState) {
        if (uiState is LockState.Unlocked) {
            onDismissRequest()
        }
    }

    Box(modifier = Modifier.fillMaxSize()) {
        Surface(
            modifier = Modifier.fillMaxSize(),
            color = MaterialTheme.colorScheme.background
        ) {
            when (val state = uiState) {
                is LockState.Idle, is LockState.Unlocked, is LockState.Locked -> {
                    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                        CircularProgressIndicator()
                    }
                }
                is LockState.TimerRunning -> {
                    TimerContent(
                        prayer = state.prayer,
                        remainingSeconds = state.remainingSeconds,
                        onBypassClick = { showOathDialog = true }
                    )
                }
            }
        }

        // Oath confirmation dialog — drawn inside the same SYSTEM_ALERT_WINDOW surface
        if (showOathDialog) {
            OathConfirmationDialog(
                onDismiss = { showOathDialog = false },
                onConfirm = {
                    showOathDialog = false
                    viewModel.bypass()
                }
            )
        }
    }
}

// ─── Timer screen ─────────────────────────────────────────────────────────────

@Composable
private fun TimerContent(
    prayer: PrayerName,
    remainingSeconds: Long,
    onBypassClick: () -> Unit
) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(32.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center
    ) {
        Text(
            text = "\uD83D\uDD4C  ${prayer.displayName} Prayer",
            style = MaterialTheme.typography.headlineMedium,
            fontWeight = FontWeight.Bold,
            textAlign = TextAlign.Center,
            color = MaterialTheme.colorScheme.primary
        )
        Spacer(Modifier.height(8.dp))
        Text(
            text = "Your phone is locked. Focus on your prayer.\nآپ کا فون مقفل ہے۔ اپنی نماز پر توجہ دیں۔",
            style = MaterialTheme.typography.bodyLarge,
            textAlign = TextAlign.Center,
            color = MaterialTheme.colorScheme.onSurfaceVariant
        )
        Spacer(Modifier.height(48.dp))

        // Big countdown display
        Surface(
            shape = RoundedCornerShape(24.dp),
            color = MaterialTheme.colorScheme.primaryContainer,
            modifier = Modifier.fillMaxWidth()
        ) {
            Text(
                text = TimeUtils.formatCountdown(remainingSeconds),
                style = MaterialTheme.typography.displayLarge,
                fontWeight = FontWeight.Black,
                textAlign = TextAlign.Center,
                color = MaterialTheme.colorScheme.onPrimaryContainer,
                modifier = Modifier.padding(32.dp)
            )
        }

        Spacer(Modifier.height(16.dp))
        Text(
            text = "${prayer.durationMinutes} min lock \u2022 please put your phone aside\n${prayer.durationMinutes} منٹ کا لاک • براہ کرم اپنا فون ایک طرف رکھ دیں",
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            textAlign = TextAlign.Center
        )

        Spacer(Modifier.height(32.dp))

        // Scrolling hadith ticker
        HadithTicker()

        Spacer(Modifier.height(24.dp))

        // Small, unobtrusive bypass link at the bottom
        TextButton(onClick = onBypassClick) {
            Icon(
                Icons.Default.Warning,
                contentDescription = null,
                modifier = Modifier.size(14.dp),
                tint = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.5f)
            )
            Spacer(Modifier.width(4.dp))
            Text(
                "Urgent \u2014 I must use my phone\nمجھے فوری فون استعمال کرنا ہے",
                style = MaterialTheme.typography.labelSmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.5f)
            )
        }
    }
}

// ─── Oath confirmation dialog ─────────────────────────────────────────────────

/**
 * Instead of a passcode, the user must read and take an oath.
 * Drawn entirely within the SYSTEM_ALERT_WINDOW — no separate Android Dialog window.
 */
@Composable
private fun OathConfirmationDialog(
    onDismiss: () -> Unit,
    onConfirm: () -> Unit
) {
    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black.copy(alpha = 0.75f))
            .padding(28.dp),
        contentAlignment = Alignment.Center
    ) {
        Surface(
            shape = RoundedCornerShape(20.dp),
            color = MaterialTheme.colorScheme.surface,
            modifier = Modifier.fillMaxWidth()
        ) {
            Column(
                modifier = Modifier.padding(28.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Text(
                    text = "\u261D\uD83C\uDFFE",
                    style = MaterialTheme.typography.displaySmall
                )
                Spacer(Modifier.height(12.dp))
                Text(
                    text = "Before you proceed...\nآگے بڑھنے سے پہلے...",
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold,
                    color = MaterialTheme.colorScheme.onSurface,
                    textAlign = TextAlign.Center
                )
                Spacer(Modifier.height(16.dp))

                // The oath
                Surface(
                    shape = RoundedCornerShape(12.dp),
                    color = MaterialTheme.colorScheme.secondaryContainer,
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text(
                        text = "\"I swear to Allah that the work I am doing is important and Namaz can be delayed for it.\"\n\n\"میں اللہ کی قسم کھاتا ہوں کہ میں جو کام کر رہا ہوں وہ اہم ہے اور اس کے لیے نماز میں تاخیر کی جا سکتی ہے۔\"",
                        style = MaterialTheme.typography.bodyLarge,
                        fontWeight = FontWeight.Medium,
                        textAlign = TextAlign.Center,
                        color = MaterialTheme.colorScheme.onSecondaryContainer,
                        modifier = Modifier.padding(20.dp)
                    )
                }

                Spacer(Modifier.height(8.dp))
                Text(
                    text = "Allah is watching. Only proceed if you truly mean this.\nاللہ دیکھ رہا ہے۔ صرف اس صورت میں آگے بڑھیں اگر آپ واقعی ایسا سمجھتے ہیں۔",
                    style = MaterialTheme.typography.bodySmall,
                    textAlign = TextAlign.Center,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )

                Spacer(Modifier.height(24.dp))

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(12.dp)
                ) {
                    TextButton(
                        onClick = onDismiss,
                        modifier = Modifier.weight(1f)
                    ) {
                        Text("Go Back\nواپس جائیں", textAlign = TextAlign.Center)
                    }
                    Button(
                        onClick = onConfirm,
                        modifier = Modifier.weight(1f),
                        colors = ButtonDefaults.buttonColors(
                            containerColor = MaterialTheme.colorScheme.error
                        )
                    ) {
                        Text("I Swear\nمیں قسم کھاتا ہوں", textAlign = TextAlign.Center)
                    }
                }
            }
        }
    }
}

// ─── Hadith Ticker ────────────────────────────────────────────────────────────

/**
 * Loads the full Riyad as-Salihin database (~1900 hadiths) from assets on a
 * background thread. Shows a fallback hadith instantly, then switches to the
 * full pool — giving a different hadith on every lock session.
 */
@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun HadithTicker() {
    val context = LocalContext.current

    // Starts with a fallback (from in-memory list). Switches once assets are parsed.
    val hadith by produceState(initialValue = HadithRepository.randomOrFallback()) {
        val pool = HadithRepository.getAll(context)
        value = pool.random()
    }

    val tickerText = "\u201c${hadith.text}\u201d  \u2014  ${hadith.source}      "

    Surface(
        shape = RoundedCornerShape(10.dp),
        color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.6f),
        modifier = Modifier.fillMaxWidth()
    ) {
        Column(modifier = Modifier.padding(horizontal = 12.dp, vertical = 10.dp)) {
            Text(
                text = "\uD83D\uDCCC Hadith of the Prophet \uFD3E\uFD3F",
                style = MaterialTheme.typography.labelSmall,
                fontWeight = FontWeight.SemiBold,
                color = MaterialTheme.colorScheme.primary
            )
            Spacer(modifier = Modifier.height(4.dp))
            Text(
                text = tickerText,
                style = MaterialTheme.typography.bodySmall,
                fontStyle = FontStyle.Italic,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                maxLines = 1,
                modifier = Modifier.basicMarquee(
                    iterations = Int.MAX_VALUE,
                    velocity = 50.dp
                )
            )
        }
    }
}
