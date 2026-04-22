package com.salatguard.ui.quran

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.widget.Toast
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Bookmark
import androidx.compose.material.icons.filled.BookmarkBorder
import androidx.compose.material.icons.filled.ContentCopy
import androidx.compose.material.icons.filled.TextDecrease
import androidx.compose.material.icons.filled.TextIncrease
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.hilt.navigation.compose.hiltViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.salatguard.data.repository.AyahPair
import com.salatguard.data.repository.QuranSurah

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun QuranReaderScreen(
    surahNumber:    Int,
    scrollToAyah:  Int = 0,
    onNavigateBack: () -> Unit,
    viewModel:      QuranViewModel = hiltViewModel()
) {
    val readerState by viewModel.readerState.collectAsStateWithLifecycle()
    val bookmarks   by viewModel.bookmarks.collectAsStateWithLifecycle()
    val fontSize    by viewModel.fontSize.collectAsStateWithLifecycle()
    val context     = LocalContext.current
    val listState   = rememberLazyListState()

    LaunchedEffect(surahNumber) { viewModel.loadSurah(surahNumber) }

    // Scroll to requested ayah once surah is loaded
    LaunchedEffect(readerState, scrollToAyah) {
        if (readerState is SurahReaderState.Success && scrollToAyah > 0) {
            val idx = (scrollToAyah - 1).coerceAtLeast(0)
            listState.animateScrollToItem(idx + 2) // +2 for header items
        }
    }

    // Save last-read position when navigating away
    DisposableEffect(Unit) {
        onDispose {
            val state = readerState
            if (state is SurahReaderState.Success) {
                val firstVisible = listState.firstVisibleItemIndex.coerceAtLeast(0)
                val ayahIndex    = (firstVisible - 2).coerceAtLeast(0)
                val ayahNum      = state.surah.ayahs.getOrNull(ayahIndex)?.numberInSurah ?: 1
                viewModel.saveLastRead(surahNumber, ayahNum, state.surah.englishName)
            }
        }
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    when (val s = readerState) {
                        is SurahReaderState.Success -> Column {
                            Text(s.surah.englishName, fontWeight = FontWeight.Bold)
                            Text("${s.surah.name}  •  ${s.surah.ayahs.size} Ayahs",
                                style = MaterialTheme.typography.labelSmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                        else -> Text("Loading…")
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, "Back")
                    }
                },
                actions = {
                    // Font size controls
                    IconButton(onClick = { viewModel.setFontSize((fontSize - 1).coerceAtLeast(1)) }) {
                        Icon(Icons.Default.TextDecrease, "Decrease font")
                    }
                    Text(
                        when (fontSize) { 1 -> "S"; 3 -> "L"; else -> "M" },
                        fontWeight = FontWeight.Bold,
                        modifier = Modifier.padding(horizontal = 4.dp)
                    )
                    IconButton(onClick = { viewModel.setFontSize((fontSize + 1).coerceAtMost(3)) }) {
                        Icon(Icons.Default.TextIncrease, "Increase font")
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = MaterialTheme.colorScheme.surface
                )
            )
        }
    ) { padding ->
        when (val state = readerState) {
            is SurahReaderState.Loading, SurahReaderState.Idle -> {
                Box(Modifier.fillMaxSize().padding(padding), Alignment.Center) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        CircularProgressIndicator()
                        Spacer(Modifier.height(12.dp))
                        Text("Loading Surah…",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                }
            }
            is SurahReaderState.Error -> {
                Box(Modifier.fillMaxSize().padding(padding), Alignment.Center) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(state.message, color = MaterialTheme.colorScheme.error)
                        Spacer(Modifier.height(8.dp))
                        Button(onClick = { viewModel.loadSurah(surahNumber) }) { Text("Retry") }
                    }
                }
            }
            is SurahReaderState.Success -> {
                SurahReader(
                    surah     = state.surah,
                    bookmarks = bookmarks,
                    fontSize  = fontSize,
                    listState = listState,
                    padding   = padding,
                    onToggleBookmark = { ayah ->
                        viewModel.toggleBookmark(
                            surahNumber, ayah.numberInSurah, ayah.arabic, state.surah.englishName
                        )
                    },
                    onCopyAyah = { ayah ->
                        val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                        val clip = ClipData.newPlainText(
                            "Ayah",
                            "${ayah.arabic}\n\n${ayah.translation}\n— Surah ${state.surah.englishName} [${surahNumber}:${ayah.numberInSurah}] (Kanzul Iman)"
                        )
                        cm.setPrimaryClip(clip)
                        Toast.makeText(context, "Ayah copied!", Toast.LENGTH_SHORT).show()
                    }
                )
            }
        }
    }
}

// ── Surah Content ─────────────────────────────────────────────────────────────

@Composable
private fun SurahReader(
    surah:           QuranSurah,
    bookmarks:       Set<String>,
    fontSize:        Int,
    listState:       LazyListState,
    padding:         PaddingValues,
    onToggleBookmark: (AyahPair) -> Unit,
    onCopyAyah:       (AyahPair) -> Unit
) {
    val arabicFontSp = when (fontSize) { 1 -> 20.sp; 3 -> 32.sp; else -> 26.sp }
    val transFontSp  = when (fontSize) { 1 -> 13.sp; 3 -> 18.sp; else -> 15.sp }

    LazyColumn(
        state = listState,
        modifier = Modifier
            .fillMaxSize()
            .padding(padding),
        contentPadding = PaddingValues(bottom = 32.dp)
    ) {
        // ── Surah Header ──────────────────────────────────────────────────────
        item(key = "header") {
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(
                        Brush.verticalGradient(
                            listOf(Color(0xFF065F46), Color(0xFF047857))
                        )
                    )
                    .padding(24.dp),
                contentAlignment = Alignment.Center
            ) {
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(
                        surah.name,
                        fontSize = 32.sp,
                        fontWeight = FontWeight.Bold,
                        color = Color.White,
                        textAlign = TextAlign.Center,
                        style = LocalTextStyle.current.copy(textDirection = TextDirection.Rtl)
                    )
                    Spacer(Modifier.height(6.dp))
                    Text(
                        "${surah.englishName}  —  ${surah.englishNameTranslation}",
                        style = MaterialTheme.typography.titleMedium,
                        color = Color(0xFFFCD34D),
                        textAlign = TextAlign.Center
                    )
                    Spacer(Modifier.height(4.dp))
                    Text(
                        "${surah.revelationType}  •  ${surah.ayahs.size} Ayahs",
                        style = MaterialTheme.typography.labelMedium,
                        color = Color.White.copy(alpha = 0.7f)
                    )
                }
            }
        }

        // ── Bismillah (shown for all surahs except At-Tawba [9]) ─────────────
        if (surah.number != 9) {
            item(key = "bismillah") {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 16.dp, vertical = 12.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        "بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ",
                        fontSize = 24.sp,
                        fontWeight = FontWeight.Medium,
                        color = Color(0xFF065F46),
                        textAlign = TextAlign.Center,
                        style = LocalTextStyle.current.copy(textDirection = TextDirection.Rtl)
                    )
                }
            }
        }

        // ── Ayahs ─────────────────────────────────────────────────────────────
        items(surah.ayahs, key = { it.numberInSurah }) { ayah ->
            val bookmarkKey = "${surah.number}:${ayah.numberInSurah}"
            val isBookmarked = bookmarks.contains(bookmarkKey)

            AyahCard(
                ayah         = ayah,
                surahNumber  = surah.number,
                isBookmarked = isBookmarked,
                arabicFontSp = arabicFontSp.value,
                transFontSp  = transFontSp.value,
                onBookmark   = { onToggleBookmark(ayah) },
                onCopy       = { onCopyAyah(ayah) }
            )
        }
    }
}

// ── Individual Ayah Card ──────────────────────────────────────────────────────

@Composable
private fun AyahCard(
    ayah:         AyahPair,
    surahNumber:  Int,
    isBookmarked: Boolean,
    arabicFontSp: Float,
    transFontSp:  Float,
    onBookmark:   () -> Unit,
    onCopy:       () -> Unit
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 12.dp, vertical = 5.dp),
        shape = RoundedCornerShape(16.dp),
        elevation = CardDefaults.cardElevation(1.dp),
        colors = CardDefaults.cardColors(
            containerColor = if (ayah.sajda)
                Color(0xFF065F46).copy(alpha = 0.06f)
            else MaterialTheme.colorScheme.surface
        )
    ) {
        Column(modifier = Modifier.fillMaxWidth().padding(16.dp)) {

            // Sajda indicator
            if (ayah.sajda) {
                Surface(
                    shape = RoundedCornerShape(6.dp),
                    color = Color(0xFF065F46).copy(alpha = 0.15f),
                    modifier = Modifier.padding(bottom = 6.dp)
                ) {
                    Text(
                        "Ayah of Sajda (Prostration)",
                        modifier = Modifier.padding(horizontal = 8.dp, vertical = 2.dp),
                        style = MaterialTheme.typography.labelSmall,
                        color = Color(0xFF065F46),
                        fontWeight = FontWeight.SemiBold
                    )
                }
            }

            // Arabic text
            Text(
                text = ayah.arabic,
                fontSize = arabicFontSp.sp,
                fontWeight = FontWeight.Medium,
                lineHeight = (arabicFontSp * 1.8f).sp,
                textAlign = TextAlign.End,
                modifier = Modifier.fillMaxWidth(),
                style = LocalTextStyle.current.copy(textDirection = TextDirection.Rtl),
                color = MaterialTheme.colorScheme.onSurface
            )

            Spacer(Modifier.height(10.dp))
            HorizontalDivider(color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.06f))
            Spacer(Modifier.height(10.dp))

            // Translation
            Text(
                text = ayah.translation,
                fontSize = transFontSp.sp,
                lineHeight = (transFontSp * 1.7f).sp,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                textAlign = TextAlign.Start,
                modifier = Modifier.fillMaxWidth()
            )

            Spacer(Modifier.height(10.dp))

            // Bottom bar: ayah number + actions
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                // Juz + Ayah badge
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(
                        modifier = Modifier
                            .size(32.dp)
                            .clip(CircleShape)
                            .background(
                                MaterialTheme.colorScheme.primaryContainer
                            ),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            ayah.numberInSurah.toString(),
                            fontWeight = FontWeight.Bold,
                            fontSize = 12.sp,
                            color = MaterialTheme.colorScheme.onPrimaryContainer
                        )
                    }
                    Spacer(Modifier.width(6.dp))
                    Text(
                        "Juz ${ayah.juz}",
                        style = MaterialTheme.typography.labelSmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
                // Action icons
                Row {
                    IconButton(onClick = onCopy, modifier = Modifier.size(36.dp)) {
                        Icon(Icons.Default.ContentCopy, "Copy",
                            modifier = Modifier.size(18.dp),
                            tint = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                    IconButton(onClick = onBookmark, modifier = Modifier.size(36.dp)) {
                        Icon(
                            if (isBookmarked) Icons.Default.Bookmark
                            else Icons.Default.BookmarkBorder,
                            "Bookmark",
                            modifier = Modifier.size(20.dp),
                            tint = if (isBookmarked) Color(0xFF065F46)
                            else MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                }
            }
        }
    }
}
