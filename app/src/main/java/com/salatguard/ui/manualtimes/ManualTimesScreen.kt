package com.salatguard.ui.manualtimes

import android.app.TimePickerDialog
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.AccessTime
import androidx.compose.material.icons.filled.Check
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import com.salatguard.util.TimeUtils
import java.time.LocalTime

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ManualTimesScreen(
    onNavigateBack: () -> Unit,
    viewModel: ManualTimesViewModel = hiltViewModel()
) {
    val state by viewModel.state.collectAsState()
    val context = LocalContext.current

    /** Shows Android's native TimePickerDialog then calls [onResult] with "HH:mm" */
    fun showTimePicker(currentValue: String, onResult: (String) -> Unit) {
        val time = runCatching { TimeUtils.parseAladhanTime(currentValue) }
            .getOrDefault(LocalTime.of(12, 0))
        TimePickerDialog(
            context,
            { _, hour, minute -> onResult("%02d:%02d".format(hour, minute)) },
            time.hour,
            time.minute,
            false // 12-hour format with AM/PM selector
        ).show()
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("Mosque Times") },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Back")
                    }
                }
            )
        }
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 20.dp, vertical = 12.dp)
        ) {
            // ── Toggle card ────────────────────────────────────────────────
            Card(
                shape = RoundedCornerShape(16.dp),
                colors = CardDefaults.cardColors(
                    containerColor = if (state.useManual)
                        MaterialTheme.colorScheme.primaryContainer
                    else MaterialTheme.colorScheme.surfaceVariant
                ),
                modifier = Modifier.fillMaxWidth()
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(16.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text("Use Mosque Times", fontWeight = FontWeight.Bold)
                        Text(
                            if (state.useManual) "Overrides calculated times on Home screen"
                            else "Currently using city-calculated times",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                    Switch(
                        checked = state.useManual,
                        onCheckedChange = { viewModel.toggleUseManual(it) }
                    )
                }
            }

            Spacer(modifier = Modifier.height(24.dp))
            Text(
                "Set Prayer Times",
                style = MaterialTheme.typography.titleMedium,
                color = MaterialTheme.colorScheme.primary
            )
            Spacer(modifier = Modifier.height(4.dp))
            Text(
                "Tap a prayer to pick the time according to your local masjid.",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
            Spacer(modifier = Modifier.height(16.dp))

            // ── Prayer time pickers ────────────────────────────────────────
            TimePickerRow(
                label = "Fajr",
                value = state.fajr,
                emoji = "🌙",
                onClick = { showTimePicker(state.fajr, viewModel::onFajrChanged) }
            )
            TimePickerRow(
                label = "Dhuhr",
                value = state.dhuhr,
                emoji = "☀️",
                onClick = { showTimePicker(state.dhuhr, viewModel::onDhuhrChanged) }
            )
            TimePickerRow(
                label = "Asr",
                value = state.asr,
                emoji = "🌤",
                onClick = { showTimePicker(state.asr, viewModel::onAsrChanged) }
            )
            TimePickerRow(
                label = "Maghrib",
                value = state.maghrib,
                emoji = "🌅",
                onClick = { showTimePicker(state.maghrib, viewModel::onMaghribChanged) }
            )
            TimePickerRow(
                label = "Isha",
                value = state.isha,
                emoji = "🌃",
                onClick = { showTimePicker(state.isha, viewModel::onIshaChanged) }
            )

            Spacer(modifier = Modifier.height(32.dp))

            // ── Save button ────────────────────────────────────────────────
            Button(
                onClick = { viewModel.save() },
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(12.dp)
            ) {
                Icon(Icons.Default.Check, contentDescription = null)
                Spacer(Modifier.width(8.dp))
                Text("Save Times", style = MaterialTheme.typography.bodyLarge)
            }

            AnimatedVisibility(visible = state.saved) {
                Column {
                    Spacer(Modifier.height(16.dp))
                    Card(
                        colors = CardDefaults.cardColors(
                            containerColor = MaterialTheme.colorScheme.primaryContainer
                        ),
                        shape = RoundedCornerShape(12.dp),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Row(
                            modifier = Modifier.padding(16.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Icon(
                                Icons.Default.Check,
                                contentDescription = null,
                                tint = MaterialTheme.colorScheme.primary
                            )
                            Spacer(Modifier.width(8.dp))
                            Text(
                                "Times saved! Go back to Home to apply them.",
                                color = MaterialTheme.colorScheme.onPrimaryContainer,
                                style = MaterialTheme.typography.bodyMedium
                            )
                        }
                    }
                }
            }

            Spacer(modifier = Modifier.height(24.dp))
        }
    }
}

@Composable
fun TimePickerRow(label: String, value: String, emoji: String, onClick: () -> Unit) {
    val displayTime = runCatching {
        TimeUtils.formatTo12Hour(TimeUtils.parseAladhanTime(value))
    }.getOrDefault(value)

    Surface(
        onClick = onClick,
        shape = RoundedCornerShape(12.dp),
        color = MaterialTheme.colorScheme.surface,
        tonalElevation = 2.dp,
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 4.dp)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 20.dp, vertical = 16.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(emoji, style = MaterialTheme.typography.titleMedium)
                Spacer(Modifier.width(12.dp))
                Text(
                    label,
                    style = MaterialTheme.typography.bodyLarge,
                    fontWeight = FontWeight.SemiBold
                )
            }
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(
                    displayTime,
                    style = MaterialTheme.typography.bodyLarge,
                    fontWeight = FontWeight.Bold,
                    color = MaterialTheme.colorScheme.primary
                )
                Spacer(Modifier.width(8.dp))
                Icon(
                    Icons.Default.AccessTime,
                    contentDescription = "Pick time",
                    tint = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.size(18.dp)
                )
            }
        }
    }
}
