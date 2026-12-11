import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/app_popups.dart';
import '../../../../core/ui/app_toast.dart';
import '../../../../core/ui/motion.dart';
import '../../../coloring/logic/kid_art_store.dart';
import '../../../profiles/data/profile.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/stars_provider.dart';
import '../data/dress_game.dart';
import 'dress_doll_painter.dart';
import 'kids_play_frame.dart';

const _wideWidth = 600.0;
const _maxWidth = 880.0;

/// Professional kids fashion dress-up boutique with Boy / Girl switcher,
/// 9 wardrobe categories (65+ fitted items), 10 ready-made style ideas,
/// skin & hair customization, surprise shuffle, and fridge photo snapshot.
class DressGameScreen extends ConsumerStatefulWidget {
  const DressGameScreen({super.key});

  @override
  ConsumerState<DressGameScreen> createState() => _DressGameScreenState();
}

class _DressGameScreenState extends ConsumerState<DressGameScreen>
    with SingleTickerProviderStateMixin {
  var _outfit = const DollOutfit();
  var _activeSlot = DressSlot.hat;
  var _skinIndex = 1;
  var _hairColorIndex = 0;
  var _savingPhoto = false;
  late bool _isBoy;
  final _stageKey = GlobalKey();
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );

  @override
  void initState() {
    super.initState();
    final kid = ref.read(profilesProvider)[ProfileId.kid];
    _isBoy = kid?.kidGender == KidGender.boy;
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  Color get _skinColor => Color(dollSkinTones[_skinIndex]);
  Color get _hairColor => Color(dollHairColors[_hairColorIndex]);

  void _triggerPop() {
    if (!reduceMotion(context)) _pop.forward(from: 0);
  }

  void _tap(DressPiece piece) {
    HapticFeedback.selectionClick();
    setState(() => _outfit = _outfit.toggle(piece));
    _triggerPop();
  }

  void _setGender(bool boy) {
    if (_isBoy == boy) return;
    HapticFeedback.selectionClick();
    setState(() {
      _isBoy = boy;
      // Clear mismatched hair override so switching gender shows a natural default.
      _outfit = _outfit.copyWith(hairId: () => null);
    });
    _triggerPop();
  }

  void _cycleSkin() {
    HapticFeedback.selectionClick();
    setState(() => _skinIndex = (_skinIndex + 1) % dollSkinTones.length);
    _triggerPop();
  }

  void _cycleHairColor() {
    HapticFeedback.selectionClick();
    setState(() => _hairColorIndex = (_hairColorIndex + 1) % dollHairColors.length);
    _triggerPop();
  }

  void _surprise() {
    HapticFeedback.mediumImpact();
    setState(() => _outfit = DollOutfit.random(isBoy: _isBoy));
    _triggerPop();
  }

  void _reset() {
    HapticFeedback.lightImpact();
    setState(() => _outfit = const DollOutfit());
    _triggerPop();
  }

  Future<void> _openLookbook() async {
    HapticFeedback.selectionClick();
    final ar = ref.read(appCopyProvider).isArabic;
    final picked = await showAppBottomSheet<DressPreset>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _LookbookSheet(
        arabic: ar,
        skinColor: _skinColor,
        hairColor: _hairColor,
      ),
    );
    if (picked == null || !mounted) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _isBoy = picked.isBoy;
      _outfit = picked.outfit;
    });
    _triggerPop();
    showAppToast(
      context,
      ar ? 'ستايل ${picked.ar} جاهز! ✨' : '${picked.en} look applied! ✨',
      emoji: picked.emoji,
      celebrate: true,
    );
  }

  Future<void> _snapToFridge() async {
    if (_savingPhoto) return;
    final copy = ref.read(appCopyProvider);
    setState(() => _savingPhoto = true);
    HapticFeedback.heavyImpact();
    try {
      await WidgetsBinding.instance.endOfFrame;
      final png = await captureBoundaryPng(_stageKey, pixelRatio: 2.2);
      if (png == null) return;
      await ref.read(kidArtProvider.notifier).save(
            png: png,
            key: 'dress_${DateTime.now().millisecondsSinceEpoch}',
            title: copy.t('ستايل الدمية 👗', 'Fashion Doll Look 👗'),
            source: KidArtSource.studio,
          );
      try {
        await ref
            .read(starsProvider.notifier)
            .give(copy.t('تصميم أزياء 👗', 'Fashion Designer 👗'));
      } catch (_) {}
      if (!mounted) return;
      showAppToast(
        context,
        copy.t(
          'اتحفظت صورة الستايل على التلاجة + نجمة! 📸⭐',
          'Outfit photo saved to the fridge + star! 📸⭐',
        ),
        icon: AppIcons.camera,
        tone: AppToastTone.success,
        celebrate: true,
      );
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        copy.t('معرفناش نحفظ الصورة دلوقتي', 'Could not save the photo right now'),
        icon: AppIcons.warning,
        tone: AppToastTone.warning,
      );
    } finally {
      if (mounted) setState(() => _savingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final accent = ref.watch(kidAccentProvider);

    final topBar = _BoutiqueTopBar(
      isBoy: _isBoy,
      arabic: ar,
      hasAny: _outfit.hasAny,
      savingPhoto: _savingPhoto,
      onGender: _setGender,
      onLookbook: _openLookbook,
      onSurprise: _surprise,
      onSnap: _snapToFridge,
      onReset: _outfit.hasAny ? _reset : null,
    );

    final stage = _DollStage(
      stageKey: _stageKey,
      outfit: _outfit,
      isBoy: _isBoy,
      skinColor: _skinColor,
      hairColor: _hairColor,
      pop: _pop,
      arabic: ar,
      onCycleSkin: _cycleSkin,
      onCycleHairColor: _cycleHairColor,
    );

    return KidsPlayFrame(
      title: copy.t('بوتيك تلبيس الدمية', 'Fashion Dress Up'),
      world: GameWorld.boutique,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= _wideWidth;
          final width = constraints.maxWidth > _maxWidth
              ? _maxWidth
              : constraints.maxWidth;
          final body = wide
              ? _WideDressLayout(
                  topBar: topBar,
                  stage: stage,
                  outfit: _outfit,
                  activeSlot: _activeSlot,
                  accent: accent,
                  arabic: ar,
                  onSelectSlot: (s) {
                    HapticFeedback.selectionClick();
                    setState(() => _activeSlot = s);
                  },
                  onTapPiece: _tap,
                )
              : _PhoneDressLayout(
                  topBar: topBar,
                  stage: stage,
                  outfit: _outfit,
                  activeSlot: _activeSlot,
                  accent: accent,
                  arabic: ar,
                  maxHeight: constraints.maxHeight,
                  onSelectSlot: (s) {
                    HapticFeedback.selectionClick();
                    setState(() => _activeSlot = s);
                  },
                  onTapPiece: _tap,
                );
          return Center(
            child: SizedBox(
              width: width,
              height: constraints.maxHeight,
              child: body,
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// TOP CONTROL BAR (Girl/Boy + Lookbook Ideas + Random + Camera + Reset)
// ---------------------------------------------------------------------------
class _BoutiqueTopBar extends StatelessWidget {
  const _BoutiqueTopBar({
    required this.isBoy,
    required this.arabic,
    required this.hasAny,
    required this.savingPhoto,
    required this.onGender,
    required this.onLookbook,
    required this.onSurprise,
    required this.onSnap,
    required this.onReset,
  });

  final bool isBoy;
  final bool arabic;
  final bool hasAny;
  final bool savingPhoto;
  final ValueChanged<bool> onGender;
  final VoidCallback onLookbook;
  final VoidCallback onSurprise;
  final VoidCallback onSnap;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final surface = cardColorOf(context).withValues(alpha: dark ? 0.92 : 0.94);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Girl / Boy switcher
          Container(
            padding: const EdgeInsets.all(3.5),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: hairlineOf(context)),
              boxShadow: softShadowOf(context),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _GenderPill(
                  emoji: '👧',
                  label: arabic ? 'بنت' : 'Girl',
                  selected: !isBoy,
                  color: const Color(0xFFEC5B8E),
                  onTap: () => onGender(false),
                ),
                const SizedBox(width: 3),
                _GenderPill(
                  emoji: '👦',
                  label: arabic ? 'ولد' : 'Boy',
                  selected: isBoy,
                  color: const Color(0xFF4B8FE8),
                  onTap: () => onGender(true),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Curated Style Ideas (Lookbook)
          _QuickPillBtn(
            emoji: '✨',
            label: arabic ? 'أفكار' : 'Ideas',
            color: const Color(0xFF8B5CF6),
            onTap: onLookbook,
          ),
          const SizedBox(width: 6),
          // Surprise Shuffle
          _QuickPillBtn(
            emoji: '🎲',
            label: arabic ? 'عشوائي' : 'Mix',
            color: const Color(0xFFF59E0B),
            onTap: onSurprise,
          ),
          const SizedBox(width: 6),
          // Snap Photo to Fridge
          _QuickPillBtn(
            icon: AppIcons.camera,
            label: savingPhoto
                ? (arabic ? '...' : '...')
                : (arabic ? 'تصوير' : 'Snap'),
            color: const Color(0xFF10B981),
            onTap: onSnap,
          ),
          if (hasAny && onReset != null) ...[
            const SizedBox(width: 6),
            _QuickPillBtn(
              icon: AppIcons.retry,
              label: arabic ? 'مسح' : 'Reset',
              color: const Color(0xFF64748B),
              subtle: true,
              onTap: onReset!,
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickPillBtn extends StatelessWidget {
  const _QuickPillBtn({
    this.emoji,
    this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.subtle = false,
  });

  final String? emoji;
  final IconData? icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool subtle;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: subtle ? cardColorOf(context) : color,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: subtle
                ? hairlineOf(context)
                : Colors.white.withValues(alpha: 0.35),
          ),
          boxShadow: [
            BoxShadow(
              color: (subtle ? Colors.black : color).withValues(alpha: 0.18),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (emoji != null)
              Text(emoji!, style: const TextStyle(fontSize: 14))
            else if (icon != null)
              Icon(
                icon,
                size: 16,
                color: subtle ? mutedInkOf(context) : Colors.white,
              ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontFamily: appFont,
                color: subtle ? mutedInkOf(context) : Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GenderPill extends StatelessWidget {
  const _GenderPill({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String emoji;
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
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontFamily: appFont,
                color: selected ? Colors.white : mutedInkOf(context),
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// DOLL STUDIO STAGE (with Portrait Frame + Skin & Hair Color Cyclers)
// ---------------------------------------------------------------------------
class _DollStage extends StatelessWidget {
  const _DollStage({
    required this.stageKey,
    required this.outfit,
    required this.isBoy,
    required this.skinColor,
    required this.hairColor,
    required this.pop,
    required this.arabic,
    required this.onCycleSkin,
    required this.onCycleHairColor,
  });

  final GlobalKey stageKey;
  final DollOutfit outfit;
  final bool isBoy;
  final Color skinColor;
  final Color hairColor;
  final Animation<double> pop;
  final bool arabic;
  final VoidCallback onCycleSkin;
  final VoidCallback onCycleHairColor;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final h = constraints.maxHeight;
        final w = constraints.maxWidth;
        final stageH = math.min(h * 0.94, w * 1.15).clamp(160.0, 440.0);
        final stageW = math.min(w * 0.92, stageH * 0.84).clamp(150.0, 380.0);

        return Center(
          child: SizedBox(
            width: stageW,
            height: stageH,
            child: Stack(
              children: [
                // Studio Portrait Frame
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: dark ? hairlineOf(context) : Colors.white,
                        width: 4,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1F243047),
                          blurRadius: 24,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: RepaintBoundary(
                        key: stageKey,
                        child: AnimatedBuilder(
                          animation: pop,
                          builder: (context, child) {
                            final s = 1.0 + math.sin(pop.value * math.pi) * 0.04;
                            return Transform.scale(scale: s, child: child);
                          },
                          child: CustomPaint(
                            size: Size(stageW, stageH),
                            painter: RealisticDollPainter(
                              outfit: outfit,
                              isBoy: isBoy,
                              skinColor: skinColor,
                              hairColor: hairColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Quick Skin & Hair Color Dots tucked cleanly at top corner
                PositionedDirectional(
                  top: 10,
                  end: 10,
                  child: Column(
                    children: [
                      _ToneDotButton(
                        color: skinColor,
                        tooltip: arabic ? 'لون البشرة' : 'Skin tone',
                        icon: Icons.face_rounded,
                        onTap: onCycleSkin,
                      ),
                      const SizedBox(height: 6),
                      _ToneDotButton(
                        color: hairColor,
                        tooltip: arabic ? 'لون الشعر' : 'Hair color',
                        icon: Icons.auto_awesome_rounded,
                        onTap: onCycleHairColor,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ToneDotButton extends StatelessWidget {
  const _ToneDotButton({
    required this.color,
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final Color color;
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final light = color.computeLuminance() > 0.55;
    return Tooltip(
      message: tooltip,
      child: Pressable(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Icon(
            icon,
            size: 15,
            color: light ? const Color(0xFF4A3728) : Colors.white,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// PHONE & WIDE RESPONSIVE LAYOUTS
// ---------------------------------------------------------------------------
class _PhoneDressLayout extends StatelessWidget {
  const _PhoneDressLayout({
    required this.topBar,
    required this.stage,
    required this.outfit,
    required this.activeSlot,
    required this.accent,
    required this.arabic,
    required this.maxHeight,
    required this.onSelectSlot,
    required this.onTapPiece,
  });

  final Widget topBar;
  final Widget stage;
  final DollOutfit outfit;
  final DressSlot activeSlot;
  final Color accent;
  final bool arabic;
  final double maxHeight;
  final ValueChanged<DressSlot> onSelectSlot;
  final ValueChanged<DressPiece> onTapPiece;

  @override
  Widget build(BuildContext context) {
    final compact = maxHeight < 520;
    final items = dressPiecesFor(activeSlot);
    final dockH = compact ? 132.0 : 158.0;

    return Column(
      children: [
        topBar,
        const SizedBox(height: 6),
        Expanded(child: stage),
        const SizedBox(height: 8),
        // Categorized Boutique Wardrobe Dock
        Container(
          height: dockH,
          decoration: BoxDecoration(
            color: cardColorOf(context).withValues(alpha: 0.96),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: hairlineOf(context))),
            boxShadow: const [
              BoxShadow(
                color: Color(0x18243047),
                blurRadius: 20,
                offset: Offset(0, -6),
              ),
            ],
          ),
          child: Column(
            children: [
              const SizedBox(height: 8),
              SizedBox(
                height: 36,
                child: _CategoryStrip(
                  outfit: outfit,
                  activeSlot: activeSlot,
                  accent: accent,
                  arabic: arabic,
                  onSelect: onSelectSlot,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.separated(
                  primary: false,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 9),
                  itemBuilder: (context, index) {
                    final piece = items[index];
                    return _PieceButton(
                      piece: piece,
                      width: compact ? 78 : 88,
                      height: compact ? 74 : 92,
                      wearing: outfit.wearing(piece.id),
                      accent: accent,
                      label: piece.label(arabic),
                      onTap: () => onTapPiece(piece),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WideDressLayout extends StatelessWidget {
  const _WideDressLayout({
    required this.topBar,
    required this.stage,
    required this.outfit,
    required this.activeSlot,
    required this.accent,
    required this.arabic,
    required this.onSelectSlot,
    required this.onTapPiece,
  });

  final Widget topBar;
  final Widget stage;
  final DollOutfit outfit;
  final DressSlot activeSlot;
  final Color accent;
  final bool arabic;
  final ValueChanged<DressSlot> onSelectSlot;
  final ValueChanged<DressPiece> onTapPiece;

  @override
  Widget build(BuildContext context) {
    final items = dressPiecesFor(activeSlot);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
      child: Column(
        children: [
          topBar,
          const SizedBox(height: 10),
          Expanded(
            child: Row(
              children: [
                Expanded(child: stage),
                const SizedBox(width: 14),
                SizedBox(
                  width: 330,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cardColorOf(context).withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: hairlineOf(context)),
                      boxShadow: softShadowOf(context),
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 36,
                          child: _CategoryStrip(
                            outfit: outfit,
                            activeSlot: activeSlot,
                            accent: accent,
                            arabic: arabic,
                            onSelect: onSelectSlot,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: GridView.builder(
                            primary: false,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  mainAxisSpacing: 9,
                                  crossAxisSpacing: 9,
                                  childAspectRatio: 0.90,
                                ),
                            itemCount: items.length,
                            itemBuilder: (context, index) {
                              final piece = items[index];
                              return _PieceButton(
                                piece: piece,
                                width: 92,
                                height: 92,
                                wearing: outfit.wearing(piece.id),
                                accent: accent,
                                label: piece.label(arabic),
                                onTap: () => onTapPiece(piece),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({
    required this.outfit,
    required this.activeSlot,
    required this.accent,
    required this.arabic,
    required this.onSelect,
  });

  final DollOutfit outfit;
  final DressSlot activeSlot;
  final Color accent;
  final bool arabic;
  final ValueChanged<DressSlot> onSelect;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      primary: false,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: DressSlot.values.length,
      separatorBuilder: (_, _) => const SizedBox(width: 6),
      itemBuilder: (context, i) {
        final slot = DressSlot.values[i];
        final selected = slot == activeSlot;
        final hasWorn = outfit.idFor(slot) != null;
        return GestureDetector(
          onTap: () => onSelect(slot),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: selected
                  ? accent
                  : chipColorOf(context),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: selected ? accent : hairlineOf(context),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(slot.emoji, style: const TextStyle(fontSize: 13.5)),
                const SizedBox(width: 4),
                Text(
                  slot.label(arabic),
                  style: TextStyle(
                    fontFamily: appFont,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : inkOf(context),
                  ),
                ),
                if (hasWorn && !selected) ...[
                  const SizedBox(width: 4),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PieceButton extends StatelessWidget {
  const _PieceButton({
    required this.piece,
    required this.width,
    required this.height,
    required this.wearing,
    required this.accent,
    required this.label,
    required this.onTap,
  });

  final DressPiece piece;
  final double width;
  final double height;
  final bool wearing;
  final Color accent;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final argb = piece.argb;
    final dark = isDarkOf(context);
    final isColorChip = piece.slot == DressSlot.color && argb != null;
    final isSceneChip = piece.slot == DressSlot.scene && argb != null;

    return Semantics(
      button: true,
      selected: wearing,
      label: label,
      child: Pressable(
        key: ValueKey('dress-${piece.id}'),
        onTap: onTap,
        child: AnimatedContainer(
          duration: Duration(milliseconds: reduceMotion(context) ? 0 : 180),
          width: width,
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: wearing
                ? accent.withValues(alpha: dark ? 0.24 : 0.14)
                : (dark ? chipColorOf(context) : const Color(0xFFFAF7F2)),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: wearing ? accent : hairlineOf(context),
              width: wearing ? 2.4 : 1.3,
            ),
            boxShadow: wearing
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isColorChip)
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(argb),
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: [
                      BoxShadow(
                        color: Color(argb).withValues(alpha: 0.4),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                )
              else if (isSceneChip)
                Container(
                  width: 38,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Color(argb),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: Text(piece.emoji, style: const TextStyle(fontSize: 18)),
                )
              else
                EmojiIcon(piece.emoji, size: 32),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: appFont,
                  color: wearing ? accent : inkOf(context),
                  fontSize: 11.5,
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

// ---------------------------------------------------------------------------
// CURATED LOOKBOOK SHEET (10 Ready-Made Style Ideas with Live Mini Previews!)
// ---------------------------------------------------------------------------
class _LookbookSheet extends StatelessWidget {
  const _LookbookSheet({
    required this.arabic,
    required this.skinColor,
    required this.hairColor,
  });

  final bool arabic;
  final Color skinColor;
  final Color hairColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.sizeOf(context).height * 0.78,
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
                        arabic ? 'أفكار وتنسيقات جاهزة ✨' : 'Style Lookbook ✨',
                        style: TextStyle(
                          fontFamily: appFont,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          color: inkOf(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        arabic
                            ? 'اختار أي ستايل ولبّسه للدمية بضغطة واحدة'
                            : 'Tap any curated look to dress your doll instantly',
                        style: TextStyle(
                          fontFamily: appFont,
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
                childAspectRatio: 0.78,
              ),
              itemCount: dressPresets.length,
              itemBuilder: (ctx, i) {
                final p = dressPresets[i];
                final tint = Color(p.accentArgb);
                return Pressable(
                  onTap: () => Navigator.pop(ctx, p),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: cardColorOf(ctx),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: tint.withValues(alpha: 0.35), width: 1.4),
                      boxShadow: softShadowOf(ctx),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: CustomPaint(
                              painter: RealisticDollPainter(
                                outfit: p.outfit,
                                isBoy: p.isBoy,
                                skinColor: skinColor,
                                hairColor: hairColor,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(p.emoji, style: const TextStyle(fontSize: 15)),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                p.label(arabic),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: appFont,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: inkOf(ctx),
                                ),
                              ),
                            ),
                          ],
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
