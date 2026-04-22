package com.salatguard.ui.asma

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyGridState
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.grid.rememberLazyGridState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Clear
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.FavoriteBorder
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.salatguard.domain.model.AsmaName
import kotlinx.coroutines.launch

// ── Palette ───────────────────────────────────────────────────────────────────
private val Deep   = Color(0xFF0D1B2A)
private val Navy   = Color(0xFF1B2A3B)
private val Teal   = Color(0xFF0A7C6E)
private val Gold   = Color(0xFFFCD34D)
private val GoldDim= Color(0xFFB8932A)
private val White  = Color(0xFFFFFFFF)
private val Red    = Color(0xFFE57373)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AsmaScreen(
    onNavigateBack: () -> Unit,
    viewModel: AsmaViewModel = viewModel()
) {
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()
    val gridState = rememberLazyGridState()
    val scope = rememberCoroutineScope()
    var selectedName by remember { mutableStateOf<AsmaName?>(null) }
    var searchText by remember { mutableStateOf("") }
    val haptic = LocalHapticFeedback.current

    val showFab by remember { derivedStateOf { gridState.firstVisibleItemIndex > 4 } }

    Scaffold(
        containerColor = Deep,
        topBar = {
            Column {
                TopAppBar(
                    title = {
                        Column {
                            Text("Asma ul Husna", fontWeight = FontWeight.Bold, color = White)
                            Text("99 Names of Allah ﷻ",
                                style = MaterialTheme.typography.labelSmall,
                                color = Gold.copy(alpha = 0.8f))
                        }
                    },
                    navigationIcon = {
                        IconButton(onClick = onNavigateBack) {
                            Icon(Icons.AutoMirrored.Filled.ArrowBack, null, tint = White)
                        }
                    },
                    actions = {
                        // Favourites filter toggle
                        IconButton(onClick = { viewModel.toggleFavoritesFilter(); haptic.performHapticFeedback(HapticFeedbackType.LongPress) }) {
                            Icon(
                                if (uiState.showFavoritesOnly) Icons.Default.Favorite else Icons.Default.FavoriteBorder,
                                null,
                                tint = if (uiState.showFavoritesOnly) Red else White.copy(alpha = 0.6f)
                            )
                        }
                        // Learned count badge
                        Box(
                            modifier = Modifier
                                .padding(end = 12.dp)
                                .clip(RoundedCornerShape(12.dp))
                                .background(Teal.copy(alpha = 0.4f))
                                .padding(horizontal = 8.dp, vertical = 4.dp)
                        ) {
                            Text(
                                "${uiState.learnedNumbers.size}/99",
                                color = Gold, fontSize = 11.sp, fontWeight = FontWeight.Bold
                            )
                        }
                    },
                    colors = TopAppBarDefaults.topAppBarColors(containerColor = Navy)
                )
                // Search bar
                Box(Modifier.fillMaxWidth().background(Navy).padding(horizontal = 16.dp, vertical = 8.dp)) {
                    OutlinedTextField(
                        value = searchText,
                        onValueChange = { searchText = it; viewModel.onSearchChanged(it) },
                        modifier = Modifier.fillMaxWidth(),
                        placeholder = { Text("Search by name or meaning…", color = White.copy(.4f)) },
                        leadingIcon = { Icon(Icons.Default.Search, null, tint = Gold) },
                        trailingIcon = {
                            if (searchText.isNotEmpty()) {
                                IconButton(onClick = { searchText = ""; viewModel.onSearchChanged("") }) {
                                    Icon(Icons.Default.Clear, null, tint = White.copy(.5f))
                                }
                            }
                        },
                        singleLine = true,
                        keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                        shape = RoundedCornerShape(12.dp),
                        colors = OutlinedTextFieldDefaults.colors(
                            focusedTextColor = White, unfocusedTextColor = White,
                            focusedBorderColor = Gold, unfocusedBorderColor = White.copy(.25f),
                            cursorColor = Gold
                        )
                    )
                }
            }
        },
        floatingActionButton = {
            AnimatedVisibility(visible = showFab, enter = fadeIn(), exit = fadeOut()) {
                FloatingActionButton(
                    onClick = { scope.launch { gridState.animateScrollToItem(0) } },
                    containerColor = Gold, contentColor = Deep, modifier = Modifier.size(48.dp)
                ) { Text("↑", fontWeight = FontWeight.Bold, fontSize = 20.sp) }
            }
        }
    ) { padding ->
        Column(Modifier.padding(padding).fillMaxSize().background(Deep)) {

            // ── Name of the Day hero card ─────────────────────────────────────
            if (searchText.isBlank() && !uiState.showFavoritesOnly) {
                NameOfDayCard(
                    name = uiState.nameOfDay,
                    isFav = uiState.nameOfDay.number in uiState.favorites,
                    onTap = { selectedName = uiState.nameOfDay },
                    onFav = { viewModel.toggleFavorite(uiState.nameOfDay.number); haptic.performHapticFeedback(HapticFeedbackType.LongPress) }
                )
                Spacer(Modifier.height(4.dp))
            }

            // ── Stats strip ──────────────────────────────────────────────────
            val totalDhikr = uiState.dhikrCounts.values.sum()
            if (totalDhikr > 0) {
                Row(
                    Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 4.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    StatChip("Total Dhikr", totalDhikr.toString())
                    StatChip("Learned", "${uiState.learnedNumbers.size}")
                    StatChip("Favorites", "${uiState.favorites.size}")
                }
                Spacer(Modifier.height(4.dp))
            }

            // ── Grid ─────────────────────────────────────────────────────────
            if (uiState.filteredNames.isEmpty()) {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text("🔍", fontSize = 40.sp)
                        Spacer(Modifier.height(8.dp))
                        Text("No names found", color = White.copy(.5f))
                    }
                }
            } else {
                LazyVerticalGrid(
                    columns = GridCells.Fixed(3),
                    state = gridState,
                    contentPadding = PaddingValues(12.dp),
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    items(uiState.filteredNames, key = { it.number }) { name ->
                        AsmaCard(
                            name = name,
                            isFav = name.number in uiState.favorites,
                            isLearned = name.number in uiState.learnedNumbers,
                            dhikrCount = uiState.dhikrCounts.getOrDefault(name.number, 0),
                            onClick = { selectedName = name; viewModel.markLearned(name.number) }
                        )
                    }
                    item { Spacer(Modifier.height(80.dp)) }
                }
            }
        }
    }

    // ── Detail bottom sheet ───────────────────────────────────────────────────
    selectedName?.let { name ->
        AsmaDetailSheet(
            name = name,
            isFav = name.number in uiState.favorites,
            dhikrCount = uiState.dhikrCounts.getOrDefault(name.number, 0),
            onDismiss = { selectedName = null },
            onFav = { viewModel.toggleFavorite(name.number) },
            onDhikr = { viewModel.incrementDhikr(name.number) },
            onResetDhikr = { viewModel.resetDhikr(name.number) }
        )
    }
}

// ── Name of the Day Hero Card ─────────────────────────────────────────────────

@Composable
private fun NameOfDayCard(
    name: AsmaName,
    isFav: Boolean,
    onTap: () -> Unit,
    onFav: () -> Unit
) {
    Box(
        Modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp, vertical = 8.dp)
            .clip(RoundedCornerShape(20.dp))
            .background(Brush.linearGradient(listOf(Color(0xFF064E3B), Color(0xFF0A7C6E), Color(0xFF1B4F72))))
            .clickable(onClick = onTap)
            .border(1.dp, Gold.copy(.3f), RoundedCornerShape(20.dp))
    ) {
        Column(Modifier.padding(20.dp)) {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                Text("✨ Name of the Day", color = Gold, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
                IconButton(onClick = onFav, modifier = Modifier.size(24.dp)) {
                    Icon(
                        if (isFav) Icons.Default.Favorite else Icons.Default.FavoriteBorder,
                        null, tint = if (isFav) Red else White.copy(.6f),
                        modifier = Modifier.size(18.dp)
                    )
                }
            }
            Spacer(Modifier.height(8.dp))
            Text(
                name.arabic, fontSize = 36.sp, color = White,
                fontWeight = FontWeight.Bold, textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth()
            )
            Spacer(Modifier.height(6.dp))
            Text(name.transliteration, color = Gold, fontWeight = FontWeight.Bold,
                fontSize = 16.sp, modifier = Modifier.fillMaxWidth(), textAlign = TextAlign.Center)
            Text(name.meaning, color = White.copy(.8f), fontSize = 13.sp,
                modifier = Modifier.fillMaxWidth(), textAlign = TextAlign.Center)
            Spacer(Modifier.height(8.dp))
            Text(name.description, color = White.copy(.6f), fontSize = 12.sp,
                lineHeight = 18.sp, maxLines = 2, overflow = TextOverflow.Ellipsis)
        }
    }
}

// ── Grid Card ────────────────────────────────────────────────────────────────

@Composable
private fun AsmaCard(
    name: AsmaName,
    isFav: Boolean,
    isLearned: Boolean,
    dhikrCount: Int,
    onClick: () -> Unit
) {
    val bgColor = when {
        isFav    -> Brush.verticalGradient(listOf(Color(0xFF2D1B00), Color(0xFF4A2E00)))
        isLearned-> Brush.verticalGradient(listOf(Color(0xFF0A3728), Color(0xFF0D4F38)))
        else     -> Brush.verticalGradient(listOf(Navy, Color(0xFF1E3044)))
    }

    Box(
        Modifier
            .aspectRatio(0.85f)
            .clip(RoundedCornerShape(14.dp))
            .background(bgColor)
            .border(
                1.dp,
                if (isFav) Gold.copy(.5f) else White.copy(.1f),
                RoundedCornerShape(14.dp)
            )
            .clickable(onClick = onClick)
    ) {
        Column(
            Modifier.fillMaxSize().padding(8.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            // Number badge
            Box(
                Modifier.size(22.dp).clip(CircleShape)
                    .background(if (isFav) Gold else Teal.copy(.4f)),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    name.number.toString(), fontSize = 9.sp,
                    fontWeight = FontWeight.Bold,
                    color = if (isFav) Deep else White
                )
            }
            Spacer(Modifier.height(6.dp))
            Text(
                name.arabic, fontSize = 20.sp, color = White,
                fontWeight = FontWeight.Bold, textAlign = TextAlign.Center,
                maxLines = 1
            )
            Spacer(Modifier.height(4.dp))
            Text(
                name.transliteration, fontSize = 9.sp, color = Gold,
                textAlign = TextAlign.Center, maxLines = 1,
                overflow = TextOverflow.Ellipsis, fontWeight = FontWeight.Medium
            )
            Text(
                name.meaning, fontSize = 8.sp, color = White.copy(.55f),
                textAlign = TextAlign.Center, maxLines = 1, overflow = TextOverflow.Ellipsis
            )
            if (dhikrCount > 0) {
                Spacer(Modifier.height(4.dp))
                Text("$dhikrCount ×", fontSize = 9.sp, color = Gold.copy(.8f), fontWeight = FontWeight.Bold)
            }
        }
        // Learned dot
        if (isLearned) {
            Box(
                Modifier.size(8.dp).clip(CircleShape)
                    .background(Teal).align(Alignment.TopEnd)
                    .offset((-4).dp, 4.dp)
            )
        }
    }
}

// ── Detail Bottom Sheet ───────────────────────────────────────────────────────

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun AsmaDetailSheet(
    name: AsmaName,
    isFav: Boolean,
    dhikrCount: Int,
    onDismiss: () -> Unit,
    onFav: () -> Unit,
    onDhikr: () -> Unit,
    onResetDhikr: () -> Unit
) {
    val haptic = LocalHapticFeedback.current
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    val scope = rememberCoroutineScope()

    // Animate dhikr button scale on tap
    var dhikrTapped by remember { mutableStateOf(false) }
    val btnScale by animateFloatAsState(
        targetValue = if (dhikrTapped) 0.88f else 1f,
        animationSpec = tween(100),
        finishedListener = { dhikrTapped = false },
        label = "dhikr_scale"
    )

    // Progress toward 33 recitations
    val progress = (dhikrCount % 33) / 33f

    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        containerColor = Navy,
        dragHandle = {
            Box(
                Modifier.padding(top = 12.dp, bottom = 4.dp)
                    .size(40.dp, 4.dp)
                    .clip(CircleShape)
                    .background(White.copy(.2f))
            )
        }
    ) {
        Column(
            Modifier.fillMaxWidth().padding(horizontal = 24.dp).padding(bottom = 36.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            // Number + fav row
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.size(36.dp).clip(CircleShape).background(Teal), contentAlignment = Alignment.Center) {
                    Text(name.number.toString(), color = White, fontWeight = FontWeight.Bold, fontSize = 14.sp)
                }
                IconButton(onClick = { onFav(); haptic.performHapticFeedback(HapticFeedbackType.LongPress) }) {
                    Icon(if (isFav) Icons.Default.Favorite else Icons.Default.FavoriteBorder,
                        null, tint = if (isFav) Red else White.copy(.5f))
                }
            }

            Spacer(Modifier.height(12.dp))

            // Arabic name — large and beautiful
            Box(
                Modifier.fillMaxWidth()
                    .clip(RoundedCornerShape(16.dp))
                    .background(Brush.radialGradient(listOf(Teal.copy(.25f), Color.Transparent)))
                    .border(1.dp, Gold.copy(.2f), RoundedCornerShape(16.dp))
                    .padding(vertical = 24.dp, horizontal = 16.dp),
                contentAlignment = Alignment.Center
            ) {
                Text(name.arabic, fontSize = 52.sp, color = White, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center)
            }

            Spacer(Modifier.height(16.dp))

            Text(name.transliteration, color = Gold, fontWeight = FontWeight.Bold, fontSize = 22.sp)
            Spacer(Modifier.height(4.dp))
            Text(name.meaning, color = White.copy(.85f), fontSize = 16.sp, textAlign = TextAlign.Center)
            Spacer(Modifier.height(12.dp))

            // Description card
            Surface(shape = RoundedCornerShape(12.dp), color = Deep.copy(.5f), modifier = Modifier.fillMaxWidth()) {
                Text(
                    name.description, color = White.copy(.7f), fontSize = 13.sp,
                    lineHeight = 21.sp, modifier = Modifier.padding(14.dp)
                )
            }

            Spacer(Modifier.height(24.dp))

            // ── Dhikr section ──────────────────────────────────────────────
            Text("Dhikr Counter", color = Gold, fontWeight = FontWeight.SemiBold, fontSize = 13.sp)
            Spacer(Modifier.height(8.dp))

            // Progress ring (33 × cycles)
            Box(Modifier.size(140.dp), contentAlignment = Alignment.Center) {
                CircularProgressIndicator(
                    progress = { progress },
                    modifier = Modifier.fillMaxSize(),
                    color = Gold,
                    trackColor = White.copy(.1f),
                    strokeWidth = 6.dp
                )
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(
                        dhikrCount.toString(), color = White,
                        fontSize = 36.sp, fontWeight = FontWeight.Black
                    )
                    Text(
                        "${dhikrCount / 33} × 33",
                        color = Gold.copy(.7f), fontSize = 11.sp
                    )
                }
            }

            Spacer(Modifier.height(16.dp))

            // Dhikr tap button
            Box(
                Modifier
                    .scale(btnScale)
                    .size(100.dp)
                    .clip(CircleShape)
                    .background(Brush.radialGradient(listOf(Teal, Color(0xFF064E3B))))
                    .border(2.dp, Gold.copy(.4f), CircleShape)
                    .clickable {
                        dhikrTapped = true
                        onDhikr()
                        haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                    },
                contentAlignment = Alignment.Center
            ) {
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text("ذِكْر", fontSize = 18.sp, color = Gold, fontWeight = FontWeight.Bold)
                    Text("Tap", fontSize = 10.sp, color = White.copy(.6f))
                }
            }

            Spacer(Modifier.height(12.dp))
            TextButton(onClick = { onResetDhikr(); haptic.performHapticFeedback(HapticFeedbackType.LongPress) }) {
                Text("Reset Counter", color = White.copy(.4f), fontSize = 12.sp)
            }
        }
    }
}

// ── Stat chip ─────────────────────────────────────────────────────────────────

@Composable
private fun StatChip(label: String, value: String) {
    Surface(shape = RoundedCornerShape(20.dp), color = Teal.copy(.2f)) {
        Row(
            Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(4.dp)
        ) {
            Text(label, color = White.copy(.5f), fontSize = 10.sp)
            Text(value, color = Gold, fontSize = 10.sp, fontWeight = FontWeight.Bold)
        }
    }
}
