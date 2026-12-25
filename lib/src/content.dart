import 'dart:convert';

import 'package:flutter/services.dart';

/// Which grammar job a marked piece of text does. A Korean ending and its Uzbek
/// counterpart carry the same role, so both sides are painted the same colour.
enum Role { copula, topic, question }

class Segment {
  const Segment(this.text, [this.role]);
  final String text;
  final Role? role;
}

/// Text with inline marks: `저{는|topic} 학생{이에요|copula}.`
class Marked {
  Marked(this.source) : segments = _parse(source);

  final String source;
  final List<Segment> segments;

  static final _mark = RegExp(r'\{([^|{}]*)\|(\w+)\}');

  String get plain => segments.map((s) => s.text).join();

  /// The marked pieces, in order.
  Iterable<Segment> get marks => segments.where((s) => s.role != null);

  static List<Segment> _parse(String source) {
    final out = <Segment>[];
    var at = 0;
    for (final m in _mark.allMatches(source)) {
      if (m.start > at) out.add(Segment(source.substring(at, m.start)));
      out.add(Segment(m[1]!, Role.values.byName(m[2]!)));
      at = m.end;
    }
    if (at < source.length) out.add(Segment(source.substring(at)));
    return out;
  }
}

class Word {
  Word(Map<String, dynamic> j)
    : id = j['id'] as String,
      ko = j['ko'] as String,
      uz = j['uz'] as String,
      note = j['note'] as String?;
  final String id;
  final String ko;
  final String uz;
  final String? note;
}

class Example {
  Example(Map<String, dynamic> j)
    : ko = Marked(j['ko'] as String),
      uz = Marked(j['uz'] as String);
  final Marked ko;
  final Marked uz;
}

class GrammarPoint {
  GrammarPoint(Map<String, dynamic> j)
    : id = j['id'] as String,
      title = j['title'] as String,
      body = j['body'] as String,
      examples = _list(j['examples'], Example.new),
      trap = j['trap'] as String;
  final String id;
  final String title;
  final String body;
  final List<Example> examples;

  /// Where the Uzbek habit would mislead the learner.
  final String trap;
}

class DialogueLine extends Example {
  DialogueLine(super.j) : who = j['who'] as String;
  final String who;
}

sealed class Exercise {
  Exercise(this.why);
  final String? why;

  static Exercise fromJson(Map<String, dynamic> j) => switch (j['type']) {
    'choice' => ChoiceExercise(j),
    'cloze' => ClozeExercise(j),
    'order' => OrderExercise(j),
    final t => throw FormatException('Unknown exercise type: $t'),
  };
}

class ChoiceExercise extends Exercise {
  ChoiceExercise(Map<String, dynamic> j)
    : prompt = j['prompt'] as String,
      options = _strings(j['options']),
      answer = j['answer'] as int,
      super(j['why'] as String?);
  final String prompt;
  final List<String> options;
  final int answer;
}

class ClozeExercise extends Exercise {
  ClozeExercise(Map<String, dynamic> j)
    : ko = Marked(j['ko'] as String),
      uz = j['uz'] as String,
      options = _strings(j['options']),
      super(j['why'] as String?);
  final Marked ko;
  final String uz;
  final List<String> options;
  String get answer => ko.marks.single.text;
}

class OrderExercise extends Exercise {
  OrderExercise(Map<String, dynamic> j)
    : uz = j['uz'] as String,
      tiles = _strings(j['tiles']),
      extra = _strings(j['extra'] ?? const <String>[]),
      super(j['why'] as String?);
  final String uz;

  /// The answer, in order.
  final List<String> tiles;
  final List<String> extra;
}

enum CardKind { word, cloze, sentence }

/// One thing to remember. [id] keys the saved memory state, so it must never
/// change once released.
class StudyCard {
  const StudyCard({
    required this.id,
    required this.kind,
    required this.ko,
    required this.uz,
    this.note,
  });
  final String id;
  final CardKind kind;
  final Marked ko;
  final String uz;
  final String? note;
}

class Lesson {
  Lesson(Map<String, dynamic> j)
    : id = j['id'] as String,
      level = j['level'] as String,
      number = j['number'] as int,
      title = j['title'] as String,
      titleKo = j['titleKo'] as String,
      goal = j['goal'] as String,
      words = _list(j['words'], Word.new),
      grammar = _list(j['grammar'], GrammarPoint.new),
      scene = (j['dialogue'] as Map)['scene'] as String,
      dialogue = _list((j['dialogue'] as Map)['lines'], DialogueLine.new),
      dialogueNote = (j['dialogue'] as Map)['note'] as String?,
      exercises = _list(j['exercises'], Exercise.fromJson),
      _cards = j['cards'] as Map<String, dynamic>;

  final String id;
  final String level;
  final int number;
  final String title;
  final String titleKo;
  final String goal;
  final List<Word> words;
  final List<GrammarPoint> grammar;
  final String scene;
  final List<DialogueLine> dialogue;
  final String? dialogueNote;
  final List<Exercise> exercises;
  final Map<String, dynamic> _cards;

  /// Words first, then the endings, then whole sentences.
  late final List<StudyCard> cards = [
    for (final w in words)
      StudyCard(
        id: '$id/w/${w.id}',
        kind: CardKind.word,
        ko: Marked(w.ko),
        uz: w.uz,
        note: w.note,
      ),
    for (final c in _maps(_cards['cloze']))
      StudyCard(
        id: '$id/c/${c['id']}',
        kind: CardKind.cloze,
        ko: Marked(c['ko'] as String),
        uz: c['uz'] as String,
      ),
    for (final c in _maps(_cards['sentences']))
      StudyCard(
        id: '$id/s/${c['id']}',
        kind: CardKind.sentence,
        ko: Marked(c['ko'] as String),
        uz: c['uz'] as String,
      ),
  ];

  /// Every Korean string the learner can listen to.
  Set<String> get spoken => {
    for (final w in words) w.ko,
    for (final g in grammar)
      for (final e in g.examples) e.ko.plain,
    for (final l in dialogue) l.ko.plain,
    for (final c in cards) c.ko.plain,
  };
}

class Course {
  Course({required this.lessons, required this.russian, required this.audio});

  final List<Lesson> lessons;

  /// Korean headword to Russian gloss (NIKL dictionary, CC BY-SA 2.0 KR).
  final Map<String, String> russian;

  /// Korean text to audio asset file name.
  final Map<String, String> audio;

  late final Map<String, StudyCard> cards = {
    for (final l in lessons)
      for (final c in l.cards) c.id: c,
  };

  static Future<Course> load(AssetBundle bundle) async {
    Future<Map<String, dynamic>> read(String path) async =>
        jsonDecode(await bundle.loadString(path)) as Map<String, dynamic>;

    final index = await read('assets/content/index.json');
    final lessons = [
      for (final p in _strings(index['lessons']))
        Lesson(await read('assets/content/$p')),
    ];
    final ru = await read('assets/content/glosses_ru.json');
    final audio = await read('assets/audio/manifest.json');
    return Course(
      lessons: lessons,
      russian: (ru['glosses'] as Map).cast<String, String>(),
      audio: (audio['files'] as Map).cast<String, String>(),
    );
  }
}

List<Map<String, dynamic>> _maps(Object? v) =>
    (v! as List).cast<Map<String, dynamic>>();
List<T> _list<T>(Object? v, T Function(Map<String, dynamic>) make) => [
  for (final m in _maps(v)) make(m),
];
List<String> _strings(Object? v) => (v! as List).cast<String>();
