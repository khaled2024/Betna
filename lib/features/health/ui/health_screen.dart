import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:image_picker/image_picker.dart';

import '../../../app/theme.dart';
import '../../../core/api/api_keys.dart';
import '../../../core/api/image_bytes.dart';
import '../../../core/dates.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_dialogs.dart';
import '../../../core/ui/motion.dart';
import '../../profiles/data/profile.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../../profiles/ui/avatar_view.dart';
import '../../settings/logic/app_language_provider.dart';
import '../../settings/ui/api_settings_screen.dart';
import '../logic/health_provider.dart';
import '../logic/prescription_ai.dart';

part 'health_widgets.dart';

const _healthColor = Color(0xFF34C759);

enum _Tab { vaccines, medicine, growth, doctor }

class HealthScreen extends ConsumerStatefulWidget {
  const HealthScreen({super.key});

  @override
  ConsumerState<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends ConsumerState<HealthScreen> {
  var _tab = _Tab.medicine;

  HealthNotifier get _health => ref.read(healthProvider.notifier);

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final current = ref.read(healthProvider).birthDate;
    final copy = ref.read(appCopyProvider);
    final picked = await pickDate(
      context,
      title: copy.birthDate,
      initial: current ?? DateTime(now.year - 2, now.month, now.day),
      min: DateTime(now.year - 18),
      max: now,
    );
    if (picked != null) await _health.setBirthDate(picked);
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(healthProvider);
    final kid = ref.watch(profilesProvider)[ProfileId.kid]!;
    final copy = ref.watch(appCopyProvider);
    final birth = data.birthDate;
    final now = DateTime.now();
    final dueToday = data.dosesDueOn(now).length;
    final dosesLeft = data.dosesLeftToday();
    final takenToday = (dueToday - dosesLeft).clamp(0, dueToday);
    final nextAppt = data.nextAppointment;
    final dark = isDarkOf(context);

    return Scaffold(
      backgroundColor: pageBgOf(context),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          // Care Dashboard Hero Header
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(
                18,
                MediaQuery.paddingOf(context).top + 14,
                18,
                20,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: dark
                      ? const [Color(0xFF162729), Color(0xFF141A24)]
                      : const [Color(0xFFE3F7F4), Color(0xFFF3FAFF)],
                ),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(32),
                ),
                border: Border(
                  bottom: BorderSide(
                    color: const Color(0xFF1FA67A).withValues(alpha: 0.16),
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (Navigator.canPop(context)) ...[
                        CircleIconButton(
                          icon: AppIcons.back,
                          label: copy.back,
                          onTap: () => Navigator.maybePop(context),
                        ),
                        const SizedBox(width: 10),
                      ],
                      AvatarView(profile: kid, size: 52, color: kid.accent),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              copy.healthTitle(kid.name),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: inkOf(context),
                              ),
                            ),
                            GestureDetector(
                              onTap: _pickBirthDate,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    AppIcons.cake,
                                    size: 14,
                                    color: kid.accent,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      birth == null
                                          ? copy.pickBirthDate
                                          : copy.ageWithPronoun(
                                              girl: kid.kidGender.isGirl,
                                              age: ageLabel(birth),
                                            ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: mutedInkOf(context),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      CircleIconButton(
                        label: copy.birthDate,
                        icon: AppIcons.cake,
                        color: kid.accent,
                        onTap: _pickBirthDate,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Care KPI Strip
                  Row(
                    children: [
                      Expanded(
                        child: _CareMetricTile(
                          emoji: '💊',
                          value: dueToday == 0
                              ? copy.t('تمام', 'Clear')
                              : '$takenToday/$dueToday',
                          label: copy.t('جرعات اليوم', 'Today’s doses'),
                          accent: const Color(0xFF1FA67A),
                          onTap: () => setState(() => _tab = _Tab.medicine),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _CareMetricTile(
                          emoji: '💉',
                          value:
                              '${data.vaccinesDone.length}/${vaccineSchedule.length}',
                          label: copy.t('التطعيمات', 'Vaccines'),
                          accent: const Color(0xFF2F80ED),
                          onTap: () => setState(() => _tab = _Tab.vaccines),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _CareMetricTile(
                          emoji: '🩺',
                          value: nextAppt == null
                              ? '—'
                              : shortDate(nextAppt.at),
                          label: copy.t('الموعد الجاي', 'Next visit'),
                          accent: const Color(0xFFE45C8A),
                          onTap: () => setState(() => _tab = _Tab.doctor),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            sliver: SliverToBoxAdapter(
              child: _Tabs(
                selected: _tab,
                copy: copy,
                onChanged: (t) {
                  HapticFeedback.selectionClick();
                  setState(() => _tab = t);
                },
              ),
            ),
          ),
          ...switch (_tab) {
            _Tab.vaccines => _vaccineSlivers(data, copy),
            _Tab.medicine => _medicineSlivers(data, copy),
            _Tab.growth => _growthSlivers(data, copy),
            _Tab.doctor => _doctorSlivers(data, copy),
          },
          SliverToBoxAdapter(
            child: SizedBox(
              height: 112 + MediaQuery.paddingOf(context).bottom,
            ),
          ),
        ],
      ),
    );
  }

  // Vaccines

  List<Widget> _vaccineSlivers(HealthData data, AppCopy copy) {
    final birth = data.birthDate;
    if (birth == null) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: _InfoCard(
              icon: AppIcons.cake,
              text: copy.vaccineNeedBirth,
              action: copy.setBirthDateAction,
              onAction: _pickBirthDate,
            ),
          ),
        ),
      ];
    }
    final next = data.nextVaccine;
    final today = dateOnly(DateTime.now());
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverToBoxAdapter(
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: cardDecorationOf(context),
            child: Column(
              children: [
                for (final (i, v) in vaccineSchedule.indexed)
                  _VaccineRow(
                    vaccine: v,
                    due: v.dueFrom(birth),
                    doneOn: data.vaccinesDone[v.id],
                    isNext: v == next,
                    overdue: !data.vaccinesDone.containsKey(v.id) && v.dueFrom(birth).isBefore(today),
                    onTap: () => _toggleVaccine(v, data),
                    showDivider: i < vaccineSchedule.length - 1,
                  ),
              ],
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(28, 16, 28, 8),
        sliver: SliverToBoxAdapter(
          child: Text(
            copy.vaccineScheduleTip,
            textAlign: TextAlign.center,
            style: TextStyle(color: mutedInkOf(context), fontSize: 13, height: 1.5),
          ),
        ),
      ),
    ];
  }

  Future<void> _toggleVaccine(Vaccine v, HealthData data) async {
    final copy = ref.read(appCopyProvider);
    if (data.vaccinesDone.containsKey(v.id)) {
      final ok = await showIosConfirm(
        context,
        title: copy.undoVaccineTaken,
        message: v.name,
        confirm: copy.undoAction,
      );
      if (ok) await _health.toggleVaccine(v.id);
      return;
    }
    final choice = await showIosActionSheet<bool>(
      context,
      title: v.name,
      actions: [
        IosAction(copy.vaccineTakenToday, true),
        IosAction(copy.vaccineTakenOtherDay, false),
      ],
    );
    if (choice == null || !mounted) return;
    if (choice) {
      HapticFeedback.mediumImpact();
      await _health.toggleVaccine(v.id);
      return;
    }
    final day = await pickDate(context, title: copy.vaccineTakenWhen, initial: DateTime.now(), max: DateTime.now());
    if (day != null) await _health.toggleVaccine(v.id, on: day);
  }

  // Medicine

  List<Widget> _medicineSlivers(HealthData data, AppCopy copy) {
    final now = DateTime.now();
    final due = data.dosesDueOn(now);
    final taken = data.dosesOn(now);
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.list(
          children: [
            _SectionLabel(copy.medsToday),
            if (due.isEmpty)
              _InfoCard(icon: AppIcons.medicine, text: copy.noMedsToday)
            else
              Container(
                decoration: cardDecorationOf(context),
                child: Column(
                  children: [
                    for (final (m, time) in due)
                      _DoseRow(
                        medicine: m,
                        time: time,
                        taken: taken.contains('${m.id}@$time'),
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          final wasTaken = taken.contains('${m.id}@$time');
                          _health.toggleDose(m, time);
                          if (!wasTaken && mounted) {
                            showAppToast(
                              context,
                              copy.doseTakenToast(m.name),
                              icon: AppIcons.checkCircle,
                              celebrate: true,
                            );
                          }
                        },
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            // Prominent AI Prescription Scanner Card
            Pressable(
              onTap: _scanPrescription,
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: [Color(0xFF1FA67A), Color(0xFF2EC4B6)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1FA67A).withValues(alpha: 0.28),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        AppIcons.scan,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            copy.scanPrescription,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            copy.scanPrescriptionHint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(child: _SectionLabel(copy.medicines)),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => _addMedicine(),
                  child: const Icon(AppIcons.addCircle, color: _healthColor, size: 28),
                ),
              ],
            ),
            if (data.medicines.isEmpty)
              _InfoCard(
                icon: AppIcons.medicine,
                text: copy.addMedEmptyHint,
                action: copy.addMedicineAction,
                onAction: _addMedicine,
              )
            else
              for (final m in data.medicines)
                _Swipe(
                  key: ValueKey(m.id),
                  confirm: copy.deleteNamed(m.name),
                  onDelete: () => _health.removeMedicine(m.id),
                  child: _MedicineCard(medicine: m),
                ),
          ],
        ),
      ),
    ];
  }

  Future<void> _addMedicine({Medicine? initial}) async {
    final m = await showModalBottomSheet<Medicine>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _MedicineEditor(initial: initial),
    );
    if (m != null) await _health.addMedicine(m);
  }

  Future<void> _scanPrescription() async {
    final keys = ref.read(apiKeysProvider);
    if (!keys.hasGroq) {
      openApiSettings(context);
      return;
    }
    final copy = ref.read(appCopyProvider);
    final source = await showIosActionSheet<ImageSource>(
      context,
      title: copy.scanPrescription,
      message: copy.scanPrescriptionHint,
      actions: [
        IosAction(copy.cameraSource, ImageSource.camera),
        IosAction(copy.gallerySource, ImageSource.gallery),
      ],
    );
    if (source == null || !mounted) return;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CupertinoActivityIndicator(),
                const SizedBox(height: 12),
                Text(copy.readingPrescription, style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final image = await pickJpegBase64(source: source);
      if (image == null) {
        if (mounted) Navigator.pop(context);
        return;
      }
      final medicines = await readPrescription(apiKey: keys.groqKey, jpegBase64: image);
      if (!mounted) return;
      Navigator.pop(context);
      await _reviewPrescription(medicines);
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      await showIosConfirm(
        context,
        title: copy.couldNotReadPrescription,
        message: '$e',
        confirm: e is ApiException && e.missingKey ? copy.openSettings : copy.okGotIt,
      );
      if (e is ApiException && e.missingKey && mounted) openApiSettings(context);
    }
  }

  Future<void> _reviewPrescription(List<Medicine> medicines) async {
    final selected = await showModalBottomSheet<List<Medicine>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PrescriptionReview(medicines: medicines),
    );
    if (selected == null || !mounted) return;
    for (final m in selected) {
      await _health.addMedicine(m);
    }
    HapticFeedback.mediumImpact();
  }

  // Growth

  List<Widget> _growthSlivers(HealthData data, AppCopy copy) {
    final growth = data.growth;
    final latest = growth.lastOrNull;
    final previous = growth.length > 1 ? growth[growth.length - 2] : null;
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.list(
          children: [
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: copy.heightLabel,
                    value: latest?.heightCm,
                    unit: copy.cmUnit,
                    delta: _delta(latest?.heightCm, previous?.heightCm),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    label: copy.weightLabel,
                    value: latest?.weightKg,
                    unit: copy.kgUnit,
                    delta: _delta(latest?.weightKg, previous?.weightKg),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (growth.where((g) => g.weightKg != null).length > 1) ...[
              _GrowthChart(entries: growth),
              const SizedBox(height: 12),
            ],
            GlowButton(
              icon: AppIcons.growth,
              label: copy.logGrowth,
              colors: const [_healthColor],
              onTap: _addGrowth,
            ),
            const SizedBox(height: 20),
            if (growth.isNotEmpty) ...[
              _SectionLabel(copy.growthRecord),
              for (final g in growth.reversed)
                _Swipe(
                  key: ValueKey(dateKey(g.date)),
                  confirm: copy.deleteGrowthMeasure(shortDate(g.date)),
                  onDelete: () => _health.removeGrowth(g),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: cardDecorationOf(context),
                    child: Row(
                      children: [
                        Text(
                          '${shortDate(g.date)}/${g.date.year}',
                          style: TextStyle(fontWeight: FontWeight.w700, color: inkOf(context)),
                        ),
                        const Spacer(),
                        if (g.heightCm != null) Text('${_num(g.heightCm!)} ${copy.cmUnit}'),
                        if (g.heightCm != null && g.weightKg != null)
                          const Text('  •  ', style: TextStyle(color: CupertinoColors.tertiaryLabel)),
                        if (g.weightKg != null) Text('${_num(g.weightKg!)} ${copy.kgUnit}'),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    ];
  }

  double? _delta(double? now, double? before) => now == null || before == null ? null : now - before;

  Future<void> _addGrowth() async {
    final copy = ref.read(appCopyProvider);
    final height = TextEditingController();
    final weight = TextEditingController();
    final ok = await showCupertinoDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(copy.logGrowth),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            children: [
              CupertinoTextField(
                controller: height,
                autofocus: true,
                placeholder: copy.heightLabel,
                textAlign: TextAlign.center,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                suffix: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(copy.cmUnit),
                ),
              ),
              const SizedBox(height: 8),
              CupertinoTextField(
                controller: weight,
                placeholder: copy.weightLabel,
                textAlign: TextAlign.center,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                suffix: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(copy.kgUnit),
                ),
              ),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.pop(ctx, false), child: Text(copy.cancel)),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(copy.save),
          ),
        ],
      ),
    );
    final h = parseNumber(height.text);
    final w = parseNumber(weight.text);
    height.dispose();
    weight.dispose();
    if (ok != true || (h == null && w == null)) return;
    HapticFeedback.lightImpact();
    await _health.addGrowth(GrowthEntry(date: dateOnly(DateTime.now()), heightCm: h, weightKg: w));
  }

  // Doctor

  List<Widget> _doctorSlivers(HealthData data, AppCopy copy) {
    final now = DateTime.now();
    final upcoming = data.appointments.where((a) => a.at.isAfter(now)).toList();
    final past = data.appointments.where((a) => !a.at.isAfter(now)).toList().reversed.toList();
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.list(
          children: [
            GlowButton(
              icon: AppIcons.doctor,
              label: copy.doctorVisit,
              colors: const [_healthColor],
              onTap: _addAppointment,
            ),
            const SizedBox(height: 20),
            _SectionLabel(copy.upcomingLabel),
            if (upcoming.isEmpty)
              _InfoCard(icon: AppIcons.calendar, text: copy.noUpcomingAppts)
            else
              for (final a in upcoming)
                _Swipe(
                  key: ValueKey(a.id),
                  confirm: copy.deleteAppointment(a.title),
                  onDelete: () => _health.removeAppointment(a.id),
                  child: _AppointmentCard(appointment: a),
                ),
            if (past.isNotEmpty) ...[
              const SizedBox(height: 20),
              _SectionLabel(copy.pastLabel),
              for (final a in past)
                _Swipe(
                  key: ValueKey(a.id),
                  confirm: copy.deleteAppointment(a.title),
                  onDelete: () => _health.removeAppointment(a.id),
                  child: Opacity(opacity: 0.55, child: _AppointmentCard(appointment: a)),
                ),
            ],
          ],
        ),
      ),
    ];
  }

  Future<void> _addAppointment() async {
    final a = await showModalBottomSheet<Appointment>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _AppointmentEditor(),
    );
    if (a != null) await _health.addAppointment(a);
  }
}

// Shared helpers

class _CareMetricTile extends StatelessWidget {
  const _CareMetricTile({
    required this.emoji,
    required this.value,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final String emoji;
  final String value;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Pressable(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
        decoration: BoxDecoration(
          color: cardColorOf(context).withValues(alpha: dark ? 0.85 : 0.94),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: accent.withValues(alpha: dark ? 0.28 : 0.18),
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: dark ? 0.14 : 0.08),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            EmojiIcon(emoji, size: 22),
            const SizedBox(height: 5),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: accent,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: mutedInkOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
