package com.salatguard.ui.asma

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.salatguard.domain.model.ASMA_UL_HUSNA
import com.salatguard.domain.model.AsmaName
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.stateIn
import java.util.Calendar

data class AsmaUiState(
    val allNames: List<AsmaName> = ASMA_UL_HUSNA,
    val filteredNames: List<AsmaName> = ASMA_UL_HUSNA,
    val searchQuery: String = "",
    val favorites: Set<Int> = emptySet(),
    val dhikrCounts: Map<Int, Int> = emptyMap(),
    val learnedNumbers: Set<Int> = emptySet(),
    val nameOfDay: AsmaName = ASMA_UL_HUSNA[0],
    val showFavoritesOnly: Boolean = false
)

class AsmaViewModel(app: Application) : AndroidViewModel(app) {

    private val _searchQuery    = MutableStateFlow("")
    private val _favorites      = MutableStateFlow<Set<Int>>(emptySet())
    private val _dhikrCounts    = MutableStateFlow<Map<Int, Int>>(emptyMap())
    private val _learned        = MutableStateFlow<Set<Int>>(emptySet())
    private val _favOnly        = MutableStateFlow(false)

    // Today's name — cycles through all 99 based on day of year
    val nameOfDay: AsmaName = run {
        val dayOfYear = Calendar.getInstance().get(Calendar.DAY_OF_YEAR)
        ASMA_UL_HUSNA[(dayOfYear - 1) % 99]
    }

    val uiState: StateFlow<AsmaUiState> = combine(
        _searchQuery, _favorites, _dhikrCounts, _learned, _favOnly
    ) { query, favs, counts, learned, favOnly ->
        val pool = if (favOnly) ASMA_UL_HUSNA.filter { it.number in favs }
                   else ASMA_UL_HUSNA
        val filtered = if (query.isBlank()) pool
                       else pool.filter {
                           it.transliteration.contains(query, true) ||
                           it.meaning.contains(query, true) ||
                           it.arabic.contains(query, true)
                       }
        AsmaUiState(
            filteredNames   = filtered,
            searchQuery     = query,
            favorites       = favs,
            dhikrCounts     = counts,
            learnedNumbers  = learned,
            nameOfDay       = nameOfDay,
            showFavoritesOnly = favOnly
        )
    }.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), AsmaUiState(nameOfDay = nameOfDay))

    fun onSearchChanged(q: String) { _searchQuery.value = q }

    fun toggleFavorite(number: Int) {
        _favorites.value = _favorites.value.toMutableSet().also {
            if (number in it) it.remove(number) else it.add(number)
        }
    }

    fun incrementDhikr(number: Int) {
        val current = _dhikrCounts.value.getOrDefault(number, 0)
        _dhikrCounts.value = _dhikrCounts.value + (number to current + 1)
    }

    fun resetDhikr(number: Int) {
        _dhikrCounts.value = _dhikrCounts.value + (number to 0)
    }

    fun markLearned(number: Int) {
        _learned.value = _learned.value + number
    }

    fun toggleFavoritesFilter() { _favOnly.value = !_favOnly.value }
}
