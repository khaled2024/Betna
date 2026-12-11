import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/ios_dialogs.dart';
import '../../../core/ui/motion.dart';
import '../../settings/logic/app_language_provider.dart';
import '../data/profile.dart';
import '../logic/profiles_provider.dart';
import 'avatar_view.dart';
import 'kid_style_controls.dart';

enum _Tab { presets, emoji, photo }

/// Edits a profile's name and avatar with a live preview; nothing is saved until "حفظ".
Future<void> showAvatarPicker(
  BuildContext context,
  ProfileId id,
  Color color, {
  int? childSlot,
}) {
  return showAppBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) =>
        _ProfileEditorSheet(id: id, color: color, childSlot: childSlot),
  );
}

/// Opens the profile editor in "add new child" mode for Mom.
Future<void> showAddChildSheet(BuildContext context) {
  return showAppBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => const _ProfileEditorSheet(
      id: ProfileId.kid,
      color: kidColor,
      isNewChild: true,
    ),
  );
}

class _ProfileEditorSheet extends ConsumerStatefulWidget {
  const _ProfileEditorSheet({
    required this.id,
    required this.color,
    this.childSlot,
    this.isNewChild = false,
  });

  final ProfileId id;
  final Color color;
  final int? childSlot;
  final bool isNewChild;

  @override
  ConsumerState<_ProfileEditorSheet> createState() =>
      _ProfileEditorSheetState();
}

class _ProfileEditorSheetState extends ConsumerState<_ProfileEditorSheet> {
  late final int? _slot = (widget.id == ProfileId.kid && !widget.isNewChild)
      ? (widget.childSlot ??
            ref.read(profilesProvider.notifier).activeChildIndex)
      : null;
  late Profile _draft = widget.isNewChild
      ? Profile(
          id: ProfileId.kid,
          name: '',
          emoji: '🧸',
          preset: kidAvatarPresets.first,
          kidGender: KidGender.boy,
        )
      : (_slot == null
            ? ref.read(profilesProvider)[widget.id]!
            : ref.read(profilesProvider.notifier).childAt(_slot));
  late final _name = TextEditingController(text: _draft.name);
  String? _pickedPhoto;
  late _Tab _tab = _draft.imagePath != null
      ? _Tab.photo
      : _draft.preset != null
      ? _Tab.presets
      : _Tab.emoji;

  bool get _isKid => widget.id == ProfileId.kid;
  Color get _color => _isKid ? _draft.accent : widget.color;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _choosePreset(String asset) {
    HapticFeedback.selectionClick();
    _pickedPhoto = null;
    setState(() => _draft = _draft.copyWith(preset: asset, clearImage: true));
  }

  void _chooseEmoji(String emoji) {
    HapticFeedback.selectionClick();
    _pickedPhoto = null;
    setState(
      () => _draft = _draft.copyWith(
        emoji: emoji,
        clearImage: true,
        clearPreset: true,
      ),
    );
  }

  Future<void> _pick(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 600,
      imageQuality: 85,
    );
    if (file == null) return;
    setState(() {
      _pickedPhoto = file.path;
      _draft = _draft.copyWith(imagePath: file.path);
    });
  }

  void _setGender(KidGender gender) {
    HapticFeedback.selectionClick();
    setState(() => _draft = _draft.withKidGender(gender));
  }

  void _setAccent(Color color) {
    HapticFeedback.selectionClick();
    setState(() => _draft = _draft.copyWith(accentArgb: color.toARGB32()));
  }

  Future<void> _save() async {
    final notifier = ref.read(profilesProvider.notifier);
    final copy = ref.read(appCopyProvider);
    final fallbackName = widget.isNewChild
        ? copy.t('طفل جديد', 'New child')
        : _draft.name;
    final name = _name.text.trim().isEmpty ? fallbackName : _name.text.trim();

    if (widget.isNewChild) {
      final newSlot = await notifier.addChild(
        _draft.copyWith(name: name, clearImage: true),
      );
      if (_pickedPhoto != null) {
        await notifier.setImage(ProfileId.kid, _pickedPhoto!, childSlot: newSlot);
      }
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      Navigator.pop(context);
      showAppToast(
        context,
        copy.t('تمت إضافة $name بنجاح 🎉', '$name was added 🎉'),
        icon: AppIcons.sparkle,
        celebrate: true,
      );
      return;
    }

    if (_pickedPhoto != null) {
      await notifier.setImage(widget.id, _pickedPhoto!, childSlot: _slot);
      final after = _slot == null
          ? ref.read(profilesProvider)[widget.id]!
          : ref.read(profilesProvider.notifier).childAt(_slot);
      await notifier.update(
        after.copyWith(
          name: name,
          kidGender: _draft.kidGender,
          accentArgb: _draft.accentArgb,
        ),
        childSlot: _slot,
      );
    } else {
      await notifier.update(
        _draft.copyWith(name: name, clearImage: _draft.imagePath == null),
        childSlot: _slot,
      );
    }

    HapticFeedback.lightImpact();
    if (mounted) Navigator.pop(context);
  }

  Future<void> _removeChild() async {
    if (_slot == null) return;
    final copy = ref.read(appCopyProvider);
    final ok = await showIosConfirm(
      context,
      title: copy.t('حذف ${_draft.name}؟', 'Remove ${_draft.name}?'),
      message: copy.t(
        'هيتشال البروفايل من قائمة الأطفال.',
        'This child profile will be removed from the list.',
      ),
      cancel: copy.t('إلغاء', 'Cancel'),
      confirm: copy.t('حذف', 'Remove'),
      destructive: true,
    );
    if (!ok || !mounted) return;
    await ref.read(profilesProvider.notifier).removeChild(_slot);
    if (mounted) Navigator.pop(context);
  }

  List<String> get _nameSuggestions => suggestNamesFromInput(
    _name.text,
    isKid: _isKid,
    gender: _draft.kidGender,
  );

  List<String> get _emojiSuggestions {
    if (!_isKid) return momEmojiSuggestions;
    return _draft.kidGender.isGirl ? girlEmojiSuggestions : boyEmojiSuggestions;
  }

  @override
  Widget build(BuildContext context) {
    final preview = _draft.copyWith(
      name: _name.text.trim().isEmpty ? _draft.name : _name.text.trim(),
    );
    final color = _color;
    final copy = ref.watch(appCopyProvider);
    final arabic = copy.isArabic;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: AvatarView(
                        profile: preview,
                        size: 120,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 10),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Text(
                        preview.name,
                        key: ValueKey(preview.name),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: color,
                        ),
                      ),
                    ),
                    if (_isKid) ...[
                      const SizedBox(height: 18),
                      _SectionLabel(copy.t('بنت ولا ولد؟', 'Girl or boy?')),
                      KidGenderToggle(
                        selected: _draft.kidGender,
                        accent: color,
                        isArabic: arabic,
                        onSelect: _setGender,
                      ),
                      const SizedBox(height: 16),
                      _SectionLabel(copy.t('لون الطفل', 'Kid color')),
                      KidColorRow(selected: color, onSelect: _setAccent),
                    ],
                    const SizedBox(height: 18),
                    _SectionLabel(copy.t('الاسم', 'Name')),
                    CupertinoTextField(
                      controller: _name,
                      placeholder: copy.t('اكتب الاسم', 'Type a name'),
                      maxLength: 20,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      style: TextStyle(fontFamily: appFont, fontSize: 17),
                      decoration: BoxDecoration(
                        color: cardColorOf(context),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      suffix: Padding(
                        padding: const EdgeInsetsDirectional.only(end: 12),
                        child: Icon(AppIcons.edit, size: 18, color: color),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final n in _nameSuggestions)
                          ActionChip(
                            label: Text(n),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() => _name.text = n);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _SectionLabel(copy.t('الأفاتار', 'Avatar')),
                    SizedBox(
                      width: double.infinity,
                      child: CupertinoSlidingSegmentedControl<_Tab>(
                        groupValue: _tab,
                        onValueChanged: (t) => setState(() => _tab = t ?? _tab),
                        children: {
                          _Tab.presets: _SegmentLabel(
                            copy.t('مقترحة', 'Presets'),
                          ),
                          _Tab.emoji: _SegmentLabel(copy.t('إيموجي', 'Emoji')),
                          _Tab.photo: _SegmentLabel(copy.t('صورة', 'Photo')),
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: KeyedSubtree(
                        key: ValueKey(_tab),
                        child: _tabContent(color, copy),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: color,
                          minimumSize: const Size.fromHeight(52),
                        ),
                        onPressed: _save,
                        child: Text(
                          widget.isNewChild
                              ? copy.t('إضافة الطفل ✨', 'Add child ✨')
                              : copy.save,
                        ),
                      ),
                    ),
                    if (_isKid && !widget.isNewChild) ...[
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton.icon(
                          onPressed: _removeChild,
                          style: TextButton.styleFrom(
                            foregroundColor: dangerColor,
                          ),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 19,
                          ),
                          label: Text(
                            copy.t('حذف الطفل', 'Remove child'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabContent(Color color, AppCopy copy) {
    switch (_tab) {
      case _Tab.presets:
        final presets = _isKid ? kidAvatarPresets : momAvatarPresets;
        return GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final (i, asset) in presets.indexed)
              EntranceAnimation(
                index: i,
                child: _Choice(
                  selected: _draft.imagePath == null && _draft.preset == asset,
                  color: color,
                  onTap: () => _choosePreset(asset),
                  child: ClipOval(
                    child: SvgPicture.asset(asset, fit: BoxFit.cover),
                  ),
                ),
              ),
          ],
        );
      case _Tab.emoji:
        return GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final e in _emojiSuggestions)
              _Choice(
                selected:
                    _draft.imagePath == null &&
                    _draft.preset == null &&
                    _draft.emoji == e,
                color: color,
                onTap: () => _chooseEmoji(e),
                child: Center(child: EmojiIcon(e, size: 36)),
              ),
          ],
        );
      case _Tab.photo:
        return Row(
          children: [
            Expanded(
              child: _PhotoButton(
                icon: AppIcons.gallery,
                label: copy.t('من الصور', 'Gallery'),
                color: color,
                onTap: () => _pick(ImageSource.gallery),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _PhotoButton(
                icon: AppIcons.camera,
                label: copy.t('صور دلوقتي', 'Camera'),
                color: color,
                onTap: () => _pick(ImageSource.camera),
              ),
            ),
          ],
        );
    }
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: mutedInkOf(context),
      ),
    ),
  );
}

class _SegmentLabel extends StatelessWidget {
  const _SegmentLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontFamily: appFont,
        fontWeight: FontWeight.w700,
        fontSize: 15,
      ),
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.selected,
    required this.color,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final Color color;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      scale: 0.88,
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: EdgeInsets.all(selected ? 3 : 0),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected
                  ? color.withValues(alpha: 0.2)
                  : cardColorOf(context),
              border: Border.all(
                color: selected ? color : Colors.transparent,
                width: 2.5,
              ),
            ),
            child: SizedBox.expand(child: child),
          ),
          PositionedDirectional(
            top: -2,
            end: -2,
            child: AnimatedScale(
              scale: selected ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutBack,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  AppIcons.check,
                  size: 12,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoButton extends StatelessWidget {
  const _PhotoButton({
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
        height: 110,
        decoration: BoxDecoration(
          color: cardColorOf(context),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 10),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
