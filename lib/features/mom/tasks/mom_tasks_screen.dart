import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/api/api_keys.dart';
import '../../../core/audio/game_sfx.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_popups.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/motion.dart';
import '../../kids/logic/stars_provider.dart';
import '../../settings/logic/app_language_provider.dart';
import 'home_task_models.dart';
import 'home_tasks_ai.dart';
import 'home_tasks_provider.dart';
import 'task_spin_wheel_sheet.dart';

/// Smart Mom Home Tasks & AI Chore Assistant:
/// - Custom tasks with categories, time slots, minutes & Kid-Helper star rewards
/// - Built-in 15-minute Speed-Clean Sprint Timer
/// - AI Chore Planner (Groq AI + smart offline curated packs)
class MomTasksScreen extends ConsumerStatefulWidget {
  const MomTasksScreen({super.key, this.openAiOnStart = false});

  final bool openAiOnStart;

  @override
  ConsumerState<MomTasksScreen> createState() => _MomTasksScreenState();
}

class _MomTasksScreenState extends ConsumerState<MomTasksScreen> {
  HomeTaskCategory? _filter;

  // Built-in Focus Sprint Timer (15m default or picked Spin Wheel task!)
  Timer? _sprintTimer;
  int _sprintSecondsLeft = 15 * 60;
  bool _sprintRunning = false;
  String? _sprintTaskTitle;

  @override
  void initState() {
    super.initState();
    if (widget.openAiOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openAiPlanner();
      });
    }
  }

  @override
  void dispose() {
    _sprintTimer?.cancel();
    super.dispose();
  }

  void _toggleSprint() {
    HapticFeedback.mediumImpact();
    GameSfx.pop();
    if (_sprintRunning) {
      _sprintTimer?.cancel();
      setState(() => _sprintRunning = false);
      return;
    }
    if (_sprintSecondsLeft <= 0) {
      _sprintSecondsLeft = 15 * 60;
    }
    setState(() => _sprintRunning = true);
    _sprintTimer?.cancel();
    _sprintTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_sprintSecondsLeft <= 1) {
        timer.cancel();
        setState(() {
          _sprintSecondsLeft = 0;
          _sprintRunning = false;
        });
        GameSfx.win();
        showConfettiBurst(context);
        final copy = ref.read(appCopyProvider);
        showAppToast(
          context,
          copy.t(
            'عاش يا ست الكل! خلّصتي تحدي الـ ١٥ دقيقة بنجاح 🌟',
            'Bravo! 15-minute sprint completed 🌟',
          ),
          celebrate: true,
        );
      } else {
        setState(() => _sprintSecondsLeft--);
      }
    });
  }

  void _resetSprint() {
    HapticFeedback.selectionClick();
    _sprintTimer?.cancel();
    setState(() {
      _sprintRunning = false;
      _sprintSecondsLeft = 15 * 60;
      _sprintTaskTitle = null;
    });
  }

  void _startSprintForTask(HomeTask task) {
    _sprintTimer?.cancel();
    setState(() {
      _sprintTaskTitle = '${task.emoji} ${task.title}';
      _sprintSecondsLeft = task.minutes * 60;
      _sprintRunning = false;
    });
    _toggleSprint();
  }

  Future<void> _openSpinWheel() async {
    final copy = ref.read(appCopyProvider);
    final open = ref.read(homeTasksProvider).where((t) => !t.done).toList();
    if (open.isEmpty) {
      showAppToast(
        context,
        copy.t(
          'كل مهامك خلصت! أضيفي مهام الأول عشان تلفي العجلة 🎡',
          'All tasks done! Add some tasks to spin the wheel 🎡',
        ),
      );
      return;
    }
    HapticFeedback.mediumImpact();
    final picked = await showAppBottomSheet<HomeTask>(
      context: context,
      isScrollControlled: true,
      wrapInFrame: true,
      floating: true,
      showDragHandle: true,
      builder: (_) => TaskSpinWheelSheet(tasks: open),
    );
    if (picked != null && mounted) {
      _startSprintForTask(picked);
      showAppToast(
        context,
        copy.t(
          'يلا نبدأ «${picked.title}» لمدة ${picked.minutes} دقايق! ⏱️✨',
          'Let’s do "${picked.title}" for ${picked.minutes} mins! ⏱️✨',
        ),
      );
    }
  }

  Future<void> _pickReminderForTask(HomeTask task) async {
    final copy = ref.read(appCopyProvider);
    final now = TimeOfDay.now();
    final initial = task.hasReminder
        ? TimeOfDay(hour: task.reminderHour!, minute: task.reminderMinute!)
        : TimeOfDay(hour: (now.hour + 1) % 24, minute: 0);

    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText: copy.t('اختاري وقت التذكير 🔔', 'Pick reminder time 🔔'),
      cancelText: task.hasReminder
          ? copy.t('إلغاء التذكير', 'Remove reminder')
          : copy.t('إلغاء', 'Cancel'),
      confirmText: copy.t('حفظ التذكير', 'Save reminder'),
    );
    if (!mounted) return;
    if (picked == null) {
      if (task.hasReminder) {
        ref.read(homeTasksProvider.notifier).setReminder(task.id);
        showAppToast(
          context,
          copy.t('تم إلغاء التذكير للمهمة', 'Reminder removed'),
        );
      }
      return;
    }
    ref
        .read(homeTasksProvider.notifier)
        .setReminder(task.id, hour: picked.hour, minute: picked.minute);
    GameSfx.snap();
    final updated = task.copyWith(
      reminderHour: picked.hour,
      reminderMinute: picked.minute,
    );
    showAppToast(
      context,
      copy.t(
        'هنفكرك بـ «${task.title}» الساعة ${updated.formattedReminder(arabic: true)} 🔔',
        'Reminder set for ${updated.formattedReminder(arabic: false)} 🔔',
      ),
    );
  }

  Future<void> _onToggleTask(HomeTask task) async {
    HapticFeedback.selectionClick();
    final updated = ref.read(homeTasksProvider.notifier).toggle(task.id);
    if (updated == null || !updated.done) return;

    GameSfx.snap();
    final copy = ref.read(appCopyProvider);

    if (updated.kidHelper) {
      try {
        await ref
            .read(starsProvider.notifier)
            .give(copy.t('مساعدة ماما في البيت ⭐', 'Helped Mom at home ⭐'));
      } catch (_) {}
      if (!mounted) return;
      showConfettiBurst(context);
      showAppToast(
        context,
        copy.t(
          'أحلى فريق! خلّصتوا المهمة وكسبتم نجمة للطفل ⭐',
          'Awesome team! Task done + a star awarded ⭐',
        ),
        celebrate: true,
      );
      return;
    }

    final all = ref.read(homeTasksProvider);
    if (all.isNotEmpty && all.every((t) => t.done)) {
      GameSfx.win();
      if (!mounted) return;
      showConfettiBurst(context);
      showAppToast(
        context,
        copy.t(
          'ما شاء الله! خلّصتي كل مهام النهاردة، وقت الراحة ☕✨',
          'Amazing! All tasks done for today — time to relax ☕✨',
        ),
        celebrate: true,
      );
    }
  }

  Future<void> _openAddTaskSheet() async {
    await showAppBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      wrapInFrame: true,
      floating: true,
      showDragHandle: true,
      builder: (_) => _AddHomeTaskSheet(
        initialCategory: _filter ?? HomeTaskCategory.cleaning,
      ),
    );
  }

  Future<void> _openAiPlanner() async {
    final added = await showAppBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      wrapInFrame: true,
      floating: true,
      showDragHandle: true,
      builder: (_) => const _AiTaskPlannerSheet(),
    );
    if (added != null && added > 0 && mounted) {
      final copy = ref.read(appCopyProvider);
      showAppToast(
        context,
        copy.t(
          'تمت إضافة $added مهام ذكية لقائمتك ✨',
          'Added $added smart tasks ✨',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final dark = isDarkOf(context);
    final brand = brandOf(context);
    final allTasks = ref.watch(homeTasksProvider);
    final filtered = _filter == null
        ? allTasks
        : allTasks.where((t) => t.category == _filter).toList();
    final sorted = [
      ...filtered.where((t) => !t.done),
      ...filtered.where((t) => t.done),
    ];

    final doneCount = allTasks.where((t) => t.done).length;
    final totalCount = allTasks.length;
    final progress = totalCount == 0 ? 0.0 : doneCount / totalCount;
    final minsLeft = allTasks
        .where((t) => !t.done)
        .fold<int>(0, (sum, t) => sum + t.minutes);

    final mm = (_sprintSecondsLeft ~/ 60).toString().padLeft(2, '0');
    final ss = (_sprintSecondsLeft % 60).toString().padLeft(2, '0');

    return Scaffold(
      backgroundColor: pageBgOf(context),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddTaskSheet,
        backgroundColor: brand,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text(
          copy.t('مهمة جديدة', 'New Task'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: pageBgOf(context),
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              icon: Icon(AppIcons.back, color: inkOf(context)),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              copy.t('مهام البيت الذكية 📋', 'Smart Home Tasks 📋'),
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: inkOf(context),
              ),
            ),
            actions: [
              if (doneCount > 0)
                TextButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    ref.read(homeTasksProvider.notifier).clearCompleted();
                  },
                  child: Text(
                    copy.t('مسح المكتمل', 'Clear done'),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: brand,
                    ),
                  ),
                ),
            ],
          ),

          // Hero Progress + 15-Min Speed Clean Timer
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            sliver: SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: dark
                        ? [
                            Color.alphaBlend(
                              brand.withValues(alpha: 0.25),
                              const Color(0xFF1D1829),
                            ),
                            const Color(0xFF171422),
                          ]
                        : [
                            Colors.white,
                            Color.alphaBlend(
                              brand.withValues(alpha: 0.12),
                              Colors.white,
                            ),
                          ],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: brand.withValues(alpha: dark ? 0.28 : 0.22),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 64,
                          height: 64,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: progress,
                                strokeWidth: 7,
                                backgroundColor:
                                    brand.withValues(alpha: 0.14),
                                valueColor: AlwaysStoppedAnimation(brand),
                                strokeCap: StrokeCap.round,
                              ),
                              Text(
                                '${(progress * 100).round()}%',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: inkOf(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                copy.t(
                                  'أنجزتي $doneCount من $totalCount مهام',
                                  '$doneCount of $totalCount tasks done',
                                ),
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: inkOf(context),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                minsLeft == 0
                                    ? copy.t(
                                        'البيت رايق وكل حاجة تمام ✨',
                                        'Everything is tidy & done ✨',
                                      )
                                    : copy.t(
                                        'متبقي حوالي $minsLeft دقيقة بس!',
                                        'About $minsLeft mins remaining!',
                                      ),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: mutedInkOf(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Built-in 15-min Speed-Clean Sprint Bar
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: cardColorOf(context).withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: hairlineOf(context)),
                      ),
                      child: Row(
                        children: [
                          const EmojiIcon('⏱️', size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _sprintTaskTitle ??
                                      copy.t(
                                        'تحدي الترويق السريع',
                                        'Speed-Clean Sprint',
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: mutedInkOf(context),
                                  ),
                                ),
                                Text(
                                  '$mm:$ss',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: _sprintRunning
                                        ? const Color(0xFFEA580C)
                                        : inkOf(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_sprintSecondsLeft < 15 * 60)
                            IconButton(
                              onPressed: _resetSprint,
                              icon: Icon(
                                Icons.refresh_rounded,
                                color: mutedInkOf(context),
                              ),
                            ),
                          Pressable(
                            onTap: _toggleSprint,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: _sprintRunning
                                      ? const [
                                          Color(0xFFF59E0B),
                                          Color(0xFFEA580C),
                                        ]
                                      : const [
                                          Color(0xFF22C55E),
                                          Color(0xFF16A34A),
                                        ],
                                ),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                _sprintRunning
                                    ? copy.t('إيقاف', 'Pause')
                                    : copy.t('ابدئي ١٥ د', 'Start 15m'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Power Tools Row: AI Smart Planner + Spin-the-Wheel Task Picker!
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    flex: 6,
                    child: Pressable(
                      onTap: _openAiPlanner,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF7B68EE), Color(0xFFEC4899)],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF7B68EE)
                                  .withValues(alpha: 0.26),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              alignment: Alignment.center,
                              child: const EmojiIcon('✨', size: 22),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    copy.t('مساعد المهام AI', 'AI Planner'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    copy.t('خطط ذكية للبيت', 'Smart ideas'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.88),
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
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 5,
                    child: Pressable(
                      onTap: _openSpinWheel,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFF59E0B), Color(0xFFEA580C)],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFEA580C)
                                  .withValues(alpha: 0.26),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              alignment: Alignment.center,
                              child: const EmojiIcon('🎡', size: 22),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    copy.t('عجلة الحظ', 'Spin Wheel'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    copy.t('أبدأ بإيه؟ 🎲', 'Pick for me'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.88),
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
                  ),
                ],
              ),
            ),
          ),

          // Category Filter Strip
          SliverToBoxAdapter(
            child: SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 6, right: 6),
                    child: ChoiceChip(
                      selected: _filter == null,
                      label: Text(copy.t('الكل ($totalCount)', 'All ($totalCount)')),
                      onSelected: (_) => setState(() => _filter = null),
                    ),
                  ),
                  for (final c in HomeTaskCategory.values)
                    Padding(
                      padding: const EdgeInsets.only(left: 4, right: 4),
                      child: ChoiceChip(
                        selected: _filter == c,
                        label: Text('${c.emoji} ${ar ? c.ar : c.en}'),
                        selectedColor: c.color.withValues(alpha: 0.2),
                        onSelected: (_) => setState(
                          () => _filter = _filter == c ? null : c,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 10)),

          // Tasks List
          if (sorted.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.all(32),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    const EmojiIcon('🏡', size: 54),
                    const SizedBox(height: 10),
                    Text(
                      copy.t(
                        'مفيش مهام هنا دلوقتي! أضيفي مهمة أو اطلبي اقتراحات من الذكاء الاصطناعي ✨',
                        'No tasks here yet! Add one or ask AI for smart ideas ✨',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: mutedInkOf(context),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
              sliver: SliverList.separated(
                itemCount: sorted.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final task = sorted[i];
                  return Dismissible(
                    key: ValueKey(task.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: AlignmentDirectional.centerEnd,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Icon(
                        Icons.delete_rounded,
                        color: Colors.white,
                      ),
                    ),
                    onDismissed: (_) =>
                        ref.read(homeTasksProvider.notifier).remove(task.id),
                    child: _TaskCard(
                      task: task,
                      ar: ar,
                      onToggle: () => _onToggleTask(task),
                      onPickReminder: () => _pickReminderForTask(task),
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

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.ar,
    required this.onToggle,
    required this.onPickReminder,
  });

  final HomeTask task;
  final bool ar;
  final VoidCallback onToggle;
  final VoidCallback onPickReminder;

  @override
  Widget build(BuildContext context) {
    final c = task.category.color;
    return Pressable(
      onTap: onToggle,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: task.done ? 0.62 : 1.0,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cardColorOf(context),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: task.done
                  ? const Color(0xFF22C55E).withValues(alpha: 0.4)
                  : hairlineOf(context),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: task.done ? const Color(0xFF22C55E) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: task.done
                        ? const Color(0xFF22C55E)
                        : c.withValues(alpha: 0.65),
                    width: 2.2,
                  ),
                ),
                alignment: Alignment.center,
                child: task.done
                    ? const Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: Colors.white,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: c.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: EmojiIcon(task.emoji, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: inkOf(context),
                        decoration:
                            task.done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _MiniTag(
                          label: ar ? task.category.ar : task.category.en,
                          color: c,
                        ),
                        _MiniTag(
                          label: '${task.slot.emoji} ${task.minutes} ${ar ? 'د' : 'm'}',
                          color: mutedInkOf(context),
                        ),
                        if (task.kidHelper)
                          _MiniTag(
                            label: ar ? '⭐ مساعدة طفل' : '⭐ Kid helper',
                            color: const Color(0xFFD97706),
                          ),
                        if (task.hasReminder)
                          _MiniTag(
                            label: '🔔 ${task.formattedReminder(arabic: ar)}',
                            color: const Color(0xFF0EA5E9),
                          ),
                        if (task.aiSuggested)
                          const _MiniTag(
                            label: '✨ AI',
                            color: Color(0xFF7B68EE),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!task.done)
                IconButton(
                  tooltip: ar ? 'ضبط تذكير' : 'Set reminder',
                  onPressed: onPickReminder,
                  icon: Icon(
                    task.hasReminder
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    color: task.hasReminder
                        ? const Color(0xFFF59E0B)
                        : mutedInkOf(context),
                    size: 22,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _AddHomeTaskSheet extends ConsumerStatefulWidget {
  const _AddHomeTaskSheet({required this.initialCategory});
  final HomeTaskCategory initialCategory;

  @override
  ConsumerState<_AddHomeTaskSheet> createState() => _AddHomeTaskSheetState();
}

class _AddHomeTaskSheetState extends ConsumerState<_AddHomeTaskSheet> {
  final _ctrl = TextEditingController();
  late HomeTaskCategory _category = widget.initialCategory;
  HomeTaskSlot _slot = HomeTaskSlot.anytime;
  int _minutes = 15;
  bool _kidHelper = false;
  TimeOfDay? _reminder;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (_ctrl.text.trim().isEmpty) return;
    ref
        .read(homeTasksProvider.notifier)
        .add(
          title: _ctrl.text,
          category: _category,
          slot: _slot,
          minutes: _minutes,
          kidHelper: _kidHelper,
          reminderHour: _reminder?.hour,
          reminderMinute: _reminder?.minute,
        );
    GameSfx.pop();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom + 8,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              copy.t('مهمة جديدة للبيت 📋', 'New Home Task 📋'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: inkOf(context),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ctrl,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: copy.t(
                  'مثال: تطبيق الغسيل أو ترويق أوضة اللعب...',
                  'e.g. Fold laundry or tidy the playroom...',
                ),
                prefixIcon: Padding(
                  padding: const EdgeInsets.all(10),
                  child: EmojiIcon(_category.emoji, size: 22),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              copy.t('القسم', 'Category'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: mutedInkOf(context),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in HomeTaskCategory.values)
                  ChoiceChip(
                    selected: _category == c,
                    label: Text('${c.emoji} ${ar ? c.ar : c.en}'),
                    selectedColor: c.color.withValues(alpha: 0.2),
                    onSelected: (_) => setState(() => _category = c),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              copy.t('الوقت المناسب والمدة', 'Time & Duration'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: mutedInkOf(context),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in HomeTaskSlot.values)
                  ChoiceChip(
                    selected: _slot == s,
                    label: Text('${s.emoji} ${ar ? s.ar : s.en}'),
                    onSelected: (_) => setState(() => _slot = s),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final m in const [5, 10, 15, 30, 45])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ChoiceChip(
                        selected: _minutes == m,
                        label: Text('$m ${copy.t('د', 'm')}'),
                        onSelected: (_) => setState(() => _minutes = m),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _kidHelper,
              title: Text(
                copy.t(
                  'الطفل يقدر يساعدني فيها (يكسب نجمة ⭐)',
                  'Kid can help with this (earns a star ⭐)',
                ),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: inkOf(context),
                ),
              ),
              onChanged: (v) => setState(() => _kidHelper = v),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                _reminder != null
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_none_rounded,
                color: _reminder != null
                    ? const Color(0xFFF59E0B)
                    : mutedInkOf(context),
              ),
              title: Text(
                _reminder != null
                    ? copy.t(
                        'تذكير الساعة ${HomeTask(id: '', title: '', emoji: '', category: _category, reminderHour: _reminder!.hour, reminderMinute: _reminder!.minute, createdAt: 0).formattedReminder(arabic: true)} 🔔',
                        'Reminder at ${_reminder!.format(context)} 🔔',
                      )
                    : copy.t('ضبط تذكير في وقت معين (اختياري)', 'Set a reminder time (optional)'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: inkOf(context),
                ),
              ),
              trailing: _reminder != null
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => setState(() => _reminder = null),
                    )
                  : const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                final now = TimeOfDay.now();
                final picked = await showTimePicker(
                  context: context,
                  initialTime: _reminder ?? TimeOfDay(hour: (now.hour + 1) % 24, minute: 0),
                );
                if (picked != null && mounted) {
                  setState(() => _reminder = picked);
                }
              },
            ),
            const SizedBox(height: 10),
            GlowButton(
              label: copy.t('إضافة المهمة ✨', 'Add Task ✨'),
              height: 54,
              colors: brandGradientOf(context),
              foreground: Colors.white,
              onTap: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _AiTaskPlannerSheet extends ConsumerStatefulWidget {
  const _AiTaskPlannerSheet();

  @override
  ConsumerState<_AiTaskPlannerSheet> createState() =>
      _AiTaskPlannerSheetState();
}

class _AiTaskPlannerSheetState extends ConsumerState<_AiTaskPlannerSheet> {
  final _hintCtrl = TextEditingController();
  String _selectedPack = aiTaskPacks.first.id;
  bool _loading = false;
  List<HomeTask> _suggestions = const [];
  final Set<String> _pickedIds = <String>{};

  @override
  void dispose() {
    _hintCtrl.dispose();
    super.dispose();
  }

  Future<void> _runSuggest() async {
    setState(() {
      _loading = true;
      _suggestions = const [];
      _pickedIds.clear();
    });
    final apiKey = ref.read(apiKeysProvider).groq;
    final existing = ref.read(homeTasksProvider).map((t) => t.title).toList();
    final result = await suggestHomeTasks(
      apiKey: apiKey,
      existingTitles: existing,
      packId: _selectedPack,
      customHint: _hintCtrl.text,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _suggestions = result;
      _pickedIds.addAll(result.map((e) => e.id));
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom + 8,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const EmojiIcon('🤖', size: 28),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      copy.t('مساعد المهام الذكي ✨', 'Smart AI Task Planner ✨'),
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: inkOf(context),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                copy.t(
                  'اختاري خطة سريعة أو اكتبي وضعك دلوقتي وهقترحلك مهام مريحة ومناسبة!',
                  'Pick a smart pack or tell me your day and I’ll plan easy tasks!',
                ),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: mutedInkOf(context),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in aiTaskPacks)
                    ChoiceChip(
                      selected: _selectedPack == p.id,
                      label: Text('${p.emoji} ${ar ? p.titleAr : p.titleEn}'),
                      selectedColor: const Color(0xFF7B68EE).withValues(
                        alpha: 0.2,
                      ),
                      onSelected: (_) => setState(() => _selectedPack = p.id),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _hintCtrl,
                decoration: InputDecoration(
                  hintText: copy.t(
                    'طلب خاص (اختياري): عندي ضيوف، تعبانة النهاردة، المطبخ...',
                    'Optional: guests tonight, low energy, kitchen focus...',
                  ),
                  prefixIcon: const Icon(Icons.auto_awesome_rounded),
                ),
              ),
              const SizedBox(height: 12),
              GlowButton(
                label: _loading
                    ? copy.t('بفكرلك في أحلى خطة... ✨', 'Planning your tasks... ✨')
                    : copy.t('اقترح لي مهام ذكية ✨', 'Suggest Smart Tasks ✨'),
                height: 52,
                colors: const [Color(0xFF7B68EE), Color(0xFFEC4899)],
                foreground: Colors.white,
                onTap: _loading ? null : _runSuggest,
              ),
              if (_loading) ...[
                const SizedBox(height: 16),
                const Center(child: CircularProgressIndicator()),
              ],
              if (_suggestions.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  copy.t(
                    'اختاري المهام اللي تعجبك:',
                    'Select the tasks you’d like to add:',
                  ),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: inkOf(context),
                  ),
                ),
                const SizedBox(height: 8),
                for (final s in _suggestions)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: _pickedIds.contains(s.id),
                    onChanged: (v) {
                      setState(() {
                        if (v == true) {
                          _pickedIds.add(s.id);
                        } else {
                          _pickedIds.remove(s.id);
                        }
                      });
                    },
                    title: Text(
                      '${s.emoji} ${s.title}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: inkOf(context),
                      ),
                    ),
                    subtitle: Text(
                      '${ar ? s.category.ar : s.category.en} • ${s.minutes} ${copy.t('د', 'm')}${s.kidHelper ? ' • ⭐ ${copy.t('مساعدة طفل', 'Kid helper')}' : ''}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: mutedInkOf(context),
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                GlowButton(
                  label: copy.t(
                    'أضيفي المختار (${_pickedIds.length}) لقائمتي ✅',
                    'Add Selected (${_pickedIds.length}) ✅',
                  ),
                  height: 52,
                  colors: const [Color(0xFF22C55E), Color(0xFF16A34A)],
                  foreground: Colors.white,
                  onTap: _pickedIds.isEmpty
                      ? null
                      : () {
                          final chosen = _suggestions
                              .where((s) => _pickedIds.contains(s.id))
                              .toList();
                          ref
                              .read(homeTasksProvider.notifier)
                              .addBatch(chosen);
                          GameSfx.snap();
                          Navigator.pop(context, chosen.length);
                        },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
