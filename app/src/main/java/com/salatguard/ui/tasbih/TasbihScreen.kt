package com.salatguard.ui.tasbih

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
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
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Tab
import androidx.compose.material3.TabRow
import androidx.compose.material3.TabRowDefaults
import androidx.compose.material3.TabRowDefaults.tabIndicatorOffset
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel

// ─── Spiritual colour palette ─────────────────────────────────────────────────
private val EmeraldDark  = Color(0xFF064E3B)
private val EmeraldMid   = Color(0xFF065F46)
private val EmeraldLight = Color(0xFF10B981)
private val GoldAccent   = Color(0xFFFCD34D)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun TasbihScreen(
    onNavigateBack: () -> Unit,
    viewModel: TasbihViewModel = viewModel()
) {
    var selectedTab by remember { mutableIntStateOf(0) }
    val tabs = listOf("📿  Standard", "✏️  Custom")

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Column {
                        Text("تسبيح", style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold)
                        Text("Tasbih Counter", style = MaterialTheme.typography.labelSmall,
                            color = Color.White.copy(alpha = 0.7f))
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Back")
                    }
                },
                actions = {
                    IconButton(onClick = {
                        if (selectedTab == 0) viewModel.reset()
                        else viewModel.resetCustom()
                    }) {
                        Icon(Icons.Default.Refresh, contentDescription = "Reset")
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = EmeraldDark,
                    titleContentColor = Color.White,
                    navigationIconContentColor = Color.White,
                    actionIconContentColor = Color.White
                )
            )
        },
        containerColor = EmeraldDark
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .background(Brush.verticalGradient(listOf(EmeraldDark, EmeraldMid, Color(0xFF1A1A2E))))
        ) {
            // ── Tab bar ──────────────────────────────────────────────────────
            TabRow(
                selectedTabIndex = selectedTab,
                containerColor = EmeraldDark,
                contentColor = GoldAccent,
                indicator = { tabPositions ->
                    TabRowDefaults.SecondaryIndicator(
                        modifier = Modifier.tabIndicatorOffset(tabPositions[selectedTab]),
                        color = GoldAccent
                    )
                }
            ) {
                tabs.forEachIndexed { idx, title ->
                    Tab(
                        selected = selectedTab == idx,
                        onClick = { selectedTab = idx },
                        text = {
                            Text(
                                title,
                                fontWeight = if (selectedTab == idx) FontWeight.Bold else FontWeight.Normal,
                                color = if (selectedTab == idx) GoldAccent else Color.White.copy(alpha = 0.6f)
                            )
                        }
                    )
                }
            }

            // ── Tab content ──────────────────────────────────────────────────
            when (selectedTab) {
                0 -> StandardTab(viewModel)
                1 -> CustomTab(viewModel)
            }
        }
    }
}

// ─── Standard Tab ─────────────────────────────────────────────────────────────

@Composable
private fun StandardTab(viewModel: TasbihViewModel) {
    val state by viewModel.state.collectAsStateWithLifecycle()
    val context = LocalContext.current
    var showCompleteDialog by remember { mutableStateOf(false) }
    var showResetDialog by remember { mutableStateOf(false) }

    if (state.isComplete && !showCompleteDialog) showCompleteDialog = true

    if (showCompleteDialog && state.isComplete) {
        val isLastPhase = state.phaseIndex == DHIKR_SEQUENCE.size - 1
        AlertDialog(
            onDismissRequest = {},
            title = {
                Text(if (isLastPhase) "🎉 Mashallah!" else "✅ ${state.currentPhase.transliteration}",
                    fontWeight = FontWeight.Bold)
            },
            text = {
                Text(
                    if (isLastPhase)
                        "Full round of 99 complete!\n\n33 × SubhanAllah\n33 × Alhamdulillah\n33 × Allahu Akbar"
                    else
                        "33 × ${state.currentPhase.transliteration} done.\nContinue with ${DHIKR_SEQUENCE[state.phaseIndex + 1].transliteration}."
                )
            },
            confirmButton = {
                Button(
                    onClick = { showCompleteDialog = false; viewModel.nextPhase() },
                    colors = ButtonDefaults.buttonColors(containerColor = EmeraldLight)
                ) { Text(if (isLastPhase) "New Round" else "Continue →", color = Color.Black) }
            }
        )
    }

    Column(
        modifier = Modifier.fillMaxSize().padding(24.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Spacer(Modifier.height(8.dp))

        // Phase pills
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            DHIKR_SEQUENCE.forEachIndexed { idx, dhikr ->
                val isActive = idx == state.phaseIndex
                val isPast   = idx < state.phaseIndex
                Surface(
                    shape = RoundedCornerShape(20.dp),
                    color = when {
                        isActive -> GoldAccent
                        isPast   -> EmeraldLight.copy(alpha = 0.6f)
                        else     -> Color.White.copy(alpha = 0.15f)
                    },
                    modifier = Modifier.weight(1f)
                ) {
                    Text(
                        dhikr.transliteration,
                        style = MaterialTheme.typography.labelSmall,
                        fontWeight = if (isActive) FontWeight.Bold else FontWeight.Normal,
                        color = when {
                            isActive -> Color(0xFF1A1A1A)
                            isPast   -> Color.White
                            else     -> Color.White.copy(alpha = 0.6f)
                        },
                        textAlign = TextAlign.Center,
                        modifier = Modifier.padding(vertical = 8.dp, horizontal = 4.dp)
                    )
                }
            }
        }

        Spacer(Modifier.height(24.dp))

        Text(state.currentPhase.arabic, fontSize = 42.sp, fontWeight = FontWeight.Bold,
            color = GoldAccent, textAlign = TextAlign.Center)
        Spacer(Modifier.height(4.dp))
        Text(state.currentPhase.transliteration, style = MaterialTheme.typography.titleLarge,
            color = Color.White, fontWeight = FontWeight.SemiBold)
        Text(state.currentPhase.translation, style = MaterialTheme.typography.bodyMedium,
            color = Color.White.copy(alpha = 0.6f))

        Spacer(Modifier.weight(1f))

        Text(state.countInPhase.toString(), fontSize = 96.sp, fontWeight = FontWeight.Black,
            color = Color.White, lineHeight = 96.sp)
        Text("/ ${state.targetInPhase}", style = MaterialTheme.typography.titleMedium,
            color = Color.White.copy(alpha = 0.5f))

        Spacer(Modifier.height(16.dp))
        DotProgressBar(completed = state.countInPhase, total = state.targetInPhase)
        Spacer(Modifier.weight(1f))

        TapButton(enabled = !state.isComplete, onClick = { vibrate(context); viewModel.tap() })

        Spacer(Modifier.height(24.dp))

        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceEvenly) {
            StatChip("Total",  state.totalCount.toString())
            StatChip("Rounds", state.roundsCompleted.toString())
            StatChip("Phase",  "${state.phaseIndex + 1}/3")
        }
        Spacer(Modifier.height(8.dp))
    }
}

// ─── Custom Tab ───────────────────────────────────────────────────────────────

@Composable
private fun CustomTab(viewModel: TasbihViewModel) {
    val state by viewModel.customState.collectAsStateWithLifecycle()
    val context = LocalContext.current
    var showCompleteDialog by remember { mutableStateOf(false) }
    var targetInput by remember(state.isStarted) { mutableStateOf(state.targetCount.toString()) }

    if (state.isComplete && !showCompleteDialog) showCompleteDialog = true

    if (showCompleteDialog && state.isComplete) {
        AlertDialog(
            onDismissRequest = {},
            title = { Text("🎉 Mashallah!", fontWeight = FontWeight.Bold) },
            text = {
                Text("You completed ${state.currentCount} × ${state.dhikrText.ifBlank { "dhikr" }}!\n\nJazakAllah khair.")
            },
            confirmButton = {
                Button(
                    onClick = { showCompleteDialog = false; viewModel.resetCustom() },
                    colors = ButtonDefaults.buttonColors(containerColor = EmeraldLight)
                ) { Text("Done", color = Color.Black) }
            },
            dismissButton = {
                TextButton(onClick = {
                    showCompleteDialog = false
                    // Let them continue past target
                    viewModel.startCustomTasbih()
                }) { Text("Continue") }
            }
        )
    }

    if (!state.isStarted) {
        // ── Setup screen ──────────────────────────────────────────────────────
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            Text("✏️", fontSize = 48.sp)
            Spacer(Modifier.height(8.dp))
            Text("Custom Dhikr", style = MaterialTheme.typography.headlineSmall,
                fontWeight = FontWeight.Bold, color = GoldAccent)
            Text("Set your own dhikr phrase and target", style = MaterialTheme.typography.bodyMedium,
                color = Color.White.copy(alpha = 0.6f), textAlign = TextAlign.Center)

            Spacer(Modifier.height(32.dp))

            // Dhikr text input
            OutlinedTextField(
                value = state.dhikrText,
                onValueChange = { viewModel.updateCustomText(it) },
                label = { Text("Dhikr / Phrase", color = Color.White.copy(alpha = 0.7f)) },
                placeholder = { Text("e.g. Astaghfirullah, Durood...", color = Color.White.copy(alpha = 0.3f)) },
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(12.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedTextColor = Color.White,
                    unfocusedTextColor = Color.White,
                    focusedBorderColor = GoldAccent,
                    unfocusedBorderColor = Color.White.copy(alpha = 0.4f),
                    cursorColor = GoldAccent
                )
            )

            Spacer(Modifier.height(16.dp))

            // Target count input
            OutlinedTextField(
                value = targetInput,
                onValueChange = { v ->
                    targetInput = v
                    v.toIntOrNull()?.let { viewModel.updateCustomTarget(it) }
                },
                label = { Text("Target Count", color = Color.White.copy(alpha = 0.7f)) },
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(12.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedTextColor = Color.White,
                    unfocusedTextColor = Color.White,
                    focusedBorderColor = GoldAccent,
                    unfocusedBorderColor = Color.White.copy(alpha = 0.4f),
                    cursorColor = GoldAccent
                )
            )

            Spacer(Modifier.height(8.dp))

            // Quick-select target buttons
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                listOf(33, 100, 500, 1000).forEach { preset ->
                    Surface(
                        shape = RoundedCornerShape(8.dp),
                        color = if (state.targetCount == preset) GoldAccent else Color.White.copy(alpha = 0.15f),
                        modifier = Modifier.clickable {
                            targetInput = preset.toString()
                            viewModel.updateCustomTarget(preset)
                        }
                    ) {
                        Text(
                            preset.toString(),
                            modifier = Modifier.padding(horizontal = 12.dp, vertical = 6.dp),
                            color = if (state.targetCount == preset) Color(0xFF1A1A1A) else Color.White,
                            style = MaterialTheme.typography.labelMedium,
                            fontWeight = FontWeight.SemiBold
                        )
                    }
                }
            }

            Spacer(Modifier.height(40.dp))

            Button(
                onClick = { viewModel.startCustomTasbih() },
                enabled = state.dhikrText.isNotBlank() && state.targetCount > 0,
                modifier = Modifier.fillMaxWidth().height(56.dp),
                shape = RoundedCornerShape(16.dp),
                colors = ButtonDefaults.buttonColors(containerColor = GoldAccent)
            ) {
                Text("Start Tasbih", fontWeight = FontWeight.Bold, fontSize = 18.sp, color = Color(0xFF1A1A1A))
            }
        }
    } else {
        // ── Active counting screen ────────────────────────────────────────────
        Column(
            modifier = Modifier.fillMaxSize().padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Spacer(Modifier.height(16.dp))

            // Dhikr phrase display
            Surface(
                shape = RoundedCornerShape(16.dp),
                color = Color.White.copy(alpha = 0.1f),
                modifier = Modifier.fillMaxWidth()
            ) {
                Text(
                    text = state.dhikrText,
                    style = MaterialTheme.typography.headlineMedium,
                    fontWeight = FontWeight.Bold,
                    color = GoldAccent,
                    textAlign = TextAlign.Center,
                    modifier = Modifier.padding(horizontal = 20.dp, vertical = 16.dp)
                )
            }

            Spacer(Modifier.weight(1f))

            // Big count
            Text(state.currentCount.toString(), fontSize = 96.sp, fontWeight = FontWeight.Black,
                color = Color.White, lineHeight = 96.sp)
            Text("/ ${state.targetCount}", style = MaterialTheme.typography.titleMedium,
                color = Color.White.copy(alpha = 0.5f))

            Spacer(Modifier.height(16.dp))

            // Linear progress bar
            val progress = (state.currentCount.toFloat() / state.targetCount).coerceIn(0f, 1f)
            LinearProgressBar(progress = progress)

            Spacer(Modifier.weight(1f))

            TapButton(
                enabled = !state.isComplete,
                onClick = { vibrate(context); viewModel.customTap() }
            )

            Spacer(Modifier.height(24.dp))

            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceEvenly) {
                StatChip("Count",  state.currentCount.toString())
                StatChip("Left",   (state.targetCount - state.currentCount).coerceAtLeast(0).toString())
                StatChip("Target", state.targetCount.toString())
            }

            Spacer(Modifier.height(16.dp))

            TextButton(onClick = { viewModel.resetCustom() }) {
                Text("← Change Dhikr", color = Color.White.copy(alpha = 0.5f),
                    style = MaterialTheme.typography.labelMedium)
            }
            Spacer(Modifier.height(8.dp))
        }
    }
}

// ─── Shared UI components ──────────────────────────────────────────────────────

@Composable
fun TapButton(enabled: Boolean, onClick: () -> Unit) {
    val interactionSource = remember { MutableInteractionSource() }
    val isPressed by interactionSource.collectIsPressedAsState()
    val scale by animateFloatAsState(
        targetValue = if (isPressed) 0.92f else 1f,
        animationSpec = spring(dampingRatio = Spring.DampingRatioMediumBouncy),
        label = "scale"
    )
    val bgColor by animateColorAsState(
        targetValue = if (enabled) GoldAccent else Color.White.copy(alpha = 0.2f),
        animationSpec = tween(200), label = "btn_color"
    )

    Box(
        modifier = Modifier
            .size(180.dp)
            .scale(scale)
            .clip(CircleShape)
            .background(Brush.radialGradient(listOf(bgColor, bgColor.copy(alpha = 0.7f))))
            .clickable(
                interactionSource = interactionSource,
                indication = null,
                enabled = enabled,
                onClick = onClick
            ),
        contentAlignment = Alignment.Center
    ) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Text("☝🏼", fontSize = 48.sp)
            Spacer(Modifier.height(4.dp))
            Text(
                if (enabled) "TAP" else "Done",
                style = MaterialTheme.typography.labelLarge,
                fontWeight = FontWeight.ExtraBold,
                color = if (enabled) Color(0xFF1A1A1A) else Color.White.copy(alpha = 0.5f)
            )
        }
    }
}

@Composable
private fun DotProgressBar(completed: Int, total: Int) {
    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.Center) {
        for (i in 0 until total) {
            Box(
                modifier = Modifier
                    .size(if (i < completed) 10.dp else 8.dp)
                    .padding(2.dp)
                    .clip(CircleShape)
                    .background(if (i < completed) GoldAccent else Color.White.copy(alpha = 0.2f))
            )
        }
    }
}

@Composable
private fun LinearProgressBar(progress: Float) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height(10.dp)
            .clip(RoundedCornerShape(5.dp))
            .background(Color.White.copy(alpha = 0.15f))
    ) {
        Box(
            modifier = Modifier
                .fillMaxWidth(progress)
                .height(10.dp)
                .clip(RoundedCornerShape(5.dp))
                .background(Brush.horizontalGradient(listOf(EmeraldLight, GoldAccent)))
        )
    }
}

@Composable
private fun StatChip(label: String, value: String) {
    Surface(shape = RoundedCornerShape(12.dp), color = Color.White.copy(alpha = 0.1f)) {
        Column(
            modifier = Modifier.padding(horizontal = 20.dp, vertical = 10.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Text(value, style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold, color = GoldAccent)
            Text(label, style = MaterialTheme.typography.labelSmall, color = Color.White.copy(alpha = 0.6f))
        }
    }
}

fun vibrate(context: Context) {
    try {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vm = context.getSystemService(VibratorManager::class.java)
            vm?.defaultVibrator?.vibrate(VibrationEffect.createOneShot(30, VibrationEffect.DEFAULT_AMPLITUDE))
        } else {
            @Suppress("DEPRECATION")
            (context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator)?.vibrate(30)
        }
    } catch (_: Exception) {}
}
