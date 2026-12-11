part of 'kids_player_screen.dart';

/// Opens the saved videos full screen, starting at [startId] when given.
Route<void> offlinePlayerRoute({String? startId, bool lockExit = false}) =>
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (_, _, _) =>
          OfflinePlayerScreen(startId: startId, lockExit: lockExit),
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    );

/// Shorts-style feed of downloaded videos played from disk, so it works with
/// no internet. Real frames are drawn inside each page, so swipes show the
/// next video moving in rather than a picture.
class OfflinePlayerScreen extends ConsumerStatefulWidget {
  const OfflinePlayerScreen({super.key, this.startId, this.lockExit = false});

  final String? startId;

  /// Asks for the parent PIN before leaving, when this screen is the corner.
  final bool lockExit;

  @override
  ConsumerState<OfflinePlayerScreen> createState() =>
      _OfflinePlayerScreenState();
}

class _OfflinePlayerScreenState extends ConsumerState<OfflinePlayerScreen>
    with WidgetsBindingObserver {
  static const _nightVolume = 0.35;

  late final List<KidVideo> _videos;
  late final PageController _pages;
  late final WatchUsageNotifier _usage;
  late final KidStatsNotifier _stats;

  /// Only the current video and its two neighbours stay open.
  final _controllers = <String, VideoPlayerController>{};
  final _broken = <String>{};
  Directory? _dir;
  Timer? _ticker;
  int _page = 0;
  int _ticks = 0;
  int _advancedFrom = -1;
  bool _wantPlaying = true;
  bool _leaving = false;
  bool _muted = false;
  bool _night = false;
  double? _dragging;
  int? _seekFlash;
  Offset _doubleTapAt = Offset.zero;

  KidVideo get _current => _videos[_page];

  VideoPlayerController? get _controller =>
      _videos.isEmpty ? null : _controllers[_current.youtubeId];

  double get _volume => _muted ? 0 : (_night ? _nightVolume : 1);

  @override
  void initState() {
    super.initState();
    _usage = ref.read(watchUsageProvider.notifier);
    _stats = ref.read(kidStatsProvider.notifier);
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    WakelockPlus.enable();

    final settings = ref.read(kidSettingsProvider);
    final downloads = ref.read(downloadsProvider);
    _videos = [
      for (final v in ref.read(kidVideosProvider))
        if ((downloads[v.youtubeId]?.isDone ?? false) ||
            (v.isLocal &&
                v.localPath != null &&
                File(v.localPath!).existsSync()))
          v,
    ];
    if (settings.shuffle && widget.startId == null) _videos.shuffle();
    final start = _videos.indexWhere((v) => v.youtubeId == widget.startId);
    _page = start < 0 ? 0 : start;
    _pages = PageController(initialPage: _page);
    _night = settings.isNight(DateTime.now());
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
    WidgetsBinding.instance.addPostFrameCallback((_) => _leaveIfBedtime());

    downloadsDirectory().then((dir) {
      _dir = dir;
      _syncControllers();
    });
  }

  double? _startFor(String youtubeId) {
    final saved = ref.read(kidStatsProvider).resumeAt[youtubeId];
    return saved != null && saved >= 8 ? saved - 3 : null;
  }

  /// Opens the neighbours ahead of time so a swipe starts instantly, and
  /// closes everything further away to keep memory low.
  void _syncControllers() {
    if (_dir == null || !mounted || _videos.isEmpty) return;
    final keep = <String>{
      for (var d = -1; d <= 1; d++)
        if (_page + d >= 0 && _page + d < _videos.length)
          _videos[_page + d].youtubeId,
    };
    for (final id in _controllers.keys.toList()) {
      if (!keep.contains(id)) _controllers.remove(id)!.dispose();
    }
    for (final id in keep) {
      if (_controllers.containsKey(id) || _broken.contains(id)) continue;
      final vid = _videos.firstWhere((v) => v.youtubeId == id);
      final file = vid.isLocal && vid.localPath != null
          ? File(vid.localPath!)
          : File('${_dir!.path}/$id.mp4');
      final controller = VideoPlayerController.file(file);
      _controllers[id] = controller;
      controller.addListener(() => _onValue(id, controller));
      controller
          .initialize()
          .then((_) async {
            if (!mounted || _controllers[id] != controller) return;
            await controller.setLooping(
              ref.read(kidSettingsProvider).repeatVideo,
            );
            await controller.setVolume(_volume);
            final start = _startFor(id);
            if (start != null) {
              await controller.seekTo(
                Duration(milliseconds: (start * 1000).round()),
              );
            }
            if (!mounted) return;
            setState(() {});
            if (id == _current.youtubeId && _wantPlaying) controller.play();
          })
          .catchError((Object _) {
            _broken.add(id);
            if (mounted && id == _current.youtubeId) _skipBroken();
          });
    }
  }

  void _onValue(String id, VideoPlayerController controller) {
    if (!mounted || _leaving || id != _current.youtubeId) return;
    final value = controller.value;
    if (value.hasError) {
      _broken.add(id);
      _skipBroken();
      return;
    }
    if (value.isCompleted && !value.isLooping && _advancedFrom != _page) {
      _advancedFrom = _page;
      _stats.finished(id);
      Future.delayed(const Duration(milliseconds: 200), _next);
    }
  }

  void _skipBroken() {
    if (_advancedFrom == _page) return;
    _advancedFrom = _page;
    Future.delayed(const Duration(milliseconds: 1200), _next);
  }

  void _next() {
    if (!mounted || _leaving || _page >= _videos.length - 1) return;
    _pages.nextPage(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n is! ScrollEndNotification) return false;
    final target = _pages.page?.round();
    if (target != null && target != _page) _onPageChanged(target);
    return false;
  }

  void _onPageChanged(int page) {
    final previous = _controller;
    previous?.pause();
    setState(() {
      _page = page;
      _wantPlaying = true;
    });
    _advancedFrom = -1;
    _stats.save();
    _syncControllers();
    final controller = _controller;
    if (controller != null && controller.value.isInitialized) {
      controller.setVolume(_volume);
      if (controller.value.isCompleted) controller.seekTo(Duration.zero);
      controller.play();
    }
  }

  void _onTap() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    setState(() => _wantPlaying = !_wantPlaying);
    _wantPlaying ? controller.play() : controller.pause();
  }

  void _toggleMute() {
    HapticFeedback.selectionClick();
    setState(() => _muted = !_muted);
    _controller?.setVolume(_volume);
  }

  int? _secondsLeft(KidSettings settings) {
    if (settings.dailyLimitMinutes == 0) return null;
    final limit =
        (settings.dailyLimitMinutes + ref.read(starsProvider).bonusMinutes) *
        60;
    return (limit - _usage.todaySeconds).clamp(0, limit);
  }

  /// Leaves the player while the night lock is on. Playback is otherwise unchanged.
  bool _leaveIfBedtime() {
    if (_leaving ||
        !bedtimeBlocksPlay(childIndex: ref.read(activeChildIndexProvider))) {
      return false;
    }
    _leaving = true;
    _controller?.pause();
    if (mounted) Navigator.pop(context);
    return true;
  }

  void _onTick() {
    if (_leaveIfBedtime()) return;
    final controller = _controller;
    if (_leaving || controller == null || !controller.value.isPlaying) return;
    _ticks++;
    _usage.addSecond(persist: _ticks % 5 == 0);
    _stats.addSecond(
      _current.youtubeId,
      controller.value.position.inMilliseconds / 1000,
      persist: _ticks % 10 == 0,
    );

    final settings = ref.read(kidSettingsProvider);
    if (_ticks % 60 == 0) {
      final night = settings.isNight(DateTime.now());
      if (night != _night) {
        setState(() => _night = night);
        controller.setVolume(_volume);
      }
    }
    if (isTimeUp(
      settings,
      _usage.todaySeconds,
      bonusMinutes: ref.read(starsProvider).bonusMinutes,
    )) {
      _leaving = true;
      controller.pause();
      _usage.save();
      _stats.save();
      Navigator.pushReplacement(
        context,
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 500),
          pageBuilder: (_, _, _) => const TimeUpScreen(),
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    }
  }

  Future<void> _openGames() async {
    final controller = _controller;
    final resume = _wantPlaying;
    controller?.pause();
    setState(() => _wantPlaying = false);
    await Navigator.push(context, gamesHubRoute(returnToVideos: true));
    if (!mounted || _leaving) return;
    if (!resume) return;
    setState(() => _wantPlaying = true);
    _controller?.play();
  }

  Future<void> _exit() async {
    if (!widget.lockExit) {
      _leaving = true;
      if (mounted) Navigator.pop(context);
      return;
    }
    final controller = _controller;
    final wasPlaying = controller?.value.isPlaying ?? false;
    controller?.pause();
    if (await requestParentPin(context, ref) && mounted) {
      _leaving = true;
      Navigator.pop(context);
    } else if (wasPlaying) {
      controller?.play();
    }
  }

  void _seekTo(double seconds) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final maxMs = controller.value.duration.inMilliseconds;
    final targetMs = (seconds * 1000).round().clamp(0, maxMs);
    controller.seekTo(Duration(milliseconds: targetMs));
  }

  void _seekBy(int seconds) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    HapticFeedback.selectionClick();
    final next = controller.value.position.inMilliseconds / 1000 + seconds;
    _seekTo(next);
    setState(() => _seekFlash = seconds);
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted && _seekFlash == seconds) setState(() => _seekFlash = null);
    });
  }

  void _onDoubleTap(double width) {
    final x = _doubleTapAt.dx;
    if (x < width * 0.3) return _seekBy(-10);
    if (x > width * 0.7) return _seekBy(10);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _controller?.pause();
      _usage.save();
      _stats.save();
    } else if (_wantPlaying && !_leaving) {
      _controller?.play();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    WakelockPlus.disable();
    _pages.dispose();
    _usage.save();
    _stats.save();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_videos.isEmpty) return const _NoDownloads();

    final settings = ref.watch(kidSettingsProvider);
    final simple = settings.simpleControls;
    ref.watch(watchUsageProvider);
    final secondsLeft = _secondsLeft(settings);
    final padding = MediaQuery.paddingOf(context);
    final controller = _controller;
    final paused = !_wantPlaying && (controller?.value.isInitialized ?? false);

    return PopScope(
      canPop: !widget.lockExit,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_leaving) _exit();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: PageView.builder(
                controller: _pages,
                scrollDirection: Axis.vertical,
                physics: const _ShortsPhysics(),
                itemCount: _videos.length,
                itemBuilder: (context, i) {
                  final video = _videos[i];
                  return LayoutBuilder(
                    builder: (context, c) => GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: i == _page ? _onTap : null,
                      onDoubleTapDown: i == _page
                          ? (d) => _doubleTapAt = d.localPosition
                          : null,
                      onDoubleTap: i == _page
                          ? () => _onDoubleTap(c.maxWidth)
                          : null,
                      child: ExcludeSemantics(
                        child: _OfflinePage(
                          video: video,
                          controller: _controllers[video.youtubeId],
                          broken: _broken.contains(video.youtubeId),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            IgnorePointer(
              child: Center(
                child: AnimatedOpacity(
                  opacity: paused ? 1 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: const _PausedIcon(),
                ),
              ),
            ),
            IgnorePointer(
              ignoring: !paused,
              child: AnimatedOpacity(
                opacity: paused ? 1 : 0,
                duration: const Duration(milliseconds: 150),
                child: Center(
                  child: _SeekSkipButtons(
                    onBack: () => _seekBy(-10),
                    onForward: () => _seekBy(10),
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _seekFlash == null
                    ? const SizedBox.shrink()
                    : Align(
                        key: ValueKey(_seekFlash),
                        alignment: _seekFlash! < 0
                            ? const Alignment(-0.7, 0)
                            : const Alignment(0.7, 0),
                        child: _SeekBubble(seconds: _seekFlash!),
                      ),
              ),
            ),
            if (_night)
              const IgnorePointer(child: ColoredBox(color: Color(0x4D2A1400))),
            Positioned(
              top: padding.top + 6,
              left: 12,
              right: 12,
              child: Row(
                children: [
                  _TopIcon(icon: AppIcons.back, onTap: _exit),
                  _Pill(
                    emoji: '📥',
                    text: ref.watch(appCopyProvider).offlineBadge,
                  ),
                  const Spacer(),
                  if (secondsLeft != null && secondsLeft <= 10 * 60) ...[
                    _Pill(
                      emoji: '⏳',
                      text: ref
                          .watch(appCopyProvider)
                          .minutesLeftShort((secondsLeft / 60).ceil()),
                    ),
                    const SizedBox(width: 4),
                  ],
                  if (settings.gamesEnabled) ...[
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _openGames,
                      child: SizedBox(
                        height: 44,
                        child: Center(
                          child: _Pill(
                            emoji: '🧩',
                            text: ref.watch(appCopyProvider).kidsGamesTitle,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  _TopIcon(
                    icon: _muted ? AppIcons.muted : AppIcons.sound,
                    onTap: _toggleMute,
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: padding.bottom,
              child: controller == null
                  ? const _LoadingLine()
                  : ValueListenableBuilder<VideoPlayerValue>(
                      valueListenable: controller,
                      builder: (context, value, _) {
                        if (!value.isInitialized || value.isBuffering) {
                          return const _LoadingLine();
                        }
                        final duration = value.duration.inMilliseconds / 1000;
                        return _ProgressBar(
                          position:
                              _dragging ?? value.position.inMilliseconds / 1000,
                          duration: duration,
                          expanded: !simple && (paused || _dragging != null),
                          interactive: !simple && duration > 0,
                          onDragStart: (v) =>
                              setState(() => _dragging = v * duration),
                          onDragUpdate: (v) =>
                              setState(() => _dragging = v * duration),
                          onDragEnd: () {
                            final target = _dragging;
                            setState(() => _dragging = null);
                            if (target != null) _seekTo(target);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One page: the saved picture until the file is open, then the video itself.
class _OfflinePage extends StatelessWidget {
  const _OfflinePage({
    required this.video,
    required this.controller,
    required this.broken,
  });

  final KidVideo video;
  final VideoPlayerController? controller;
  final bool broken;

  @override
  Widget build(BuildContext context) {
    final ready = controller?.value.isInitialized ?? false;
    final fit = video.isShort ? BoxFit.cover : BoxFit.contain;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (!video.isShort) RepaintBoundary(child: _Backdrop(video: video)),
        AnimatedOpacity(
          opacity: ready ? 0 : 1,
          duration: const Duration(milliseconds: 200),
          child: DownloadThumb(youtubeId: video.youtubeId, fit: fit),
        ),
        if (ready)
          FittedBox(
            fit: fit,
            clipBehavior: Clip.hardEdge,
            child: SizedBox.fromSize(
              size: controller!.value.size,
              child: VideoPlayer(controller!),
            ),
          ),
        if (broken)
          Center(
            child: _Pill(emoji: '😕', text: currentAppCopy().videoWontPlay),
          ),
        IgnorePointer(child: _ShortInfo(video: video)),
      ],
    );
  }
}

class _NoDownloads extends StatelessWidget {
  const _NoDownloads();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: 6,
              left: 12,
              child: _TopIcon(
                icon: AppIcons.back,
                onTap: () => Navigator.pop(context),
              ),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const EmojiIcon('📥', size: 64),
                  const SizedBox(height: 16),
                  Text(
                    currentAppCopy().noDownloadedVideos,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
