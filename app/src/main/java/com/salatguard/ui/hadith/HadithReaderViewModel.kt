package com.salatguard.ui.hadith

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.salatguard.domain.model.Hadith
import com.salatguard.domain.model.HadithBook
import com.salatguard.domain.model.HadithRepository
import kotlinx.coroutines.FlowPreview
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.debounce
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch

data class HadithReaderUiState(
    val isLoading: Boolean = true,
    val filteredHadiths: List<Hadith> = emptyList(),
    val searchQuery: String = "",       // raw (for UI input)
    val totalCount: Int = 0,
    val selectedBook: HadithBook = HadithBook.BUKHARI_SHORT
)

@OptIn(FlowPreview::class)
class HadithReaderViewModel(app: Application) : AndroidViewModel(app) {

    private val _allHadiths   = MutableStateFlow<List<Hadith>>(emptyList())
    private val _rawQuery     = MutableStateFlow("")   // typed immediately → shown in TextField
    private val _isLoading    = MutableStateFlow(true)
    private val _selectedBook = MutableStateFlow(HadithBook.BUKHARI_SHORT)

    // Debounced copy of the query used for filtering — avoids filtering on every keystroke
    private val _debouncedQuery: StateFlow<String> = _rawQuery
        .debounce(300)
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), "")

    val uiState: StateFlow<HadithReaderUiState> = combine(
        _allHadiths,
        _debouncedQuery,
        _isLoading,
        _selectedBook
    ) { all, query, loading, book ->
        val filtered = if (query.isBlank()) all
                       else all.filter { it.text.contains(query, ignoreCase = true) }
        HadithReaderUiState(
            isLoading       = loading,
            filteredHadiths = filtered,
            searchQuery     = _rawQuery.value,   // always show the live typed value
            totalCount      = all.size,
            selectedBook    = book
        )
    }.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), HadithReaderUiState())

    init { loadHadiths(HadithBook.BUKHARI_SHORT) }

    fun selectBook(book: HadithBook) {
        if (_selectedBook.value == book && !_isLoading.value) return
        _selectedBook.value = book
        _rawQuery.value = ""
        loadHadiths(book)
    }

    /** Called on every keystroke — updates the TextField immediately. */
    fun onSearchQueryChanged(query: String) {
        _rawQuery.value = query
    }

    private fun loadHadiths(book: HadithBook) {
        viewModelScope.launch {
            _isLoading.value = true
            _allHadiths.value = emptyList()
            _allHadiths.value = HadithRepository.getAll(getApplication(), book)
            _isLoading.value = false
        }
    }
}
