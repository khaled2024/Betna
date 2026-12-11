import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/api/api_keys.dart';
import '../../../core/api/groq.dart';
import '../../../core/utils/dates.dart';
import '../../settings/logic/app_copy.dart';

class AssistantTurn {
  const AssistantTurn({required this.role, required this.text, this.actions = const []});

  final String role; // user | assistant
  final String text;
  final List<AssistantAction> actions;

  Map<String, dynamic> toJson() => {
    'role': role,
    'text': text,
    'actions': [for (final a in actions) a.toJson()],
  };

  factory AssistantTurn.fromJson(Map<String, dynamic> j) => AssistantTurn(
    role: j['role'] as String? ?? 'assistant',
    text: j['text'] as String? ?? '',
    actions: [
      for (final a in j['actions'] as List? ?? const []) AssistantAction.fromJson(Map<String, dynamic>.from(a as Map)),
    ],
  );
}

class AssistantAction {
  const AssistantAction({
    required this.type,
    this.item = '',
    this.text = '',
    this.name = '',
    this.dose = '',
    this.times = const [],
    this.days = 5,
    this.title = '',
    this.when,
    this.note = '',
    this.screen = '',
  });

  final String type;
  final String item;
  final String text;
  final String name;
  final String dose;
  final List<String> times;
  final int days;
  final String title;
  final DateTime? when;
  final String note;
  final String screen;

  Map<String, dynamic> toJson() => {
    'type': type,
    'item': item,
    'text': text,
    'name': name,
    'dose': dose,
    'times': times,
    'days': days,
    'title': title,
    'when': when?.toIso8601String(),
    'note': note,
    'screen': screen,
  };

  factory AssistantAction.fromJson(Map<String, dynamic> j) => AssistantAction(
    type: j['type'] as String? ?? '',
    item: j['item'] as String? ?? '',
    text: j['text'] as String? ?? '',
    name: j['name'] as String? ?? '',
    dose: j['dose'] as String? ?? '',
    times: [for (final t in j['times'] as List? ?? const []) t.toString()],
    days: (j['days'] as num?)?.round() ?? 5,
    title: j['title'] as String? ?? '',
    when: DateTime.tryParse(j['when'] as String? ?? ''),
    note: j['note'] as String? ?? '',
    screen: j['screen'] as String? ?? '',
  );
}

class AssistantReply {
  const AssistantReply({required this.reply, this.actions = const []});

  final String reply;
  final List<AssistantAction> actions;
}

/// Asks Groq what to do in the app, then returns a spoken reply plus actions.
Future<AssistantReply> askMomAssistant({
  required String apiKey,
  required String message,
  required String kidName,
  required String momName,
  required String contextSummary,
  List<AssistantTurn> history = const [],
  http.Client? client,
}) async {
  if (apiKey.isEmpty) throw missingGroqKey;
  final today = DateTime.now();
  final copy = currentAppCopy();
  final canDo = copy.isArabic
      ? copy.pick(
          'تقدرين تنفّذين أمورًا داخل التطبيق عبر actions، ولا تقولي إنكِ فعلتِ شيئًا من دون action.',
          'تقدر تنفّذ أمورًا داخل التطبيق عبر actions، ولا تقول إنك فعلت شيئًا من دون action.',
        )
      : 'You can perform in-app actions via JSON actions, and never claim you did something without an action.';
  final replyRule = copy.isArabic
      ? copy.pick(
          'ردي بـ JSON فقط:\n{"reply":"رد قصير للماما","actions":[...]}\n\n'
              'إن كان السؤال معلوماتيًا من السياق، رُدّي من دون actions.\n'
              'إن لم يتضح الطلب، اسألي سؤالًا واحدًا قصيرًا.',
          'رد بـ JSON فقط:\n{"reply":"رد قصير لولي الأمر","actions":[...]}\n\n'
              'إن كان السؤال معلوماتيًا من السياق، رُدّ من دون actions.\n'
              'إن لم يتضح الطلب، اسأل سؤالًا واحدًا قصيرًا.',
        )
      : 'Reply with JSON only:\n{"reply":"short reply","actions":[...]}\n\n'
          'If the question is informational, reply without actions.\n'
          'If unclear, ask one short clarifying question.';
  final readyLine = copy.isArabic
      ? copy.pick(
          '{"reply":"حاضر، قولي عايزة إيه","actions":[]}',
          '{"reply":"حاضر، قول عايز إيه","actions":[]}',
        )
      : '{"reply":"Ready — what do you need?","actions":[]}';

  final dayLine = copy.isArabic
      ? 'اليوم: ${dateKey(today)} (${weekdayNames()[today.weekday]}). اسم ${copy.parentRoleName} $momName واسم ${copy.kidRoleName} $kidName.'
      : 'Today: ${dateKey(today)} (${weekdayNames()[today.weekday]}). Parent name $momName, child name $kidName.';

  final actionsHelp = copy.isArabic
      ? '''الأفعال المتاحة في JSON:
- add_note: {"type":"add_note","text":"..."}
- add_shopping: {"type":"add_shopping","item":"..."}
- add_pantry: {"type":"add_pantry","item":"..."}
- add_medicine: {"type":"add_medicine","name":"...","dose":"...","times":["08:00","20:00"],"days":5}
- add_appointment: {"type":"add_appointment","title":"...","when":"ISO-8601","note":"..."}
- open: {"type":"open","screen":"stories|health|shopping|pantry|meals|notes"}'''
      : '''Available JSON actions:
- add_note: {"type":"add_note","text":"..."}
- add_shopping: {"type":"add_shopping","item":"..."}
- add_pantry: {"type":"add_pantry","item":"..."}
- add_medicine: {"type":"add_medicine","name":"...","dose":"...","times":["08:00","20:00"],"days":5}
- add_appointment: {"type":"add_appointment","title":"...","when":"ISO-8601","note":"..."}
- open: {"type":"open","screen":"stories|health|shopping|pantry|meals|notes"}''';

  final system =
      '''
${copy.aiAssistantIdentity}
${copy.aiAssistantTone}
${copy.aiVoiceRule}
${copy.aiLanguageRule}
$canDo
$dayLine

$actionsHelp

$replyRule
''';

  final decoded = await groqJson(
    apiKey: apiKey,
    system: system,
    history: [
      {
        'role': 'user',
        'content': copy.isArabic
            ? 'سياق البيت دلوقتي:\n$contextSummary'
            : 'Current home context:\n$contextSummary',
      },
      {'role': 'assistant', 'content': readyLine},
      for (final turn in history.take(8))
        {
          'role': turn.role == 'user' ? 'user' : 'assistant',
          'content': turn.role == 'user' ? turn.text : jsonEncode({'reply': turn.text, 'actions': []}),
        },
    ],
    user: message,
    temperature: 0.4,
    client: client,
  );

  try {
    final map = Map<String, dynamic>.from(decoded as Map);
    final reply = (map['reply'] as String? ?? '').trim();
    final actions = [
      for (final a in map['actions'] as List? ?? const [])
        AssistantAction.fromJson(Map<String, dynamic>.from(a as Map)),
    ].where((a) => a.type.isNotEmpty).toList();
    if (reply.isEmpty) throw const FormatException();
    return AssistantReply(reply: reply, actions: actions);
  } catch (_) {
    throw const ApiException('الرد مكانش مفهوم، جربي تاني');
  }
}
