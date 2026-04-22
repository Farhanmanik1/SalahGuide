package com.salatguard.ui.hadith

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Clear
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FloatingActionButton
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
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.salatguard.domain.model.Hadith
import com.salatguard.domain.model.HadithBook
import kotlinx.coroutines.launch

// ─── Colours ──────────────────────────────────────────────────────────────────
private val EmeraldDark   = Color(0xFF064E3B)
private val EmeraldMid    = Color(0xFF065F46)
private val EmeraldLight  = Color(0xFF10B981)
private val GoldAccent    = Color(0xFFFCD34D)
private val Parchment     = Color(0xFFFEF9EE)
private val InkDark       = Color(0xFF1C1917)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HadithReaderScreen(
    onNavigateBack: () -> Unit,
    viewModel: HadithReaderViewModel = viewModel()
) {
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()
    val listState = rememberLazyListState()
    val scope = rememberCoroutineScope()

    // Local state for the TextField so typing is instant
    var searchText by remember { mutableStateOf("") }

    val showFab by remember { derivedStateOf { listState.firstVisibleItemIndex > 5 } }
    val books = HadithBook.entries

    Scaffold(
        topBar = {
            Column {
                // ── App bar ──────────────────────────────────────────────────
                TopAppBar(
                    title = {
                        Column {
                            Text(
                                "Hadith Reader",
                                style = MaterialTheme.typography.titleLarge,
                                fontWeight = FontWeight.Bold
                            )
                            if (!uiState.isLoading) {
                                Text(
                                    "${uiState.filteredHadiths.size} of ${uiState.totalCount} — ${uiState.selectedBook.displayName}",
                                    style = MaterialTheme.typography.labelSmall,
                                    color = Color.White.copy(alpha = 0.7f)
                                )
                            }
                        }
                    },
                    navigationIcon = {
                        IconButton(onClick = onNavigateBack) {
                            Icon(Icons.AutoMirrored.Filled.ArrowBack, "Back")
                        }
                    },
                    colors = TopAppBarDefaults.topAppBarColors(
                        containerColor = EmeraldDark,
                        titleContentColor = Color.White,
                        navigationIconContentColor = Color.White
                    )
                )

                // ── Book selector tabs ────────────────────────────────────────
                TabRow(
                    selectedTabIndex = books.indexOf(uiState.selectedBook),
                    containerColor = EmeraldDark,
                    contentColor = GoldAccent,
                    indicator = { tabPositions ->
                        val idx = books.indexOf(uiState.selectedBook)
                        if (idx >= 0) {
                            TabRowDefaults.SecondaryIndicator(
                                modifier = Modifier.tabIndicatorOffset(tabPositions[idx]),
                                color = GoldAccent
                            )
                        }
                    }
                ) {
                    books.forEach { book ->
                        val selected = uiState.selectedBook == book
                        Tab(
                            selected = selected,
                            onClick = {
                                searchText = ""          // reset local search field
                                viewModel.selectBook(book)
                                scope.launch { listState.scrollToItem(0) }
                            },
                            text = {
                                Text(
                                    "${book.emoji} ${book.displayName}",
                                    fontWeight = if (selected) FontWeight.Bold else FontWeight.Normal,
                                    color = if (selected) GoldAccent else Color.White.copy(alpha = 0.6f),
                                    fontSize = 12.sp
                                )
                            }
                        )
                    }
                }

                // ── Search bar ────────────────────────────────────────────────
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .background(EmeraldMid)
                        .padding(horizontal = 16.dp, vertical = 8.dp)
                ) {
                    OutlinedTextField(
                        value = searchText,
                        onValueChange = {
                            searchText = it
                            viewModel.onSearchQueryChanged(it)
                        },
                        modifier = Modifier.fillMaxWidth(),
                        placeholder = {
                            Text(
                                "Search in ${uiState.selectedBook.displayName}...",
                                color = Color.White.copy(alpha = 0.5f)
                            )
                        },
                        leadingIcon = {
                            Icon(Icons.Default.Search, null, tint = GoldAccent)
                        },
                        trailingIcon = {
                            if (searchText.isNotEmpty()) {
                                IconButton(onClick = {
                                    searchText = ""
                                    viewModel.onSearchQueryChanged("")
                                }) {
                                    Icon(Icons.Default.Clear, null, tint = Color.White.copy(alpha = 0.7f))
                                }
                            }
                        },
                        shape = RoundedCornerShape(12.dp),
                        singleLine = true,
                        keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                        colors = OutlinedTextFieldDefaults.colors(
                            focusedTextColor = Color.White,
                            unfocusedTextColor = Color.White,
                            focusedBorderColor = GoldAccent,
                            unfocusedBorderColor = Color.White.copy(alpha = 0.3f),
                            cursorColor = GoldAccent
                        )
                    )
                }
            }
        },
        floatingActionButton = {
            AnimatedVisibility(visible = showFab, enter = fadeIn(), exit = fadeOut()) {
                FloatingActionButton(
                    onClick = { scope.launch { listState.animateScrollToItem(0) } },
                    containerColor = EmeraldLight,
                    contentColor = Color.Black,
                    modifier = Modifier.size(48.dp)
                ) {
                    Text("↑", fontWeight = FontWeight.Bold, fontSize = 20.sp)
                }
            }
        }
    ) { padding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(Brush.verticalGradient(listOf(EmeraldDark, Color(0xFF0F172A))))
                .padding(padding)
        ) {
            when {
                uiState.isLoading -> {
                    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            CircularProgressIndicator(color = GoldAccent)
                            Spacer(Modifier.height(16.dp))
                            Text(
                                "Loading ${uiState.selectedBook.displayName}...",
                                color = Color.White.copy(alpha = 0.7f),
                                style = MaterialTheme.typography.bodyMedium
                            )
                        }
                    }
                }

                uiState.filteredHadiths.isEmpty() && uiState.searchQuery.isNotBlank() -> {
                    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Text("🔍", fontSize = 48.sp)
                            Spacer(Modifier.height(12.dp))
                            Text(
                                "No hadiths found for\n\"${uiState.searchQuery}\"",
                                color = Color.White.copy(alpha = 0.7f),
                                textAlign = TextAlign.Center,
                                style = MaterialTheme.typography.bodyLarge
                            )
                        }
                    }
                }

                else -> {
                    LazyColumn(
                        state = listState,
                        contentPadding = PaddingValues(16.dp),
                        verticalArrangement = Arrangement.spacedBy(12.dp)
                    ) {
                        itemsIndexed(
                            items = uiState.filteredHadiths,
                            key = { index, _ -> index }
                        ) { index, hadith ->
                            HadithCard(
                                hadith = hadith,
                                number = if (hadith.idInBook > 0) hadith.idInBook else index + 1
                            )
                        }
                        item { Spacer(Modifier.height(80.dp)) }
                    }
                }
            }
        }
    }
}

// ─── Hadith Card ──────────────────────────────────────────────────────────────

@Composable
private fun HadithCard(hadith: Hadith, number: Int) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(16.dp),
        colors = CardDefaults.cardColors(containerColor = Parchment),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
    ) {
        Column(modifier = Modifier.padding(16.dp)) {

            // Header: number badge + source chip
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Box(
                    modifier = Modifier
                        .size(36.dp)
                        .clip(CircleShape)
                        .background(EmeraldDark),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = number.toString(),
                        style = MaterialTheme.typography.labelMedium,
                        fontWeight = FontWeight.Bold,
                        color = GoldAccent,
                        fontSize = if (number >= 1000) 9.sp else 11.sp
                    )
                }
                Surface(
                    shape = RoundedCornerShape(20.dp),
                    color = EmeraldDark.copy(alpha = 0.08f)
                ) {
                    Text(
                        text = hadith.source,
                        style = MaterialTheme.typography.labelSmall,
                        color = EmeraldMid,
                        fontWeight = FontWeight.SemiBold,
                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp)
                    )
                }
            }

            Spacer(Modifier.height(12.dp))

            // Gradient divider
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(1.dp)
                    .background(
                        Brush.horizontalGradient(
                            listOf(Color.Transparent, EmeraldLight.copy(alpha = 0.4f), Color.Transparent)
                        )
                    )
            )

            Spacer(Modifier.height(12.dp))

            // Narrator + body
            val narrator = extractNarrator(hadith.text)
            val body     = extractBody(hadith.text, narrator)

            if (narrator.isNotBlank()) {
                Text(
                    text = narrator,
                    style = MaterialTheme.typography.labelSmall,
                    color = EmeraldDark,
                    fontWeight = FontWeight.SemiBold,
                    fontStyle = FontStyle.Italic
                )
                Spacer(Modifier.height(6.dp))
            }

            Text(
                text = body,
                style = MaterialTheme.typography.bodyMedium,
                color = InkDark,
                lineHeight = 22.sp
            )
        }
    }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

private fun extractNarrator(text: String): String {
    val markers = listOf("reported:", "reported that", "said:", "said that", "narrated:")
    for (m in markers) {
        val idx = text.indexOf(m, ignoreCase = true)
        if (idx in 1..199) return text.substring(0, idx + m.length).trim()
    }
    return ""
}

private fun extractBody(text: String, narrator: String): String =
    if (narrator.isNotBlank()) text.removePrefix(narrator).trim() else text.trim()
