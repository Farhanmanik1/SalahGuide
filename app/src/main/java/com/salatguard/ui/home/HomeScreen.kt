package com.salatguard.ui.home

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.LocationOn
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.hilt.navigation.compose.hiltViewModel
import com.salatguard.domain.model.Prayer
import com.salatguard.domain.model.PrayerName
import com.salatguard.domain.model.PrayerSchedule
import com.salatguard.service.AppLockForegroundService
import com.salatguard.util.TimeUtils
import java.time.LocalTime
import java.time.format.DateTimeFormatter
import java.util.Locale

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HomeScreen(
    onNavigateToSettings: () -> Unit,
    onNavigateToManualTimes: () -> Unit,
    onNavigateToTasbih: () -> Unit,
    onNavigateToHadiths: () -> Unit,
    onNavigateToAsma: () -> Unit,
    onScheduleSync: () -> Unit,
    viewModel: HomeViewModel = hiltViewModel()
) {
    val context = LocalContext.current
    val keyboardController = LocalSoftwareKeyboardController.current

    LaunchedEffect(Unit) {
        viewModel.checkPermissions(context)
        viewModel.loadSavedCity()
    }

    val hasUsageStats by viewModel.hasUsageStats.collectAsState()
    val hasOverlay by viewModel.hasOverlay.collectAsState()
    val prayerUiState by viewModel.prayerUiState.collectAsState()
    val cityInput by viewModel.cityInput.collectAsState()

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Column {
                        Text("SalatGuard", style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold)
                        Text(
                            today12HFormatted(),
                            style = MaterialTheme.typography.labelSmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                },
                actions = {
                    IconButton(onClick = {
                        if (cityInput.isNotBlank()) viewModel.fetchByCity(cityInput)
                    }) {
                        Icon(imageVector = Icons.Default.Refresh, contentDescription = "Refresh prayer times")
                    }
                    IconButton(onClick = onNavigateToSettings) {
                        Icon(imageVector = Icons.Default.Settings, contentDescription = "Settings")
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = MaterialTheme.colorScheme.surface
                )
            )
        }
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 16.dp, vertical = 8.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {

            // ── 1. City Search Bar ──────────────────────────────────────────
            OutlinedTextField(
                value = cityInput,
                onValueChange = { viewModel.onCityInputChanged(it) },
                modifier = Modifier.fillMaxWidth(),
                label = { Text("Your City") },
                placeholder = { Text("e.g. Panaji, Mumbai, Hyderabad") },
                leadingIcon = {
                    Icon(Icons.Default.LocationOn, contentDescription = null,
                        tint = MaterialTheme.colorScheme.primary)
                },
                trailingIcon = {
                    IconButton(onClick = {
                        keyboardController?.hide()
                        viewModel.fetchByCity(cityInput)
                    }) {
                        Icon(Icons.Default.Search, contentDescription = "Search",
                            tint = MaterialTheme.colorScheme.primary)
                    }
                },
                singleLine = true,
                keyboardOptions = KeyboardOptions(
                    capitalization = KeyboardCapitalization.Words,
                    imeAction = ImeAction.Search
                ),
                keyboardActions = KeyboardActions(onSearch = {
                    keyboardController?.hide()
                    viewModel.fetchByCity(cityInput)
                }),
                shape = RoundedCornerShape(16.dp)
            )

            Spacer(modifier = Modifier.height(8.dp))

            // Mosque times shortcut
            OutlinedButton(
                onClick = onNavigateToManualTimes,
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(12.dp)
            ) {
                Text("🕌  Set Mosque Times manually")
            }

            Spacer(modifier = Modifier.height(8.dp))

            // Tasbih Counter button
            Button(
                onClick = onNavigateToTasbih,
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(12.dp),
                colors = ButtonDefaults.buttonColors(
                    containerColor = Color(0xFF065F46)
                )
            ) {
                Text("📿  Tasbih Counter", color = Color(0xFFFCD34D), fontWeight = FontWeight.SemiBold)
            }

            Spacer(modifier = Modifier.height(8.dp))

            // Read Hadiths button
            Button(
                onClick = onNavigateToHadiths,
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(12.dp),
                colors = ButtonDefaults.buttonColors(
                    containerColor = Color(0xFF1C1917)
                )
            ) {
                Text("📖  Read Hadiths", color = Color(0xFFFCD34D), fontWeight = FontWeight.SemiBold)
            }

            Spacer(modifier = Modifier.height(8.dp))

            // 99 Names of Allah button
            Button(
                onClick = onNavigateToAsma,
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(12.dp),
                colors = ButtonDefaults.buttonColors(
                    containerColor = Color(0xFF0A3728)
                )
            ) {
                Text("✨  99 Names of Allah", color = Color(0xFFFCD34D), fontWeight = FontWeight.SemiBold)
            }

            Spacer(modifier = Modifier.height(16.dp))

            // ── 2. Prayer schedule card ─────────────────────────────────────
            when (val state = prayerUiState) {
                is HomeUiState.Loading -> {
                    Box(
                        modifier = Modifier.fillMaxWidth().height(260.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            CircularProgressIndicator()
                            Spacer(Modifier.height(12.dp))
                            Text("Fetching prayer times…",
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                    }
                }
                is HomeUiState.Success -> {
                    PrayerScheduleCard(schedule = state.schedule)
                }
                is HomeUiState.Error -> {
                    ErrorCard(message = state.message, onRetry = {
                        viewModel.fetchByCity(cityInput)
                    })
                }
                is HomeUiState.PermissionRequired -> { /* not used with city-based approach */ }
            }

            Spacer(modifier = Modifier.height(24.dp))
            HorizontalDivider()
            Spacer(modifier = Modifier.height(16.dp))

            // ── 3. Special permissions status ───────────────────────────────
            Text("Required System Access", style = MaterialTheme.typography.titleMedium,
                modifier = Modifier.fillMaxWidth())
            Spacer(modifier = Modifier.height(12.dp))

            PermissionItem(
                name = "Usage Access",
                description = "Detects which app is in foreground",
                isGranted = hasUsageStats,
                onClick = { context.startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)) }
            )
            Spacer(modifier = Modifier.height(8.dp))
            PermissionItem(
                name = "Display Over Other Apps",
                description = "Draws the prayer lock screen overlay",
                isGranted = hasOverlay,
                onClick = {
                    val intent = Intent(
                        Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        Uri.parse("package:${context.packageName}")
                    )
                    context.startActivity(intent)
                }
            )

            Spacer(modifier = Modifier.height(24.dp))
            HorizontalDivider()
            Spacer(modifier = Modifier.height(16.dp))

            // ── 4. Developer testing ─────────────────────────────────────────
            Text("Testing Tools", style = MaterialTheme.typography.titleMedium,
                modifier = Modifier.fillMaxWidth())
            Spacer(modifier = Modifier.height(12.dp))

            Button(
                onClick = {
                    val intent = Intent(context, AppLockForegroundService::class.java).apply {
                        putExtra(AppLockForegroundService.EXTRA_PRAYER_NAME, PrayerName.FAJR.name)
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        context.startForegroundService(intent)
                    } else {
                        context.startService(intent)
                    }
                },
                enabled = hasUsageStats && hasOverlay,
                colors = ButtonDefaults.buttonColors(containerColor = MaterialTheme.colorScheme.error),
                modifier = Modifier.fillMaxWidth()
            ) {
                Text("TEST: Trigger Fajr Lock Now")
            }

            Spacer(modifier = Modifier.height(8.dp))
            Text(
                "Go to home screen and open Instagram after triggering lock to test the overlay.",
                style = MaterialTheme.typography.bodySmall,
                textAlign = TextAlign.Center,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
            Spacer(modifier = Modifier.height(24.dp))
        }
    }
}

@Composable
fun PrayerScheduleCard(schedule: PrayerSchedule) {
    val now = LocalTime.now()
    val nextPrayer = schedule.nextPrayer(now)

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(20.dp),
        elevation = CardDefaults.cardElevation(defaultElevation = 4.dp)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .background(
                    Brush.verticalGradient(
                        listOf(
                            MaterialTheme.colorScheme.primaryContainer,
                            MaterialTheme.colorScheme.surface
                        )
                    )
                )
        ) {
            // Next prayer highlight header
            if (nextPrayer != null) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .background(MaterialTheme.colorScheme.primary)
                        .padding(horizontal = 20.dp, vertical = 16.dp)
                ) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Column {
                            Text(
                                "Next Prayer",
                                style = MaterialTheme.typography.labelMedium,
                                color = MaterialTheme.colorScheme.onPrimary.copy(alpha = 0.8f)
                            )
                            Text(
                                nextPrayer.name.displayName,
                                style = MaterialTheme.typography.headlineSmall,
                                fontWeight = FontWeight.Bold,
                                color = MaterialTheme.colorScheme.onPrimary
                            )
                        }
                        Column(horizontalAlignment = Alignment.End) {
                            Text(
                                TimeUtils.formatTo12Hour(nextPrayer.time),
                                style = MaterialTheme.typography.headlineMedium,
                                fontWeight = FontWeight.Black,
                                color = MaterialTheme.colorScheme.onPrimary
                            )
                            val minsLeft = schedule.minutesUntilNextPrayer(now)
                            if (minsLeft != null) {
                                Text(
                                    "in ${minsLeft}m",
                                    style = MaterialTheme.typography.labelMedium,
                                    color = MaterialTheme.colorScheme.onPrimary.copy(alpha = 0.8f)
                                )
                            }
                        }
                    }
                }
            }

            // All 5 prayers list
            Column(modifier = Modifier.padding(horizontal = 20.dp, vertical = 12.dp)) {
                schedule.prayers.forEach { prayer ->
                    PrayerRow(prayer = prayer, isNext = prayer.name == nextPrayer?.name, now = now)
                    if (prayer.name != PrayerName.ISHA) {
                        HorizontalDivider(
                            modifier = Modifier.padding(vertical = 4.dp),
                            color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.08f)
                        )
                    }
                }
            }

            // Location info
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp)
                    .padding(bottom = 12.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Icon(Icons.Default.LocationOn, contentDescription = null,
                    modifier = Modifier.size(14.dp),
                    tint = MaterialTheme.colorScheme.onSurfaceVariant)
                Spacer(Modifier.width(4.dp))
                Text(
                    "%.4f°, %.4f°  •  ${schedule.timezone}".format(schedule.latitude, schedule.longitude),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    fontSize = 11.sp
                )
            }
        }
    }
}

@Composable
fun PrayerRow(prayer: Prayer, isNext: Boolean, now: LocalTime) {
    val passed = prayer.time < now && !isNext
    val animatedColor by animateColorAsState(
        targetValue = when {
            isNext -> MaterialTheme.colorScheme.primary
            passed -> MaterialTheme.colorScheme.onSurface.copy(alpha = 0.35f)
            else -> MaterialTheme.colorScheme.onSurface
        },
        animationSpec = tween(300),
        label = "color"
    )

    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 8.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            if (isNext) {
                Box(
                    modifier = Modifier
                        .size(8.dp)
                        .clip(RoundedCornerShape(4.dp))
                        .background(MaterialTheme.colorScheme.primary)
                )
                Spacer(Modifier.width(8.dp))
            } else {
                Spacer(Modifier.width(16.dp))
            }
            Text(
                text = prayer.name.displayName,
                style = MaterialTheme.typography.bodyLarge,
                fontWeight = if (isNext) FontWeight.Bold else FontWeight.Normal,
                color = animatedColor
            )
        }
        Text(
            text = TimeUtils.formatTo12Hour(prayer.time),
            style = MaterialTheme.typography.bodyLarge,
            fontWeight = if (isNext) FontWeight.Bold else FontWeight.Normal,
            color = animatedColor
        )
    }
}

@Composable
fun PermissionItem(name: String, description: String, isGranted: Boolean, onClick: () -> Unit) {
    Surface(
        color = if (isGranted) MaterialTheme.colorScheme.primaryContainer
                else MaterialTheme.colorScheme.errorContainer,
        shape = RoundedCornerShape(12.dp),
        onClick = onClick,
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
                Text(name, fontWeight = FontWeight.SemiBold)
                Text(description,
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
            Text(
                if (isGranted) "✓" else "SETUP",
                fontWeight = FontWeight.Bold,
                color = if (isGranted) MaterialTheme.colorScheme.primary
                        else MaterialTheme.colorScheme.error
            )
        }
    }
}

@Composable
fun ErrorCard(message: String, onRetry: () -> Unit) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(16.dp),
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.errorContainer)
    ) {
        Column(
            modifier = Modifier.padding(20.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Text("Could not load prayer times", fontWeight = FontWeight.Bold,
                color = MaterialTheme.colorScheme.onErrorContainer)
            Spacer(Modifier.height(4.dp))
            Text(message, style = MaterialTheme.typography.bodySmall,
                textAlign = TextAlign.Center,
                color = MaterialTheme.colorScheme.onErrorContainer.copy(alpha = 0.7f))
            Spacer(Modifier.height(12.dp))
            Button(onClick = onRetry,
                colors = ButtonDefaults.buttonColors(containerColor = MaterialTheme.colorScheme.error)) {
                Text("Try Again")
            }
        }
    }
}

fun today12HFormatted(): String {
    val formatter = DateTimeFormatter.ofPattern("EEEE, MMMM d", Locale.ENGLISH)
    return java.time.LocalDate.now().format(formatter)
}
