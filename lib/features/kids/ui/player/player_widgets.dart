part of 'kids_player_screen.dart';

/// Snappier than the default page spring and turns a light flick into a
/// page change, closer to how the Shorts feed feels.
class _ShortsPhysics extends PageScrollPhysics {
  const _ShortsPhysics({super.parent});

  @override
  _ShortsPhysics applyTo(ScrollPhysics? ancestor) =>
      _ShortsPhysics(parent: buildParent(ancestor));

  @override
  SpringDescription get spring =>
      SpringDescription.withDampingRatio(mass: 0.5, stiffness: 220, ratio: 1);

  @override
  double get minFlingVelocity => 120;

  @override
  double get minFlingDistance => 12;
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

/// Title over a soft bottom shade, drawn on every page so it slides with the video.
class _ShortInfo extends ConsumerWidget {
  const _ShortInfo({required this.video});

  final KidVideo video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final kid = ref.watch(profilesProvider)[ProfileId.kid];
    final copy = ref.watch(appCopyProvider);
    final pet = ref.watch(petProvider);
    final feedTitle = copy.kidVideosFeed(kid?.name ?? '');
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.black54, Color(0xCC000000)],
              stops: [0.65, 0.86, 1],
            ),
          ),
        ),
        Positioned(
          right: 16,
          left: 84,
          bottom: bottom + 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Category badge + pet reward hint for useful videos
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: video.category.color.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${video.category.emoji} ${video.category.label(arabic: copy.isArabic)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (video.category.givesPetTreat)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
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
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (kid != null)
                    Container(
                      padding: const EdgeInsets.all(1.5),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: AvatarView(
                        profile: kid,
                        size: 30,
                        color: kid.accent,
                      ),
                    )
                  else
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: kidGradient),
                      ),
                      alignment: Alignment.center,
                      child: const EmojiIcon('👧', size: 22),
                    ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      feedTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        shadows: _shadow,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              EmojiText(
                video.title,
                maxLines: 2,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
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

/// Action column on the side, like the Shorts like/share rail.
class _SideRail extends StatelessWidget {
  const _SideRail({
    required this.video,
    required this.favorite,
    required this.favoritesOnly,
    required this.hasFavorites,
    required this.muted,
    required this.spinning,
    required this.onFavorite,
    required this.onFavoritesOnly,
    required this.onMute,
  });

  final KidVideo video;
  final bool favorite;
  final bool favoritesOnly;
  final bool hasFavorites;
  final bool muted;
  final bool spinning;
  final VoidCallback onFavorite;
  final VoidCallback onFavoritesOnly;
  final VoidCallback onMute;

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
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, a) =>
                ScaleTransition(scale: a, child: child),
            child: Icon(
              favorite ? AppIcons.heart : AppIcons.heartOutline,
              key: ValueKey(favorite),
              color: favorite ? kidColor : Colors.white,
              size: 32,
              shadows: _shadow,
            ),
          ),
        ),
        if (hasFavorites || favoritesOnly)
          _RailButton(
            label: favoritesOnly ? copy.allVideos : copy.favoritesOnly,
            onTap: onFavoritesOnly,
            active: favoritesOnly,
            child: EmojiIcon(favoritesOnly ? '🏠' : '💖', size: 28),
          ),
        _RailButton(
          label: muted ? copy.mutedShort : copy.soundOn,
          onTap: onMute,
          child: Icon(
            muted ? AppIcons.muted : AppIcons.sound,
            color: Colors.white,
            size: 30,
            shadows: _shadow,
          ),
        ),
        const SizedBox(height: 4),
        _SpinningDisc(video: video, spinning: spinning),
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
        padding: const EdgeInsets.only(bottom: 18),
        child: SizedBox(
          width: 60,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active
                      ? kidColor.withValues(alpha: 0.32)
                      : Colors.black.withValues(alpha: 0.36),
                  border: Border.all(
                    color: active
                        ? kidColor.withValues(alpha: 0.85)
                        : Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                alignment: Alignment.center,
                child: child,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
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

/// Small rotating thumbnail at the bottom of the rail.
class _SpinningDisc extends StatefulWidget {
  const _SpinningDisc({required this.video, required this.spinning});

  final KidVideo video;
  final bool spinning;

  @override
  State<_SpinningDisc> createState() => _SpinningDiscState();
}

class _SpinningDiscState extends State<_SpinningDisc>
    with SingleTickerProviderStateMixin {
  late final _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void initState() {
    super.initState();
    if (widget.spinning) _spin.repeat();
  }

  @override
  void didUpdateWidget(_SpinningDisc old) {
    super.didUpdateWidget(old);
    if (widget.spinning && !_spin.isAnimating) _spin.repeat();
    if (!widget.spinning && _spin.isAnimating) _spin.stop();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _spin,
      child: Container(
        width: 40,
        height: 40,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: Colors.white24,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: CachedImage(
            widget.video.thumbnailUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const ColoredBox(color: kidColor),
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
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Colors.black),
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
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
              _Backdrop(video: video),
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

/// Kid-friendly category filter bar shown below the player top bar.
class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.categories,
    required this.selected,
    required this.arabic,
    required this.allLabel,
    required this.onSelect,
  });

  final List<VideoCategory> categories;
  final VideoCategory? selected;
  final bool arabic;
  final String allLabel;
  final ValueChanged<VideoCategory?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _PlayerCatChip(
            label: '✨ $allLabel',
            selected: selected == null,
            color: kidColor,
            onTap: () => onSelect(null),
          ),
          for (final cat in categories) ...[
            const SizedBox(width: 6),
            _PlayerCatChip(
              label: '${cat.emoji} ${cat.label(arabic: arabic)}',
              selected: selected == cat,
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
