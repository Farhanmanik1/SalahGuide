package com.salatguard.ui.namaz

import android.os.CountDownTimer
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.salatguard.domain.model.Gender
import com.salatguard.domain.model.NamazMode
import com.salatguard.domain.model.NamazStep
import com.salatguard.domain.model.NamazSteps
import com.salatguard.domain.model.PrayerType
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import javax.inject.Inject

data class QuizState(
    val questionIndex:  Int          = 0,
    val questions:      List<NamazStep> = emptyList(),
    val score:          Int          = 0,
    val selectedAnswer: String?      = null,
    val isCorrect:      Boolean?     = null,
    val isFinished:     Boolean      = false
)

@HiltViewModel
class NamazViewModel @Inject constructor() : ViewModel() {

    // ── Mode & Settings ───────────────────────────────────────────────────────
    private val _mode        = MutableStateFlow(NamazMode.GUIDE)
    val mode: StateFlow<NamazMode> = _mode.asStateFlow()

    private val _gender      = MutableStateFlow(Gender.MALE)
    val gender: StateFlow<Gender> = _gender.asStateFlow()

    private val _prayerType  = MutableStateFlow(PrayerType.DHUHR)
    val prayerType: StateFlow<PrayerType> = _prayerType.asStateFlow()

    // ── Guide Mode ────────────────────────────────────────────────────────────
    private val _currentStep = MutableStateFlow(0)
    val currentStep: StateFlow<Int> = _currentStep.asStateFlow()

    val steps: List<NamazStep> get() = NamazSteps.all

    // ── Practice Timer Mode ───────────────────────────────────────────────────
    private val _practiceStep       = MutableStateFlow(0)
    val practiceStep: StateFlow<Int> = _practiceStep.asStateFlow()

    private val _timerSeconds       = MutableStateFlow(0)
    val timerSeconds: StateFlow<Int> = _timerSeconds.asStateFlow()

    private val _timerTotal         = MutableStateFlow(5)
    val timerTotal: StateFlow<Int>   = _timerTotal.asStateFlow()

    private val _practiceRunning    = MutableStateFlow(false)
    val practiceRunning: StateFlow<Boolean> = _practiceRunning.asStateFlow()

    private val _practiceFinished   = MutableStateFlow(false)
    val practiceFinished: StateFlow<Boolean> = _practiceFinished.asStateFlow()

    private val _totalPracticeTime  = MutableStateFlow(0L)
    val totalPracticeTime: StateFlow<Long> = _totalPracticeTime.asStateFlow()

    private var countdownTimer: CountDownTimer? = null
    private var practiceStartTime = 0L

    // ── Quiz Mode ─────────────────────────────────────────────────────────────
    private val _quizState = MutableStateFlow(QuizState())
    val quizState: StateFlow<QuizState> = _quizState.asStateFlow()

    // ── Actions ───────────────────────────────────────────────────────────────

    fun setMode(mode: NamazMode) {
        _mode.value = mode
        if (mode == NamazMode.PRACTICE) resetPractice()
        if (mode == NamazMode.QUIZ)     resetQuiz()
    }

    fun toggleGender() {
        _gender.value = if (_gender.value == Gender.MALE) Gender.FEMALE else Gender.MALE
    }

    fun setPrayerType(type: PrayerType) { _prayerType.value = type }

    // Guide navigation
    fun nextStep() { if (_currentStep.value < steps.size - 1) _currentStep.value++ }
    fun prevStep() { if (_currentStep.value > 0) _currentStep.value-- }
    fun goToStep(i: Int) { _currentStep.value = i.coerceIn(0, steps.size - 1) }

    // ── Practice Mode ─────────────────────────────────────────────────────────

    fun resetPractice() {
        countdownTimer?.cancel()
        _practiceStep.value    = 0
        _practiceRunning.value = false
        _practiceFinished.value = false
        _totalPracticeTime.value = 0L
        val step = steps[0]
        _timerTotal.value   = step.practiceSeconds
        _timerSeconds.value = step.practiceSeconds
    }

    fun startPractice() {
        _practiceRunning.value  = true
        _practiceFinished.value = false
        practiceStartTime = System.currentTimeMillis()
        startTimerForCurrentStep()
    }

    fun pausePractice() {
        countdownTimer?.cancel()
        _practiceRunning.value = false
    }

    fun resumePractice() {
        _practiceRunning.value = true
        startTimerForCurrentStep()
    }

    private fun startTimerForCurrentStep() {
        countdownTimer?.cancel()
        val seconds = _timerSeconds.value.toLong()
        countdownTimer = object : CountDownTimer(seconds * 1000, 1000) {
            override fun onTick(remaining: Long) {
                _timerSeconds.value = (remaining / 1000).toInt()
            }
            override fun onFinish() {
                _timerSeconds.value = 0
                advancePracticeStep()
            }
        }.start()
    }

    private fun advancePracticeStep() {
        val next = _practiceStep.value + 1
        if (next >= steps.size) {
            _practiceFinished.value  = true
            _practiceRunning.value   = false
            _totalPracticeTime.value = System.currentTimeMillis() - practiceStartTime
        } else {
            _practiceStep.value     = next
            val step = steps[next]
            _timerTotal.value   = step.practiceSeconds
            _timerSeconds.value = step.practiceSeconds
            startTimerForCurrentStep()
        }
    }

    fun skipPracticeStep() {
        countdownTimer?.cancel()
        advancePracticeStep()
    }

    // ── Quiz Mode ─────────────────────────────────────────────────────────────

    fun resetQuiz() {
        val questions = NamazSteps.quizQuestions.take(10)
        _quizState.value = QuizState(questions = questions)
    }

    fun submitQuizAnswer(answer: String) {
        val state = _quizState.value
        val correct = state.questions[state.questionIndex].name
        val isCorrect = answer == correct
        _quizState.value = state.copy(
            selectedAnswer = answer,
            isCorrect      = isCorrect,
            score          = if (isCorrect) state.score + 1 else state.score
        )
    }

    fun nextQuizQuestion() {
        val state = _quizState.value
        val next  = state.questionIndex + 1
        if (next >= state.questions.size) {
            _quizState.value = state.copy(isFinished = true, selectedAnswer = null, isCorrect = null)
        } else {
            _quizState.value = state.copy(
                questionIndex  = next,
                selectedAnswer = null,
                isCorrect      = null
            )
        }
    }

    // Generate 4 choices for a question (1 correct + 3 wrong)
    fun choicesFor(step: NamazStep): List<String> {
        val wrong = NamazSteps.all
            .filter { it.id != step.id }
            .shuffled()
            .take(3)
            .map { it.name }
        return (wrong + step.name).shuffled()
    }

    override fun onCleared() {
        super.onCleared()
        countdownTimer?.cancel()
    }
}
