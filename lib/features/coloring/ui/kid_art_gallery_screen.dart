import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_popups.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/motion.dart';
import '../../profiles/data/profile.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../../settings/logic/app_language_provider.dart';
import '../../kids/games/ui/soft_game_route.dart';
import '../../kids/ui/pin_dialog.dart';
import '../logic/kid_art_store.dart';

/// Opens the active child's fridge. [fromKids] asks for the parent PIN before
/// deleting, so little hands can't remove drawings by accident.
Route<void> kidArtGalleryRoute({bool fromKids = true}) =>
    softGameRoute(builder: (_) => KidArtGalleryScreen(fromKids: fromKids));

const _ink = Color(0xFF243047);
const _muted = Color(0xFF6B6475);
const _magnets = [
  Color(0xFFFF6F9C),
  Color(0xFFFFB703),
  Color(0xFF4B8FE8),
  Color(0xFF2FA86E),
  Color(0xFF8E6CF0),
  Color(0xFFFF7A45),
];

class KidArtGalleryScreen extends ConsumerWidget {
  const KidArtGalleryScreen({super.key, this.fromKids = true});

  final bool fromKids;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = ref.watch(appCopyProvider);
    final arts = ref.watch(kidArtProvider);
    final dir = ref.watch(kidArtDirProvider).value;
    final kid = ref.watch(profilesProvider)[ProfileId.kid]!;

    final dark = isDarkOf(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark
                ? const [
                    Color(0xFF141620),
                    Color(0xFF1A1E2B),
                    Color(0xFF12141E),
                  ]
                : const [
                    Color(0xFFF3F7FB),
                    Color(0xFFE4ECF4),
                    Color(0xFFF1F5F9),
                  ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    _CircleBtn(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onTap: () => Navigator.maybePop(context),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            copy.t('تلاجة رسومات ${kid.name} 🧲',
                                '${kid.name}’s fridge 🧲'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: inkOf(context),
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            arts.isEmpty
                                ? copy.t('هنا بتتعلق كل رسمة تخلّصها',
                                    'Every finished drawing hangs here')
                                : copy.t('${arts.length} رسمة متعلقة',
                                    '${arts.length} drawings on the fridge'),
                            style: TextStyle(
                              color: mutedInkOf(context),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: arts.isEmpty || dir == null
                    ? _EmptyFridge(loading: dir == null && arts.isNotEmpty)
                    : LayoutBuilder(
                        builder: (context, c) {
                          final cols = c.maxWidth >= 900
                              ? 4
                              : c.maxWidth >= 600
                              ? 3
                              : 2;
                          return GridView.builder(
                            padding: EdgeInsets.fromLTRB(
                              18,
                              18,
                              18,
                              MediaQuery.paddingOf(context).bottom + 24,
                            ),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: cols,
                                  mainAxisSpacing: 26,
                                  crossAxisSpacing: 18,
                                  childAspectRatio: 0.78,
                                ),
                            itemCount: arts.length,
                            itemBuilder: (context, i) {
                              final art = arts[i];
                              return EntranceAnimation(
                                index: math.min(i, 8),
                                child: _FridgeCard(
                                  art: art,
                                  file: File('${dir.path}/${art.fileName}'),
                                  tilt: (i.isEven ? -1 : 1) *
                                      (0.018 + (i % 3) * 0.01),
                                  magnet: _magnets[i % _magnets.length],
                                  onTap: () => Navigator.push(
                                    context,
                                    PageRouteBuilder<void>(
                                      opaque: false,
                                      barrierColor: Colors.black87,
                                      transitionDuration:
                                          const Duration(milliseconds: 280),
                                      reverseTransitionDuration:
                                          const Duration(milliseconds: 220),
                                      pageBuilder: (_, _, _) => _ArtViewer(
                                        art: art,
                                        file:
                                            File('${dir.path}/${art.fileName}'),
                                        fromKids: fromKids,
                                      ),
                                      transitionsBuilder: (_, a, _, child) =>
                                          FadeTransition(
                                            opacity: a,
                                            child: child,
                                          ),
                                    ),
                                  ),
                                ),
                              );
                            },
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

class _CircleBtn extends StatelessWidget {
  const _CircleBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Pressable(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF232838) : Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: dark ? const Color(0x40000000) : const Color(0x1A243047),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, size: 18, color: inkOf(context)),
      ),
    );
  }
}

class _EmptyFridge extends StatelessWidget {
  const _EmptyFridge({required this.loading});

  final bool loading;

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    final copy = currentAppCopy();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FloatingMotion(
              distance: 8,
              child: Text('🧲🖼️', style: TextStyle(fontSize: 64)),
            ),
            const SizedBox(height: 16),
            Text(
              copy.t('لسه التلاجة فاضية', 'The fridge is still empty'),
              style: TextStyle(
                color: inkOf(context),
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              copy.t(
                'لوّن رسمة ودوس "انتهيت" أو كمّل لوّن بالأرقام، وهتتعلق هنا على طول 🎨',
                'Finish a coloring (tap "Done") or a color-by-numbers and it hangs here 🎨',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: mutedInkOf(context),
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FridgeCard extends StatelessWidget {
  const _FridgeCard({
    required this.art,
    required this.file,
    required this.tilt,
    required this.magnet,
    required this.onTap,
  });

  final KidArt art;
  final File file;
  final double tilt;
  final Color magnet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final d = art.date;
    return Pressable(
      onTap: onTap,
      child: Transform.rotate(
        angle: tilt,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x22243047),
                      blurRadius: 14,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: Hero(
                          tag: 'kid-art-${art.id}',
                          child: ColoredBox(
                            color: const Color(0xFFF7F7F7),
                            child: Image.file(
                              file,
                              fit: BoxFit.cover,
                              cacheWidth: 500,
                              gaplessPlayback: true,
                              errorBuilder: (_, _, _) => const Center(
                                child: Text('🎨',
                                    style: TextStyle(fontSize: 36)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        children: [
                          Text(
                            art.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _ink,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${art.source == KidArtSource.numbers ? '🔢' : '🖍️'}  ${d.day}/${d.month}',
                            style: const TextStyle(
                              color: _muted,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Fridge magnet
            Positioned(
              top: -10,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-0.35, -0.4),
                      colors: [
                        Color.lerp(magnet, Colors.white, 0.45)!,
                        magnet,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: magnet.withValues(alpha: 0.45),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArtViewer extends ConsumerWidget {
  const _ArtViewer({
    required this.art,
    required this.file,
    required this.fromKids,
  });

  final KidArt art;
  final File file;
  final bool fromKids;

  Future<void> _share(BuildContext context, WidgetRef ref) async {
    HapticFeedback.selectionClick();
    final copy = ref.read(appCopyProvider);
    final kid = ref.read(profilesProvider)[ProfileId.kid]!;
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        text: copy.t(
          'رسمة ${kid.name} الجديدة 🎨 "${art.title}"',
          '${kid.name}’s new drawing 🎨 "${art.title}"',
        ),
        sharePositionOrigin:
            box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final copy = ref.read(appCopyProvider);
    if (fromKids && !await requestParentPin(context, ref)) return;
    if (!context.mounted) return;
    final ok = await showAppConfirm(
      context,
      title: copy.t('نشيل الرسمة من التلاجة؟', 'Remove from the fridge?'),
      message: art.title,
      confirm: copy.t('شيلها', 'Remove'),
      cancel: copy.cancel,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    await ref.read(kidArtProvider.notifier).delete(art);
    if (!context.mounted) return;
    Navigator.pop(context);
    showAppToast(context, copy.t('اتشالت من التلاجة', 'Removed'),
        icon: Icons.delete_outline_rounded);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = ref.watch(appCopyProvider);
    final d = art.date;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  _CircleBtn(
                    icon: Icons.close_rounded,
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          art.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '${d.day}/${d.month}/${d.year}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: InteractiveViewer(
                maxScale: 4,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Hero(
                      tag: 'kid-art-${art.id}',
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Image.file(file, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Builder(
                      builder: (btnContext) => _ViewerButton(
                        icon: Icons.share_rounded,
                        label: copy.t('ابعتها (واتساب)', 'Share (WhatsApp)'),
                        color: const Color(0xFF25D366),
                        onTap: () => _share(btnContext, ref),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _ViewerButton(
                    icon: Icons.delete_outline_rounded,
                    label: '',
                    color: const Color(0xFFE5484D),
                    onTap: () => _delete(context, ref),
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

class _ViewerButton extends StatelessWidget {
  const _ViewerButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 54,
        padding: EdgeInsets.symmetric(horizontal: label.isEmpty ? 16 : 20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(99),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.4),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 22),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
