package com.salatguard.ui.namaz

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.ArrowForward
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.hilt.navigation.compose.hiltViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.salatguard.domain.model.Gender
import com.salatguard.domain.model.NamazMode
import com.salatguard.domain.model.NamazStep
import com.salatguard.domain.model.NamazSteps
import com.salatguard.domain.model.PrayerType

private val GreenDark  = Color(0xFF065F46)
private val GreenMid   = Color(0xFF047857)
private val Gold       = Color(0xFFFCD34D)
private val Cream      = Color(0xFFFFFBF0)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun NamazGuideScreen(
    onNavigateBack: () -> Unit,
    viewModel: NamazViewModel = hiltViewModel()
) {
    val mode        by viewModel.mode.collectAsStateWithLifecycle()
    val gender      by viewModel.gender.collectAsStateWithLifecycle()
    val prayerType  by viewModel.prayerType.collectAsStateWithLifecycle()

    var showPrayerMenu by remember { mutableStateOf(false) }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Column {
                        Text("Namaz Guide", fontWeight = FontWeight.Bold)
                        Text("Hanafi Method — ${if (gender == Gender.MALE) "Male" else "Female"}",
                            style = MaterialTheme.typography.labelSmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, "Back")
                    }
                },
                actions = {
                    // Gender toggle
                    IconButton(onClick = { viewModel.toggleGender() }) {
                        Icon(
                            if (gender == Gender.MALE) Icons.Default.Man else Icons.Default.Woman,
                            contentDescription = "Toggle Gender",
                            tint = Gold
                        )
                    }
                    // Prayer type picker
                    Box {
                        IconButton(onClick = { showPrayerMenu = true }) {
                            Icon(Icons.Default.FilterList, "Prayer Type", tint = Gold)
                        }
                        DropdownMenu(expanded = showPrayerMenu, onDismissRequest = { showPrayerMenu = false }) {
                            PrayerType.entries.forEach { pt ->
                                DropdownMenuItem(
                                    text = { Text(pt.label) },
                                    onClick = { viewModel.setPrayerType(pt); showPrayerMenu = false },
                                    leadingIcon = {
                                        if (pt == prayerType) Icon(Icons.Default.Check, null, tint = GreenDark)
                                    }
                                )
                            }
                        }
                    }
                }
            )
        }
    ) { padding ->
        Column(Modifier.fillMaxSize().padding(padding)) {

            // ── Mode Selector ─────────────────────────────────────────────────
            TabRow(selectedTabIndex = mode.ordinal) {
                NamazMode.entries.forEachIndexed { i, m ->
                    Tab(
                        selected = mode.ordinal == i,
                        onClick  = { viewModel.setMode(m) },
                        text     = {
                            Text(when (m) {
                                NamazMode.GUIDE    -> "📖 Guide"
                                NamazMode.PRACTICE -> "⏱ Practice"
                                NamazMode.QUIZ     -> "🎯 Quiz"
                            })
                        }
                    )
                }
            }

            // ── Content ───────────────────────────────────────────────────────
            when (mode) {
                NamazMode.GUIDE    -> GuideMode(viewModel, gender)
                NamazMode.PRACTICE -> PracticeMode(viewModel)
                NamazMode.QUIZ     -> QuizMode(viewModel)
            }
        }
    }
}

// ── GUIDE MODE ────────────────────────────────────────────────────────────────

@Composable
private fun GuideMode(viewModel: NamazViewModel, gender: Gender) {
    val currentStep by viewModel.currentStep.collectAsStateWithLifecycle()
    val steps = viewModel.steps

    Column(Modifier.fillMaxSize()) {
        // Step dot indicators
        LazyRow(
            modifier = Modifier.fillMaxWidth().padding(8.dp),
            horizontalArrangement = Arrangement.Center
        ) {
            itemsIndexed(steps) { i, _ ->
                Box(
                    modifier = Modifier
                        .padding(3.dp)
                        .size(if (i == currentStep) 12.dp else 8.dp)
                        .clip(CircleShape)
                        .background(if (i == currentStep) GreenDark else GreenDark.copy(alpha = 0.25f))
                        .clickable { viewModel.goToStep(i) }
                )
            }
        }

        // Step content
        StepCard(
            step   = steps[currentStep],
            gender = gender,
            modifier = Modifier.weight(1f)
        )

        // Navigation
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(16.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Button(
                onClick = { viewModel.prevStep() },
                enabled = currentStep > 0,
                colors = ButtonDefaults.buttonColors(containerColor = GreenDark)
            ) {
                Icon(Icons.AutoMirrored.Filled.ArrowBack, null)
                Spacer(Modifier.width(4.dp))
                Text("Previous")
            }

            Text(
                "${currentStep + 1} / ${steps.size}",
                fontWeight = FontWeight.Bold,
                color = GreenDark
            )

            Button(
                onClick = { viewModel.nextStep() },
                enabled = currentStep < steps.size - 1,
                colors = ButtonDefaults.buttonColors(containerColor = GreenDark)
            ) {
                Text("Next")
                Spacer(Modifier.width(4.dp))
                Icon(Icons.AutoMirrored.Filled.ArrowForward, null)
            }
        }
    }
}

@Composable
private fun StepCard(step: NamazStep, gender: Gender, modifier: Modifier = Modifier) {
    Column(
        modifier = modifier
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 16.dp)
    ) {
        // Image
        Card(
            modifier = Modifier.fillMaxWidth().height(240.dp),
            shape = RoundedCornerShape(20.dp),
            elevation = CardDefaults.cardElevation(4.dp)
        ) {
            Image(
                painter = painterResource(step.imageResId),
                contentDescription = step.name,
                modifier = Modifier.fillMaxSize(),
                contentScale = ContentScale.Crop
            )
        }

        Spacer(Modifier.height(12.dp))

        // Step name header
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .background(Brush.horizontalGradient(listOf(GreenDark, GreenMid)), RoundedCornerShape(12.dp))
                .padding(12.dp)
        ) {
            Column {
                Text(step.name, fontWeight = FontWeight.Bold, fontSize = 18.sp, color = Color.White)
                Text(step.arabicName, fontSize = 20.sp, color = Gold, fontWeight = FontWeight.Medium)
            }
        }

        Spacer(Modifier.height(10.dp))

        // Description
        Card(modifier = Modifier.fillMaxWidth(), shape = RoundedCornerShape(14.dp)) {
            Column(Modifier.padding(14.dp)) {
                Text("What to do", style = MaterialTheme.typography.labelMedium,
                    color = GreenDark, fontWeight = FontWeight.Bold)
                Spacer(Modifier.height(4.dp))
                Text(step.description, style = MaterialTheme.typography.bodyMedium)
            }
        }

        Spacer(Modifier.height(10.dp))

        // Arabic Dua
        Card(
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(14.dp),
            colors = CardDefaults.cardColors(containerColor = GreenDark.copy(alpha = 0.07f))
        ) {
            Column(Modifier.padding(14.dp)) {
                Text("Dua / Recitation", style = MaterialTheme.typography.labelMedium,
                    color = GreenDark, fontWeight = FontWeight.Bold)
                Spacer(Modifier.height(6.dp))
                Text(
                    step.arabicDua,
                    fontSize = 20.sp,
                    textAlign = TextAlign.End,
                    modifier = Modifier.fillMaxWidth(),
                    lineHeight = 36.sp,
                    color = MaterialTheme.colorScheme.onSurface
                )
                Spacer(Modifier.height(6.dp))
                HorizontalDivider(color = GreenDark.copy(alpha = 0.15f))
                Spacer(Modifier.height(6.dp))
                Text(step.transliteration,
                    style = MaterialTheme.typography.bodySmall,
                    fontWeight = FontWeight.Medium,
                    color = GreenDark)
                Spacer(Modifier.height(4.dp))
                Text("\"${step.englishMeaning}\"",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    fontWeight = FontWeight.Normal)
                if (step.repetitions > 1) {
                    Spacer(Modifier.height(4.dp))
                    Surface(shape = RoundedCornerShape(6.dp), color = Gold.copy(alpha = 0.3f)) {
                        Text("Recite ${step.repetitions}×",
                            modifier = Modifier.padding(horizontal = 8.dp, vertical = 3.dp),
                            style = MaterialTheme.typography.labelSmall,
                            color = Color(0xFF78350F), fontWeight = FontWeight.Bold)
                    }
                }
            }
        }

        Spacer(Modifier.height(10.dp))

        // Hanafi Notes
        val note = if (gender == Gender.MALE) step.maleNotes else step.femaleNotes
        Card(
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(14.dp),
            colors = CardDefaults.cardColors(containerColor = Color(0xFF1E40AF).copy(alpha = 0.07f))
        ) {
            Row(Modifier.padding(14.dp)) {
                Icon(Icons.Default.Info, null,
                    tint = Color(0xFF1E40AF), modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(8.dp))
                Column {
                    Text("Hanafi Note (${if (gender == Gender.MALE) "Male" else "Female"})",
                        style = MaterialTheme.typography.labelSmall,
                        color = Color(0xFF1E40AF), fontWeight = FontWeight.Bold)
                    Spacer(Modifier.height(3.dp))
                    Text(note, style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurface)
                }
            }
        }

        Spacer(Modifier.height(24.dp))
    }
}

// ── PRACTICE MODE ─────────────────────────────────────────────────────────────

@Composable
private fun PracticeMode(viewModel: NamazViewModel) {
    val step       by viewModel.practiceStep.collectAsStateWithLifecycle()
    val seconds    by viewModel.timerSeconds.collectAsStateWithLifecycle()
    val total      by viewModel.timerTotal.collectAsStateWithLifecycle()
    val running    by viewModel.practiceRunning.collectAsStateWithLifecycle()
    val finished   by viewModel.practiceFinished.collectAsStateWithLifecycle()
    val elapsed    by viewModel.totalPracticeTime.collectAsStateWithLifecycle()
    val gender     by viewModel.gender.collectAsStateWithLifecycle()
    val steps = viewModel.steps

    if (finished) {
        // Completion screen
        Box(Modifier.fillMaxSize(), Alignment.Center) {
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                modifier = Modifier.padding(24.dp)
            ) {
                Text("🎉", fontSize = 64.sp)
                Spacer(Modifier.height(12.dp))
                Text("Practice Complete!", fontWeight = FontWeight.Bold,
                    style = MaterialTheme.typography.headlineSmall)
                Spacer(Modifier.height(8.dp))
                Text("You completed all ${steps.size} steps",
                    color = MaterialTheme.colorScheme.onSurfaceVariant)
                Text("Total time: ${elapsed / 1000}s",
                    color = GreenDark, fontWeight = FontWeight.SemiBold)
                Spacer(Modifier.height(24.dp))
                Button(
                    onClick = { viewModel.resetPractice() },
                    colors = ButtonDefaults.buttonColors(containerColor = GreenDark)
                ) { Text("Practice Again", color = Color.White) }
            }
        }
        return
    }

    val currentNamazStep = steps.getOrNull(step) ?: return
    val progress = if (total > 0) (total - seconds).toFloat() / total else 0f

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(16.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        // Progress header
        Row(Modifier.fillMaxWidth(), Arrangement.SpaceBetween) {
            Text("Step ${step + 1} of ${steps.size}", fontWeight = FontWeight.SemiBold)
            Text("${seconds}s", color = if (seconds <= 3) Color.Red else GreenDark,
                fontWeight = FontWeight.Bold, fontSize = 18.sp)
        }
        Spacer(Modifier.height(8.dp))
        LinearProgressIndicator(
            progress = { (step + 1).toFloat() / steps.size },
            modifier = Modifier.fillMaxWidth().clip(RoundedCornerShape(8.dp)),
            color = GreenDark,
            trackColor = GreenDark.copy(alpha = 0.2f)
        )
        Spacer(Modifier.height(8.dp))
        // Timer ring
        LinearProgressIndicator(
            progress = { progress },
            modifier = Modifier.fillMaxWidth().height(8.dp).clip(RoundedCornerShape(8.dp)),
            color = if (seconds <= 3) Color.Red else Gold,
            trackColor = Color.LightGray.copy(alpha = 0.3f)
        )
        Spacer(Modifier.height(12.dp))

        // Image
        Card(
            modifier = Modifier.fillMaxWidth().height(200.dp),
            shape = RoundedCornerShape(20.dp)
        ) {
            Image(painterResource(currentNamazStep.imageResId), currentNamazStep.name,
                Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
        }

        Spacer(Modifier.height(12.dp))

        // Step name + Arabic
        Text(currentNamazStep.name, fontWeight = FontWeight.Bold,
            style = MaterialTheme.typography.titleMedium)
        Text(currentNamazStep.arabicName, fontSize = 20.sp, color = GreenDark)
        Spacer(Modifier.height(6.dp))
        Text(currentNamazStep.transliteration,
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            textAlign = TextAlign.Center)
        Spacer(Modifier.height(4.dp))
        val note = if (gender == Gender.MALE) currentNamazStep.maleNotes else currentNamazStep.femaleNotes
        Text(note, style = MaterialTheme.typography.bodySmall,
            color = Color(0xFF1E40AF), textAlign = TextAlign.Center,
            modifier = Modifier.padding(horizontal = 16.dp))

        Spacer(Modifier.weight(1f))

        // Controls
        Row(
            Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceEvenly,
            verticalAlignment = Alignment.CenterVertically
        ) {
            OutlinedButton(
                onClick = { viewModel.resetPractice() },
                border = ButtonDefaults.outlinedButtonBorder
            ) { Icon(Icons.Default.RestartAlt, null); Spacer(Modifier.width(4.dp)); Text("Reset") }

            FloatingActionButton(
                onClick = {
                    if (!running && !finished) viewModel.startPractice()
                    else if (running) viewModel.pausePractice()
                    else viewModel.resumePractice()
                },
                containerColor = GreenDark
            ) {
                Icon(
                    if (running) Icons.Default.Pause else Icons.Default.PlayArrow,
                    null, tint = Color.White, modifier = Modifier.size(28.dp)
                )
            }

            OutlinedButton(onClick = { viewModel.skipPracticeStep() }) {
                Text("Skip"); Spacer(Modifier.width(4.dp))
                Icon(Icons.AutoMirrored.Filled.ArrowForward, null)
            }
        }
        Spacer(Modifier.height(16.dp))
    }
}

// ── QUIZ MODE ─────────────────────────────────────────────────────────────────

@Composable
private fun QuizMode(viewModel: NamazViewModel) {
    val quiz by viewModel.quizState.collectAsStateWithLifecycle()

    LaunchedEffect(Unit) {
        if (quiz.questions.isEmpty()) viewModel.resetQuiz()
    }

    if (quiz.questions.isEmpty()) {
        Box(Modifier.fillMaxSize(), Alignment.Center) { CircularProgressIndicator() }
        return
    }

    if (quiz.isFinished) {
        QuizResults(
            score    = quiz.score,
            total    = quiz.questions.size,
            onRetry  = { viewModel.resetQuiz() }
        )
        return
    }

    val question = quiz.questions[quiz.questionIndex]
    val choices  = remember(quiz.questionIndex) { viewModel.choicesFor(question) }

    Column(
        modifier = Modifier.fillMaxSize().padding(16.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        // Progress
        Text("Question ${quiz.questionIndex + 1} / ${quiz.questions.size}",
            style = MaterialTheme.typography.labelMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant)
        LinearProgressIndicator(
            progress = { (quiz.questionIndex + 1).toFloat() / quiz.questions.size },
            modifier = Modifier.fillMaxWidth().padding(vertical = 8.dp)
                .clip(RoundedCornerShape(8.dp)),
            color = GreenDark
        )
        Text("Score: ${quiz.score}", fontWeight = FontWeight.Bold, color = GreenDark)
        Spacer(Modifier.height(12.dp))

        // Question image
        Card(
            modifier = Modifier.fillMaxWidth().height(220.dp),
            shape = RoundedCornerShape(20.dp),
            elevation = CardDefaults.cardElevation(4.dp)
        ) {
            Image(painterResource(question.imageResId), question.name,
                Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
        }
        Spacer(Modifier.height(16.dp))
        Text("Which prayer position is this?",
            style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold,
            textAlign = TextAlign.Center)
        Spacer(Modifier.height(12.dp))

        // Answer choices
        choices.forEach { choice ->
            val selected  = quiz.selectedAnswer == choice
            val isCorrect = choice == question.name
            val bgColor = when {
                quiz.selectedAnswer == null -> MaterialTheme.colorScheme.surface
                isCorrect                   -> Color(0xFF065F46).copy(alpha = 0.15f)
                selected                    -> Color.Red.copy(alpha = 0.12f)
                else                        -> MaterialTheme.colorScheme.surface
            }
            Card(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(vertical = 4.dp)
                    .border(
                        width = if (selected || (quiz.selectedAnswer != null && isCorrect)) 2.dp else 1.dp,
                        color = when {
                            quiz.selectedAnswer == null -> MaterialTheme.colorScheme.outlineVariant
                            isCorrect                   -> GreenDark
                            selected                    -> Color.Red
                            else                        -> MaterialTheme.colorScheme.outlineVariant
                        },
                        shape = RoundedCornerShape(12.dp)
                    )
                    .clickable(enabled = quiz.selectedAnswer == null) {
                        viewModel.submitQuizAnswer(choice)
                    },
                shape = RoundedCornerShape(12.dp),
                colors = CardDefaults.cardColors(containerColor = bgColor)
            ) {
                Row(
                    Modifier.fillMaxWidth().padding(14.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(choice, Modifier.weight(1f), fontWeight = FontWeight.Medium)
                    if (quiz.selectedAnswer != null) {
                        if (isCorrect) Icon(Icons.Default.CheckCircle, null, tint = GreenDark)
                        else if (selected) Icon(Icons.Default.Cancel, null, tint = Color.Red)
                    }
                }
            }
        }

        Spacer(Modifier.weight(1f))

        if (quiz.selectedAnswer != null) {
            Button(
                onClick  = { viewModel.nextQuizQuestion() },
                modifier = Modifier.fillMaxWidth(),
                colors   = ButtonDefaults.buttonColors(containerColor = GreenDark)
            ) {
                Text(
                    if (quiz.questionIndex + 1 >= quiz.questions.size) "See Results" else "Next Question",
                    color = Color.White
                )
            }
        }
        Spacer(Modifier.height(8.dp))
    }
}

@Composable
private fun QuizResults(score: Int, total: Int, onRetry: () -> Unit) {
    val pct = (score * 100) / total
    Box(Modifier.fillMaxSize(), Alignment.Center) {
        Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.padding(24.dp)) {
            Text(when {
                pct >= 90 -> "🏆"
                pct >= 70 -> "⭐"
                pct >= 50 -> "📖"
                else      -> "🤲"
            }, fontSize = 64.sp)
            Spacer(Modifier.height(12.dp))
            Text("Quiz Complete!", fontWeight = FontWeight.Bold,
                style = MaterialTheme.typography.headlineSmall)
            Spacer(Modifier.height(8.dp))
            Text("$score / $total correct  ($pct%)",
                style = MaterialTheme.typography.titleMedium, color = GreenDark)
            Spacer(Modifier.height(6.dp))
            Text(when {
                pct >= 90 -> "Masha'Allah! Excellent knowledge!"
                pct >= 70 -> "Very good! Keep practising."
                pct >= 50 -> "Good effort. Review the guide."
                else      -> "Keep learning — Insha'Allah you'll improve!"
            }, color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = TextAlign.Center)
            Spacer(Modifier.height(24.dp))
            Button(
                onClick = onRetry,
                colors  = ButtonDefaults.buttonColors(containerColor = GreenDark)
            ) { Text("Try Again", color = Color.White) }
        }
    }
}
