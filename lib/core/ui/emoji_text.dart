import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'motion.dart';

final _emojiPattern = RegExp(
  r'[\u{1F000}-\u{1FAFF}\u{2300}-\u{23FF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}]\uFE0F?'
  r'(?:\u200D[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}]\uFE0F?)*',
  unicode: true,
);

/// Text from outside the app (like YouTube titles) with its emoji drawn from the
/// bundled Twemoji SVGs. Emoji without a bundled image are dropped instead of
/// showing as empty boxes.
class EmojiText extends StatelessWidget {
  const EmojiText(this.text, {super.key, required this.style, this.maxLines, this.textAlign});

  final String text;
  final TextStyle style;
  final int? maxLines;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final size = (style.fontSize ?? 14) * 1.1;
    final spans = <InlineSpan>[];
    var last = 0;
    for (final m in _emojiPattern.allMatches(text)) {
      if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
      final emoji = m[0]!;
      final resolved = EmojiIcon.resolveAssetIfKnown(emoji);
      if (resolved != '') {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: SvgPicture.asset(
              resolved ?? EmojiIcon.assetFor(emoji),
              width: size,
              height: size,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        );
      }
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));

    return Text.rich(
      TextSpan(style: style, children: spans),
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      textAlign: textAlign,
    );
  }
}
