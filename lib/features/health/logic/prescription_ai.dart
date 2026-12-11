import 'package:http/http.dart' as http;

import '../../../core/api/api_keys.dart';
import '../../../core/api/groq.dart';
import '../../../core/utils/dates.dart';
import '../../settings/logic/app_copy.dart';
import '../data/health_models.dart';

/// Reads a prescription or medicine box photo and returns draft medicines.
Future<List<Medicine>> readPrescription({
  required String apiKey,
  required String jpegBase64,
  http.Client? client,
}) async {
  if (apiKey.isEmpty) throw missingGroqKey;
  final copy = currentAppCopy();

  final system =
      '${copy.pick("أنتِ تساعدين أمًّا مصرية في قراءة روشتة أو علبة دواء.", "أنت تساعد ولي أمر مصري في قراءة روشتة أو علبة دواء.")} '
      '${copy.aiVoiceRule} '
      '${copy.aiLanguageRule} '
      '${copy.pick("استخرجي الأدوية الظاهرة فقط، ولا تختلقي شيئًا غير مكتوب.", "استخرج الأدوية الظاهرة فقط، ولا تختلق شيئًا غير مكتوب.")} '
      '${copy.pick("إن لم تكن الصورة روشتة أو علبة دواء، أرجعي medicines فارغة.", "إن لم تكن الصورة روشتة أو علبة دواء، أرجع medicines فارغة.")} '
      'الأوقات بصيغة 24 ساعة HH:mm. إن كُتب صباح ومساء ${copy.pick("استخدمي", "استخدم")} 08:00 و 20:00. '
      'إن كُتب 3 مرات في اليوم ${copy.pick("استخدمي", "استخدم")} 08:00 و 14:00 و 20:00. '
      'days = عدد أيام العلاج، و 0 إن كان مستمرًا أو غير واضح. '
      '${copy.aiWriteNotes} '
      '${copy.pick("ردي", "رد")} بـ JSON فقط: '
      '{"medicines":[{"name":"اسم الدوا","dose":"الجرعة","times":["08:00"],"days":5}],"note":"ملاحظة قصيرة إن لزم"}';

  final decoded = await groqJson(
    apiKey: apiKey,
    system: system,
    user: groqImageContent(
      copy.pick(
        'اقري هذه الروشتة أو علبة الدواء، واستخرجي الأدوية والجرعات والمواعيد.',
        'اقرا هذه الروشتة أو علبة الدواء، واستخرج الأدوية والجرعات والمواعيد.',
      ),
      [jpegBase64],
    ),
    models: groqVisionModels,
    temperature: 0.2,
    client: client,
  );

  try {
    final map = Map<String, dynamic>.from(decoded as Map);
    final list = map['medicines'] as List? ?? const [];
    final now = DateTime.now().microsecondsSinceEpoch;
    final medicines = <Medicine>[];
    for (var i = 0; i < list.length; i++) {
      final j = Map<String, dynamic>.from(list[i] as Map);
      final name = (j['name'] as String? ?? '').trim();
      if (name.isEmpty) continue;
      final times = [
        for (final t in j['times'] as List? ?? const ['08:00', '20:00'])
          if (_validTime(t.toString().trim())) t.toString().trim(),
      ];
      medicines.add(
        Medicine(
          id: '${now + i}',
          name: name,
          dose: (j['dose'] as String? ?? '').trim(),
          times: times.isEmpty ? const ['08:00', '20:00'] : (times.toList()..sort()),
          start: dateOnly(DateTime.now()),
          days: (j['days'] as num?)?.round() ?? 5,
        ),
      );
    }
    if (medicines.isEmpty) throw const ApiException('مقدرتش ألاقي أدوية واضحة في الصورة');
    return medicines;
  } on ApiException {
    rethrow;
  } catch (_) {
    throw const ApiException('مقدرتش أقرا الروشتة، جربي صورة أوضح');
  }
}

bool _validTime(String t) {
  final parts = t.split(':');
  if (parts.length != 2) return false;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  return h != null && m != null && h >= 0 && h < 24 && m >= 0 && m < 60;
}
