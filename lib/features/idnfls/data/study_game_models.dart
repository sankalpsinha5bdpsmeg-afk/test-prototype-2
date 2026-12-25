import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:riodart/core/constants/app_constants.dart';

typedef GameJsonMap = Map<String, dynamic>;
typedef GameStringList = List<String>;
typedef ConceptCardList = List<ConceptCard>;
typedef ClozeList = List<FillBlankQuestion>;
typedef QuizList = List<QuizQuestion>;
typedef PackList = List<StudyGamePack>;

class ConceptCard {
  final String term;
  final String definition;

  const ConceptCard({required this.term, required this.definition});

  GameJsonMap toMap() => {'term': term, 'definition': definition};

  factory ConceptCard.fromMap(GameJsonMap m) => ConceptCard(
        term: (m['term']?.toString() ?? '').trim(),
        definition: (m['definition']?.toString() ?? '').trim(),
      );
}

class FillBlankQuestion {
  final String promptWithBlank;
  final String answer;
  final GameStringList options;
  final String explanation;

  const FillBlankQuestion({
    required this.promptWithBlank,
    required this.answer,
    required this.options,
    required this.explanation,
  });

  GameJsonMap toMap() => {
        'promptWithBlank': promptWithBlank,
        'answer': answer,
        'options': options,
        'explanation': explanation,
      };

  factory FillBlankQuestion.fromMap(GameJsonMap m) => FillBlankQuestion(
        promptWithBlank: m['promptWithBlank']?.toString() ?? '',
        answer: m['answer']?.toString() ?? '',
        options: (m['options'] as List?)?.map((e) => e.toString()).toList() ??
            <String>[],
        explanation: m['explanation']?.toString() ?? '',
      );
}

class QuizQuestion {
  final String prompt;
  final String answer;
  final GameStringList options;
  final String explanation;

  const QuizQuestion({
    required this.prompt,
    required this.answer,
    required this.options,
    required this.explanation,
  });

  GameJsonMap toMap() => {
        'prompt': prompt,
        'answer': answer,
        'options': options,
        'explanation': explanation,
      };

  factory QuizQuestion.fromMap(GameJsonMap m) => QuizQuestion(
        prompt: m['prompt']?.toString() ?? '',
        answer: m['answer']?.toString() ?? '',
        options: (m['options'] as List?)?.map((e) => e.toString()).toList() ??
            <String>[],
        explanation: m['explanation']?.toString() ?? '',
      );
}

class StudyGamePack {
  final String id;
  final String title;
  final String sourceLabel;
  final String createdAtIso;
  final ConceptCardList cards;
  final ClozeList customClozes;
  final QuizList customQuizzes;

  const StudyGamePack({
    required this.id,
    required this.title,
    required this.sourceLabel,
    required this.createdAtIso,
    required this.cards,
    this.customClozes = const [],
    this.customQuizzes = const [],
  });

  GameJsonMap toMap() => {
        'id': id,
        'title': title,
        'sourceLabel': sourceLabel,
        'createdAtIso': createdAtIso,
        'cards': cards.map((c) => c.toMap()).toList(),
        'customClozes': customClozes.map((c) => c.toMap()).toList(),
        'customQuizzes': customQuizzes.map((q) => q.toMap()).toList(),
      };

  factory StudyGamePack.fromMap(GameJsonMap m) => StudyGamePack(
        id: m['id']?.toString() ?? '',
        title: m['title']?.toString() ?? 'Study Pack',
        sourceLabel: m['sourceLabel']?.toString() ?? 'Notes',
        createdAtIso:
            m['createdAtIso']?.toString() ?? DateTime.now().toIso8601String(),
        cards: (m['cards'] as List?)
                ?.whereType()
                .map((e) => ConceptCard.fromMap(GameJsonMap.from(e)))
                .where((c) => c.term.isNotEmpty && c.definition.isNotEmpty)
                .toList() ??
            <ConceptCard>[],
        customClozes: (m['customClozes'] as List?)
                ?.whereType()
                .map((e) => FillBlankQuestion.fromMap(GameJsonMap.from(e)))
                .where((c) => c.promptWithBlank.isNotEmpty && c.answer.isNotEmpty)
                .toList() ??
            <FillBlankQuestion>[],
        customQuizzes: (m['customQuizzes'] as List?)
                ?.whereType()
                .map((e) => QuizQuestion.fromMap(GameJsonMap.from(e)))
                .where((q) => q.prompt.isNotEmpty && q.answer.isNotEmpty)
                .toList() ??
            <QuizQuestion>[],
      );

  ClozeList effectiveClozes() {
    if (customClozes.isNotEmpty) return customClozes;
    final rng = math.Random(title.hashCode);
    final out = <FillBlankQuestion>[];
    for (int i = 0; i < cards.length; i++) {
      final card = cards[i];
      final distractors = <String>[];
      for (int j = 0; j < cards.length; j++) {
        if (j != i && cards[j].term.toLowerCase() != card.term.toLowerCase()) {
          distractors.add(cards[j].term);
        }
      }
      distractors.shuffle(rng);
      final opts = <String>[card.term, ...distractors.take(3)]..shuffle(rng);
      out.add(FillBlankQuestion(
        promptWithBlank: '_____ : ${card.definition}',
        answer: card.term,
        options: opts,
        explanation: '${card.term} —${card.definition}',
      ));
    }
    return out;
  }

  QuizList effectiveQuizzes() {
    if (customQuizzes.isNotEmpty) return customQuizzes;
    final rng = math.Random(title.hashCode ^ 17);
    final out = <QuizQuestion>[];
    for (int i = 0; i < cards.length; i++) {
      final card = cards[i];
      final askDef = i.isEven;
      if (askDef) {
        final distractors = <String>[];
        for (int j = 0; j < cards.length; j++) {
          if (j != i &&
              cards[j].definition.toLowerCase() !=
                  card.definition.toLowerCase()) {
            distractors.add(cards[j].definition);
          }
        }
        distractors.shuffle(rng);
        final opts = <String>[card.definition, ...distractors.take(3)]
          ..shuffle(rng);
        out.add(QuizQuestion(
          prompt: 'Which description best matches "${card.term}"?',
          answer: card.definition,
          options: opts,
          explanation: '${card.term}:${card.definition}',
        ));
      } else {
        final distractors = <String>[];
        for (int j = 0; j < cards.length; j++) {
          if (j != i && cards[j].term.toLowerCase() != card.term.toLowerCase()) {
            distractors.add(cards[j].term);
          }
        }
        distractors.shuffle(rng);
        final opts = <String>[card.term, ...distractors.take(3)]..shuffle(rng);
        out.add(QuizQuestion(
          prompt: card.definition,
          answer: card.term,
          options: opts,
          explanation: '${card.term}:${card.definition}',
        ));
      }
    }
    return out;
  }
}

class StudyGameBuildResult {
  final StudyGamePack? pack;
  final String? error;
  final bool usedAiBackend;

  const StudyGameBuildResult({
    this.pack,
    this.error,
    this.usedAiBackend = false,
  });
}

class StudyGameGenerator {
  StudyGameGenerator._();

  static const Set<String> _stopWords = {
    'about',
    'above',
    'after',
    'again',
    'being',
    'below',
    'between',
    'cannot',
    'could',
    'during',
    'every',
    'first',
    'found',
    'great',
    'known',
    'large',
    'other',
    'shall',
    'since',
    'small',
    'still',
    'study',
    'their',
    'there',
    'these',
    'thing',
    'think',
    'those',
    'through',
    'under',
    'using',
    'where',
    'which',
    'while',
    'without',
    'would',
  };

  static final PackList starterPacks = [
    StudyGamePack(
      id: 'starter_photosynthesis',
      title: 'Photosynthesis',
      sourceLabel: 'Built-in Starter',
      createdAtIso: '2026-12-25T00:00:00.000Z',
      cards: const [
        ConceptCard(
          term: 'Chlorophyll',
          definition: 'Green pigment that absorbs light energy for plants',
        ),
        ConceptCard(
          term: 'Chloroplast',
          definition: 'Plant cell organelle where photosynthesis takes place',
        ),
        ConceptCard(
          term: 'Stomata',
          definition: 'Tiny leaf pores allowing CO₂ in and O₂ out',
        ),
        ConceptCard(
          term: 'Xylem',
          definition: 'Vascular tissue transporting water upward from roots',
        ),
        ConceptCard(
          term: 'Phloem',
          definition: 'Tissue carrying dissolved sugars to the rest of the plant',
        ),
        ConceptCard(
          term: 'Light Reactions',
          definition: 'Thylakoid stage converting light into ATP and NADPH',
        ),
        ConceptCard(
          term: 'Calvin Cycle',
          definition: 'Stroma stage using ATP and CO₂ to synthesize glucose',
        ),
        ConceptCard(
          term: 'Glucose',
          definition: 'Simple sugar produced and stored as chemical energy',
        ),
      ],
    ),
    StudyGamePack(
      id: 'starter_newtons_laws',
      title: "Newton's Laws & Motion",
      sourceLabel: 'Built-in Starter',
      createdAtIso: '2026-12-25T00:00:00.000Z',
      cards: const [
        ConceptCard(
          term: 'Inertia',
          definition: 'Tendency of an object to resist changes in its motion',
        ),
        ConceptCard(
          term: 'First Law',
          definition: 'Objects stay at rest or uniform motion without net force',
        ),
        ConceptCard(
          term: 'Second Law',
          definition: 'Net force equals mass multiplied by acceleration (F = ma)',
        ),
        ConceptCard(
          term: 'Third Law',
          definition: 'Every action has an equal and opposite reaction force',
        ),
        ConceptCard(
          term: 'Momentum',
          definition: 'Product of an object’s mass and velocity (p = mv)',
        ),
        ConceptCard(
          term: 'Friction',
          definition: 'Contact force opposing relative sliding between surfaces',
        ),
        ConceptCard(
          term: 'Acceleration',
          definition: 'Rate at which velocity changes over time',
        ),
        ConceptCard(
          term: 'Impulse',
          definition: 'Force applied over time, equal to change in momentum',
        ),
      ],
    ),
    StudyGamePack(
      id: 'starter_electricity',
      title: 'Electricity & Circuits',
      sourceLabel: 'Built-in Starter',
      createdAtIso: '2026-12-25T00:00:00.000Z',
      cards: const [
        ConceptCard(
          term: 'Voltage',
          definition: 'Electric potential difference driving charge (Volts)',
        ),
        ConceptCard(
          term: 'Current',
          definition: 'Rate of flow of electric charge past a point (Amperes)',
        ),
        ConceptCard(
          term: 'Resistance',
          definition: 'Opposition offered by a material to current flow (Ohms)',
        ),
        ConceptCard(
          term: "Ohm's Law",
          definition: 'Relates voltage, current, and resistance via V = I × R',
        ),
        ConceptCard(
          term: 'Series Circuit',
          definition: 'Single path where current is identical through all loads',
        ),
        ConceptCard(
          term: 'Parallel Circuit',
          definition: 'Branched paths sharing identical voltage across loads',
        ),
        ConceptCard(
          term: 'Electric Power',
          definition: 'Rate of energy transfer in a circuit (P = V × I)',
        ),
        ConceptCard(
          term: 'Fuse',
          definition: 'Safety wire that melts to break an overloaded circuit',
        ),
      ],
    ),
    StudyGamePack(
      id: 'starter_acids_bases',
      title: 'Acids, Bases & Salts',
      sourceLabel: 'Built-in Starter',
      createdAtIso: '2026-12-25T00:00:00.000Z',
      cards: const [
        ConceptCard(
          term: 'Acid',
          definition: 'Substance releasing H⁺ ions in water with pH below 7',
        ),
        ConceptCard(
          term: 'Base',
          definition: 'Substance accepting protons or releasing OH⁻ ions (pH > 7)',
        ),
        ConceptCard(
          term: 'Neutralization',
          definition: 'Reaction between an acid and a base forming salt and water',
        ),
        ConceptCard(
          term: 'pH Scale',
          definition: 'Logarithmic 0–14 scale measuring acidity or alkalinity',
        ),
        ConceptCard(
          term: 'Blue Litmus',
          definition: 'Indicator paper that turns red in acidic solutions',
        ),
        ConceptCard(
          term: 'Red Litmus',
          definition: 'Indicator paper that turns blue in basic solutions',
        ),
        ConceptCard(
          term: 'Alkali',
          definition: 'A base that dissolves readily in water',
        ),
        ConceptCard(
          term: 'Salt',
          definition: 'Ionic compound formed from acid-base neutralization',
        ),
      ],
    ),
    StudyGamePack(
      id: 'starter_quadratics',
      title: 'Quadratic Equations',
      sourceLabel: 'Built-in Starter',
      createdAtIso: '2026-12-25T00:00:00.000Z',
      cards: const [
        ConceptCard(
          term: 'Standard Form',
          definition: 'Written as ax² + bx + c = 0 where a ≠ 0',
        ),
        ConceptCard(
          term: 'Discriminant',
          definition: 'Value b² − 4ac indicating the nature of the roots',
        ),
        ConceptCard(
          term: 'Parabola',
          definition: 'U-shaped curve traced by a quadratic function',
        ),
        ConceptCard(
          term: 'Vertex',
          definition: 'Turning point of a parabola at x = −b / (2a)',
        ),
        ConceptCard(
          term: 'Axis of Symmetry',
          definition: 'Vertical line splitting a parabola into mirror halves',
        ),
        ConceptCard(
          term: 'Real & Distinct Roots',
          definition: 'Occurs when the discriminant b² − 4ac is strictly positive',
        ),
        ConceptCard(
          term: 'Equal Roots',
          definition: 'Occurs when b² − 4ac equals zero (touches x-axis once)',
        ),
      ],
    ),
  ];

  static String _newId() =>
      'pack_${DateTime.now().microsecondsSinceEpoch}_${math.Random().nextInt(9999)}';

  static StudyGamePack? _matchStarterByTopic(String rawTopic) {
    final q = rawTopic.trim().toLowerCase();
    if (q.isEmpty) return null;
    for (final pack in starterPacks) {
      final t = pack.title.toLowerCase();
      if (t.contains(q) || q.contains(t)) return pack;
    }
    if (q.contains('plant') || q.contains('chlorophyll') || q.contains('leaf')) {
      return starterPacks[0];
    }
    if (q.contains('newton') || q.contains('force') || q.contains('motion')) {
      return starterPacks[1];
    }
    if (q.contains('ohm') || q.contains('circuit') || q.contains('voltage')) {
      return starterPacks[2];
    }
    if (q.contains('acid') || q.contains('base') || q.contains('ph')) {
      return starterPacks[3];
    }
    if (q.contains('quad') || q.contains('parabola')) {
      return starterPacks[4];
    }
    return null;
  }

  /// Calls optional backend AI endpoint when --dart-define=GAME_AI_URL=... is configured.
  static Future<StudyGamePack?> _tryRemoteAi({
    required String topic,
    required String material,
  }) async {
    if (AppConstants.gameAiUrl.isEmpty) return null;
    HttpClient? client;
    try {
      client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
      final req = await client.postUrl(Uri.parse(AppConstants.gameAiUrl));
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({'topic': topic, 'material': material}));
      final res = await req.close();
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      final body = await res.transform(utf8.decoder).join();
      final decoded = GameJsonMap.from(jsonDecode(body) as Map);
      final rawCards = (decoded['cards'] as List?)
              ?.whereType()
              .map((e) => ConceptCard.fromMap(GameJsonMap.from(e)))
              .where((c) => c.term.isNotEmpty && c.definition.isNotEmpty)
              .toList() ??
          <ConceptCard>[];
      if (rawCards.length < 2) return null;
      final rawClozes = (decoded['clozes'] as List?)
              ?.whereType()
              .map((e) => FillBlankQuestion.fromMap(GameJsonMap.from(e)))
              .where((c) => c.promptWithBlank.isNotEmpty && c.answer.isNotEmpty)
              .toList() ??
          <FillBlankQuestion>[];
      final rawQuizzes = (decoded['quizzes'] as List?)
              ?.whereType()
              .map((e) => QuizQuestion.fromMap(GameJsonMap.from(e)))
              .where((q) => q.prompt.isNotEmpty && q.answer.isNotEmpty)
              .toList() ??
          <QuizQuestion>[];
      return StudyGamePack(
        id: _newId(),
        title: (decoded['title']?.toString().trim().isNotEmpty == true)
            ? decoded['title'].toString().trim()
            : (topic.isNotEmpty ? topic : 'AI Study Pack'),
        sourceLabel: 'AI Generated',
        createdAtIso: DateTime.now().toIso8601String(),
        cards: rawCards.take(18).toList(),
        customClozes: rawClozes,
        customQuizzes: rawQuizzes,
      );
    } catch (_) {
      return null;
    } finally {
      client?.close();
    }
  }

  static Future<StudyGameBuildResult> buildPack({
    required String topic,
    required String material,
    String sourceLabel = 'Pasted Notes',
  }) async {
    final cleanTopic = topic.trim();
    final cleanMaterial = material.trim();

    if (cleanTopic.isEmpty && cleanMaterial.isEmpty) {
      return const StudyGameBuildResult(
        error: 'Enter a topic or paste/upload study notes first.',
      );
    }

    // 1. Optional backend AI generation (key never touches APK)
    final remote = await _tryRemoteAi(
      topic: cleanTopic,
      material: cleanMaterial,
    );
    if (remote != null) {
      return StudyGameBuildResult(pack: remote, usedAiBackend: true);
    }

    // 2. If only a topic was typed, check built-in starter topics
    if (cleanMaterial.isEmpty) {
      final starter = _matchStarterByTopic(cleanTopic);
      if (starter != null) {
        return StudyGameBuildResult(pack: starter);
      }
      return StudyGameBuildResult(
        error:
            'No notes found for "$cleanTopic". Paste notes or upload a .txt/.md/.csv file (or pick a starter topic below).',
      );
    }

    // 3. Offline parser on pasted/uploaded notes
    final extracted = _extractCardsFromText(cleanMaterial);
    if (extracted.length < 3) {
      return const StudyGameBuildResult(
        error:
            'Need at least 3 facts or "Term: Definition" lines to build interactive games. Add a few more lines and try again.',
      );
    }

    final packTitle = cleanTopic.isNotEmpty ? cleanTopic : 'Custom Study Pack';
    return StudyGameBuildResult(
      pack: StudyGamePack(
        id: _newId(),
        title: packTitle,
        sourceLabel: sourceLabel,
        createdAtIso: DateTime.now().toIso8601String(),
        cards: extracted.take(18).toList(),
      ),
    );
  }

  static ConceptCardList _extractCardsFromText(String raw) {
    final seen = <String>{};
    final out = <ConceptCard>[];

    void tryAdd(String term, String def) {
      final t = term.trim().replaceAll(RegExp(r'\s+'), ' ');
      final d = def.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (t.length < 2 || t.length > 56) return;
      if (d.length < 6 || d.length > 260) return;
      final key = t.toLowerCase();
      if (seen.contains(key)) return;
      seen.add(key);
      out.add(ConceptCard(term: t, definition: d));
    }

    final bulletStrip = RegExp(r'^(?:[-*•]\s+|\d+[.)]\s+)');
    final delimMatch =
        RegExp(r'^([^:=\-–—]{2,52}?)\s*(?::|=|\s[-–—]\s)\s*(.{6,260})$');
    final verbSplit = RegExp(
      r'^(.{2,44}?)\s+(?:is defined as|refers to|consists of|represents|is the|are the|means|causes|measures|produces|contains|is|are)\s+(.{6,240})$',
      caseSensitive: false,
    );

    final lines = raw.split(RegExp(r'\r?\n'));
    final leftoverLines = <String>[];

    // Pass 1: Term: Definition / Term - Definition / Term = Definition
    for (final rawLine in lines) {
      final line = rawLine.trim().replaceFirst(bulletStrip, '').trim();
      if (line.length < 8) continue;
      final dm = delimMatch.firstMatch(line);
      if (dm != null) {
        tryAdd(dm.group(1) ?? '', dm.group(2) ?? '');
      } else {
        leftoverLines.add(line);
      }
    }

    // Pass 2: Natural definition sentences ("Inertia is the tendency...")
    final sentences = leftoverLines
        .join(' ')
        .split(RegExp(r'(?<=[.!?])\s+'))
        .map((s) => s.trim())
        .where((s) => s.length >= 16)
        .toList();

    final unmatchedSentences = <String>[];
    for (final s in sentences) {
      final cleaned = s.replaceAll(RegExp(r'[.!?]+$'), '').trim();
      final vm = verbSplit.firstMatch(cleaned);
      if (vm != null) {
        tryAdd(vm.group(1) ?? '', vm.group(2) ?? '');
      } else {
        unmatchedSentences.add(cleaned);
      }
    }

    // Pass 3: If still fewer than 3 cards, pull key-word cloze pairs from unmatched sentences
    if (out.length < 3) {
      for (final s in unmatchedSentences) {
        if (out.length >= 10) break;
        final words = s
            .split(RegExp(r'[^A-Za-z0-9]+'))
            .where((w) => w.length >= 5 && !_stopWords.contains(w.toLowerCase()))
            .toList();
        if (words.isEmpty) continue;
        words.sort((a, b) => b.length.compareTo(a.length));
        final keyword = words.first;
        final masked = s.replaceFirst(
          RegExp(RegExp.escape(keyword), caseSensitive: false),
          '_____',
        );
        if (masked != s) {
          tryAdd(keyword, masked);
        }
      }
    }

    return out;
  }
}
