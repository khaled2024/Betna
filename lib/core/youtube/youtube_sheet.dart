import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../ui/app_popups.dart';

/// Plays a YouTube video in a dark bottom sheet.
Future<void> showYoutubeSheet(BuildContext context, {required String youtubeId, String title = ''}) {
  HapticFeedback.mediumImpact();
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.black,
    builder: (_) => _YoutubeSheet(youtubeId: youtubeId, title: title),
  );
}

class _YoutubeSheet extends StatefulWidget {
  const _YoutubeSheet({required this.youtubeId, required this.title});

  final String youtubeId;
  final String title;

  @override
  State<_YoutubeSheet> createState() => _YoutubeSheetState();
}

class _YoutubeSheetState extends State<_YoutubeSheet> {
  late final _player = YoutubePlayerController.fromVideoId(
    videoId: widget.youtubeId,
    autoPlay: true,
    params: const YoutubePlayerParams(showFullscreenButton: true, strictRelatedVideos: true),
  );

  @override
  void dispose() {
    _player.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          YoutubePlayer(controller: _player, aspectRatio: 16 / 9),
          if (widget.title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                widget.title,
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
