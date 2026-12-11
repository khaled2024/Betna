import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../../../app/theme.dart';
import '../../../../core/cache/thumb_cache.dart';
import '../../../../core/tiktok/tiktok_link.dart';
import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/app_toast.dart';
import '../../../../core/ui/cached_image.dart';
import '../../../../core/ui/emoji_text.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/ios_dialogs.dart';
import '../../../../core/ui/motion.dart';
import '../../../downloads/logic/downloads_provider.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../pet/data/pet_models.dart';
import '../../pet/logic/pet_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../../downloads/ui/download_button.dart';
import '../../bedtime/logic/bedtime_gate.dart';
import '../../data/kid_models.dart';
import '../../logic/kids_providers.dart';
import '../../logic/stars_provider.dart';
import '../../games/ui/games_hub_screen.dart';
import '../pin_dialog.dart';
import '../time_up_screen.dart';

part 'offline_player_screen.dart';
part 'player_widgets.dart';

/// Vertical feed of approved videos laid out like YouTube Shorts.
class KidsPlayerScreen extends ConsumerStatefulWidget {
  const KidsPlayerScreen({super.key, this.lockExit = false});

  /// Asks for the parent PIN before leaving. Used when this screen is the
  /// kids corner itself, not a page opened from inside it.
  final bool lockExit;

  @override
  ConsumerState<KidsPlayerScreen> createState() => _KidsPlayerScreenState();
}

class _KidsPlayerScreenState extends ConsumerState<KidsPlayerScreen>
    with WidgetsBindingObserver {
  static const _breakSeconds = 20;
  static const _nightVolume = 35;
  static const _swipeDuration = Duration(milliseconds: 260);
  static const _poolSize = 3;

  late final List<KidVideo> _allVideos;
  late List<KidVideo> _queue;

  /// Two players: the active one plays, the spare quietly buffers the next
  /// video so a swipe starts it almost instantly.
  final List<YoutubePlayerController> _players = [];
  final List<StreamSubscription<YoutubePlayerValue>> _playerSubs = [];
  int _active = 0;

  /// Which video each player holds, like the Shorts player pool: the one
  /// before stays paused for swiping back, the one after is already cued.
  final List<KidVideo?> _slots = List.filled(_poolSize, null);
  int _prepareToken = 0;

  /// False only when the kid paused on purpose; used to restart if Android
  /// steals focus from the active player.
  bool _wantPlaying = true;
  final _pages = PageController();
  Timer? _ticker;
  int _page = 0;
  int _ticks = 0;
  int _advancedFrom = -1;
  bool _loadedOnPage = false;
  bool _startedOnPage = false;
  bool _leaving = false;
  PlayerState _state = PlayerState.unknown;
  double _position = 0;
  double _duration = 0;
  double? _dragging;
  bool _muted = false;
  double _speed = 1;
  int? _seekFlash;
  bool _favoritesOnly = false;
  VideoCategory? _categoryFilter;
  final Set<String> _rewardedVideos = {};
  bool _holding = false;
  bool _parentUnlocked = false;
  bool _night = false;
  bool _resting = false;
  int _restLeft = 0;
  int _sinceBreak = 0;
  bool _warned = false;
  bool _showWarning = false;
  int _heartBurst = 0;
  Offset? _burstAt;
  Offset _doubleTapAt = Offset.zero;
  bool _locked = false;
  bool _clear = false;
  bool _ghostVisible = false;
  Timer? _ghostTimer;
  VideoPlayerController? _localController;
  bool _localBroken = false;
  WebViewController? _tiktokController;
  String? _tiktokLoadedId;
  int _tiktokWatchedSec = 0;
  bool _repeatEnabled = false;
  bool _showSwipeHint = true;
  Timer? _swipeHintTimer;
  bool _controlsVisible = true;
  Timer? _hideTimer;
  bool _landscape = false;
  late final WatchUsageNotifier _usage;
  late final KidStatsNotifier _stats;

  KidVideo get _current => _queue[_page % _queue.length];

  YoutubePlayerController get _player => _players[_active];

  bool get _playing => _state == PlayerState.playing;

  bool get _simple =>
      ref.read(kidSettingsProvider).simpleControls && !_parentUnlocked;

  @override
  void initState() {
    super.initState();
    // Capture notifiers while the element is mounted — never via late ref.read in dispose.
    _usage = ref.read(watchUsageProvider.notifier);
    _stats = ref.read(kidStatsProvider.notifier);
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    final settings = ref.read(kidSettingsProvider);
    _allVideos = [...ref.read(kidVideosProvider)];
    if (settings.shuffle) _allVideos.shuffle();
    final last = _allVideos.indexWhere(
      (v) => v.youtubeId == ref.read(kidStatsProvider).lastVideo,
    );
    if (last > 0) _allVideos.insert(0, _allVideos.removeAt(last));
    _queue = _allVideos;
    _repeatEnabled = settings.repeatVideo;
    _night = settings.isNight(DateTime.now());
    WakelockPlus.enable();
    if (_queue.length > 1) {
      _swipeHintTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _showSwipeHint = false);
      });
    } else {
      _showSwipeHint = false;
    }
    _scheduleAutoHide();

    for (var i = 0; i < _poolSize; i++) {
      final player = YoutubePlayerController(
        params: const YoutubePlayerParams(
          showControls: false,
          showFullscreenButton: false,
          enableCaption: false,
          showVideoAnnotations: false,
          strictRelatedVideos: true,
          pointerEvents: PointerEvents.none,
          playsInline: true,
        ),
      );
      // The package's YoutubePlayer widget draws the WebView in an overlay above the
      // whole route, which hides our swipe/tap layer. We host the WebView ourselves.
      player.webViewController.setBackgroundColor(Colors.black);
      player.initWithParams(params: player.params);
      _players.add(player);
      _playerSubs.add(
        player.stream.listen((value) => _onPlayerValue(i, value)),
      );
    }
    _loadCurrent();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
    warmThumbs([
      for (final video in _queue) ...[
        if (video.thumbnailUrl.isNotEmpty) video.thumbnailUrl,
        if (video.isYoutube && video.isShort) portraitThumbUrl(video.youtubeId),
      ],
    ]);
    WidgetsBinding.instance.addPostFrameCallback((_) => _precacheNext());
    WidgetsBinding.instance.addPostFrameCallback((_) => _leaveIfBedtime());
  }

  /// Leaves the player while the night lock is on. Playback is otherwise unchanged.
  bool _leaveIfBedtime() {
    if (_leaving ||
        !bedtimeBlocksPlay(childIndex: ref.read(activeChildIndexProvider))) {
      return false;
    }
    _leaving = true;
    _pauseActive();
    if (mounted) Navigator.pop(context);
    return true;
  }

  void _pauseActive() {
    if (_current.isLocal) {
      _localController?.pause();
    } else if (_current.isTiktok) {
      _tiktokJs('pause');
    } else {
      _player.pauseVideo();
    }
  }

  void _playActive() {
    if (_current.isLocal) {
      _localController?.play();
    } else if (_current.isTiktok) {
      _tiktokJs('play');
    } else {
      _player.playVideo();
    }
  }

  void _pauseAllYoutube() {
    for (final p in _players) {
      p.pauseVideo();
      p.mute();
    }
  }

  void _disposeLocalController() {
    final c = _localController;
    _localController = null;
    _localBroken = false;
    c?.dispose();
  }

  void _tiktokJs(String type) {
    _tiktokController?.runJavaScript("if (typeof send === 'function') send('$type');");
  }

  void _onTikTokMessage(String msg) {
    if (!mounted || _leaving || !_current.isTiktok) return;
    if (msg == 'ready' || msg == 'state:1') {
      setState(() {
        _startedOnPage = true;
        _loadedOnPage = true;
        _state = PlayerState.playing;
      });
      if (_muted) _tiktokJs('mute');
      if (!_wantPlaying || _resting) _tiktokJs('pause');
    } else if (msg == 'state:2') {
      if (_wantPlaying && !_resting && !_holding) {
        _tiktokJs('play');
      } else {
        setState(() => _state = PlayerState.paused);
      }
    } else if (msg == 'state:0' && _loadedOnPage) {
      _stats.finished(_current.youtubeId);
      _maybeRewardUsefulVideo(_current);
      if (_repeatEnabled) {
        _tiktokJs('play');
      } else if (_advancedFrom != _page) {
        _advancedFrom = _page;
        Future.delayed(const Duration(milliseconds: 250), _next);
      }
    }
  }

  WebViewController _ensureTiktokController() {
    if (_tiktokController != null) return _tiktokController!;
    final PlatformWebViewControllerCreationParams params =
        WebViewPlatform.instance is WebKitWebViewPlatform
            ? WebKitWebViewControllerCreationParams(
                allowsInlineMediaPlayback: true,
                mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
              )
            : const PlatformWebViewControllerCreationParams();

    final controller = WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setUserAgent(
        'Mozilla/5.0 (Linux; Android 14; Pixel 7) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36',
      )
      ..addJavaScriptChannel(
        'TikTokBridge',
        onMessageReceived: (m) => _onTikTokMessage(m.message),
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (req) {
            final url = req.url;
            // Allow only our wrapper baseUrl, TikTok's official embed player,
            // and media CDNs — block leaving to profiles/comments/app store.
            if (url == 'https://www.tiktok.com/' ||
                url == 'https://www.tiktok.com' ||
                url.startsWith('https://www.tiktok.com/player/v1/') ||
                url.contains('tiktokcdn.com') ||
                url.contains('tiktokcdn-eu.com') ||
                url.contains('tiktokcdn-us.com') ||
                url.contains('ttwstatic.com') ||
                url.contains('tiktokv.com') ||
                url == 'about:blank') {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
          onPageFinished: (_) {
            if (!mounted || !_current.isTiktok) return;
            // Fallback reveal in case onPlayerReady fires slightly late.
            Future.delayed(const Duration(milliseconds: 900), () {
              if (!mounted || !_current.isTiktok || _startedOnPage) return;
              setState(() {
                _startedOnPage = true;
                _loadedOnPage = true;
                _state = _wantPlaying ? PlayerState.playing : PlayerState.paused;
              });
              _tiktokJs(_muted ? 'mute' : 'unMute');
              if (_wantPlaying && !_resting) _tiktokJs('play');
            });
          },
        ),
      );
    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      platform.setMediaPlaybackRequiresUserGesture(false);
    }
    _tiktokController = controller;
    return controller;
  }

  Future<void> _loadLocalVideo(KidVideo video) async {
    final path = video.localPath;
    if (path == null || !File(path).existsSync()) {
      if (mounted) {
        setState(() {
          _localBroken = true;
          _startedOnPage = true;
        });
      }
      return;
    }
    final controller = VideoPlayerController.file(File(path));
    _localController = controller;
    controller.addListener(() {
      if (!mounted || _leaving || _localController != controller) return;
      final v = controller.value;
      if (v.hasError) {
        setState(() => _localBroken = true);
        return;
      }
      if (v.isCompleted && !v.isLooping && _advancedFrom != _page) {
        _stats.finished(video.youtubeId);
        _maybeRewardUsefulVideo(video);
        if (_repeatEnabled) {
          controller.seekTo(Duration.zero);
          controller.play();
          return;
        }
        _advancedFrom = _page;
        Future.delayed(const Duration(milliseconds: 250), _next);
      }
    });
    try {
      await controller.initialize();
      if (!mounted || _localController != controller) return;
      await controller.setLooping(_repeatEnabled);
      await controller.setVolume(
        _muted ? 0 : (_night ? _nightVolume / 100 : 1.0),
      );
      if (_speed != 1) await controller.setPlaybackSpeed(_speed);
      final start = _startFor(video);
      if (start != null) {
        await controller.seekTo(Duration(milliseconds: (start * 1000).round()));
      }
      if (!mounted || _localController != controller) return;
      setState(() {
        _startedOnPage = true;
        _loadedOnPage = true;
        _duration = controller.value.duration.inMilliseconds / 1000;
        _position = controller.value.position.inMilliseconds / 1000;
        _state = _wantPlaying && !_resting
            ? PlayerState.playing
            : PlayerState.paused;
      });
      if (_wantPlaying && !_resting) await controller.play();
    } catch (_) {
      if (mounted && _localController == controller) {
        setState(() {
          _localBroken = true;
          _startedOnPage = true;
        });
      }
    }
  }

  /// A few seconds before where the video was last left off, or null.
  double? _startFor(KidVideo video) {
    final saved = ref.read(kidStatsProvider).resumeAt[video.youtubeId];
    return saved != null && saved >= 8 ? saved - 3 : null;
  }

  KidVideo? _neighbour(int offset) {
    if (_queue.length < 2) return null;
    final i = _page + offset;
    if (i < 0) return null;
    final video = _queue[i % _queue.length];
    return video.youtubeId == _current.youtubeId ? null : video;
  }

  int? _slotOf(KidVideo? video) {
    if (video == null) return null;
    final i = _slots.indexWhere((v) => v?.youtubeId == video.youtubeId);
    return i < 0 ? null : i;
  }

  /// A player that holds neither neighbour, so loading into it loses nothing.
  int _freeSlot({int? except}) {
    final keep = {_neighbour(-1)?.youtubeId, _neighbour(1)?.youtubeId};
    for (var i = 0; i < _poolSize; i++) {
      if (i != except && i != _active && !keep.contains(_slots[i]?.youtubeId)) {
        return i;
      }
    }
    for (var i = 0; i < _poolSize; i++) {
      if (i != except && i != _active) return i;
    }
    return _active;
  }

  void _activate(int slot) {
    if (slot != _active) {
      _player.pauseVideo();
      _player.mute();
      _active = slot;
    }
    if (_muted) {
      _player.mute();
    } else {
      _player.unMute();
      _player.setVolume(_night ? _nightVolume : 100);
    }
  }

  /// Plays the current video, reusing a player that already holds it.
  void _loadCurrent() {
    _wantPlaying = true;
    _tiktokWatchedSec = 0;

    if (_current.isLocal) {
      _pauseAllYoutube();
      _tiktokJs('pause');
      _disposeLocalController();
      _loadLocalVideo(_current);
      return;
    }

    _disposeLocalController();

    if (_current.isTiktok) {
      _pauseAllYoutube();
      final ttId = _current.tiktokVideoId;
      if (ttId == null || ttId.isEmpty) return;
      final ctrl = _ensureTiktokController();
      if (_tiktokLoadedId != ttId) {
        _tiktokLoadedId = ttId;
        ctrl.loadHtmlString(
          tiktokEmbedHtml(ttId, muted: _muted),
          baseUrl: 'https://www.tiktok.com',
        );
      } else {
        setState(() {
          _startedOnPage = true;
          _loadedOnPage = true;
          _state = PlayerState.playing;
        });
        _tiktokJs('play');
        if (_muted) _tiktokJs('mute');
      }
      return;
    }

    _tiktokJs('pause');
    final ready = _slotOf(_current);
    if (ready != null) {
      _activate(ready);
      _player.playVideo();
      return;
    }
    final slot = _freeSlot();
    _activate(slot);
    final start = _startFor(_current);
    _slots[slot] = _current;
    _player.loadVideoById(videoId: _current.youtubeId, startSeconds: start);
  }

  /// Cues the next video without playing it. Playing a second player pauses
  /// the active WebView on Android, so idle players are only ever cued.
  void _prepareNeighbours() {
    if (_leaving) return;
    final next = _neighbour(1);
    if (next == null || !next.isYoutube || _slotOf(next) != null) return;
    final slot = _freeSlot();
    if (slot == _active) return;
    _slots[slot] = next;
    _players[slot].mute();
    _players[slot].cueVideoById(
      videoId: next.youtubeId,
      startSeconds: _startFor(next),
    );
  }

  void _onIdleValue(int index, YoutubePlayerValue value) {
    if (value.error != YoutubeError.none) {
      _slots[index] = null;
      return;
    }
    if (value.playerState == PlayerState.playing) _players[index].pauseVideo();
  }

  void _onPlayerValue(int index, YoutubePlayerValue value) {
    if (!mounted) return;
    if (!_current.isYoutube) return _onIdleValue(index, value);
    if (index != _active) return _onIdleValue(index, value);
    final state = value.playerState;
    if (state != _state) {
      setState(() => _state = state);
      if (state == PlayerState.playing && _resting) {
        _player.pauseVideo();
        return;
      }
      // Android WebView sometimes pauses the active player when the spare
      // cues; put it back if the kid did not pause on purpose.
      if (state == PlayerState.paused &&
          _wantPlaying &&
          !_holding &&
          !_resting &&
          _startedOnPage) {
        _player.playVideo();
        return;
      }
    }
    // Ended/error events from the previous video can arrive after a page change.
    if (state != PlayerState.ended && state != PlayerState.unknown) {
      _loadedOnPage = true;
    }
    if (state == PlayerState.playing && !_startedOnPage) {
      setState(() => _startedOnPage = true);
      if (_night && !_muted) _player.setVolume(_nightVolume);
      final token = _prepareToken;
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted && token == _prepareToken) _prepareNeighbours();
      });
    }

    final broken = value.error != YoutubeError.none;
    if (state == PlayerState.ended && !broken && _loadedOnPage) {
      _stats.finished(_current.youtubeId);
      _maybeRewardUsefulVideo(_current);
    }
    if (state == PlayerState.ended &&
        !broken &&
        _loadedOnPage &&
        _repeatEnabled) {
      _player.seekTo(seconds: 0, allowSeekAhead: true);
      _player.playVideo();
      return;
    }
    if ((state == PlayerState.ended || broken) &&
        _loadedOnPage &&
        _advancedFrom != _page) {
      _advancedFrom = _page;
      Future.delayed(Duration(milliseconds: broken ? 1500 : 200), _next);
    }
  }

  void _next() {
    if (!mounted || _leaving) return;
    _pages.nextPage(duration: _swipeDuration, curve: Curves.easeOutCubic);
  }

  /// Switches the video only once the swipe has settled, so nothing heavy
  /// runs while the page is still moving.
  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n is! ScrollEndNotification) return false;
    final target = _pages.page?.round();
    if (target != null && target != _page) _onPageChanged(target);
    return false;
  }

  void _scheduleAutoHide() {
    _hideTimer?.cancel();
    if (!_wantPlaying || _resting || _dragging != null) return;
    _hideTimer = Timer(const Duration(milliseconds: 3500), () {
      if (mounted && _wantPlaying && !_resting && _dragging == null) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _revealControls({bool autoHide = true}) {
    _hideTimer?.cancel();
    if (!_controlsVisible) {
      setState(() => _controlsVisible = true);
    }
    if (autoHide) _scheduleAutoHide();
  }

  void _toggleLandscape() {
    if (_current.isShort) return;
    HapticFeedback.selectionClick();
    final next = !_landscape;
    setState(() => _landscape = next);
    SystemChrome.setPreferredOrientations(
      next
          ? const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]
          : const [DeviceOrientation.portraitUp],
    );
    _revealControls();
  }

  void _exitLandscape() {
    if (!_landscape) return;
    setState(() => _landscape = false);
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
  }

  void _onPageChanged(int page) {
    _prepareToken++;
    if (_landscape) _exitLandscape();
    setState(() {
      _page = page;
      _startedOnPage = false;
      _position = 0;
      _duration = 0;
      _wantPlaying = true;
      _showSwipeHint = false;
      _controlsVisible = true;
    });
    _loadedOnPage = false;
    _advancedFrom = -1;
    _stats.save();
    _loadCurrent();
    if (_speed != 1 && _current.isYoutube) _player.setPlaybackRate(_speed);
    _precacheNext();
    _scheduleAutoHide();
  }

  /// Puts the nearby wide pictures in memory so a swipe never flashes empty.
  /// Portrait pictures are loaded by the card itself, and only after a real
  /// file is on disk, so a missing one is not requested on every swipe.
  void _precacheNext() {
    if (!mounted || _queue.isEmpty) return;
    for (var delta = -1; delta <= 2; delta++) {
      final video = _queue[(_page + delta) % _queue.length];
      if (video.thumbnailUrl.isEmpty) continue;
      precacheImage(
        cachedImageProvider(video.thumbnailUrl),
        context,
        onError: (_, _) {},
      );
    }
  }

  /// How far the current video should move to follow the finger mid-swipe.
  double _followOffset(double height) {
    if (!_pages.hasClients || !_pages.position.haveDimensions) return 0;
    return (_page - (_pages.page ?? _page.toDouble())) * height;
  }

  void _onTap() {
    if (_locked || _clear) {
      _showGhost();
      return;
    }
    if (_resting || !_startedOnPage) return;
    // First tap while controls are auto-hidden gently brings them back
    // without interrupting the video; tapping again toggles play/pause.
    if (!_controlsVisible && _wantPlaying) {
      _revealControls();
      return;
    }
    if (_wantPlaying) {
      _wantPlaying = false;
      _pauseActive();
      _hideTimer?.cancel();
      setState(() {
        _state = PlayerState.paused;
        _controlsVisible = true;
      });
    } else {
      _wantPlaying = true;
      _playActive();
      setState(() => _state = PlayerState.playing);
      _scheduleAutoHide();
    }
  }

  /// Briefly shows the small button that leaves lock or clear mode.
  void _showGhost() {
    _ghostTimer?.cancel();
    setState(() => _ghostVisible = true);
    _ghostTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _ghostVisible = false);
    });
  }

  /// Touch lock: the video keeps playing but taps, swipes and holds do nothing.
  void _toggleLock() {
    HapticFeedback.mediumImpact();
    setState(() => _locked = !_locked);
    _locked ? _showGhost() : setState(() => _ghostVisible = false);
  }

  /// Hides everything on top of the video, like TikTok's clear display.
  void _toggleClear() {
    HapticFeedback.selectionClick();
    setState(() => _clear = !_clear);
    _clear ? _showGhost() : setState(() => _ghostVisible = false);
  }

  /// Everything that is not watching lives behind ⋯, like the Shorts menu.
  Future<void> _openMore() async {
    final settings = ref.read(kidSettingsProvider);
    final hasDownloads = ref
        .read(downloadsProvider)
        .values
        .any((i) => i.isDone);
    final copy = ref.read(appCopyProvider);
    final speedLabel = '${_speed}x'.replaceAll('.0x', 'x');
    final choice = await showIosActionSheet<String>(
      context,
      actions: [
        IosAction(copy.lockScreen, 'lock'),
        if (hasDownloads) IosAction(copy.downloadedVideos, 'offline'),
        IosAction(copy.clearDisplay, 'clear'),
        if (!_simple) IosAction(copy.playerSpeedLabel(speedLabel), 'speed'),
        if (!_simple)
          IosAction(
            copy.t(
              _repeatEnabled ? 'تكرار الفيديو: شغال 🔁' : 'تكرار الفيديو: مقفول',
              _repeatEnabled ? 'Repeat video: On 🔁' : 'Repeat video: Off',
            ),
            'repeat',
          ),
        if (settings.simpleControls)
          IosAction(
            _parentUnlocked ? copy.lockParentButtons : copy.unlockParentButtons,
            'parent',
          ),
      ],
    );
    if (!mounted) return;
    switch (choice) {
      case 'lock':
        _toggleLock();
      case 'clear':
        _toggleClear();
      case 'speed':
        _cycleSpeed();
      case 'repeat':
        _toggleRepeat();
      case 'parent':
        _toggleParentButtons();
      case 'offline':
        _leaving = true;
        for (final player in _players) {
          player.pauseVideo();
        }
        Navigator.pushReplacement(
          context,
          offlinePlayerRoute(lockExit: widget.lockExit),
        );
    }
  }

  /// Double tap on the side edges skips ±10s; center likes like Shorts.
  void _onDoubleTap(double width) {
    if (_locked) return;
    final x = _doubleTapAt.dx;
    if (x < width * 0.3) return _seekBy(-10);
    if (x > width * 0.7) return _seekBy(10);
    if (!ref.read(kidStatsProvider).favorites.contains(_current.youtubeId)) {
      _stats.toggleFavorite(_current.youtubeId);
    }
    HapticFeedback.mediumImpact();
    setState(() {
      _burstAt = _doubleTapAt;
      _heartBurst++;
    });
  }

  void _onHoldStart() {
    if (!_wantPlaying || _locked) return;
    HapticFeedback.lightImpact();
    setState(() => _holding = true);
    _pauseActive();
  }

  void _onHoldEnd() {
    if (!_holding) return;
    setState(() => _holding = false);
    if (_wantPlaying) _playActive();
  }

  void _seekTo(double seconds) {
    if (_current.isTiktok) return;
    final max = _duration > 0 ? _duration : seconds;
    final target = seconds.clamp(0, max).toDouble();
    setState(() => _position = target);
    if (_current.isLocal) {
      _localController?.seekTo(Duration(milliseconds: (target * 1000).round()));
    } else {
      _player.seekTo(seconds: target, allowSeekAhead: true);
    }
  }

  void _seekBy(int seconds) {
    if (_current.isTiktok) return;
    HapticFeedback.selectionClick();
    _seekTo(_position + seconds);
    setState(() => _seekFlash = seconds);
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted && _seekFlash == seconds) setState(() => _seekFlash = null);
    });
  }

  void _toggleMute() {
    HapticFeedback.selectionClick();
    setState(() => _muted = !_muted);
    _revealControls();
    if (_current.isLocal) {
      _localController?.setVolume(
        _muted ? 0 : (_night ? _nightVolume / 100 : 1.0),
      );
    } else if (_current.isTiktok) {
      _tiktokJs(_muted ? 'mute' : 'unMute');
    } else if (_muted) {
      _player.mute();
    } else {
      _player.unMute();
      if (_night) _player.setVolume(_nightVolume);
    }
  }

  void _toggleRepeat() {
    HapticFeedback.selectionClick();
    setState(() => _repeatEnabled = !_repeatEnabled);
    _localController?.setLooping(_repeatEnabled);
    _revealControls();
  }

  void _openQueue() {
    if (_queue.length < 2) return;
    HapticFeedback.selectionClick();
    showAppBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _QueueSheet(
        queue: _queue,
        currentIndex: _page,
        arabic: ref.read(appCopyProvider).isArabic,
        onSelect: (targetIdx) {
          if (targetIdx == _page % _queue.length) return;
          _pages.jumpToPage(targetIdx);
          _onPageChanged(targetIdx);
        },
      ),
    );
  }

  void _cycleSpeed() {
    HapticFeedback.selectionClick();
    const speeds = [1.0, 1.25, 1.5, 0.75];
    final next = speeds[(speeds.indexOf(_speed) + 1) % speeds.length];
    if (_current.isLocal) {
      _localController?.setPlaybackSpeed(next);
    } else if (_current.isYoutube) {
      _player.setPlaybackRate(next);
    }
    setState(() => _speed = next);
  }

  void _toggleFavorite() {
    final added = _stats.toggleFavorite(_current.youtubeId);
    if (added) {
      HapticFeedback.mediumImpact();
      setState(() {
        _burstAt = null;
        _heartBurst++;
      });
    } else {
      HapticFeedback.selectionClick();
    }
  }

  Future<void> _maybeRewardUsefulVideo(KidVideo video) async {
    if (!video.category.givesPetTreat) return;
    if (!_rewardedVideos.add(video.youtubeId)) return;
    final copy = ref.read(appCopyProvider);
    final pet = ref.read(petProvider);
    await ref.read(petProvider.notifier).reward(
      treats: 1,
      xp: 10,
      reason:
          '${video.category.emoji} ${video.category.label(arabic: copy.isArabic)}',
    );
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    showAppToast(
      context,
      copy.t(
        'برافو! كسبت +1 ${pet.species.treatEmoji()} لـ ${pet.displayName(arabic: true)} على الفيديو المفيد ✨',
        'Awesome! +1 ${pet.species.treatEmoji()} for ${pet.displayName(arabic: false)} ✨',
      ),
      icon: AppIcons.sparkle,
      celebrate: true,
    );
  }

  List<VideoCategory> get _availableCategories {
    final present = {for (final v in _allVideos) v.category};
    return [for (final c in VideoCategory.values) if (present.contains(c)) c];
  }

  void _selectCategory(VideoCategory? cat) {
    if (_categoryFilter == cat && !_favoritesOnly) return;
    HapticFeedback.selectionClick();
    final list = cat == null
        ? _allVideos
        : _allVideos.where((v) => v.category == cat).toList();
    if (list.isEmpty) return;
    setState(() {
      _categoryFilter = cat;
      _favoritesOnly = false;
      _queue = list;
    });
    _onPageChanged(0);
    _pages.jumpToPage(0);
  }

  /// Plays only the favourites, or goes back to every video.
  void _toggleFavoritesOnly() {
    final favorites = ref.read(kidStatsProvider).favorites;
    final list = _favoritesOnly
        ? _allVideos
        : _allVideos.where((v) => favorites.contains(v.youtubeId)).toList();
    if (list.isEmpty) return;
    setState(() {
      _queue = list;
      _favoritesOnly = !_favoritesOnly;
      if (_favoritesOnly) _categoryFilter = null;
    });
    _onPageChanged(0);
    _pages.jumpToPage(0);
  }

  Future<void> _toggleParentButtons() async {
    if (_parentUnlocked) {
      setState(() => _parentUnlocked = false);
      return;
    }
    final wasPlaying = _playing;
    _pauseActive();
    final ok = await requestParentPin(context, ref);
    if (!mounted) return;
    if (ok) setState(() => _parentUnlocked = true);
    if (wasPlaying) _playActive();
  }

  /// Reads time and state straight from the player every second, because the
  /// iframe sometimes skips a state event and the UI would think it is paused.
  Future<void> _pollPosition() async {
    if (_current.isLocal) {
      final c = _localController;
      if (c == null || !c.value.isInitialized || !mounted || _holding) return;
      final v = c.value;
      final nextState = v.isPlaying ? PlayerState.playing : PlayerState.paused;
      if (_controlsVisible || _dragging != null || nextState != _state) {
        setState(() {
          if (_dragging == null) {
            _position = v.position.inMilliseconds / 1000;
            _duration = v.duration.inMilliseconds / 1000;
          }
          _state = nextState;
        });
      } else {
        _position = v.position.inMilliseconds / 1000;
        _duration = v.duration.inMilliseconds / 1000;
      }
      return;
    }
    if (_current.isTiktok) {
      if (_startedOnPage && _wantPlaying && !_resting && !_holding) {
        _tiktokWatchedSec++;
        if (_tiktokWatchedSec == 25) {
          _maybeRewardUsefulVideo(_current);
        }
      }
      return;
    }
    try {
      final position = await _player.currentTime;
      final duration = _duration > 0 ? _duration : await _player.duration;
      var state = await _player.playerState;
      if (!mounted || _holding) return;
      if (state == PlayerState.paused && position - _position > 0.4) {
        state = PlayerState.playing;
      }
      if (state == PlayerState.paused &&
          _wantPlaying &&
          !_holding &&
          !_resting &&
          _startedOnPage) {
        _player.playVideo();
        state = PlayerState.playing;
      }
      final stateChanged =
          (state == PlayerState.playing ||
              state == PlayerState.paused ||
              state == PlayerState.buffering) &&
          state != _state;
      final startedChanged =
          (state == PlayerState.playing || state == PlayerState.buffering) &&
          !_startedOnPage;
      if (_controlsVisible || _dragging != null || stateChanged || startedChanged) {
        setState(() {
          if (_dragging == null) {
            _position = position;
            _duration = duration;
          }
          if (state == PlayerState.playing ||
              state == PlayerState.paused ||
              state == PlayerState.buffering) {
            _state = state;
          }
          if (state == PlayerState.playing || state == PlayerState.buffering) {
            _startedOnPage = true;
          }
        });
      } else {
        _position = position;
        _duration = duration;
      }
    } catch (_) {}
  }

  int _totalLimitSeconds(KidSettings settings) =>
      (settings.dailyLimitMinutes + ref.read(starsProvider).bonusMinutes) * 60;

  int? _secondsLeft(KidSettings settings) {
    if (settings.dailyLimitMinutes == 0) return null;
    final limit = _totalLimitSeconds(settings);
    return (limit - _usage.todaySeconds).clamp(0, limit);
  }

  void _onTick() {
    if (_leaveIfBedtime()) return;
    if (_resting) {
      if (_restLeft > 0) setState(() => _restLeft--);
      return;
    }
    _pollPosition();
    if (_leaving || !_playing) return;
    _ticks++;
    _usage.addSecond(persist: _ticks % 5 == 0);
    _stats.addSecond(_current.youtubeId, _position, persist: _ticks % 10 == 0);

    final settings = ref.read(kidSettingsProvider);
    if (_ticks % 60 == 0) _updateNight(settings);

    if (isTimeUp(
      settings,
      _usage.todaySeconds,
      bonusMinutes: ref.read(starsProvider).bonusMinutes,
    )) {
      _leaving = true;
      _pauseActive();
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
      return;
    }

    final left = _secondsLeft(settings);
    if (left != null && left <= 60 && !_warned) {
      _warned = true;
      HapticFeedback.mediumImpact();
      setState(() => _showWarning = true);
      Future.delayed(const Duration(seconds: 7), () {
        if (mounted) setState(() => _showWarning = false);
      });
    }

    if (settings.breakEveryMinutes > 0 &&
        ++_sinceBreak >= settings.breakEveryMinutes * 60) {
      _startRest();
    }
  }

  void _updateNight(KidSettings settings) {
    final night = settings.isNight(DateTime.now());
    if (night == _night) return;
    setState(() => _night = night);
    if (!_muted) {
      if (_current.isLocal) {
        _localController?.setVolume(night ? _nightVolume / 100 : 1.0);
      } else if (_current.isYoutube) {
        _player.setVolume(night ? _nightVolume : 100);
      }
    }
  }

  void _startRest() {
    _sinceBreak = 0;
    HapticFeedback.mediumImpact();
    setState(() {
      _resting = true;
      _restLeft = _breakSeconds;
    });
    _pauseActive();
  }

  void _endRest() {
    HapticFeedback.lightImpact();
    setState(() => _resting = false);
    _playActive();
  }

  Future<void> _openGames() async {
    final resume = _wantPlaying && !_resting;
    _wantPlaying = false;
    _pauseActive();
    setState(() => _state = PlayerState.paused);
    await Navigator.push(context, gamesHubRoute(returnToVideos: true));
    if (!mounted || _leaving) return;
    if (!resume) return;
    _wantPlaying = true;
    _playActive();
    setState(() => _state = PlayerState.playing);
  }

  Future<void> _exit() async {
    if (_landscape) {
      _exitLandscape();
      return;
    }
    if (!widget.lockExit) {
      _leaving = true;
      if (mounted) Navigator.pop(context);
      return;
    }
    final wasPlaying = _playing;
    _pauseActive();
    if (await requestParentPin(context, ref) && mounted) {
      _leaving = true;
      Navigator.pop(context);
    } else if (wasPlaying && !_resting) {
      _playActive();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      for (final player in _players) {
        player.pauseVideo();
      }
      _localController?.pause();
      _tiktokJs('pause');
      _usage.save();
      _stats.save();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _ghostTimer?.cancel();
    _swipeHintTimer?.cancel();
    _hideTimer?.cancel();
    _disposeLocalController();
    for (final sub in _playerSubs) {
      sub.cancel();
    }
    for (final player in _players) {
      player.close();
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
    final settings = ref.watch(kidSettingsProvider);
    final simple = settings.simpleControls && !_parentUnlocked;
    final favorites = ref.watch(kidStatsProvider.select((s) => s.favorites));
    ref.watch(watchUsageProvider);
    final secondsLeft = _secondsLeft(settings);
    final padding = MediaQuery.paddingOf(context);
    final paused = !_wantPlaying && _startedOnPage && !_holding && !_resting;
    final chrome =
        !_holding && !_resting && !_locked && !_clear && (_controlsVisible || paused);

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
            ExcludeSemantics(
              child: LayoutBuilder(
                builder: (context, c) => AnimatedBuilder(
                  animation: _pages,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(0, _followOffset(c.maxHeight)),
                    child: child,
                  ),
                  child: RepaintBoundary(
                    child: ClipRect(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (!_current.isShort)
                            RepaintBoundary(
                              child: _Backdrop(
                                key: ValueKey(_current.id),
                                video: _current,
                              ),
                            )
                          else
                            const ColoredBox(color: Colors.black),
                        for (final i in [
                          for (var j = 0; j < _poolSize; j++)
                            if (j != _active) j,
                          _active,
                        ])
                          KeyedSubtree(
                            key: ValueKey('player$i'),
                            child: Center(child: _playerBox(c.biggest, i)),
                          ),
                        if (_current.isTiktok && _tiktokController != null)
                          Center(
                            child: _tiktokBox(c.biggest),
                          ),
                        if (_current.isLocal)
                          Center(
                            child: _localVideoBox(c.biggest),
                          ),
                        IgnorePointer(
                          child: AnimatedOpacity(
                            opacity: _startedOnPage ? 0 : 1,
                            duration: const Duration(milliseconds: 200),
                            child: _VideoCard(video: _current, loading: true),
                          ),
                        ),
                        IgnorePointer(
                          child: AnimatedOpacity(
                            opacity: chrome ? 1 : 0,
                            duration: const Duration(milliseconds: 260),
                            child: _ShortInfo(video: _current),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            ),
            NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: PageView.builder(
                controller: _pages,
                scrollDirection: Axis.vertical,
                physics: _resting || _locked || _landscape
                    ? const NeverScrollableScrollPhysics()
                    : const _ShortsPhysics(),
                itemBuilder: (context, i) => ExcludeSemantics(
                  child: i == _page
                      ? LayoutBuilder(
                          builder: (context, c) => GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _onTap,
                            onDoubleTapDown: (d) =>
                                _doubleTapAt = d.localPosition,
                            onDoubleTap: () => _onDoubleTap(c.maxWidth),
                            onLongPressStart: (_) => _onHoldStart(),
                            onLongPressEnd: (_) => _onHoldEnd(),
                            onLongPressCancel: _onHoldEnd,
                            child: const SizedBox.expand(),
                          ),
                        )
                      : RepaintBoundary(
                          child: _VideoCard(video: _queue[i % _queue.length]),
                        ),
                ),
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
            if (_heartBurst > 0)
              IgnorePointer(
                child: _burstAt == null
                    ? Center(child: _HeartBurst(key: ValueKey(_heartBurst)))
                    : Stack(
                        children: [
                          Positioned(
                            left: _burstAt!.dx - 65,
                            top: _burstAt!.dy - 65,
                            child: _HeartBurst(key: ValueKey(_heartBurst)),
                          ),
                        ],
                      ),
              ),
            if (_night)
              const IgnorePointer(child: ColoredBox(color: Color(0x4D2A1400))),
            if (!chrome &&
                !_resting &&
                !_clear &&
                secondsLeft != null &&
                secondsLeft <= 5 * 60)
              Positioned(
                top: padding.top + 10,
                right: 14,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: 0.82,
                    child: _TimeBatteryPill(
                      secondsLeft: secondsLeft,
                      totalSeconds: _totalLimitSeconds(settings),
                      label: ref
                          .watch(appCopyProvider)
                          .minutesLeftShort((secondsLeft / 60).ceil()),
                    ),
                  ),
                ),
              ),
            IgnorePointer(
              ignoring: !chrome,
              child: AnimatedOpacity(
                opacity: chrome ? 1 : 0,
                duration: const Duration(milliseconds: 260),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const IgnorePointer(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          height: 150,
                          width: double.infinity,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.black45, Colors.transparent],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: padding.top + 6,
                      left: 12,
                      right: 12,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              _TopIcon(icon: AppIcons.back, onTap: _exit),
                              if (_queue.length > 1) ...[
                                const SizedBox(width: 4),
                                _Pill(
                                  text:
                                      '${(_page % _queue.length) + 1}/${_queue.length}',
                                ),
                              ],
                              const Spacer(),
                              if (secondsLeft != null) ...[
                                _TimeBatteryPill(
                                  secondsLeft: secondsLeft,
                                  totalSeconds: _totalLimitSeconds(settings),
                                  label: ref
                                      .watch(appCopyProvider)
                                      .minutesLeftShort(
                                        (secondsLeft / 60).ceil(),
                                      ),
                                ),
                                const SizedBox(width: 6),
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
                                        text: ref
                                            .watch(appCopyProvider)
                                            .kidsGamesTitle,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                              _TopIcon(icon: AppIcons.more, onTap: _openMore),
                            ],
                          ),
                          if (!_landscape &&
                              (_availableCategories.length >= 2 ||
                                  favorites.isNotEmpty ||
                                  _favoritesOnly)) ...[
                            const SizedBox(height: 8),
                            _CategoryBar(
                              categories: _availableCategories,
                              selected: _categoryFilter,
                              favoritesOnly: _favoritesOnly,
                              hasFavorites: _allVideos.any(
                                (v) => favorites.contains(v.youtubeId),
                              ),
                              arabic: ref.watch(appCopyProvider).isArabic,
                              allLabel: ref.watch(appCopyProvider).t('الكل', 'All'),
                              favoritesLabel: ref.watch(appCopyProvider).favoritesOnly,
                              onSelect: _selectCategory,
                              onFavoritesOnly: _toggleFavoritesOnly,
                            ),
                          ],
                        ],
                      ),
                    ),
                    Positioned(
                      left: 6,
                      bottom: padding.bottom + 16,
                      child: _SideRail(
                        favorite: favorites.contains(_current.youtubeId),
                        muted: _muted,
                        repeating: _repeatEnabled,
                        showRepeat: !simple,
                        showQueue: _queue.length > 1,
                        queueCount: _queue.length,
                        showLandscape: !_current.isShort,
                        landscape: _landscape,
                        onFavorite: _toggleFavorite,
                        onMute: _toggleMute,
                        onRepeat: _toggleRepeat,
                        onQueue: _openQueue,
                        onToggleLandscape: _toggleLandscape,
                      ),
                    ),
                    if (_showSwipeHint && _queue.length > 1)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: padding.bottom + 110,
                        child: IgnorePointer(
                          child: Center(
                            child: _SwipeUpHint(
                              label: ref
                                  .watch(appCopyProvider)
                                  .t('اسحب لفوق للفيديو الجاي', 'Swipe up for next'),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: padding.bottom,
              child: Opacity(
                opacity: _resting ? 0 : 1,
                child: !_startedOnPage || _state == PlayerState.buffering
                    ? const _LoadingLine()
                    : _ProgressBar(
                        position: _dragging ?? _position,
                        duration: _duration,
                        expanded: !simple && (paused || _dragging != null),
                        interactive:
                            !simple && _duration > 0 && !_resting && !_locked,
                        onDragStart: (v) =>
                            setState(() => _dragging = v * _duration),
                        onDragUpdate: (v) =>
                            setState(() => _dragging = v * _duration),
                        onDragEnd: () {
                          final target = _dragging;
                          setState(() => _dragging = null);
                          if (target != null) _seekTo(target);
                        },
                      ),
              ),
            ),
            Positioned(
              top: padding.top + 10,
              left: 16,
              right: 16,
              child: IgnorePointer(
                ignoring: !_ghostVisible,
                child: AnimatedOpacity(
                  opacity: _ghostVisible ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Center(
                    child: _locked
                        ? _HoldToUnlock(
                            onUnlocked: _toggleLock,
                            onHolding: _showGhost,
                          )
                        : _clear
                        ? _GhostButton(onTap: _toggleClear)
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
            Positioned(
              top: padding.top + 60,
              left: 16,
              right: 16,
              child: IgnorePointer(
                child: AnimatedSlide(
                  offset: _showWarning ? Offset.zero : const Offset(0, -0.4),
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutBack,
                  child: AnimatedOpacity(
                    opacity: _showWarning ? 1 : 0,
                    duration: const Duration(milliseconds: 250),
                    child: const _TimeWarning(),
                  ),
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: _resting
                  ? _EyeRest(
                      secondsLeft: _restLeft,
                      total: _breakSeconds,
                      onResume: _endRest,
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  /// Shorts fill the screen like reels (cropping the sides a little);
  /// regular videos fit the width over a blurred backdrop.
  ///
  /// Idle players stay painted at near-zero opacity: fully hidden platform views
  /// can be detached by the OS and stop buffering.
  Widget _playerBox(Size area, int index) {
    final active = _current.isYoutube && index == _active;
    final size = _videoSize(
      area,
      active ? _current.isShort : _slots[index]?.isShort ?? _current.isShort,
    );
    return Opacity(
      opacity: active ? 1 : 0.01,
      child: OverflowBox(
        maxWidth: size.width,
        maxHeight: size.height,
        child: SizedBox.fromSize(
          size: size,
          child: IgnorePointer(
            child: WebViewWidget(controller: _players[index].webViewController),
          ),
        ),
      ),
    );
  }

  Widget _tiktokBox(Size area) {
    final size = _videoSize(area, true);
    return OverflowBox(
      maxWidth: size.width,
      maxHeight: size.height,
      child: SizedBox.fromSize(
        size: size,
        child: IgnorePointer(
          child: WebViewWidget(controller: _tiktokController!),
        ),
      ),
    );
  }

  Widget _localVideoBox(Size area) {
    final c = _localController;
    if (_localBroken) {
      return Center(
        child: _Pill(emoji: '😕', text: currentAppCopy().videoWontPlay),
      );
    }
    if (c == null || !c.value.isInitialized) {
      return const SizedBox.shrink();
    }
    final fit = _current.isShort ? BoxFit.cover : BoxFit.contain;
    return SizedBox.fromSize(
      size: area,
      child: FittedBox(
        fit: fit,
        clipBehavior: Clip.hardEdge,
        child: SizedBox.fromSize(
          size: c.value.size,
          child: VideoPlayer(c),
        ),
      ),
    );
  }
}
