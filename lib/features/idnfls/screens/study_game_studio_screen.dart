import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/features/idnfls/data/study_game_models.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/native_bridge.dart';
import 'package:riodart/widgets/ad_widgets.dart';

typedef SavedPackList = List<StudyGamePack>;

class StudyGameStudioScreen extends StatefulWidget {
  const StudyGameStudioScreen({super.key});

  @override
  State<StudyGameStudioScreen> createState() => _StudyGameStudioScreenState();
}

class _StudyGameStudioScreenState extends State<StudyGameStudioScreen> {
  final TextEditingController _topicCtrl = TextEditingController();
  final TextEditingController _notesCtrl = TextEditingController();
  String _pickedFileName = '';
  bool _building = false;
  String? _error;
  SavedPackList _savedPacks = [];
  String _loadedUserKey = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final uid = AppStateScope.of(context).account.userId;
    final key = uid.isEmpty ? 'anon_study_packs_v1' : 'u_${uid}_study_packs_v1';
    if (_loadedUserKey != key) {
      _loadedUserKey = key;
      _loadSavedPacks(key);
    }
  }

  @override
  void dispose() {
    _topicCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSavedPacks(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return;
      final list = jsonDecode(raw) as List<dynamic>;
      if (!mounted) return;
      setState(() {
        _savedPacks = list
            .whereType()
            .map((e) => StudyGamePack.fromMap(GameJsonMap.from(e)))
            .where((p) => p.cards.isNotEmpty)
            .toList();
      });
    } catch (_) {}
  }

  Future<void> _persistPacks() async {
    if (_loadedUserKey.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _loadedUserKey,
        jsonEncode(_savedPacks.map((p) => p.toMap()).toList()),
      );
    } catch (_) {}
  }

  Future<void> _uploadNotesFile() async {
    final picked = await NativeBridge.pickTextMaterial();
    if (!mounted || picked == null) return;
    setState(() {
      _pickedFileName = picked.name;
      _notesCtrl.text = picked.content;
      if (_topicCtrl.text.trim().isEmpty) {
        _topicCtrl.text =
            picked.name.replaceAll(RegExp(r'\.[A-Za-z0-9]+$'), '').trim();
      }
      _error = null;
    });
  }

  Future<void> _buildGames() async {
    setState(() {
      _building = true;
      _error = null;
    });
    final res = await StudyGameGenerator.buildPack(
      topic: _topicCtrl.text,
      material: _notesCtrl.text,
      sourceLabel: _pickedFileName.isNotEmpty ? _pickedFileName : 'Pasted Notes',
    );
    if (!mounted) return;
    setState(() => _building = false);

    if (res.pack == null) {
      setState(() => _error = res.error ?? 'Could not build study games.');
      return;
    }

    final pack = res.pack!;
    if (!pack.id.startsWith('starter_')) {
      setState(() {
        _savedPacks.removeWhere((p) => p.id == pack.id);
        _savedPacks.insert(0, pack);
      });
      await _persistPacks();
    }
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _StudyPackPlayScreen(pack: pack),
      ),
    );
  }

  Future<void> _deletePack(String id) async {
    setState(() => _savedPacks.removeWhere((p) => p.id == id));
    await _persistPacks();
  }

  void _openPack(StudyGamePack pack) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _StudyPackPlayScreen(pack: pack),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final hasAi = AppConstants.gameAiUrl.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Topic → Games Studio')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.auto_awesome_rounded,
                            color: accent, size: 20),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Turn Notes Into Playable Games',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hasAi
                          ? 'AI backend connected. Enter any topic or attach study notes.'
                          : 'Offline mode: upload .txt / .md / .csv notes (or paste copied PDF text) using "Term: Definition" lines or short facts.',
                      style: TextStyle(fontSize: 12, color: muted, height: 1.35),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _topicCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Topic name',
                        hintText: 'e.g. Photosynthesis or Mughal Empire',
                        prefixIcon: Icon(Icons.topic_outlined),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _building ? null : _uploadNotesFile,
                            icon: const Icon(Icons.upload_file_rounded,
                                size: 18),
                            label: Text(
                              _pickedFileName.isEmpty
                                  ? 'Upload File'
                                  : _pickedFileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (_notesCtrl.text.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'Clear notes',
                            onPressed: () => setState(() {
                              _notesCtrl.clear();
                              _pickedFileName = '';
                              _error = null;
                            }),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _notesCtrl,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        alignLabelWithHint: true,
                        labelText: 'Paste study notes',
                        hintText:
                            'Cell wall: Rigid outer layer in plant cells\nVacuole: Stores water and dissolved nutrients\nRibosome: Builds proteins inside cells',
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.coral,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: _building ? null : _buildGames,
                      icon: _building
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.sports_esports_rounded, size: 19),
                      label: Text(
                        _building ? 'Building Games...' : 'Build 4 Games',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            const Text(
              'Quick-Start Topics',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: StudyGameGenerator.starterPacks.map((pack) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      avatar: Icon(Icons.bolt_rounded, size: 16, color: accent),
                      label: Text(pack.title),
                      onPressed: () => _openPack(pack),
                    ),
                  );
                }).toList(),
              ),
            ),

            if (_savedPacks.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Text(
                'Your Saved Game Packs',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              ..._savedPacks.map(
                (pack) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: accent.withAlpha(32),
                        child: Icon(Icons.style_rounded, color: accent),
                      ),
                      title: Text(
                        pack.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        '${pack.cards.length} concepts · ${pack.sourceLabel}',
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 20),
                        onPressed: () => _deletePack(pack.id),
                      ),
                      onTap: () => _openPack(pack),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            const RiodartBannerAd(),
          ],
        ),
      ),
    );
  }
}

class _StudyPackPlayScreen extends StatelessWidget {
  final StudyGamePack pack;

  const _StudyPackPlayScreen({required this.pack});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final modes = [
      (
        'Match Sprint',
        'Pair terms with definitions fast to build combos',
        Icons.grid_view_rounded,
        AppColors.coral,
        () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => _MatchSprintGame(pack: pack),
              ),
            ),
      ),
      (
        'Cloze Blitz',
        'Fill missing key terms from your notes',
        Icons.edit_note_rounded,
        AppColors.amber,
        () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => _ClozeBlitzGame(pack: pack),
              ),
            ),
      ),
      (
        'Flashflip Mastery',
        '3D flip cards with retry loop for missed items',
        Icons.flip_rounded,
        accent,
        () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => _FlashflipGame(pack: pack),
              ),
            ),
      ),
      (
        'Speed Quiz Arena',
        '15s per question with streak bonuses & review',
        Icons.timer_rounded,
        const Color(0xFF6D8EFF),
        () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => _SpeedQuizGame(pack: pack),
              ),
            ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(pack.title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: accent.withAlpha(isDark ? 30 : 20),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Icon(Icons.menu_book_rounded, color: accent, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${pack.cards.length} concepts ready',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: accent,
                          ),
                        ),
                        Text(
                          'Source: ${pack.sourceLabel}',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ...modes.map(
              (m) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: m.$4.withAlpha(32),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(m.$3, color: m.$4),
                    ),
                    title: Text(
                      m.$1,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    subtitle: Text(
                      m.$2,
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                    trailing: const Icon(Icons.play_arrow_rounded),
                    onTap: m.$5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Extracted Concepts',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            ...pack.cards.map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.term,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: accent,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          c.definition,
                          style: const TextStyle(fontSize: 13, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const RiodartBannerAd(),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
// GAME 1: MATCH SPRINT
// =====================================================================
class _MatchSprintGame extends StatefulWidget {
  final StudyGamePack pack;

  const _MatchSprintGame({required this.pack});

  @override
  State<_MatchSprintGame> createState() => _MatchSprintGameState();
}

class _MatchSprintGameState extends State<_MatchSprintGame> {
  final _rng = math.Random();
  List<int> _roundCardIndexes = [];
  List<int> _termOrder = [];
  List<int> _defOrder = [];
  final Set<int> _matched = {};
  int? _pickedTermIdx;
  int? _wrongTermIdx;
  int? _wrongDefIdx;
  int _score = 0;
  int _combo = 0;
  int _bestCombo = 0;
  int _elapsedSec = 0;
  int _roundOffset = 0;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _setupRound(0);
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _matched.length < _roundCardIndexes.length) {
        setState(() => _elapsedSec++);
      }
    });
  }

  void _setupRound(int offset) {
    final total = widget.pack.cards.length;
    final start = offset >= total ? 0 : offset;
    final end = math.min(total, start + 6);
    _roundOffset = start;
    _roundCardIndexes = List.generate(end - start, (i) => start + i);
    _termOrder = List<int>.from(_roundCardIndexes)..shuffle(_rng);
    _defOrder = List<int>.from(_roundCardIndexes)..shuffle(_rng);
    _matched.clear();
    _pickedTermIdx = null;
    _wrongTermIdx = null;
    _wrongDefIdx = null;
    _elapsedSec = 0;
    if (start == 0) {
      _score = 0;
      _combo = 0;
      _bestCombo = 0;
    }
  }

  void _tapDef(int defCardIdx) {
    if (_matched.contains(defCardIdx) || _pickedTermIdx == null) return;
    final termCardIdx = _pickedTermIdx!;
    if (termCardIdx == defCardIdx) {
      HapticFeedback.lightImpact();
      setState(() {
        _matched.add(defCardIdx);
        _pickedTermIdx = null;
        _combo++;
        if (_combo > _bestCombo) _bestCombo = _combo;
        _score += 100 + (_combo * 20);
      });
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _wrongTermIdx = termCardIdx;
        _wrongDefIdx = defCardIdx;
        _combo = 0;
        _pickedTermIdx = null;
      });
      Future<void>.delayed(const Duration(milliseconds: 420), () {
        if (mounted) {
          setState(() {
            _wrongTermIdx = null;
            _wrongDefIdx = null;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final done = _matched.length == _roundCardIndexes.length;
    final hasMore = _roundOffset + _roundCardIndexes.length <
        widget.pack.cards.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Match Sprint'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(
                '${_elapsedSec}s · $_score pts',
                style: TextStyle(fontWeight: FontWeight.w800, color: accent),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: done
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.emoji_events_rounded,
                              size: 56, color: AppColors.gold),
                          const SizedBox(height: 12),
                          const Text(
                            'Round Cleared!',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Score: $_score · Best Combo: ${_bestCombo}× · Time: ${_elapsedSec}s',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed: () => setState(() => _setupRound(
                                hasMore ? _roundOffset + 6 : 0)),
                            child: Text(
                              hasMore ? 'Play Next Round' : 'Play Again',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                    child: Row(
                      children: [
                        Text(
                          _pickedTermIdx == null
                              ? 'Tap a term, then tap its matching meaning.'
                              : 'Now match: "${widget.pack.cards[_pickedTermIdx!].term}"',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                        const Spacer(),
                        if (_combo > 1)
                          Text(
                            '${_combo}× combo',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: AppColors.amber,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                children: _termOrder.map((idx) {
                                  final matched = _matched.contains(idx);
                                  final selected = _pickedTermIdx == idx;
                                  final wrong = _wrongTermIdx == idx;
                                  return _MatchTile(
                                    text: widget.pack.cards[idx].term,
                                    isBold: true,
                                    matched: matched,
                                    selected: selected,
                                    wrong: wrong,
                                    surface: surface,
                                    accent: accent,
                                    onTap: matched
                                        ? null
                                        : () => setState(() =>
                                            _pickedTermIdx = idx),
                                  );
                                }).toList(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                children: _defOrder.map((idx) {
                                  final matched = _matched.contains(idx);
                                  final wrong = _wrongDefIdx == idx;
                                  return _MatchTile(
                                    text: widget.pack.cards[idx].definition,
                                    isBold: false,
                                    matched: matched,
                                    selected: false,
                                    wrong: wrong,
                                    surface: surface,
                                    accent: accent,
                                    onTap: matched ? null : () => _tapDef(idx),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _MatchTile extends StatelessWidget {
  final String text;
  final bool isBold;
  final bool matched;
  final bool selected;
  final bool wrong;
  final Color surface;
  final Color accent;
  final VoidCallback? onTap;

  const _MatchTile({
    required this.text,
    required this.isBold,
    required this.matched,
    required this.selected,
    required this.wrong,
    required this.surface,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg = wrong
        ? AppColors.coral.withAlpha(65)
        : matched
            ? accent.withAlpha(30)
            : selected
                ? accent.withAlpha(65)
                : surface;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 74),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(
            child: Opacity(
              opacity: matched ? 0.45 : 1.0,
              child: Text(
                text,
                textAlign: TextAlign.center,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: isBold ? 13 : 11.5,
                  fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// GAME 2: CLOZE BLITZ (FILL-IN-THE-BLANK)
// =====================================================================
class _ClozeBlitzGame extends StatefulWidget {
  final StudyGamePack pack;

  const _ClozeBlitzGame({required this.pack});

  @override
  State<_ClozeBlitzGame> createState() => _ClozeBlitzGameState();
}

class _ClozeBlitzGameState extends State<_ClozeBlitzGame> {
  late final ClozeList _questions;
  int _index = 0;
  String? _picked;
  int _score = 0;
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    _questions = widget.pack.effectiveClozes();
  }

  void _pick(String opt) {
    if (_picked != null) return;
    final q = _questions[_index];
    final right = opt == q.answer;
    if (right) {
      HapticFeedback.lightImpact();
      _streak++;
      _score += 100 + (_streak * 15);
    } else {
      HapticFeedback.heavyImpact();
      _streak = 0;
    }
    setState(() => _picked = opt);
  }

  void _next() => setState(() {
        _picked = null;
        _index++;
      });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final done = _index >= _questions.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Cloze Blitz')),
      body: SafeArea(
        child: done
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome_rounded,
                              size: 54, color: accent),
                          const SizedBox(height: 12),
                          const Text(
                            'All Blanks Completed!',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text('Final Score: $_score pts'),
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed: () => setState(() {
                              _index = 0;
                              _picked = null;
                              _score = 0;
                              _streak = 0;
                            }),
                            child: const Text('Play Again'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${_index + 1}/${_questions.length}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const Spacer(),
                        Text(
                          '$_score pts · ${_streak}🔥',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: (_index + 1) / math.max(1, _questions.length),
                        minHeight: 5,
                        valueColor: AlwaysStoppedAnimation<Color>(accent),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          _picked == null
                              ? _questions[_index].promptWithBlank
                              : _questions[_index].promptWithBlank.replaceFirst(
                                    '_____',
                                    _questions[_index].answer,
                                  ),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    ..._questions[_index].options.map((opt) {
                      final isRight = opt == _questions[_index].answer;
                      final isChosen = opt == _picked;
                      Color? bg;
                      if (_picked != null) {
                        if (isRight) {
                          bg = accent.withAlpha(65);
                        } else if (isChosen) {
                          bg = AppColors.coral.withAlpha(65);
                        }
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: bg ??
                              (isDark
                                  ? AppColors.darkSurface
                                  : AppColors.lightSurface),
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _pick(opt),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 15,
                              ),
                              child: Text(
                                opt,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                    const Spacer(),
                    if (_picked != null)
                      FilledButton(
                        onPressed: _next,
                        child: Text(
                          _index + 1 == _questions.length
                              ? 'See Score'
                              : 'Next Blank',
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

// =====================================================================
// GAME 3: FLASHFLIP MASTERY (3D FLIP + RETRY QUEUE)
// =====================================================================
class _FlashflipGame extends StatefulWidget {
  final StudyGamePack pack;

  const _FlashflipGame({required this.pack});

  @override
  State<_FlashflipGame> createState() => _FlashflipGameState();
}

class _FlashflipGameState extends State<_FlashflipGame>
    with SingleTickerProviderStateMixin {
  late List<int> _queue;
  final Set<int> _mastered = {};
  bool _showBack = false;
  late final AnimationController _flipCtrl;

  @override
  void initState() {
    super.initState();
    _queue = List.generate(widget.pack.cards.length, (i) => i);
    _flipCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
  }

  @override
  void dispose() {
    _flipCtrl.dispose();
    super.dispose();
  }

  void _toggleFlip() {
    HapticFeedback.selectionClick();
    if (_showBack) {
      _flipCtrl.reverse();
    } else {
      _flipCtrl.forward();
    }
    setState(() => _showBack = !_showBack);
  }

  void _mark(bool mastered) {
    if (_queue.isEmpty) return;
    final current = _queue.removeAt(0);
    if (mastered) {
      _mastered.add(current);
    } else {
      _queue.add(current);
    }
    _flipCtrl.value = 0;
    setState(() => _showBack = false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final total = widget.pack.cards.length;
    final done = _queue.isEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Flashflip Mastery')),
      body: SafeArea(
        child: done
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_rounded,
                              size: 56, color: accent),
                          const SizedBox(height: 12),
                          Text(
                            'All $total Cards Mastered!',
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed: () => setState(() {
                              _queue = List.generate(total, (i) => i);
                              _mastered.clear();
                              _showBack = false;
                              _flipCtrl.value = 0;
                            }),
                            child: const Text('Restart Deck'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Mastered ${_mastered.length}/$total',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const Spacer(),
                        Text(
                          '${_queue.length} left',
                          style: TextStyle(
                            color: accent,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: _mastered.length / math.max(1, total),
                        minHeight: 5,
                        valueColor: AlwaysStoppedAnimation<Color>(accent),
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: _toggleFlip,
                      child: AnimatedBuilder(
                        animation: _flipCtrl,
                        builder: (_, __) {
                          final angle = _flipCtrl.value * math.pi;
                          final isBackVisible = angle > (math.pi / 2);
                          final card = widget.pack.cards[_queue.first];
                          return Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.001)
                              ..rotateY(angle),
                            child: Container(
                              height: 290,
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: isBackVisible
                                    ? accent.withAlpha(isDark ? 36 : 24)
                                    : surface,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Transform(
                                alignment: Alignment.center,
                                transform: isBackVisible
                                    ? (Matrix4.identity()..rotateY(math.pi))
                                    : Matrix4.identity(),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      isBackVisible ? 'DEFINITION' : 'TERM',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.5,
                                        color: accent,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      isBackVisible
                                          ? card.definition
                                          : card.term,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: isBackVisible ? 18 : 26,
                                        fontWeight: FontWeight.w800,
                                        height: 1.35,
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    Text(
                                      isBackVisible
                                          ? 'Tap to see term'
                                          : 'Tap to reveal definition',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark
                                            ? AppColors.darkTextSecondary
                                            : AppColors.lightTextSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _mark(false),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.coral,
                            ),
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Review Again'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _mark(true),
                            icon: const Icon(Icons.check_rounded, size: 18),
                            label: const Text('Got It'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

// =====================================================================
// GAME 4: SPEED QUIZ ARENA (15s COUNTDOWN + REVIEW)
// =====================================================================
class _SpeedQuizGame extends StatefulWidget {
  final StudyGamePack pack;

  const _SpeedQuizGame({required this.pack});

  @override
  State<_SpeedQuizGame> createState() => _SpeedQuizGameState();
}

class _SpeedQuizGameState extends State<_SpeedQuizGame> {
  static const int _maxMs = 15000;
  late final QuizList _questions;
  int _idx = 0;
  int _remainMs = _maxMs;
  int _score = 0;
  int _streak = 0;
  String? _picked;
  bool _timedOut = false;
  final List<QuizQuestion> _missed = [];
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _questions = widget.pack.effectiveQuizzes();
    _startTimer();
  }

  void _startTimer() {
    _tick?.cancel();
    _remainMs = _maxMs;
    _tick = Timer.periodic(const Duration(milliseconds: 100), (t) {
      if (!mounted || _picked != null || _timedOut) return;
      setState(() {
        _remainMs = math.max(0, _remainMs - 100);
        if (_remainMs == 0) {
          _timedOut = true;
          _streak = 0;
          _missed.add(_questions[_idx]);
        }
      });
    });
  }

  void _answer(String opt) {
    if (_picked != null || _timedOut) return;
    final q = _questions[_idx];
    if (opt == q.answer) {
      HapticFeedback.lightImpact();
      _streak++;
      _score += 100 + (_remainMs ~/ 200) + (_streak * 15);
    } else {
      HapticFeedback.heavyImpact();
      _streak = 0;
      _missed.add(q);
    }
    setState(() => _picked = opt);
  }

  void _next() {
    setState(() {
      _picked = null;
      _timedOut = false;
      _idx++;
    });
    if (_idx < _questions.length) {
      _startTimer();
    } else {
      _tick?.cancel();
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final done = _idx >= _questions.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Speed Quiz Arena')),
      body: SafeArea(
        child: done
            ? ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(Icons.emoji_events_rounded,
                              size: 56, color: AppColors.gold),
                          const SizedBox(height: 10),
                          Text(
                            '$_score pts',
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_questions.length - _missed.length} / ${_questions.length} correct',
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: () {
                              setState(() {
                                _idx = 0;
                                _score = 0;
                                _streak = 0;
                                _picked = null;
                                _timedOut = false;
                                _missed.clear();
                              });
                              _startTimer();
                            },
                            child: const Text('Play Again'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_missed.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const Text(
                      'Review Missed Concepts',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._missed.map(
                      (q) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  q.prompt,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Answer: ${q.answer}',
                                  style: TextStyle(
                                    color: accent,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Q${_idx + 1}/${_questions.length}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const Spacer(),
                        Text(
                          '${(_remainMs / 1000).ceil()}s · $_score pts',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: _remainMs < 4000 ? AppColors.coral : accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: (_remainMs / _maxMs).clamp(0.0, 1.0).toDouble(),
                        minHeight: 6,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _remainMs < 4000 ? AppColors.coral : accent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          _questions[_idx].prompt,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: ListView(
                        children: _questions[_idx].options.map((opt) {
                          final revealed = _picked != null || _timedOut;
                          final isRight = opt == _questions[_idx].answer;
                          final isChosen = opt == _picked;
                          Color? bg;
                          if (revealed) {
                            if (isRight) {
                              bg = accent.withAlpha(65);
                            } else if (isChosen) {
                              bg = AppColors.coral.withAlpha(65);
                            }
                          }
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Material(
                              color: bg ??
                                  (isDark
                                      ? AppColors.darkSurface
                                      : AppColors.lightSurface),
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => _answer(opt),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                  child: Text(
                                    opt,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    if (_picked != null || _timedOut)
                      FilledButton(
                        onPressed: _next,
                        child: Text(
                          _idx + 1 == _questions.length
                              ? 'Finish Quiz'
                              : 'Next Question',
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
