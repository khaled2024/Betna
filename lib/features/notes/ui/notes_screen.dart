import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_dialogs.dart';
import '../../../core/ui/ios_page.dart';
import '../../../core/ui/motion.dart';
import '../../../core/audio/voice_input.dart';
import '../../settings/logic/app_language_provider.dart';
import '../logic/notes_provider.dart';

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _addTyped() {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    HapticFeedback.lightImpact();
    ref.read(notesProvider.notifier).add(text);
    _text.clear();
  }

  Future<void> _addSpoken() async {
    final copy = ref.read(appCopyProvider);
    final text = await showVoiceInput(context, hint: copy.notesVoiceExample);
    if (text == null) return;
    HapticFeedback.lightImpact();
    await ref.read(notesProvider.notifier).add(text);
  }

  @override
  Widget build(BuildContext context) {
    final notes = ref.watch(notesProvider);
    final notifier = ref.read(notesProvider.notifier);
    final copy = ref.watch(appCopyProvider);
    final hasDone = notes.any((n) => n.done);

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(
            child: ScreenHeader(
              title: copy.notesTitle,
              emoji: '📝',
              pastel: Pastel.butter,
              subtitle: copy.notesVoiceHint,
              trailing: hasDone
                  ? CupertinoButton(onPressed: notifier.clearDone, child: Text(copy.clearDoneNotes))
                  : null,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            sliver: SliverList.list(
              children: [
                GlowButton(icon: AppIcons.mic, label: copy.speakAndIWrite, onTap: _addSpoken),
                const SizedBox(height: 12),
                CupertinoTextField(
                  controller: _text,
                  placeholder: copy.notesHint,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: cardDecorationOf(context),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addTyped(),
                  suffix: CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    onPressed: _addTyped,
                    child: Icon(AppIcons.addCircle, color: brandOf(context)),
                  ),
                ),
              ],
            ),
          ),
          if (notes.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                emoji: '📝',
                title: copy.notesEmpty,
                message: copy.notesEmptyHint,
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.builder(
                itemCount: notes.length,
                itemBuilder: (context, i) {
                  final note = notes[i];
                  return EntranceAnimation(
                    key: ValueKey(note.id),
                    index: i.clamp(0, 8),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Dismissible(
                        key: ValueKey('dismiss-${note.id}'),
                        direction: DismissDirection.endToStart,
                        confirmDismiss: (_) => showIosConfirm(
                          context,
                          title: copy.deleteNoteTitle,
                          confirm: copy.delete,
                          destructive: true,
                        ),
                        onDismissed: (_) => notifier.remove(note.id),
                        background: Container(
                          decoration: BoxDecoration(
                            color: dangerColor,
                            borderRadius: BorderRadius.circular(cardRadius),
                          ),
                          alignment: AlignmentDirectional.centerEnd,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: const Icon(AppIcons.trash, color: Colors.white),
                        ),
                        child: _NoteCard(
                          note: note,
                          copy: copy,
                          onToggle: () {
                            HapticFeedback.selectionClick();
                            notifier.toggle(note.id);
                          },
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          SliverToBoxAdapter(child: SizedBox(height: 40 + MediaQuery.paddingOf(context).bottom)),
        ],
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.note, required this.copy, required this.onToggle});

  final HomeNote note;
  final AppCopy copy;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final d = note.createdAt;
    final time = '${d.hour}:${d.minute.toString().padLeft(2, '0')}';
    final when = dateOnly(d) == dateOnly(DateTime.now())
        ? copy.todayAt(time)
        : '${copy.weekday(d.weekday)} ${shortDate(d)}';
    return Pressable(
      scale: 0.98,
      onTap: onToggle,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: note.done ? 0.5 : 1,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: cardColorOf(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: note.done
                  ? successColor.withValues(alpha: 0.25)
                  : hairlineOf(context),
            ),
            boxShadow: softShadowOf(context),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: note.done
                      ? successColor
                      : const Color(0xFFFFB800).withValues(alpha: 0.16),
                  border: Border.all(
                    color: note.done ? successColor : const Color(0xFFFFB800),
                    width: 1.8,
                  ),
                ),
                child: Icon(
                  note.done ? AppIcons.check : AppIcons.notes,
                  size: 15,
                  color: note.done ? Colors.white : const Color(0xFFB57C00),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      note.text,
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                        color: inkOf(context),
                        decoration: note.done
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      when,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: mutedInkOf(context),
                      ),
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
