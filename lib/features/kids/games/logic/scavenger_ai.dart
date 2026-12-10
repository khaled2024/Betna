import 'package:http/http.dart' as http;

import '../../../../core/api/api_keys.dart';
import '../../../../core/api/groq.dart';
import '../../../settings/logic/app_copy.dart';
import '../data/scavenger_game.dart';

class ScavengerCheckResult {
  const ScavengerCheckResult({
    required this.matched,
    required this.spotted,
    required this.cheer,
  });

  final bool matched;
  final String spotted;
  final String cheer;
}

/// Uses Groq Vision to check whether a young child's photo matches [mission].
/// Always replies with warm, encouraging, child-friendly feedback.
Future<ScavengerCheckResult> checkScavengerPhoto({
  required String apiKey,
  required ScavengerMission mission,
  required String kidName,
  required String jpegBase64,
  http.Client? client,
}) async {
  if (apiKey.trim().isEmpty) throw missingGroqKey;
  final copy = currentAppCopy();
  final ar = copy.isArabic;

  final system = ar
      ? 'أنت صديق لطيف ومرح تلعب لعبة استكشاف بالكاميرا مع طفل صغير اسمه $kidName (عمره ٣ إلى ٦ سنين). '
          'شوف الصورة واحكم بلطف وكرم هل فيها الشيء المطلوب في المهمة ولا لأ. '
          'لو الصورة قريبة جداً أو فيها جزء واضح من المطلوب اعتبرها صح (matched: true) عشان تفرح الطفل! '
          'اكتب رد قصير جداً ودافئ بالعامية المصرية البسيطة للطفل. '
          'رد بـ JSON فقط بالشكل: '
          '{"matched": true, "spotted": "اسم الحاجة اللي شفتها", "cheer": "جملة تشجيعية لطيفة للطفل"}'
      : 'You are a warm, playful buddy playing a real-world camera scavenger hunt with a young child named $kidName (ages 3-6). '
          'Look at the photo and generously decide if it matches the mission. '
          'If it reasonably matches, mark matched: true to celebrate! '
          'Keep your message very short, joyful, and encouraging. '
          'Reply with JSON only: '
          '{"matched": true, "spotted": "what you see", "cheer": "short warm cheer or gentle hint"}';

  final prompt =
      'Mission for $kidName: ${ar ? mission.promptAr : mission.promptEn}\n'
      'Criteria: ${mission.aiCriteria}\n'
      'Does this photo match the mission?';

  final decoded = await groqJson(
    apiKey: apiKey,
    system: system,
    user: groqImageContent(prompt, [jpegBase64]),
    models: groqVisionModels,
    temperature: 0.3,
    client: client,
  );

  try {
    final map = Map<String, dynamic>.from(decoded as Map);
    final matched = map['matched'] == true;
    final spotted = (map['spotted'] as String? ?? '').trim();
    final cheer = (map['cheer'] as String? ?? '').trim();
    return ScavengerCheckResult(
      matched: matched,
      spotted: spotted,
      cheer: cheer.isNotEmpty
          ? cheer
          : (matched
              ? (ar ? 'برافو يا $kidName! شطور أوي 🎉' : 'Yay $kidName! Great find! 🎉')
              : (ar
                  ? 'قربت أوي يا $kidName! جرب تدور تاني 💪'
                  : 'So close, $kidName! Try looking around again 💪')),
    );
  } catch (_) {
    throw ApiException(copy.problemRetry);
  }
}
