import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/api/api_keys.dart';
import '../../../core/utils/dates.dart';
import '../../../core/storage/storage.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/audio/voice_input.dart';
import '../../health/logic/health_provider.dart';
import '../../health/ui/health_screen.dart';
import '../../meals/logic/meals_providers.dart';
import '../../meals/logic/pantry_provider.dart';
import '../../meals/ui/meal_library_screen.dart';
import '../../meals/ui/pantry_screen.dart';
import '../../meals/ui/shopping_list_screen.dart';
import '../../notes/logic/notes_provider.dart';
import '../../notes/ui/notes_screen.dart';
import '../../profiles/data/profile.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../../settings/logic/app_language_provider.dart';
import '../../settings/ui/api_settings_screen.dart';
import '../../stories/ui/stories_screen.dart';
import '../logic/assistant_ai.dart';

void openAssistant(BuildContext context) =>
    Navigator.push(context, CupertinoPageRoute(builder: (_) => const AssistantScreen()));

class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  var _turns = <AssistantTurn>[];
  var _loading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    final raw = Storage.read(StorageKeys.assistantChat) as List? ?? const [];
    _turns = [for (final j in raw.take(20)) AssistantTurn.fromJson(Map<String, dynamic>.from(j as Map))];
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _persist() => Storage.write(StorageKeys.assistantChat, [for (final t in _turns.take(40)) t.toJson()]);

  String _contextSummary() {
    final copy = ref.read(appCopyProvider);
    final sep = copy.isArabic ? '، ' : ', ';
    final health = ref.read(healthProvider);
    final notes = ref.read(notesProvider).where((n) => !n.done).take(5).map((n) => n.text);
    final pantry = ref.read(pantryProvider).take(12);
    final week = weekStartOf(DateTime.now());
    final shopping = ref.read(shoppingProvider.notifier).of(week);
    final openShop = [...shopping.extras.where((e) => !shopping.checked.contains(e))].take(8);
    final meds = [
      for (final m in health.medicines.where((m) => m.activeOn(DateTime.now())).take(5))
        '${m.name}${m.dose.isEmpty ? '' : ' (${m.dose})'}',
    ];
    final next = health.nextAppointment;
    return [
      if (meds.isNotEmpty) copy.assistantActiveMeds(meds.join(sep)),
      if (next != null)
        copy.assistantNextAppointment(
          next.title,
          dateKey(next.at),
          '${next.at.hour}:${next.at.minute.toString().padLeft(2, '0')}',
        ),
      if (openShop.isNotEmpty) copy.assistantShoppingGaps(openShop.join(sep)),
      if (pantry.isNotEmpty) copy.assistantPantryContents(pantry.join(sep)),
      if (notes.isNotEmpty) copy.assistantOpenNotes(notes.join(sep)),
    ].join('\n');
  }

  Future<List<String>> _apply(List<AssistantAction> actions) async {
    final copy = ref.read(appCopyProvider);
    final done = <String>[];
    final week = weekStartOf(DateTime.now());
    for (final a in actions) {
      switch (a.type) {
        case 'add_note':
          final text = a.text.trim();
          if (text.isEmpty) break;
          await ref.read(notesProvider.notifier).add(text);
          done.add(copy.assistantAppliedNote(text));
        case 'add_shopping':
          final item = a.item.trim();
          if (item.isEmpty) break;
          await ref.read(shoppingProvider.notifier).addExtra(week, item);
          done.add(copy.assistantAppliedShopping(item));
        case 'add_pantry':
          final item = a.item.trim();
          if (item.isEmpty) break;
          await ref.read(pantryProvider.notifier).add(item);
          done.add(copy.assistantAppliedPantry(item));
        case 'add_medicine':
          final name = a.name.trim();
          if (name.isEmpty) break;
          final times = [
            for (final t in a.times)
              if (t.contains(':')) t,
          ];
          await ref
              .read(healthProvider.notifier)
              .addMedicine(
                Medicine(
                  id: DateTime.now().microsecondsSinceEpoch.toString(),
                  name: name,
                  dose: a.dose.trim(),
                  times: times.isEmpty ? const ['08:00', '20:00'] : (times.toList()..sort()),
                  start: dateOnly(DateTime.now()),
                  days: a.days,
                ),
              );
          done.add(copy.assistantAppliedMedicine(name));
        case 'add_appointment':
          final title = a.title.trim();
          final when = a.when;
          if (title.isEmpty || when == null) break;
          await ref
              .read(healthProvider.notifier)
              .addAppointment(
                Appointment(id: DateTime.now().microsecondsSinceEpoch.toString(), at: when, title: title, note: a.note),
              );
          done.add(copy.assistantAppliedAppointment(title));
        case 'open':
          if (!mounted) break;
          final screen = switch (a.screen) {
            'stories' => const StoriesScreen(),
            'health' => const HealthScreen(),
            'shopping' => const ShoppingListScreen(),
            'pantry' => const PantryScreen(),
            'meals' => const MealLibraryScreen(),
            'notes' => const NotesScreen(),
            _ => null,
          };
          if (screen != null) {
            done.add(copy.assistantAppliedOpen(a.screen));
            // Open after the reply is painted.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) Navigator.push(context, CupertinoPageRoute(builder: (_) => screen));
            });
          }
      }
    }
    return done;
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _loading) return;
    final keys = ref.read(apiKeysProvider);
    if (!keys.hasGroq) {
      openApiSettings(context);
      return;
    }

    setState(() {
      _turns = [..._turns, AssistantTurn(role: 'user', text: text)];
      _input.clear();
      _loading = true;
      _error = null;
    });
    _persist();
    _jumpBottom();

    try {
      final profiles = ref.read(profilesProvider);
      final result = await askMomAssistant(
        apiKey: keys.groqKey,
        message: text,
        kidName: profiles[ProfileId.kid]!.name,
        momName: profiles[ProfileId.mom]!.name,
        contextSummary: _contextSummary(),
        history: _turns.length <= 1 ? const [] : _turns.sublist(0, _turns.length - 1),
      );
      final applied = await _apply(result.actions);
      if (!mounted) return;
      HapticFeedback.lightImpact();
      setState(() {
        _turns = [..._turns, AssistantTurn(role: 'assistant', text: result.reply, actions: result.actions)];
        _loading = false;
      });
      _persist();
      _jumpBottom();
      if (applied.isNotEmpty) {
        // Keep the spoken reply; the chips under the bubble show what changed.
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e;
      });
    }
  }

  Future<void> _voice() async {
    final text = await showVoiceInput(context, hint: ref.read(appCopyProvider).assistantHint);
    if (text != null && text.trim().isNotEmpty) _send(text.trim());
  }

  void _jumpBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _clear() async {
    setState(() => _turns = []);
    await Storage.write(StorageKeys.assistantChat, []);
  }

  @override
  Widget build(BuildContext context) {
    final hasKey = ref.watch(apiKeysProvider).hasGroq;
    final mom = ref.watch(profilesProvider)[ProfileId.mom]!;
    final copy = ref.watch(appCopyProvider);
    final padding = MediaQuery.paddingOf(context);

    return Scaffold(
      backgroundColor: pageBgOf(context),
      body: Column(
        children: [
          ScreenHeader(
            title: copy.assistantFor(mom.name),
            subtitle: copy.assistantScreenSubtitle,
            emoji: '🤖',
            pastel: Pastel.lilac,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_turns.isNotEmpty) ...[
                  CircleIconButton(icon: AppIcons.trash, color: dangerColor, onTap: _clear),
                  const SizedBox(width: 8),
                ],
                CircleIconButton(
                  icon: hasKey ? AppIcons.settings : AppIcons.warning,
                  color: hasKey ? inkOf(context) : warningColor,
                  onTap: () => openApiSettings(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              children: [
                if (_turns.isEmpty) ...[
                  _Welcome(greeting: '${copy.greetingNow()} 👋', emptyText: copy.assistantEmpty),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in copy.assistantSuggestions)
                        PillChip(label: s, color: brandOf(context), onTap: () => _send(s)),
                    ],
                  ),
                ],
                for (final turn in _turns) _Bubble(turn: turn),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Align(alignment: AlignmentDirectional.centerStart, child: CupertinoActivityIndicator()),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('$_error', style: TextStyle(color: dangerColor, fontSize: 13)),
                  ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(12, 10, 12, 10 + padding.bottom),
            decoration: BoxDecoration(
              color: cardColorOf(context),
              border: Border(top: BorderSide(color: hairlineOf(context))),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: _voice,
                  icon: Icon(AppIcons.mic, color: brandOf(context)),
                ),
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    decoration: InputDecoration(hintText: copy.assistantTypeOrSpeak, border: InputBorder.none),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                IconButton(
                  onPressed: _loading ? null : _send,
                  icon: Icon(AppIcons.forward, color: _loading ? CupertinoColors.systemGrey3 : brandOf(context)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.greeting, required this.emptyText});

  final String greeting;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: cardColorOf(context), borderRadius: BorderRadius.circular(20), boxShadow: softShadowOf(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            greeting,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: inkOf(context)),
          ),
          const SizedBox(height: 6),
          Text(
            emptyText,
            style: TextStyle(fontSize: 14, height: 1.5, color: mutedInkOf(context)),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.turn});

  final AssistantTurn turn;

  @override
  Widget build(BuildContext context) {
    final mine = turn.role == 'user';
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? brandOf(context) : cardColorOf(context),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
          boxShadow: mine ? null : softShadowOf(context),
          border: !mine && isDarkOf(context) ? Border.all(color: hairlineOf(context)) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              turn.text,
              style: TextStyle(
                color: mine ? Colors.white : inkOf(context),
                fontSize: 15,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (turn.actions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final a in turn.actions)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: (mine ? Colors.white : brandOf(context)).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _label(a),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: mine ? Colors.white : brandOf(context),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _label(AssistantAction a) {
    final copy = currentAppCopy();
    return switch (a.type) {
      'add_note' => copy.assistantChipNote,
      'add_shopping' => copy.assistantChipShopping(a.item),
      'add_pantry' => copy.assistantChipPantry(a.item),
      'add_medicine' => copy.assistantChipMedicine(a.name),
      'add_appointment' => copy.assistantChipAppointment(a.title),
      'open' => copy.assistantChipOpen,
      _ => a.type,
    };
  }
}
