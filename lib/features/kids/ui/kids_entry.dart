import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/ios_dialogs.dart';
import '../../downloads/logic/downloads_provider.dart';
import '../../settings/logic/app_language_provider.dart';
import '../games/ui/soft_game_route.dart';
import '../logic/kids_providers.dart';
import '../logic/stars_provider.dart';
import 'kids_pick_screen.dart';
import 'parent_panel_screen.dart';
import 'pin_dialog.dart';
import 'player/kids_player_screen.dart';
import 'time_up_screen.dart';

Future<void> openKidsCorner(BuildContext context, WidgetRef ref) async {
  final settings = ref.read(kidSettingsProvider);
  final videos = ref.read(kidVideosProvider);
  final copy = ref.read(appCopyProvider);

  if (!settings.hasPin || (videos.isEmpty && !settings.gamesEnabled)) {
    final setup = await showIosConfirm(
      context,
      title: copy.t('الركن لسه مش جاهز', 'Kids corner isn’t ready yet'),
      message: copy.g(
        'ماما لازم تعمل رقم سري، وتضيف فيديوهات أو تظهر الألعاب.',
        'ولي الأمر لازم يعمل رقم سري، ويضيف فيديوهات أو يظهر الألعاب.',
        'A parent needs a PIN, plus videos or show games.',
      ),
      cancel: copy.t('بعدين', 'Later'),
      confirm: copy.g('جهّزي دلوقتي', 'جهّز دلوقتي', 'Set up now'),
    );
    if (setup &&
        context.mounted &&
        await requestParentPin(context, ref) &&
        context.mounted) {
      await Navigator.push(
        context,
        CupertinoPageRoute(builder: (_) => const ParentPanelScreen()),
      );
    }
    return;
  }

  final watched = ref.read(watchUsageProvider.notifier).todaySeconds;
  final timeUp = isTimeUp(
    settings,
    watched,
    bonusMinutes: ref.read(starsProvider).bonusMinutes,
  );
  if (!context.mounted) return;
  if (timeUp) {
    await Navigator.push(context, timeUpRoute());
    return;
  }

  if (settings.gamesEnabled) {
    await Navigator.push(
      context,
      softGameRoute(builder: (_) => const KidsPickScreen()),
    );
    return;
  }

  final downloads = ref.read(downloadsProvider);
  final approved = {for (final v in videos) v.youtubeId};
  final canGoOffline = downloads.values.any(
    (i) => i.isDone && approved.contains(i.youtubeId),
  );
  final offline = canGoOffline && !await hasInternet();
  if (!context.mounted) return;
  if (offline) {
    await Navigator.push(context, offlinePlayerRoute());
    return;
  }
  await Navigator.push(
    context,
    softGameRoute(builder: (_) => const KidsPlayerScreen()),
  );
}
