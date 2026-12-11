import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_popups.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/motion.dart';
import '../../kids/logic/stars_provider.dart';
import '../../settings/logic/app_language_provider.dart';
import '../data/color_by_numbers_scenes.dart';
import '../logic/kid_art_store.dart';
import 'coloring_studio_widgets.dart';

void openColorByNumbers(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const ColorByNumbersScreen()),
  );
}

const _arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

String _numLabel(int n, {required bool arabic}) {
  if (!arabic) return '$n';
  return '$n'
      .split('')
      .map((c) => _arabicDigits[int.tryParse(c) ?? 0])
      .join();
}

/// Interactive Color-by-Numbers studio with 12 realistic shaded illustrations,
/// pinch-to-zoom, live gallery picker, and Arabic/English numerals.
class ColorByNumbersScreen extends ConsumerStatefulWidget {
  const ColorByNumbersScreen({super.key});

  @override
  ConsumerState<ColorByNumbersScreen> createState() =>
      _ColorByNumbersScreenState();
}

class _ColorByNumbersScreenState extends ConsumerState<ColorByNumbersScreen> {
  int _sceneIndex = 0;
  int _selectedNumber = 1;
  final Set<String> _filled = {};
  var _filledVersion = 0;
  final Set<String> _completedScenes = {};
  String? _hintRegionId;
  final _artKey = GlobalKey();
  final _zoomController = TransformationController();

  NumberScene get _scene => colorByNumbersScenes[_sceneIndex];

  @override
  void dispose() {
    _zoomController.dispose();
    super.dispose();
  }

  Future<void> _saveToFridge(AppCopy copy) async {
    await WidgetsBinding.instance.endOfFrame;
    final png = await captureBoundaryPng(_artKey);
    if (png == null) return;
    try {
      await ref.read(kidArtProvider.notifier).save(
            png: png,
            key: 'numbers_${_scene.id}',
            title: copy.t(_scene.titleAr, _scene.titleEn),
            source: KidArtSource.numbers,
          );
    } catch (_) {}
  }

  void _selectScene(int index) {
    final total = colorByNumbersScenes.length;
    var next = index % total;
    if (next < 0) next += total;
    HapticFeedback.selectionClick();
    _zoomController.value = Matrix4.identity();
    setState(() {
      _sceneIndex = next;
      _filled.clear();
      _filledVersion++;
      _selectedNumber = colorByNumbersScenes[next].palette.keys.first;
      _hintRegionId = null;
    });
  }

  Future<void> _confirmReset() async {
    if (_filled.isEmpty) return;
    final copy = ref.read(appCopyProvider);
    final ok = await showAppConfirm(
      context,
      title: copy.t('نبدأ الرسمة من الأول؟', 'Start this drawing over?'),
      message: copy.t(_scene.titleAr, _scene.titleEn),
      confirm: copy.t('ابدأ من جديد', 'Reset'),
      cancel: copy.cancel,
      destructive: true,
      icon: AppIcons.retry,
    );
    if (!ok || !mounted) return;
    _zoomController.value = Matrix4.identity();
    setState(() {
      _filled.clear();
      _filledVersion++;
      _selectedNumber = _scene.palette.keys.first;
      _hintRegionId = null;
    });
  }

  Future<void> _openGallery() async {
    HapticFeedback.selectionClick();
    final picked = await showAppBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SceneGallerySheet(
        scenes: colorByNumbersScenes,
        currentIndex: _sceneIndex,
        completedIds: _completedScenes,
        arabic: ref.read(appCopyProvider).isArabic,
      ),
    );
    if (picked != null && picked != _sceneIndex && mounted) {
      _selectScene(picked);
    }
  }

  void _showHint() {
    HapticFeedback.selectionClick();
    final target = _scene.regions
        .where((r) => !_filled.contains(r.id) && r.number == _selectedNumber)
        .firstOrNull;
    if (target != null) {
      setState(() => _hintRegionId = target.id);
      return;
    }
    final anyLeft = _scene.regions
        .where((r) => !_filled.contains(r.id))
        .firstOrNull;
    if (anyLeft != null) {
      setState(() {
        _selectedNumber = anyLeft.number;
        _hintRegionId = anyLeft.id;
      });
    }
  }

  Future<void> _onTapCanvas(Offset pos, Size size) async {
    final copy = ref.read(appCopyProvider);
    final paths = _scene.cachedPathsFor(size);
    for (var i = _scene.regions.length - 1; i >= 0; i--) {
      final r = _scene.regions[i];
      if (!paths[i].contains(pos)) continue;
      if (_filled.contains(r.id)) return;

      if (r.number == _selectedNumber) {
        HapticFeedback.mediumImpact();
        setState(() {
          _filled.add(r.id);
          _filledVersion++;
          if (_hintRegionId == r.id) _hintRegionId = null;
        });

        final moreOfCurrent = _scene.regions.any(
          (x) => x.number == _selectedNumber && !_filled.contains(x.id),
        );
        if (!moreOfCurrent) {
          final nextLeft = _scene.regions
              .where((x) => !_filled.contains(x.id))
              .firstOrNull;
          if (nextLeft != null) {
            setState(() => _selectedNumber = nextLeft.number);
          }
        }

        if (_filled.length == _scene.regions.length) {
          _completedScenes.add(_scene.id);
          HapticFeedback.heavyImpact();
          await _saveToFridge(copy);
          try {
            await ref
                .read(starsProvider.notifier)
                .give(copy.t('لوّن بالأرقام 🔢', 'Color by Numbers 🔢'));
          } catch (_) {}
          if (!mounted) return;
          showAppToast(
            context,
            copy.t(
              'برافو يا فنان! لوحة واقعية رائعة — كسبت نجمة 🎉⭐',
              'Awesome artist! Realistic masterpiece — you earned a star 🎉⭐',
            ),
            icon: AppIcons.sparkle,
            tone: AppToastTone.success,
            celebrate: true,
          );
        }
      } else {
        HapticFeedback.lightImpact();
        showAppToast(
          context,
          copy.t(
            'اختار لون رقم ${_numLabel(r.number, arabic: true)} الأول 🎨',
            'Pick color #${r.number} first 🎨',
          ),
          icon: AppIcons.info,
        );
      }
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final scene = _scene;
    final doneCount = _filled.length;
    final total = scene.regions.length;
    final dark = isDarkOf(context);

    return Scaffold(
      body: DoodleStudioBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
                child: Row(
                  children: [
                    _RoundBadgeBtn(
                      icon: AppIcons.back,
                      color: const Color(0xFF7CB342),
                      onTap: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Pressable(
                        onTap: _openGallery,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    ar ? scene.titleAr : scene.titleEn,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 17.5,
                                      fontWeight: FontWeight.w900,
                                      color: dark
                                          ? inkOf(context)
                                          : const Color(0xFF4A3418),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 20,
                                  color: dark
                                      ? mutedInkOf(context)
                                      : const Color(0xFF7B6B56),
                                ),
                              ],
                            ),
                            Text(
                              '${ar ? scene.categoryAr : scene.categoryEn} • $doneCount/$total • ${_sceneIndex + 1}/${colorByNumbersScenes.length}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: dark
                                    ? mutedInkOf(context)
                                    : const Color(0xFF7B6B56),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    _RoundBadgeBtn(
                      icon: Icons.grid_view_rounded,
                      color: const Color(0xFF7E57C2),
                      onTap: _openGallery,
                    ),
                    const SizedBox(width: 6),
                    _RoundBadgeBtn(
                      icon: Icons.search_rounded,
                      color: const Color(0xFFFFB703),
                      onTap: _showHint,
                    ),
                    if (_filled.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      _RoundBadgeBtn(
                        icon: AppIcons.retry,
                        color: const Color(0xFFE57373),
                        onTap: _confirmReset,
                      ),
                    ],
                    const SizedBox(width: 6),
                    _RoundBadgeBtn(
                      icon: Icons.arrow_back_rounded,
                      color: const Color(0xFF42A5F5),
                      onTap: () => _selectScene(_sceneIndex - 1),
                    ),
                    const SizedBox(width: 5),
                    _RoundBadgeBtn(
                      icon: Icons.arrow_forward_rounded,
                      color: const Color(0xFF42A5F5),
                      onTap: () => _selectScene(_sceneIndex + 1),
                    ),
                  ],
                ),
              ),

              // Realistic Shaded Numbered Canvas (with pinch-to-zoom)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final side = constraints.biggest.shortestSide;
                      final canvasSize = Size(side, side);
                      return Center(
                        child: Container(
                          width: canvasSize.width,
                          height: canvasSize.height,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFCFBF8),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: dark
                                  ? hairlineOf(context)
                                  : Colors.white,
                              width: 5,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x222A1E3C),
                                blurRadius: 26,
                                offset: Offset(0, 12),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(25),
                            child: InteractiveViewer(
                              transformationController: _zoomController,
                              minScale: 1.0,
                              maxScale: 2.6,
                              child: GestureDetector(
                                onTapDown: (d) =>
                                    _onTapCanvas(d.localPosition, canvasSize),
                                child: RepaintBoundary(
                                  key: _artKey,
                                  child: CustomPaint(
                                    size: canvasSize,
                                    painter: _ColorByNumberPainter(
                                      scene: scene,
                                      filled: _filled,
                                      filledVersion: _filledVersion,
                                      selectedNumber: _selectedNumber,
                                      hintRegionId: _hintRegionId,
                                      arabic: ar,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Numbered Color Palette Dock
              Container(
                margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: dark
                      ? const Color(0xEE221D2E)
                      : Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(26),
                  border: dark
                      ? Border.all(color: hairlineOf(context))
                      : null,
                  boxShadow: [
                    BoxShadow(
                      color: dark
                          ? const Color(0x48000000)
                          : const Color(0x182A1E3C),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final entry in scene.palette.entries)
                      _NumberColorDot(
                        number: _numLabel(entry.key, arabic: ar),
                        color: entry.value,
                        selected: _selectedNumber == entry.key,
                        completed: scene.regions
                            .where((r) => r.number == entry.key)
                            .every((r) => _filled.contains(r.id)),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _selectedNumber = entry.key;
                            _hintRegionId = null;
                          });
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorByNumberPainter extends CustomPainter {
  const _ColorByNumberPainter({
    required this.scene,
    required this.filled,
    this.filledVersion = 0,
    required this.selectedNumber,
    required this.hintRegionId,
    required this.arabic,
    this.previewMode = false,
  });

  final NumberScene scene;
  final Set<String> filled;
  final int filledVersion;
  final int selectedNumber;
  final String? hintRegionId;
  final bool arabic;
  final bool previewMode;

  @override
  void paint(Canvas canvas, Size size) {
    // Warm art-paper canvas base
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFCFBF8),
    );

    final scaleFactor = (size.width / 360).clamp(0.45, 1.35);
    final paths = scene.cachedPathsFor(size);

    for (var i = 0; i < scene.regions.length; i++) {
      final r = scene.regions[i];
      final path = paths[i];
      final isFilled = previewMode || filled.contains(r.id);
      final isHint = !previewMode && hintRegionId == r.id;
      final isCurrentNum = !isFilled && r.number == selectedNumber;
      final color = scene.palette[r.number] ?? Colors.blue;

      if (isFilled) {
        paintShadedRegion(canvas, path, color, r.shade);
      } else {
        canvas.drawPath(
          path,
          Paint()
            ..color = isHint
                ? color.withValues(alpha: 0.36)
                : isCurrentNum
                ? color.withValues(alpha: 0.13)
                : const Color(0xFFFCFBF8),
        );
      }

      // Crisp realistic illustration contour ink
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (isHint
                  ? 3.8
                  : previewMode
                  ? 1.4
                  : isFilled
                  ? 1.8
                  : 2.1) *
              scaleFactor
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..color = isHint
              ? color
              : const Color(0xFF2A2320).withValues(
                  alpha: isFilled ? 0.62 : 0.85,
                ),
      );
    }

    // Draw realistic fine-art details (eyes, feathers, ripples, veins, architecture)
    scene.drawDetails(canvas, size, filled);

    // Draw numbers cleanly above all fills and fine-art details for unfilled regions
    if (!previewMode) {
      for (final r in scene.regions) {
        if (filled.contains(r.id)) continue;
        final isCurrentNum = r.number == selectedNumber;
        final isHint = hintRegionId == r.id;
        final accentColor = scene.palette[r.number] ?? const Color(0xFF2A2320);
        final readableColor = accentColor.computeLuminance() > 0.72
            ? const Color(0xFF2A2320)
            : accentColor;
        final fontSize =
            ((isCurrentNum || isHint ? 18.0 : 15.0) * r.labelScale * scaleFactor)
                .clamp(10.0, 22.0);
        final tp = TextPainter(
          text: TextSpan(
            text: _numLabel(r.number, arabic: arabic),
            style: TextStyle(
              fontFamily: appFont,
              color: isCurrentNum || isHint
                  ? readableColor
                  : const Color(0xFF524B47),
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              height: 1.0,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        final center = Offset(
          r.labelPos.dx * size.width,
          r.labelPos.dy * size.height,
        );
        final badgeR = (fontSize * 0.72).clamp(8.5, 16.0);
        canvas.drawCircle(
          center,
          badgeR,
          Paint()
            ..color = isCurrentNum || isHint
                ? Colors.white.withValues(alpha: 0.94)
                : Colors.white.withValues(alpha: 0.78),
        );
        if (isCurrentNum || isHint) {
          canvas.drawCircle(
            center,
            badgeR,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6
              ..color = readableColor.withValues(alpha: 0.75),
          );
        }
        tp.paint(
          canvas,
          Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ColorByNumberPainter old) =>
      old.scene.id != scene.id ||
      old.filledVersion != filledVersion ||
      old.selectedNumber != selectedNumber ||
      old.hintRegionId != hintRegionId ||
      old.arabic != arabic ||
      old.previewMode != previewMode;
}

class _SceneGallerySheet extends StatelessWidget {
  const _SceneGallerySheet({
    required this.scenes,
    required this.currentIndex,
    required this.completedIds,
    required this.arabic,
  });

  final List<NumberScene> scenes;
  final int currentIndex;
  final Set<String> completedIds;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final brand = brandOf(context);
    final dark = isDarkOf(context);
    return Container(
      height: MediaQuery.sizeOf(context).height * 0.80,
      decoration: sheetCardDecorationOf(context, background: pageBgOf(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          const AppSheetDragHandle(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        arabic
                            ? 'اختار لوحة للتلوين 🎨'
                            : 'Choose a Painting 🎨',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          color: inkOf(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        arabic
                            ? '${scenes.length} لوحة واقعية بالأرقام'
                            : '${scenes.length} realistic numbered illustrations',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: mutedInkOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Pressable(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: cardColorOf(context),
                      shape: BoxShape.circle,
                      border: Border.all(color: hairlineOf(context)),
                    ),
                    child: Icon(AppIcons.close, size: 20, color: mutedInkOf(context)),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: EdgeInsets.fromLTRB(
                16,
                4,
                16,
                MediaQuery.paddingOf(context).bottom + 20,
              ),
              physics: const BouncingScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.86,
              ),
              itemCount: scenes.length,
              itemBuilder: (ctx, i) {
                final s = scenes[i];
                final active = i == currentIndex;
                final done = completedIds.contains(s.id);
                return Pressable(
                  onTap: () => Navigator.pop(ctx, i),
                  child: Container(
                    decoration: BoxDecoration(
                      color: cardColorOf(ctx),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: active ? brand : hairlineOf(ctx),
                        width: active ? 2.4 : 1.1,
                      ),
                      boxShadow: softShadowOf(ctx),
                    ),
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(15),
                                child: CustomPaint(
                                  painter: _ColorByNumberPainter(
                                    scene: s,
                                    filled: const {},
                                    selectedNumber: 1,
                                    hintRegionId: null,
                                    arabic: arabic,
                                    previewMode: true,
                                  ),
                                ),
                              ),
                              if (done)
                                PositionedDirectional(
                                  top: 6,
                                  end: 6,
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: successOf(ctx),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 1.5),
                                    ),
                                    child: const Icon(
                                      AppIcons.check,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          arabic ? s.titleAr : s.titleEn,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: active ? brand : inkOf(ctx),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${arabic ? s.categoryAr : s.categoryEn} • ${s.palette.length} ${arabic ? 'ألوان' : 'colors'}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: dark ? mutedInkOf(ctx) : mutedInkOf(ctx),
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
    );
  }
}

class _NumberColorDot extends StatelessWidget {
  const _NumberColorDot({
    required this.number,
    required this.color,
    required this.selected,
    required this.completed,
    required this.onTap,
  });

  final String number;
  final Color color;
  final bool selected;
  final bool completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isLightSwatch = color.computeLuminance() > 0.68;
    final fg = isLightSwatch ? const Color(0xFF2B2440) : Colors.white;
    final dark = isDarkOf(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 180),
        scale: selected ? 1.14 : 1.0,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected
                  ? (dark ? Colors.white : const Color(0xFF2B2440))
                  : isLightSwatch
                  ? const Color(0xFFBDB5AD)
                  : (dark ? Colors.white.withValues(alpha: 0.4) : Colors.white),
              width: selected ? 3.0 : 2.0,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: selected ? 0.45 : 0.22),
                blurRadius: selected ? 14 : 6,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: completed
              ? Icon(Icons.check_rounded, color: fg, size: 22)
              : Text(
                  number,
                  style: TextStyle(
                    fontFamily: appFont,
                    color: fg,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
        ),
      ),
    );
  }
}

class _RoundBadgeBtn extends StatelessWidget {
  const _RoundBadgeBtn({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(color, Colors.white, 0.22)!, color],
          ),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.0),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 19),
      ),
    );
  }
}
