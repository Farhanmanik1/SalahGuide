package com.salatguard.ui.quran

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Bookmark
import androidx.compose.material.icons.filled.BookmarkBorder
import androidx.compose.material.icons.filled.MenuBook
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.hilt.navigation.compose.hiltViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.salatguard.data.remote.dto.SurahMeta

// ── Curated Verse of the Day pool ─────────────────────────────────────────────
private val verseOfDayPool = listOf(
    Triple(2, 255, "Ayat al-Kursi — Surah Al-Baqarah"),
    Triple(3, 185, "Every soul shall taste death — Surah Aal-Imran"),
    Triple(94, 5,  "Verily with hardship comes ease — Surah Ash-Sharh"),
    Triple(2, 286, "Allah burdens not a soul beyond its capacity — Surah Al-Baqarah"),
    Triple(39, 53, "Do not despair of Allah's mercy — Surah Az-Zumar"),
    Triple(65, 3,  "Whoever trusts in Allah, He is sufficient — Surah At-Talaq"),
    Triple(13, 28, "Hearts find rest in the remembrance of Allah — Surah Ar-Ra'd"),
    Triple(55, 13, "Which of the favours of your Lord will you deny? — Surah Ar-Rahman"),
    Triple(2, 152, "Remember Me and I will remember you — Surah Al-Baqarah"),
    Triple(29, 45, "Prayer prevents from shameful deeds — Surah Al-Ankabut")
)

private fun todayVerse(): Triple<Int, Int, String> {
    val dayOfYear = java.time.LocalDate.now().dayOfYear
    return verseOfDayPool[dayOfYear % verseOfDayPool.size]
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun QuranScreen(
    onNavigateBack:   () -> Unit,
    onOpenSurah:      (surahNumber: Int, scrollToAyah: Int) -> Unit,
    viewModel:        QuranViewModel = hiltViewModel()
) {
    val listState        by viewModel.listState.collectAsStateWithLifecycle()
    val filteredSurahs   by viewModel.filteredSurahs.collectAsStateWithLifecycle()
    val bookmarks        by viewModel.bookmarks.collectAsStateWithLifecycle()
    val bookmarkItems    by viewModel.bookmarkItems.collectAsStateWithLifecycle()
    val lastSurahNumber  by viewModel.lastSurahNumber.collectAsStateWithLifecycle()
    val lastAyahNumber   by viewModel.lastAyahNumber.collectAsStateWithLifecycle()
    val lastSurahName    by viewModel.lastSurahName.collectAsStateWithLifecycle()

    var searchText       by remember { mutableStateOf("") }
    var selectedTab      by remember { mutableIntStateOf(0) }
    val keyboard         = LocalSoftwareKeyboardController.current

    LaunchedEffect(Unit) { viewModel.refreshBookmarks() }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Column {
                        Text("Al-Quran", fontWeight = FontWeight.Bold,
                            style = MaterialTheme.typography.titleLarge)
                        Text("Ahmed Raza Khan (Kanzul Iman) — Ahle Sunnat",
                            style = MaterialTheme.typography.labelSmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, "Back")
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
        ) {
            // ── Tabs ──────────────────────────────────────────────────────────
            TabRow(selectedTabIndex = selectedTab) {
                Tab(selected = selectedTab == 0, onClick = { selectedTab = 0 },
                    text = { Text("Surahs") })
                Tab(selected = selectedTab == 1, onClick = {
                        selectedTab = 1
                        viewModel.refreshBookmarks()
                    },
                    text = { Text("Bookmarks (${bookmarks.size})") })
            }

            when (selectedTab) {
                0 -> SurahsTab(
                    listState         = listState,
                    filteredSurahs    = filteredSurahs,
                    searchText        = searchText,
                    lastSurahNumber   = lastSurahNumber,
                    lastAyahNumber    = lastAyahNumber,
                    lastSurahName     = lastSurahName,
                    onSearchChange    = { searchText = it; viewModel.onSearchQueryChanged(it) },
                    onSurahClick      = { onOpenSurah(it, 0) },
                    onVerseOfDayClick = { s, a -> onOpenSurah(s, a) },
                    onContinueReading = { onOpenSurah(lastSurahNumber, lastAyahNumber) },
                    onRetry           = { viewModel.loadAllSurahs() },
                    keyboard          = keyboard
                )
                1 -> BookmarksTab(
                    bookmarkItems = bookmarkItems,
                    onBookmarkClick = { item -> onOpenSurah(item.surahNumber, item.ayahNumber) }
                )
            }
        }
    }
}

// ── Surahs Tab ────────────────────────────────────────────────────────────────

@Composable
private fun SurahsTab(
    listState:          SurahListState,
    filteredSurahs:     List<SurahMeta>,
    searchText:         String,
    lastSurahNumber:    Int,
    lastAyahNumber:     Int,
    lastSurahName:      String,
    onSearchChange:     (String) -> Unit,
    onSurahClick:       (Int) -> Unit,
    onVerseOfDayClick:  (Int, Int) -> Unit,
    onContinueReading:  () -> Unit,
    onRetry:            () -> Unit,
    keyboard:           androidx.compose.ui.platform.SoftwareKeyboardController?
) {
    val todayVerse = remember { todayVerse() }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(16.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {

        // ── Verse of the Day ──────────────────────────────────────────────────
        item {
            VerseOfDayCard(
                surahNumber = todayVerse.first,
                ayahNumber  = todayVerse.second,
                label       = todayVerse.third,
                onClick     = { onVerseOfDayClick(todayVerse.first, todayVerse.second) }
            )
        }

        // ── Continue Reading ──────────────────────────────────────────────────
        if (lastSurahNumber > 0) {
            item {
                ContinueReadingCard(
                    surahName   = lastSurahName,
                    surahNumber = lastSurahNumber,
                    ayahNumber  = lastAyahNumber,
                    onClick     = onContinueReading
                )
            }
        }

        // ── Search ────────────────────────────────────────────────────────────
        item {
            OutlinedTextField(
                value = searchText,
                onValueChange = onSearchChange,
                modifier = Modifier.fillMaxWidth(),
                placeholder = { Text("Search surah name or number…") },
                leadingIcon = { Icon(Icons.Default.Search, null) },
                singleLine = true,
                shape = RoundedCornerShape(14.dp),
                keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                keyboardActions = KeyboardActions(onSearch = { keyboard?.hide() })
            )
        }

        // ── List / Loading / Error ────────────────────────────────────────────
        when (listState) {
            is SurahListState.Loading -> item {
                Box(Modifier.fillMaxWidth().height(200.dp), Alignment.Center) {
                    CircularProgressIndicator()
                }
            }
            is SurahListState.Error -> item {
                Column(horizontalAlignment = Alignment.CenterHorizontally,
                    modifier = Modifier.fillMaxWidth()) {
                    Text(listState.message, color = MaterialTheme.colorScheme.error,
                        textAlign = TextAlign.Center)
                    Spacer(Modifier.height(8.dp))
                    Button(onClick = onRetry) { Text("Retry") }
                }
            }
            is SurahListState.Success -> {
                if (filteredSurahs.isEmpty()) {
                    item {
                        Text("No surahs found.", modifier = Modifier.fillMaxWidth(),
                            textAlign = TextAlign.Center,
                            color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                } else {
                    items(filteredSurahs, key = { it.number }) { surah ->
                        SurahListItem(surah = surah, onClick = { onSurahClick(surah.number) })
                    }
                }
            }
        }
    }
}

// ── Verse of the Day Card ─────────────────────────────────────────────────────

@Composable
private fun VerseOfDayCard(
    surahNumber: Int, ayahNumber: Int, label: String, onClick: () -> Unit
) {
    Card(
        onClick = onClick,
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(20.dp),
        elevation = CardDefaults.cardElevation(6.dp)
    ) {
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .background(
                    Brush.linearGradient(
                        listOf(Color(0xFF065F46), Color(0xFF047857), Color(0xFF065F46))
                    )
                )
                .padding(20.dp)
        ) {
            Column {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text("✨", fontSize = 18.sp)
                    Spacer(Modifier.width(6.dp))
                    Text("Verse of the Day",
                        style = MaterialTheme.typography.labelLarge,
                        color = Color(0xFFFCD34D),
                        fontWeight = FontWeight.Bold)
                }
                Spacer(Modifier.height(8.dp))
                Text(
                    label,
                    style = MaterialTheme.typography.bodyMedium,
                    color = Color.White.copy(alpha = 0.9f),
                    fontWeight = FontWeight.SemiBold
                )
                Spacer(Modifier.height(4.dp))
                Text(
                    "Surah $surahNumber : Ayah $ayahNumber",
                    style = MaterialTheme.typography.labelSmall,
                    color = Color(0xFFFCD34D).copy(alpha = 0.8f)
                )
                Spacer(Modifier.height(12.dp))
                Text(
                    "Tap to read →",
                    style = MaterialTheme.typography.labelSmall,
                    color = Color.White.copy(alpha = 0.6f)
                )
            }
        }
    }
}

// ── Continue Reading Card ─────────────────────────────────────────────────────

@Composable
private fun ContinueReadingCard(
    surahName: String, surahNumber: Int, ayahNumber: Int, onClick: () -> Unit
) {
    Card(
        onClick = onClick,
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(16.dp),
        colors = CardDefaults.cardColors(
            containerColor = MaterialTheme.colorScheme.secondaryContainer
        )
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(16.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(Icons.Default.MenuBook, null,
                tint = MaterialTheme.colorScheme.secondary,
                modifier = Modifier.size(28.dp))
            Spacer(Modifier.width(12.dp))
            Column(Modifier.weight(1f)) {
                Text("Continue Reading",
                    style = MaterialTheme.typography.labelMedium,
                    color = MaterialTheme.colorScheme.onSecondaryContainer.copy(alpha = 0.7f))
                Text(surahName,
                    fontWeight = FontWeight.Bold,
                    style = MaterialTheme.typography.bodyLarge,
                    color = MaterialTheme.colorScheme.onSecondaryContainer)
                Text("Surah $surahNumber • Ayah $ayahNumber",
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSecondaryContainer.copy(alpha = 0.6f))
            }
        }
    }
}

// ── Surah List Item ───────────────────────────────────────────────────────────

@Composable
fun SurahListItem(surah: SurahMeta, onClick: () -> Unit) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(onClick = onClick),
        shape = RoundedCornerShape(14.dp),
        elevation = CardDefaults.cardElevation(2.dp)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(14.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            // Number badge
            Box(
                modifier = Modifier
                    .size(42.dp)
                    .clip(CircleShape)
                    .background(MaterialTheme.colorScheme.primaryContainer),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    surah.number.toString(),
                    fontWeight = FontWeight.Bold,
                    fontSize = 14.sp,
                    color = MaterialTheme.colorScheme.onPrimaryContainer
                )
            }
            Spacer(Modifier.width(12.dp))
            // Names
            Column(Modifier.weight(1f)) {
                Text(surah.englishName,
                    fontWeight = FontWeight.Bold,
                    style = MaterialTheme.typography.bodyLarge)
                Text(surah.englishNameTranslation,
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    maxLines = 1, overflow = TextOverflow.Ellipsis)
            }
            // Right side: Arabic name + meta
            Column(horizontalAlignment = Alignment.End) {
                Text(surah.name, fontSize = 18.sp, fontWeight = FontWeight.Medium)
                Spacer(Modifier.height(2.dp))
                Surface(
                    shape = RoundedCornerShape(6.dp),
                    color = if (surah.revelationType == "Meccan")
                        Color(0xFF065F46).copy(alpha = 0.15f)
                    else Color(0xFF1E40AF).copy(alpha = 0.15f)
                ) {
                    Text(
                        surah.revelationType,
                        modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp),
                        style = MaterialTheme.typography.labelSmall,
                        color = if (surah.revelationType == "Meccan")
                            Color(0xFF065F46) else Color(0xFF1E40AF),
                        fontWeight = FontWeight.SemiBold
                    )
                }
            }
        }
    }
}

// ── Bookmarks Tab ─────────────────────────────────────────────────────────────

@Composable
private fun BookmarksTab(
    bookmarkItems: List<BookmarkItem>,
    onBookmarkClick: (BookmarkItem) -> Unit
) {
    if (bookmarkItems.isEmpty()) {
        Box(Modifier.fillMaxSize(), Alignment.Center) {
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Icon(Icons.Default.BookmarkBorder, null,
                    modifier = Modifier.size(56.dp),
                    tint = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f))
                Spacer(Modifier.height(12.dp))
                Text("No bookmarks yet",
                    style = MaterialTheme.typography.titleMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant)
                Text("Tap the bookmark icon while reading to save ayahs.",
                    style = MaterialTheme.typography.bodySmall,
                    textAlign = TextAlign.Center,
                    color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f),
                    modifier = Modifier.padding(horizontal = 32.dp))
            }
        }
    } else {
        LazyColumn(
            contentPadding = PaddingValues(16.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            items(bookmarkItems, key = { "${it.surahNumber}:${it.ayahNumber}" }) { item ->
                BookmarkCard(item = item, onClick = { onBookmarkClick(item) })
            }
        }
    }
}

@Composable
private fun BookmarkCard(item: BookmarkItem, onClick: () -> Unit) {
    Card(
        onClick = onClick,
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(14.dp)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(14.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(Icons.Default.Bookmark, null,
                tint = Color(0xFF065F46),
                modifier = Modifier.size(22.dp))
            Spacer(Modifier.width(10.dp))
            Column(Modifier.weight(1f)) {
                Text("${item.surahName}  •  Ayah ${item.ayahNumber}",
                    fontWeight = FontWeight.SemiBold,
                    style = MaterialTheme.typography.bodyMedium)
                if (item.arabicSnippet.isNotBlank()) {
                    Spacer(Modifier.height(4.dp))
                    Text(
                        item.arabicSnippet + if (item.arabicSnippet.length >= 60) "…" else "",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        textAlign = TextAlign.End,
                        modifier = Modifier.fillMaxWidth()
                    )
                }
            }
        }
    }
}
