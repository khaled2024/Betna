import 'package:http/http.dart' as http;

import '../../../core/api/api_keys.dart';
import '../../../core/api/groq.dart';
import '../../settings/logic/app_copy.dart';

class MealSuggestion {
  const MealSuggestion({
    required this.name,
    required this.emoji,
    required this.description,
    required this.ingredients,
    required this.minutes,
  });

  final String name;
  final String emoji;
  final String description;
  final List<String> ingredients;
  final int minutes;

  factory MealSuggestion.fromJson(Map<String, dynamic> j) => MealSuggestion(
    name: (j['name'] as String? ?? '').trim(),
    emoji: (j['emoji'] as String? ?? '🍲').trim(),
    description: (j['description'] as String? ?? '').trim(),
    ingredients: [
      for (final i in j['ingredients'] as List? ?? const [])
        if (i.toString().trim().isNotEmpty) i.toString().trim(),
    ],
    minutes: (j['minutes'] as num?)?.round() ?? 0,
  );
}

/// Asks Groq for Egyptian home lunch ideas that aren't already in [existing].
Future<List<MealSuggestion>> suggestMeals({
  required String apiKey,
  required List<String> existing,
  String hint = '',
  int count = 6,
  List<String> pantry = const [],
  http.Client? client,
}) async {
  final copy = currentAppCopy();
  if (apiKey.isEmpty) {
    throw ApiException(
      copy.pick('محتاجة تحطي مفتاح Groq في الإعدادات الأول', 'محتاج تحط مفتاح Groq في الإعدادات الأول'),
      missingKey: true,
    );
  }

  final system = StringBuffer()
    ..writeln(copy.pick(
      'أنتِ شيف مصرية تساعدين أمًّا في تخطيط غداء البيت.',
      'أنت شيف مصري تساعد ولي أمر في تخطيط غداء البيت.',
    ))
    ..writeln(copy.aiMealWrite)
    ..writeln(copy.aiVoiceRule)
    ..writeln(copy.aiLanguageRule)
    ..writeln(copy.pick(
      'ردي دائمًا بـ JSON فقط، من دون أي كلام آخر، بالشكل:',
      'رد دائمًا بـ JSON فقط، من دون أي كلام آخر، بالشكل:',
    ))
    ..writeln(
      '{"meals":[{"name":"اسم الأكلة القصير","emoji":"إيموجي واحد","description":"جملة واحدة تشهّي",'
      '"ingredients":["مكون","مكون"],"minutes":45}]}',
    )
    ..writeln('المكونات هي الأساسيات التي تُشترى، كلمة أو كلمتان لكل مكوّن، من دون كميات.')
    ..writeln('minutes هو وقت التحضير بالدقائق.');

  final user = StringBuffer()
    ..writeln(copy.pick(
      'اقترحي $count أكلات غداء بيتي مصري أو شرقي، متنوعة ومناسبة للأطفال.',
      'اقترح $count أكلات غداء بيتي مصري أو شرقي، متنوعة ومناسبة للأطفال.',
    ));
  if (existing.isNotEmpty) {
    user.writeln(copy.pick(
      'لا تقترحي ما هو موجود عندي: ${existing.join('، ')}',
      'لا تقترح ما هو موجود عندي: ${existing.join('، ')}',
    ));
  }
  if (hint.trim().isNotEmpty) user.writeln('طلبي: ${hint.trim()}');
  if (pantry.isNotEmpty) {
    user.writeln('لدي في البيت الآن: ${pantry.join('، ')}.');
    user.writeln('أريد أكلات معظم مكوّناتها من هذه القائمة، ولا تحتاج أكثر من مكوّنين إضافيين.');
  }

  final decoded = await groqJson(apiKey: apiKey, system: system.toString(), user: user.toString(), client: client);
  try {
    final list = decoded is List ? decoded : (decoded as Map)['meals'] as List;
    final taken = existing.map((e) => e.trim()).toSet();
    return [
      for (final j in list.cast<Map>())
        if (MealSuggestion.fromJson(Map<String, dynamic>.from(j)) case final s
            when s.name.isNotEmpty && !taken.contains(s.name))
          s,
    ];
  } catch (_) {
    throw ApiException(copy.problemRetry);
  }
}

/// Asks Groq for short, ordered cooking steps for one meal.
Future<List<String>> recipeSteps({
  required String apiKey,
  required String name,
  List<String> ingredients = const [],
  http.Client? client,
}) async {
  final copy = currentAppCopy();
  if (apiKey.isEmpty) {
    throw ApiException(
      copy.pick('محتاجة تحطي مفتاح Groq في الإعدادات الأول', 'محتاج تحط مفتاح Groq في الإعدادات الأول'),
      missingKey: true,
    );
  }
  final system =
      '${copy.aiChef} '
      '${copy.aiVoiceRule} '
      'كل خطوة جملة أو جملتان فيها الكميات والوقت والنار إن لزم. '
      '${copy.pick("ردي", "رد")} بـ JSON فقط بالشكل: {"steps":["خطوة","خطوة"]}';
  final user = StringBuffer(
    copy.pick('اكتبي طريقة عمل $name لأسرة صغيرة.', 'اكتب طريقة عمل $name لأسرة صغيرة.'),
  );
  if (ingredients.isNotEmpty) user.write(' المكوّنات المتوفرة: ${ingredients.join('، ')}.');

  final decoded = await groqJson(apiKey: apiKey, system: system, user: user.toString(), client: client);
  try {
    final list = decoded is List ? decoded : (decoded as Map)['steps'] as List;
    final steps = [
      for (final step in list)
        if (step.toString().trim().isNotEmpty) step.toString().trim(),
    ];
    if (steps.isEmpty) throw const FormatException();
    return steps;
  } catch (_) {
    throw const ApiException('الرد مكانش مفهوم، جربي تاني');
  }
}
