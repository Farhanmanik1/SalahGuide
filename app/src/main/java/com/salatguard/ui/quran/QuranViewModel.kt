package com.salatguard.ui.quran

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.salatguard.data.remote.dto.SurahMeta
import com.salatguard.data.repository.AyahPair
import com.salatguard.data.repository.QuranPreferencesRepository
import com.salatguard.data.repository.QuranRepository
import com.salatguard.data.repository.QuranSurah
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.FlowPreview
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.debounce
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import javax.inject.Inject

// ── UI States ─────────────────────────────────────────────────────────────────

sealed interface SurahListState {
    object Loading : SurahListState
    data class Success(val surahs: List<SurahMeta>) : SurahListState
    data class Error(val message: String) : SurahListState
}

sealed interface SurahReaderState {
    object Idle    : SurahReaderState
    object Loading : SurahReaderState
    data class Success(val surah: QuranSurah) : SurahReaderState
    data class Error(val message: String) : SurahReaderState
}

data class BookmarkItem(
    val surahNumber: Int,
    val surahName:   String,
    val ayahNumber:  Int,
    val arabicSnippet: String
)

@OptIn(FlowPreview::class, ExperimentalCoroutinesApi::class)
@HiltViewModel
class QuranViewModel @Inject constructor(
    private val quranRepository:       QuranRepository,
    private val quranPrefsRepository:  QuranPreferencesRepository
) : ViewModel() {

    // ── Surah List ────────────────────────────────────────────────────────────

    private val _listState = MutableStateFlow<SurahListState>(SurahListState.Loading)
    val listState: StateFlow<SurahListState> = _listState.asStateFlow()

    private val _rawSurahs = MutableStateFlow<List<SurahMeta>>(emptyList())

    val searchQuery = MutableStateFlow("")

    /** Debounced, filtered surah list */
    val filteredSurahs: StateFlow<List<SurahMeta>> = combine(
        _rawSurahs,
        searchQuery.debounce(200)
    ) { surahs, query ->
        if (query.isBlank()) surahs
        else surahs.filter { s ->
            s.englishName.contains(query, ignoreCase = true) ||
            s.englishNameTranslation.contains(query, ignoreCase = true) ||
            s.number.toString().contains(query)
        }
    }.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())

    // ── Surah Reader ──────────────────────────────────────────────────────────

    private val _readerState = MutableStateFlow<SurahReaderState>(SurahReaderState.Idle)
    val readerState: StateFlow<SurahReaderState> = _readerState.asStateFlow()

    // ── Bookmarks ─────────────────────────────────────────────────────────────

    val bookmarks: StateFlow<Set<String>> = quranPrefsRepository.bookmarks
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptySet())

    private val _bookmarkItems = MutableStateFlow<List<BookmarkItem>>(emptyList())
    val bookmarkItems: StateFlow<List<BookmarkItem>> = _bookmarkItems.asStateFlow()

    // ── Last Read ─────────────────────────────────────────────────────────────

    val lastSurahNumber: StateFlow<Int>    = quranPrefsRepository.lastSurahNumber
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), 0)
    val lastAyahNumber:  StateFlow<Int>    = quranPrefsRepository.lastAyahNumber
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), 0)
    val lastSurahName:   StateFlow<String> = quranPrefsRepository.lastSurahName
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), "")

    // ── Font Size ─────────────────────────────────────────────────────────────

    val fontSize: StateFlow<Int> = quranPrefsRepository.fontSize
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), 2)

    // ── Init ──────────────────────────────────────────────────────────────────

    init { loadAllSurahs() }

    // ── Actions ───────────────────────────────────────────────────────────────

    fun loadAllSurahs() {
        viewModelScope.launch {
            _listState.value = SurahListState.Loading
            val result = quranRepository.getAllSurahs()
            if (result.isSuccess) {
                val list = result.getOrThrow()
                _rawSurahs.value = list
                _listState.value = SurahListState.Success(list)
            } else {
                _listState.value = SurahListState.Error(
                    result.exceptionOrNull()?.message ?: "Failed to load surahs"
                )
            }
        }
    }

    fun loadSurah(number: Int) {
        viewModelScope.launch {
            _readerState.value = SurahReaderState.Loading
            val result = quranRepository.getSurah(number)
            _readerState.value = if (result.isSuccess)
                SurahReaderState.Success(result.getOrThrow())
            else
                SurahReaderState.Error(result.exceptionOrNull()?.message ?: "Failed to load surah")
        }
    }

    fun saveLastRead(surahNumber: Int, ayahNumber: Int, surahName: String) {
        viewModelScope.launch {
            quranPrefsRepository.saveLastRead(surahNumber, ayahNumber, surahName)
        }
    }

    fun toggleBookmark(surahNumber: Int, ayahNumber: Int, arabicText: String, surahName: String) {
        viewModelScope.launch {
            quranPrefsRepository.toggleBookmark(surahNumber, ayahNumber)
            // Rebuild bookmark items list
            rebuildBookmarkItems()
        }
    }

    fun isBookmarked(surahNumber: Int, ayahNumber: Int): Boolean {
        val key = "$surahNumber:$ayahNumber"
        return bookmarks.value.contains(key)
    }

    fun setFontSize(size: Int) {
        viewModelScope.launch { quranPrefsRepository.saveFontSize(size) }
    }

    fun onSearchQueryChanged(q: String) { searchQuery.value = q }

    private fun rebuildBookmarkItems() {
        viewModelScope.launch {
            val bks = bookmarks.value
            val surahList = _rawSurahs.value
            val items = bks.mapNotNull { key ->
                val parts = key.split(":")
                if (parts.size != 2) return@mapNotNull null
                val sNum = parts[0].toIntOrNull() ?: return@mapNotNull null
                val aNum = parts[1].toIntOrNull() ?: return@mapNotNull null
                val meta = surahList.find { it.number == sNum }
                val cached = quranRepository.getSurah(sNum).getOrNull()
                val arabicSnippet = cached?.ayahs?.find { it.numberInSurah == aNum }
                    ?.arabic?.take(60) ?: ""
                BookmarkItem(
                    surahNumber   = sNum,
                    surahName     = meta?.englishName ?: "Surah $sNum",
                    ayahNumber    = aNum,
                    arabicSnippet = arabicSnippet
                )
            }.sortedWith(compareBy({ it.surahNumber }, { it.ayahNumber }))
            _bookmarkItems.value = items
        }
    }

    fun refreshBookmarks() { rebuildBookmarkItems() }
}
