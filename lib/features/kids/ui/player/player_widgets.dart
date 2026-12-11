part of 'kids_player_screen.dart';

/// Snappier than the default page spring and turns a light flick into a
/// page change, closer to how the Shorts feed feels.
class _ShortsPhysics extends PageScrollPhysics {
  const _ShortsPhysics({super.parent});

  @override
  _ShortsPhysics applyTo(ScrollPhysics? ancestor) =>
      _ShortsPhysics(parent: buildParent(ancestor));

  @override
  SpringDescription get spring => SpringDescription.withDampingRatio(
    mass: 0.45,
    stiffness: 260,
    ratio: 1.05,
  );

  @override
  double get minFlingVelocity => 100;

  @override
  double get minFlingDistance => 10;
}

/// Shared by the player and the swipe cards so both line up exactly.
Size _videoSize(Size area, bool isShort) {
  final ratio = isShort ? 9 / 16 : 16 / 9;
  var width = area.width;
  var height = width / ratio;
  if (isShort ? height < area.height : height > area.height) {
    height = area.height;
    width = height * ratio;
  }
  return Size(width, height);
}

String _formatTime(double seconds) {
  final s = seconds.isFinite ? seconds.floor() : 0;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

const _shadow = [Shadow(color: Colors.black54, blurRadius: 8)];

/// Clean, minimal title + category badges over a soft bottom shade.
class _ShortInfo extends ConsumerWidget {
  const _ShortInfo({required this.video});

  final KidVideo video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final copy = ref.watch(appCopyProvider);
    final pet = ref.watch(petProvider);
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.black38, Color(0xBF000000)],
              stops: [0.72, 0.88, 1],
            ),
          ),
        ),
        Positioned(
          right: 16,
          left: 82,
          bottom: bottom + 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: video.category.color.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${video.category.emoji} ${video.category.label(arabic: copy.isArabic)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (!video.isYoutube)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: video.isTiktok
                            ? const Color(0xFF111827).withValues(alpha: 0.78)
                            : const Color(0xFF0D9488).withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: video.isTiktok
                              ? const Color(0xFF25F4EE).withValues(alpha: 0.65)
                              : Colors.white.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        '${video.source.emoji} ${video.source.label(arabic: copy.isArabic)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  if (video.category.givesPetTreat)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: const Color(0xFFFFD54F).withValues(alpha: 0.7),
                        ),
                      ),
                      child: Text(
                        '+1 ${pet.species.treatEmoji()}',
                        style: const TextStyle(
                          color: Color(0xFFFFE59E),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 7),
              EmojiText(
                video.title,
                maxLines: 2,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  height: 1.32,
                  shadows: _shadow,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Clean, compact action column on the side (no spinning disc clutter).
class _SideRail extends StatelessWidget {
  const _SideRail({
    required this.favorite,
    required this.muted,
    required this.repeating,
    required this.showRepeat,
    required this.showQueue,
    required this.queueCount,
    required this.showLandscape,
    required this.landscape,
    required this.onFavorite,
    required this.onMute,
    required this.onRepeat,
    required this.onQueue,
    required this.onToggleLandscape,
  });

  final bool favorite;
  final bool muted;
  final bool repeating;
  final bool showRepeat;
  final bool showQueue;
  final int queueCount;
  final bool showLandscape;
  final bool landscape;
  final VoidCallback onFavorite;
  final VoidCallback onMute;
  final VoidCallback onRepeat;
  final VoidCallback onQueue;
  final VoidCallback onToggleLandscape;

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RailButton(
          label: copy.likeVideo,
          onTap: onFavorite,
          active: favorite,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (child, a) =>
                ScaleTransition(scale: a, child: child),
            child: Icon(
              favorite ? AppIcons.heart : AppIcons.heartOutline,
              key: ValueKey(favorite),
              color: favorite ? kidColor : Colors.white,
              size: 26,
              shadows: _shadow,
            ),
          ),
        ),
        if (showQueue && !landscape)
          _RailButton(
            label: copy.t('القائمة ($queueCount)', 'List ($queueCount)'),
            onTap: onQueue,
            child: const Icon(
              Icons.queue_music_rounded,
              color: Colors.white,
              size: 24,
              shadows: _shadow,
            ),
          ),
        if (showLandscape)
          _RailButton(
            label: copy.t(
              landscape ? 'طولي' : 'بالعرض',
              landscape ? 'Portrait' : 'Full',
            ),
            onTap: onToggleLandscape,
            active: landscape,
            child: Icon(
              landscape
                  ? Icons.fullscreen_exit_rounded
                  : Icons.fullscreen_rounded,
              color: Colors.white,
              size: 26,
              shadows: _shadow,
            ),
          ),
        if (showRepeat)
          _RailButton(
            label: copy.t(
              repeating ? 'تكرار شغال' : 'تكرار',
              repeating ? 'Loop On' : 'Loop',
            ),
            onTap: onRepeat,
            active: repeating,
            child: Icon(
              AppIcons.repeat,
              color: repeating ? const Color(0xFFFFD54F) : Colors.white,
              size: 24,
              shadows: _shadow,
            ),
          ),
        _RailButton(
          label: muted ? copy.mutedShort : copy.soundOn,
          onTap: onMute,
          child: Icon(
            muted ? AppIcons.muted : AppIcons.sound,
            color: Colors.white,
            size: 24,
            shadows: _shadow,
          ),
        ),
      ],
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({
    required this.label,
    required this.onTap,
    required this.child,
    this.active = false,
  });

  final String label;
  final VoidCallback onTap;
  final Widget child;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SizedBox(
          width: 58,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active
                      ? kidColor.withValues(alpha: 0.42)
                      : Colors.black.withValues(alpha: 0.44),
                  border: Border.all(
                    color: active
                        ? kidColor.withValues(alpha: 0.92)
                        : Colors.white.withValues(alpha: 0.24),
                  ),
                ),
                alignment: Alignment.center,
                child: child,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  shadows: _shadow,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Thin line along the bottom edge; grows into a draggable scrubber when the
/// parent buttons are unlocked and the video is paused.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    required this.position,
    required this.duration,
    required this.expanded,
    required this.interactive,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
  });

  final double position;
  final double duration;
  final bool expanded;
  final bool interactive;
  final ValueChanged<double> onDragStart;
  final ValueChanged<double> onDragUpdate;
  final VoidCallback onDragEnd;

  @override
  Widget build(BuildContext context) {
    final progress = duration > 0
        ? (position / duration).clamp(0, 1).toDouble()
        : 0.0;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, c) {
          double fraction(Offset local) =>
              (local.dx / c.maxWidth).clamp(0, 1).toDouble();
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IgnorePointer(
                child: AnimatedOpacity(
                  opacity: expanded ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '${_formatTime(position)} / ${_formatTime(duration)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        shadows: _shadow,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
              IgnorePointer(
                ignoring: !interactive,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (d) =>
                      onDragStart(fraction(d.localPosition)),
                  onHorizontalDragUpdate: (d) =>
                      onDragUpdate(fraction(d.localPosition)),
                  onHorizontalDragEnd: (_) => onDragEnd(),
                  onTapUp: (d) {
                    onDragStart(fraction(d.localPosition));
                    onDragEnd();
                  },
                  child: SizedBox(
                    height: 22,
                    child: Stack(
                      alignment: Alignment.bottomLeft,
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: expanded ? 5 : 2.5,
                          color: Colors.white30,
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: expanded ? 5 : 2.5,
                          width: c.maxWidth * progress,
                          color: kidColor,
                        ),
                        if (expanded)
                          Positioned(
                            left: c.maxWidth * progress - 8,
                            bottom: -5.5,
                            child: Container(
                              width: 16,
                              height: 16,
                              decoration: const BoxDecoration(
                                color: kidColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Small see-through play mark while paused, like Shorts; never a big button.
class _PausedIcon extends StatelessWidget {
  const _PausedIcon();

  @override
  Widget build(BuildContext context) {
    return Icon(
      AppIcons.play,
      size: 64,
      color: Colors.white.withValues(alpha: 0.75),
      shadows: _shadow,
    );
  }
}

/// Thin running line in place of the progress bar while a video starts.
class _LoadingLine extends StatelessWidget {
  const _LoadingLine();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 19.5),
      child: LinearProgressIndicator(
        minHeight: 2.5,
        color: Colors.white70,
        backgroundColor: Colors.white12,
      ),
    );
  }
}

/// Big heart that pops where the screen was double tapped.
class _HeartBurst extends StatelessWidget {
  const _HeartBurst({super.key});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      builder: (context, t, child) {
        final scale = t < 0.35
            ? Curves.easeOutBack.transform(t / 0.35) * 1.15
            : 1.15 - (t - 0.35) * 0.25;
        return Opacity(
          opacity: t < 0.7 ? 1 : (1 - (t - 0.7) / 0.3).clamp(0, 1),
          child: Transform.translate(
            offset: Offset(0, t > 0.5 ? -40 * (t - 0.5) : 0),
            child: Transform.scale(scale: scale, child: child),
          ),
        );
      },
      child: const SizedBox(
        width: 130,
        height: 130,
        child: EmojiIcon('💖', size: 130),
      ),
    );
  }
}

class _TimeWarning extends StatelessWidget {
  const _TimeWarning();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: kidGradient),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: kidColor.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          const EmojiIcon('⏳', size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Builder(
              builder: (context) {
                final copy = currentAppCopy();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      copy.oneMinuteLeft,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      copy.lastVideoToday,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-screen pause that asks the kid to look away for a few seconds.
class _EyeRest extends StatelessWidget {
  const _EyeRest({
    required this.secondsLeft,
    required this.total,
    required this.onResume,
  });

  final int secondsLeft;
  final int total;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    final done = secondsLeft == 0;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7FD8BE), Color(0xFF4FACFE)],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const Spacer(),
              AnimatedScale(
                scale: secondsLeft.isEven ? 1 : 1.12,
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeInOut,
                child: EmojiIcon(done ? '🤩' : '👀', size: 110),
              ),
              const SizedBox(height: 24),
              Text(
                done ? copy.eyeBreakGreatJob : copy.eyeBreak,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                done ? copy.eyeBreakRested : copy.eyeBreakLookAway,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 17),
              ),
              const SizedBox(height: 36),
              SizedBox(
                width: 120,
                height: 120,
                child: done
                    ? const Center(child: EmojiIcon('🌳', size: 72))
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          TweenAnimationBuilder<double>(
                            tween: Tween(end: secondsLeft / total),
                            duration: const Duration(seconds: 1),
                            builder: (_, v, _) => CircularProgressIndicator(
                              value: v,
                              strokeWidth: 8,
                              color: Colors.white,
                              backgroundColor: Colors.white24,
                              strokeCap: StrokeCap.round,
                            ),
                          ),
                          Center(
                            child: Text(
                              '$secondsLeft',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 40,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              const Spacer(),
              AnimatedOpacity(
                opacity: done ? 1 : 0,
                duration: const Duration(milliseconds: 300),
                child: IgnorePointer(
                  ignoring: !done,
                  child: GlowButton(
                    label: copy.letsContinue,
                    icon: AppIcons.play,
                    colors: kidGradient,
                    onTap: onResume,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Blurred, darkened thumbnail that fills the screen behind the video.
class _Backdrop extends StatelessWidget {
  const _Backdrop({super.key, required this.video});

  final KidVideo video;

  @override
  Widget build(BuildContext context) {
    if (video.thumbnailUrl.isEmpty) {
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              video.category.color.withValues(alpha: 0.42),
              const Color(0xFF0E1118),
            ],
          ),
        ),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Colors.black),
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: CachedImage(
            video.thumbnailUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox(),
          ),
        ),
        const ColoredBox(color: Color(0x73000000)),
      ],
    );
  }
}

/// Still frame laid out exactly like the playing video, used for the
/// neighbouring pages while swiping and as a cover while a video loads.
class _VideoCard extends StatelessWidget {
  const _VideoCard({required this.video, this.loading = false});

  final KidVideo video;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final size = _videoSize(c.biggest, video.isShort);
        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (!video.isShort) _Backdrop(video: video) else const ColoredBox(color: Colors.black),
              if (video.isYoutube)
                Center(
                  child: OverflowBox(
                    maxWidth: size.width,
                    maxHeight: size.height,
                    child: YoutubeFrame(
                      youtubeId: video.youtubeId,
                      isShort: video.isShort,
                      width: size.width,
                      height: size.height,
                    ),
                  ),
                )
              else if (video.thumbnailUrl.isNotEmpty)
                Center(
                  child: OverflowBox(
                    maxWidth: size.width,
                    maxHeight: size.height,
                    child: CachedImage(
                      video.thumbnailUrl,
                      width: size.width,
                      height: size.height,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox(),
                    ),
                  ),
                )
              else
                Center(
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      video.source.emoji,
                      style: const TextStyle(fontSize: 40),
                    ),
                  ),
                ),
              if (loading)
                Center(
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.48),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                    padding: const EdgeInsets.all(15),
                    child: const CircularProgressIndicator(
                      strokeWidth: 2.8,
                      color: Colors.white,
                    ),
                  ),
                ),
              if (!loading) _ShortInfo(video: video),
            ],
          ),
        );
      },
    );
  }
}

class _TopIcon extends StatelessWidget {
  const _TopIcon({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(icon, color: Colors.white, size: 26, shadows: _shadow),
      ),
    );
  }
}

/// Shown on tap in clear mode; brings the buttons back.
class _GhostButton extends StatelessWidget {
  const _GhostButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: minTapSize,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(minTapSize / 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(AppIcons.eye, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              currentAppCopy().showButtons,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Unlocks the touch lock only after a 1.2 second press, so small hands can't.
class _HoldToUnlock extends StatefulWidget {
  const _HoldToUnlock({required this.onUnlocked, required this.onHolding});

  final VoidCallback onUnlocked;
  final VoidCallback onHolding;

  @override
  State<_HoldToUnlock> createState() => _HoldToUnlockState();
}

class _HoldToUnlockState extends State<_HoldToUnlock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1200),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _hold.value = 0;
          widget.onUnlocked();
        }
      });

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        widget.onHolding();
        HapticFeedback.selectionClick();
        _hold.forward();
      },
      onTapUp: (_) => _hold.reverse(),
      onTapCancel: _hold.reverse,
      child: Container(
        height: 48,
        padding: const EdgeInsetsDirectional.fromSTEB(6, 6, 16, 6),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 36,
              height: 36,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedBuilder(
                    animation: _hold,
                    builder: (_, _) => CircularProgressIndicator(
                      value: _hold.value,
                      strokeWidth: 3,
                      color: Colors.white,
                      backgroundColor: Colors.white24,
                    ),
                  ),
                  const Icon(AppIcons.lock, color: Colors.white, size: 18),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              currentAppCopy().holdToUnlockScreen,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, this.emoji});

  final String text;
  final String? emoji;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (emoji != null) ...[
            EmojiIcon(emoji!, size: 15),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SeekBubble extends StatelessWidget {
  const _SeekBubble({required this.seconds});

  final int seconds;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 90,
      height: 90,
      decoration: const BoxDecoration(
        color: Colors.black45,
        shape: BoxShape.circle,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            seconds < 0 ? AppIcons.back10 : AppIcons.forward10,
            color: Colors.white,
            size: 32,
          ),
          const SizedBox(height: 4),
          Text(
            seconds < 0 ? '-10 ث' : '+10 ث',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Skip back / forward 10 seconds on either side of the play mark.
class _SeekSkipButtons extends StatelessWidget {
  const _SeekSkipButtons({required this.onBack, required this.onForward});

  final VoidCallback onBack;
  final VoidCallback onForward;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _SeekSkipButton(icon: AppIcons.back10, label: '-10', onTap: onBack),
        const SizedBox(width: 72),
        _SeekSkipButton(
          icon: AppIcons.forward10,
          label: '+10',
          onTap: onForward,
        ),
      ],
    );
  }
}

class _SeekSkipButton extends StatelessWidget {
  const _SeekSkipButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 28),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Calm visual time-left indicator with a smooth battery/bar that shifts from
/// green -> warm amber (<= 5 min) -> soft coral (<= 2 min).
class _TimeBatteryPill extends StatelessWidget {
  const _TimeBatteryPill({
    required this.secondsLeft,
    required this.totalSeconds,
    required this.label,
  });

  final int secondsLeft;
  final int totalSeconds;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ratio = totalSeconds <= 0
        ? 0.0
        : (secondsLeft / totalSeconds).clamp(0.0, 1.0);
    final low = secondsLeft <= 2 * 60;
    final soon = secondsLeft <= 5 * 60;
    final barColor = low
        ? const Color(0xFFFF6B6B)
        : soon
        ? const Color(0xFFFFB703)
        : const Color(0xFF4ADE80);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: soon
              ? barColor.withValues(alpha: 0.75)
              : Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(soon ? '🌙' : '⏳', style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 6),
          SizedBox(
            width: 34,
            height: 7,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: ColoredBox(
                color: Colors.white.withValues(alpha: 0.22),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 450),
                    widthFactor: ratio,
                    child: ColoredBox(color: barColor),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: soon ? barColor : Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kid-friendly category + favorites filter bar shown when controls are visible.
class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.categories,
    required this.selected,
    required this.favoritesOnly,
    required this.hasFavorites,
    required this.arabic,
    required this.allLabel,
    required this.favoritesLabel,
    required this.onSelect,
    required this.onFavoritesOnly,
  });

  final List<VideoCategory> categories;
  final VideoCategory? selected;
  final bool favoritesOnly;
  final bool hasFavorites;
  final bool arabic;
  final String allLabel;
  final String favoritesLabel;
  final ValueChanged<VideoCategory?> onSelect;
  final VoidCallback onFavoritesOnly;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _PlayerCatChip(
            label: '✨ $allLabel',
            selected: selected == null && !favoritesOnly,
            color: kidColor,
            onTap: () => onSelect(null),
          ),
          if (hasFavorites || favoritesOnly) ...[
            const SizedBox(width: 6),
            _PlayerCatChip(
              label: '💖 $favoritesLabel',
              selected: favoritesOnly,
              color: const Color(0xFFFF4D8D),
              onTap: onFavoritesOnly,
            ),
          ],
          for (final cat in categories) ...[
            const SizedBox(width: 6),
            _PlayerCatChip(
              label: '${cat.emoji} ${cat.label(arabic: arabic)}',
              selected: selected == cat && !favoritesOnly,
              color: cat.color,
              onTap: () => onSelect(cat),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlayerCatChip extends StatelessWidget {
  const _PlayerCatChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.92)
              : Colors.black.withValues(alpha: 0.42),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected
                ? Colors.white.withValues(alpha: 0.7)
                : Colors.white.withValues(alpha: 0.2),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

/// Gentle swipe-up cue shown briefly on the first video when there is a queue.
class _SwipeUpHint extends StatelessWidget {
  const _SwipeUpHint({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.keyboard_arrow_up_rounded,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Frosted dark 2-column visual grid drawer letting kids or parents jump
/// directly to any video in the current queue without long scrolling.
class _QueueSheet extends StatefulWidget {
  const _QueueSheet({
    required this.queue,
    required this.currentIndex,
    required this.arabic,
    required this.onSelect,
  });

  final List<KidVideo> queue;
  final int currentIndex;
  final bool arabic;
  final ValueChanged<int> onSelect;

  @override
  State<_QueueSheet> createState() => _QueueSheetState();
}

class _QueueSheetState extends State<_QueueSheet> {
  VideoCategory? _cat;

  @override
  Widget build(BuildContext context) {
    final activeIdx = widget.currentIndex % widget.queue.length;
    final presentCats = <VideoCategory>[
      for (final c in VideoCategory.values)
        if (widget.queue.any((v) => v.category == c)) c,
    ];
    final items = <(int, KidVideo)>[
      for (var i = 0; i < widget.queue.length; i++)
        if (_cat == null || widget.queue[i].category == _cat)
          (i, widget.queue[i]),
    ];

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.74,
          ),
          decoration: BoxDecoration(
            color: const Color(0xEB141720),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                child: Row(
                  children: [
                    const Text('🎬', style: TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.arabic
                            ? 'قائمة الفيديوهات (${items.length})'
                            : 'Up Next (${items.length})',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              if (presentCats.length >= 2)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                  child: SizedBox(
                    height: 32,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _PlayerCatChip(
                          label: widget.arabic ? '✨ الكل' : '✨ All',
                          selected: _cat == null,
                          color: kidColor,
                          onTap: () => setState(() => _cat = null),
                        ),
                        for (final c in presentCats) ...[
                          const SizedBox(width: 6),
                          _PlayerCatChip(
                            label: '${c.emoji} ${c.label(arabic: widget.arabic)}',
                            selected: _cat == c,
                            color: c.color,
                            onTap: () => setState(() => _cat = c),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              Flexible(
                child: GridView.builder(
                  padding: EdgeInsets.fromLTRB(
                    14,
                    2,
                    14,
                    MediaQuery.paddingOf(context).bottom + 18,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.18,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, idx) {
                    final (origIdx, v) = items[idx];
                    final isCurrent = origIdx == activeIdx;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.pop(context);
                        widget.onSelect(origIdx);
                      },
                      child: Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? kidColor.withValues(alpha: 0.28)
                              : Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isCurrent
                                ? kidColor
                                : Colors.white.withValues(alpha: 0.1),
                            width: isCurrent ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (v.thumbnailUrl.isNotEmpty)
                                    CachedImage(
                                      v.thumbnailUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => ColoredBox(
                                        color: v.category.color
                                            .withValues(alpha: 0.5),
                                        child: Center(
                                          child: Text(
                                            v.source.emoji,
                                            style: const TextStyle(fontSize: 24),
                                          ),
                                        ),
                                      ),
                                    )
                                  else
                                    ColoredBox(
                                      color: v.category.color
                                          .withValues(alpha: 0.55),
                                      child: Center(
                                        child: Text(
                                          v.source.emoji,
                                          style: const TextStyle(fontSize: 24),
                                        ),
                                      ),
                                    ),
                                  Positioned(
                                    top: 6,
                                    left: 6,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(
                                          alpha: 0.65,
                                        ),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        v.isYoutube
                                            ? v.category.emoji
                                            : '${v.source.emoji} ${v.category.emoji}',
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    ),
                                  ),
                                  if (isCurrent)
                                    Positioned(
                                      top: 6,
                                      right: 6,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: kidColor,
                                          borderRadius:
                                              BorderRadius.circular(99),
                                        ),
                                        child: Text(
                                          widget.arabic ? 'شغال' : 'Now',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(8, 6, 8, 7),
                              child: Text(
                                v.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: isCurrent
                                      ? FontWeight.w900
                                      : FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
