import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../domain/models/namaz_data.dart';

class NamazGuideScreen extends StatefulWidget {
  const NamazGuideScreen({super.key});
  @override
  State<NamazGuideScreen> createState() => _NamazGuideScreenState();
}

class _NamazGuideScreenState extends State<NamazGuideScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  int _step = 0;
  bool _isMale = true;
  // Practice
  bool _practiceRunning = false;
  bool _practiceFinished = false;
  int _practiceStep = 0;
  int _timerSecs = 5;
  // Quiz
  int _quizIdx = 0;
  int _quizScore = 0;
  String? _selected;
  bool _quizFinished = false;
  late List<NamazStep> _quizQuestions;
  late List<String> _choices;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _resetQuiz();
  }

  void _resetQuiz() {
    _quizQuestions = List.from(NamazSteps.all)..shuffle();
    _quizIdx = 0; _quizScore = 0; _selected = null; _quizFinished = false;
    _choices = _buildChoices(_quizQuestions[0]);
  }

  List<String> _buildChoices(NamazStep q) {
    final wrong = (List.from(NamazSteps.all)..shuffle())
        .where((s) => s.id != q.id).take(3).map((s) => s.name).toList();
    return ([...wrong, q.name]..shuffle());
  }

  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Namaz Guide', style: TextStyle(fontWeight: FontWeight.bold)),
          Text('Hanafi · ${_isMale ? "Male" : "Female"}',
              style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ]),
        actions: [
          IconButton(
            icon: Icon(_isMale ? Icons.man : Icons.woman, color: AppTheme.accentGold),
            onPressed: () => setState(() => _isMale = !_isMale),
          ),
        ],
        bottom: TabBar(controller: _tabs, tabs: const [
          Tab(text: '📖 Guide'), Tab(text: '⏱ Practice'), Tab(text: '🎯 Quiz'),
        ]),
      ),
      body: TabBarView(controller: _tabs, children: [
        _buildGuide(), _buildPractice(), _buildQuiz(),
      ]),
    );
  }

  // ── Guide Mode ─────────────────────────────────────────────────────────────
  Widget _buildGuide() {
    final step = NamazSteps.all[_step];
    return Column(children: [
      // Dot indicators
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(children: List.generate(NamazSteps.all.length, (i) =>
          GestureDetector(
            onTap: () => setState(() => _step = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == _step ? 12 : 8, height: i == _step ? 12 : 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i == _step ? AppTheme.primaryDark : AppTheme.primaryDark.withAlpha(64),
              ),
            ),
          ),
        )),
      ),
      Expanded(child: _StepCard(step: step, isMale: _isMale)),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          ElevatedButton.icon(
            onPressed: _step > 0 ? () => setState(() => _step--) : null,
            icon: const Icon(Icons.arrow_back), label: const Text('Prev'),
          ),
          Text('${_step + 1} / ${NamazSteps.all.length}',
              style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryDark)),
          ElevatedButton.icon(
            onPressed: _step < NamazSteps.all.length - 1 ? () => setState(() => _step++) : null,
            icon: const Icon(Icons.arrow_forward), label: const Text('Next'),
            iconAlignment: IconAlignment.end,
          ),
        ]),
      ),
    ]);
  }

  // ── Practice Mode ──────────────────────────────────────────────────────────
  Widget _buildPractice() {
    if (_practiceFinished) {
      return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('🎉', style: TextStyle(fontSize: 64)),
        const SizedBox(height: 12),
        const Text('Practice Complete!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('All 10 steps completed'),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: () => setState(() { _practiceFinished = false; _practiceStep = 0; _practiceRunning = false; }),
          child: const Text('Practice Again'),
        ),
      ]));
    }
    final step = NamazSteps.all[_practiceStep];
    final total = step.practiceSeconds;
    return Column(children: [
      LinearProgressIndicator(
        value: (_practiceStep + 1) / NamazSteps.all.length,
        color: AppTheme.primaryDark,
        minHeight: 6,
      ),
      const SizedBox(height: 8),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Step ${_practiceStep + 1} / ${NamazSteps.all.length}',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('${_timerSecs}s',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20,
                  color: _timerSecs <= 3 ? Colors.red : AppTheme.primaryDark)),
        ]),
      ),
      const SizedBox(height: 8),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: LinearProgressIndicator(
          value: total > 0 ? (total - _timerSecs) / total : 0,
          color: _timerSecs <= 3 ? Colors.red : AppTheme.accentGold,
          backgroundColor: Colors.grey.shade200,
          minHeight: 8,
        ),
      ),
      const SizedBox(height: 12),
      Expanded(child: _StepCard(step: step, isMale: _isMale, compact: true)),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          OutlinedButton.icon(
            onPressed: () => setState(() { _practiceRunning = false; _practiceStep = 0; _timerSecs = NamazSteps.all[0].practiceSeconds; }),
            icon: const Icon(Icons.restart_alt), label: const Text('Reset'),
          ),
          FloatingActionButton(
            backgroundColor: AppTheme.primaryDark,
            onPressed: () {
              if (!_practiceRunning) _startPractice();
              else setState(() => _practiceRunning = false);
            },
            child: Icon(_practiceRunning ? Icons.pause : Icons.play_arrow, color: Colors.white),
          ),
          OutlinedButton.icon(
            onPressed: _skipStep,
            icon: const Icon(Icons.skip_next), label: const Text('Skip'),
          ),
        ]),
      ),
    ]);
  }

  void _startPractice() {
    setState(() => _practiceRunning = true);
    _tick();
  }

  void _tick() {
    if (!_practiceRunning || !mounted) return;
    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted || !_practiceRunning) return;
      setState(() {
        if (_timerSecs > 0) { _timerSecs--; _tick(); }
        else _skipStep();
      });
    });
  }

  void _skipStep() {
    final next = _practiceStep + 1;
    if (next >= NamazSteps.all.length) {
      setState(() { _practiceFinished = true; _practiceRunning = false; });
    } else {
      setState(() {
        _practiceStep = next;
        _timerSecs = NamazSteps.all[next].practiceSeconds;
        if (_practiceRunning) _tick();
      });
    }
  }

  // ── Quiz Mode ──────────────────────────────────────────────────────────────
  Widget _buildQuiz() {
    if (_quizFinished) {
      final pct = (_quizScore * 100) ~/ _quizQuestions.length;
      return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(pct >= 80 ? '🏆' : pct >= 50 ? '⭐' : '📖', style: const TextStyle(fontSize: 64)),
        const SizedBox(height: 12),
        const Text('Quiz Complete!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text('$_quizScore / ${_quizQuestions.length} correct  ($pct%)',
            style: const TextStyle(fontSize: 18, color: AppTheme.primaryDark)),
        const SizedBox(height: 24),
        ElevatedButton(onPressed: () => setState(_resetQuiz), child: const Text('Try Again')),
      ]));
    }
    final q = _quizQuestions[_quizIdx];
    return Column(children: [
      LinearProgressIndicator(value: (_quizIdx + 1) / _quizQuestions.length,
          color: AppTheme.primaryDark, minHeight: 6),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Q ${_quizIdx + 1} / ${_quizQuestions.length}'),
          Text('Score: $_quizScore', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryDark)),
        ]),
      ),
      Card(margin: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ClipRRect(borderRadius: BorderRadius.circular(20),
          child: Container(
            color: Colors.white,
            child: Image.asset('assets/images/${q.imageName}${!_isMale ? '_female' : ''}.png',
                height: 200, width: double.infinity, fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Container(
                  height: 200, color: AppTheme.primaryDark.withAlpha(25),
                  child: Center(child: Text(q.arabicName, style: const TextStyle(fontSize: 28, color: AppTheme.primaryDark))),
                )),
          ),
        ),
      ),
      const SizedBox(height: 12),
      const Text('Which prayer position is this?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      ..._choices.map((c) {
        final answered = _selected != null;
        final isCorrect = c == q.name;
        final isSelected = c == _selected;
        Color? bg = answered ? (isCorrect ? Colors.green.shade50 : isSelected ? Colors.red.shade50 : null) : null;
        Color border = answered ? (isCorrect ? Colors.green : isSelected ? Colors.red : Colors.grey.shade300) : Colors.grey.shade300;
        return GestureDetector(
          onTap: answered ? null : () => setState(() {
            _selected = c;
            if (c == q.name) _quizScore++;
          }),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border, width: isCorrect && answered ? 2 : 1)),
            child: Row(children: [
              Expanded(child: Text(c, style: const TextStyle(fontWeight: FontWeight.w500))),
              if (answered && isCorrect) const Icon(Icons.check_circle, color: Colors.green),
              if (answered && isSelected && !isCorrect) const Icon(Icons.cancel, color: Colors.red),
            ]),
          ),
        );
      }),
      const Spacer(),
      if (_selected != null)
        Padding(padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: () => setState(() {
              if (_quizIdx + 1 >= _quizQuestions.length) { _quizFinished = true; }
              else { _quizIdx++; _selected = null; _choices = _buildChoices(_quizQuestions[_quizIdx]); }
            }),
            style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
            child: Text(_quizIdx + 1 >= _quizQuestions.length ? 'See Results' : 'Next Question'),
          ),
        ),
    ]);
  }
}

// ── Step Card ─────────────────────────────────────────────────────────────────
class _StepCard extends StatelessWidget {
  final NamazStep step;
  final bool isMale;
  final bool compact;
  const _StepCard({required this.step, required this.isMale, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Container(
            color: Colors.white,
            child: Image.asset('assets/images/${step.imageName}${!isMale ? '_female' : ''}.png',
                height: compact ? 160 : 250, width: double.infinity, fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Container(
                  height: compact ? 160 : 250,
                  color: AppTheme.primaryDark.withAlpha(25),
                  child: Center(
                    // (#95) Don't show Arabic text in quiz mode as it gives away the answer
                    child: compact 
                        ? const Icon(Icons.image_not_supported, size: 48, color: AppTheme.primaryDark)
                        : Text(step.arabicName, style: const TextStyle(fontSize: 32, color: AppTheme.primaryDark)),
                  ),
                )),
          ),
        ),
        const SizedBox(height: 10),
        Container(padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(12),
            gradient: const LinearGradient(colors: [AppTheme.primaryDark, AppTheme.primaryMid])),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(step.name, style: const TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
            Text(step.arabicName, style: const TextStyle(fontSize: 20, color: AppTheme.accentGold)),
          ]),
        ),
        if (!compact) ...[
          const SizedBox(height: 8),
          Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('What to do', style: TextStyle(color: AppTheme.primaryDark, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(step.description),
            ])),
          ),
          const SizedBox(height: 8),
          Card(color: AppTheme.primaryDark.withAlpha(15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
              Align(alignment: Alignment.centerRight,
                child: Text(step.arabicDua, textDirection: TextDirection.rtl,
                    style: const TextStyle(fontSize: 18, height: 1.8))),
              const Divider(height: 16),
              Align(alignment: Alignment.centerLeft,
                child: Text(step.transliteration,
                    style: const TextStyle(color: AppTheme.primaryDark, fontWeight: FontWeight.w500))),
              Align(alignment: Alignment.centerLeft,
                child: Text('"${step.englishMeaning}"',
                    style: const TextStyle(color: Colors.black54, fontStyle: FontStyle.italic))),
            ])),
          ),
          const SizedBox(height: 8),
          Card(color: Colors.blue.shade50,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(padding: const EdgeInsets.all(12), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.info_outline, color: Colors.blue, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Hanafi Note (${isMale ? "Male" : "Female"})',
                    style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(height: 4),
                Text(isMale ? step.maleNotes : step.femaleNotes,
                    style: const TextStyle(fontSize: 13)),
              ])),
            ])),
          ),
          const SizedBox(height: 24),
        ],
      ]),
    );
  }
}
