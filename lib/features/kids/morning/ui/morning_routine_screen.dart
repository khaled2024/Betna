import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../games/ui/kids_play_frame.dart';
import '../../logic/stars_provider.dart';
import '../logic/morning_checklist.dart';
import '../data/morning_jobs.dart';

/// Picture checklist a small child can finish without reading.
class MorningRoutineScreen extends ConsumerStatefulWidget {
  const MorningRoutineScreen({super.key});

  @override
  ConsumerState<MorningRoutineScreen> createState() =>
      _MorningRoutineScreenState();
}

class _MorningRoutineScreenState extends ConsumerState<MorningRoutineScreen> {
  late MorningChecklist _checklist;
  final _locked = <String>{};

  @override
  void initState() {
    super.initState();
    _checklist = MorningChecklist.forToday(
      childIndex: ref.read(activeChildIndexProvider),
    );
  }

  Future<void> _markDone(MorningJob job) async {
    if (_locked.contains(job.id)) return;
    final now = DateTime.now();
    final result = finishMorningJob(_checklist, job.id, now);
    final unchanged =
        !result.giveStar &&
        result.checklist.date == _checklist.date &&
        setEquals(result.checklist.done, _checklist.done);
    if (unchanged) return;

    _locked.add(job.id);
    final label = ref.read(appCopyProvider).t(job.starArabic, job.starEnglish);
    setState(() => _checklist = result.checklist);
    HapticFeedback.lightImpact();
    // give() updates today's stars before its own disk write, so the parent
    // screen can show the star as soon as the picture is tapped.
    final star = result.giveStar
        ? ref.read(starsProvider.notifier).give(label)
        : null;
    try {
      await result.checklist.save();
      if (star != null) await star;
    } finally {
      _locked.remove(job.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final doneCount = morningJobs
        .where((job) => _checklist.isDone(job.id))
        .length;

    return KidsPlayFrame(
      title: copy.t('روتين الصباح', 'Morning'),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 600;
          return Padding(
            padding: EdgeInsets.fromLTRB(wide ? 28 : 16, 4, wide ? 28 : 16, 12),
            child: Column(
              children: [
                _MorningStatus(copy: copy, doneCount: doneCount),
                const SizedBox(height: 8),
                Expanded(
                  child: wide
                      ? _TwoColumns(
                          jobs: morningJobs,
                          isDone: _checklist.isDone,
                          onTap: _markDone,
                          copy: copy,
                        )
                      : _PhoneStack(
                          jobs: morningJobs,
                          isDone: _checklist.isDone,
                          onTap: _markDone,
                          copy: copy,
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MorningStatus extends StatelessWidget {
  const _MorningStatus({required this.copy, required this.doneCount});

  final AppCopy copy;
  final int doneCount;

  @override
  Widget build(BuildContext context) {
    final allDone = doneCount == morningJobs.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        KidsRoundDots(
          filled: doneCount,
          total: morningJobs.length,
          color: const Color(0xFF2E9A62),
        ),
        if (allDone)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const EmojiIcon('⭐', size: 28),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  copy.t('خلصت الصباح', 'Morning is done'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: inkOf(context),
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _PhoneStack extends StatelessWidget {
  const _PhoneStack({
    required this.jobs,
    required this.isDone,
    required this.onTap,
    required this.copy,
  });

  final List<MorningJob> jobs;
  final bool Function(String id) isDone;
  final ValueChanged<MorningJob> onTap;
  final AppCopy copy;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < jobs.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          Expanded(
            child: _JobTile(
              job: jobs[i],
              done: isDone(jobs[i].id),
              copy: copy,
              onTap: () => onTap(jobs[i]),
            ),
          ),
        ],
      ],
    );
  }
}

class _TwoColumns extends StatelessWidget {
  const _TwoColumns({
    required this.jobs,
    required this.isDone,
    required this.onTap,
    required this.copy,
  });

  final List<MorningJob> jobs;
  final bool Function(String id) isDone;
  final ValueChanged<MorningJob> onTap;
  final AppCopy copy;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: Row(
          children: [
            Expanded(child: _pair(jobs[0], jobs[2])),
            const SizedBox(width: 16),
            Expanded(child: _pair(jobs[1], jobs[3])),
          ],
        ),
      ),
    );
  }

  Widget _pair(MorningJob top, MorningJob bottom) {
    return Column(
      children: [
        Expanded(child: _tile(top)),
        const SizedBox(height: 16),
        Expanded(child: _tile(bottom)),
      ],
    );
  }

  Widget _tile(MorningJob job) {
    return _JobTile(
      job: job,
      done: isDone(job.id),
      copy: copy,
      onTap: () => onTap(job),
    );
  }
}

class _JobTile extends StatelessWidget {
  const _JobTile({
    required this.job,
    required this.done,
    required this.copy,
    required this.onTap,
  });

  final MorningJob job;
  final bool done;
  final AppCopy copy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final word = copy.t(job.wordArabic, job.wordEnglish);
    final dark = isDarkOf(context);
    return Semantics(
      button: true,
      selected: done,
      label: word,
      child: SizedBox.expand(
        child: Material(
          color: done
              ? (dark ? const Color(0xFF1A2B24) : const Color(0xFFF4FBF7))
              : cardColorOf(context),
          borderRadius: BorderRadius.circular(32),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('morning-job-${job.id}'),
            enableFeedback: false,
            onTap: onTap,
            borderRadius: BorderRadius.circular(32),
            splashColor: dark ? job.ink.withValues(alpha: 0.25) : job.wash,
            highlightColor: dark
                ? job.ink.withValues(alpha: 0.18)
                : job.wash.withValues(alpha: 0.55),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: done
                      ? const Color(0xFF52B788)
                      : (dark ? job.ink.withValues(alpha: 0.35) : job.wash),
                  width: dark ? 2 : 3,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final showWord =
                      constraints.maxHeight >= 84 && constraints.maxWidth >= 72;
                  return Column(
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, pictureBox) {
                            final side = math.min(
                              pictureBox.maxWidth,
                              pictureBox.maxHeight,
                            );
                            final picture = (side * 0.86).clamp(0.0, 150.0);
                            final badge = (picture * 0.28).clamp(0.0, 36.0);
                            return Stack(
                              alignment: Alignment.center,
                              children: [
                                if (picture > 0)
                                  EmojiIcon(job.emoji, size: picture),
                                if (done && badge >= 16)
                                  Align(
                                    alignment: AlignmentDirectional.topStart,
                                    child: EmojiIcon('✅', size: badge),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                      if (showWord)
                        ExcludeSemantics(
                          child: Text(
                            word,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: dark
                                  ? Color.lerp(job.ink, Colors.white, 0.55)
                                  : job.ink,
                              fontSize: constraints.maxWidth >= 220 ? 22 : 16,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                              decoration: done
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
