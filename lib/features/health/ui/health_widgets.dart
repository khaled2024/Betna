part of 'health_screen.dart';

Future<DateTime?> pickDate(
  BuildContext context, {
  required String title,
  required DateTime initial,
  DateTime? min,
  DateTime? max,
  CupertinoDatePickerMode mode = CupertinoDatePickerMode.date,
}) {
  var value = initial;
  // Tajawal is taller than SF; keep picker text compact to avoid the yellow overflow stripe.
  final pickerStyle = TextStyle(
    fontFamily: appFont,
    fontSize: 18,
    height: 1.0,
    leadingDistribution: TextLeadingDistribution.even,
    color: inkOf(context),
    decoration: TextDecoration.none,
  );
  return showCupertinoModalPopup<DateTime>(
    context: context,
    builder: (ctx) {
      final bottom = MediaQuery.paddingOf(ctx).bottom;
      return Material(
        color: Colors.transparent,
        child: DefaultTextStyle.merge(
          style: pickerStyle,
          child: CupertinoTheme(
            data: CupertinoTheme.of(ctx).copyWith(
              primaryColor: brandOf(ctx),
              textTheme: CupertinoTextThemeData(
                primaryColor: brandOf(ctx),
                actionTextStyle: TextStyle(fontFamily: appFont, fontSize: 17, color: brandOf(ctx)),
                dateTimePickerTextStyle: pickerStyle,
                textStyle: pickerStyle,
                pickerTextStyle: pickerStyle,
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: cardColorOf(context),
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                boxShadow: softShadowOf(context),
              ),
              child: Padding(
                padding: EdgeInsets.only(bottom: bottom),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 36,
                      height: 5,
                      decoration: BoxDecoration(
                        color: hairlineOf(context),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                      child: Row(
                        children: [
                          CupertinoButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(
                              currentAppCopy().cancel,
                              style: const TextStyle(fontFamily: appFont),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              title,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: appFont,
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                                color: inkOf(context),
                              ),
                            ),
                          ),
                          CupertinoButton(
                            onPressed: () => Navigator.pop(ctx, value),
                            child: Text(
                              currentAppCopy().okGotIt,
                              style: TextStyle(
                                fontFamily: appFont,
                                fontWeight: FontWeight.w800,
                                color: brandOf(ctx),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: mode == CupertinoDatePickerMode.dateAndTime ? 240 : 216,
                      child: MediaQuery(
                        data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.noScaling),
                        child: CupertinoDatePicker(
                          mode: mode,
                          initialDateTime: initial,
                          minimumDate: min,
                          maximumDate: max,
                          use24hFormat: false,
                          backgroundColor: cardColorOf(ctx),
                          onDateTimeChanged: (d) => value = d,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Accepts Arabic or Western digits.
double? parseNumber(String text) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  var t = text.trim().replaceAll('٫', '.').replaceAll(',', '.');
  for (var i = 0; i < 10; i++) {
    t = t.replaceAll(arabic[i], '$i');
  }
  return double.tryParse(t);
}

String _num(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

/// "8:30 ص" / "8:30 AM" from "08:30".
String timeLabel(String hhmm) {
  final parts = hhmm.split(':');
  final h = int.parse(parts[0]);
  final hour12 = h % 12 == 0 ? 12 : h % 12;
  return '$hour12:${parts[1]} ${currentAppCopy().amPm(h < 12)}';
}

String _hhmm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

class _Tabs extends StatelessWidget {
  const _Tabs({required this.selected, required this.onChanged, required this.copy});

  final _Tab selected;
  final ValueChanged<_Tab> onChanged;
  final AppCopy copy;

  @override
  Widget build(BuildContext context) {
    final items = [
      (_Tab.medicine, AppIcons.medicine, copy.medicines),
      (_Tab.vaccines, AppIcons.vaccine, copy.vaccines),
      (_Tab.growth, AppIcons.growth, copy.growth),
      (_Tab.doctor, AppIcons.doctor, copy.doctor),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: cardDecorationOf(context),
      child: Row(
        children: [
          for (final (tab, icon, label) in items)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(tab),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
                  decoration: BoxDecoration(
                    color: selected == tab ? _healthColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(cardRadius - 4),
                  ),
                  child: Column(
                    children: [
                      Icon(icon, size: 22, color: selected == tab ? Colors.white : inkOf(context)),
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: selected == tab ? Colors.white : inkOf(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
    child: Text(
      text,
      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: inkOf(context)),
    ),
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.text, this.action, this.onAction});

  final IconData icon;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecorationOf(context),
      child: Column(
        children: [
          Row(
            children: [
              Icon(icon, color: _healthColor),
              const SizedBox(width: 10),
              Expanded(
                child: Text(text, style: TextStyle(height: 1.5, color: inkOf(context))),
              ),
            ],
          ),
          if (action != null) ...[
            const SizedBox(height: 10),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: onAction,
              child: Text(
                action!,
                style: const TextStyle(fontWeight: FontWeight.w700, color: _healthColor),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Swipe extends StatelessWidget {
  const _Swipe({super.key, required this.confirm, required this.onDelete, required this.child});

  final String confirm;
  final VoidCallback onDelete;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey('dismiss-$key'),
        direction: DismissDirection.endToStart,
        confirmDismiss: (_) =>
            showIosConfirm(context, title: confirm, confirm: currentAppCopy().delete, destructive: true),
        onDismissed: (_) => onDelete(),
        background: Container(
          decoration: BoxDecoration(color: dangerColor, borderRadius: BorderRadius.circular(cardRadius)),
          alignment: AlignmentDirectional.centerEnd,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: const Icon(AppIcons.trash, color: Colors.white),
        ),
        child: child,
      ),
    );
  }
}

class _VaccineRow extends StatelessWidget {
  const _VaccineRow({
    required this.vaccine,
    required this.due,
    required this.doneOn,
    required this.isNext,
    required this.overdue,
    required this.onTap,
    this.showDivider = true,
  });

  final Vaccine vaccine;
  final DateTime due;
  final String? doneOn;
  final bool isNext;
  final bool overdue;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    final done = doneOn != null;
    final doneDate = done ? parseDateKey(doneOn!) : null;
    final accent = done
        ? _healthColor
        : overdue
            ? dangerColor
            : isNext
                ? _healthColor
                : CupertinoColors.systemGrey;
    final dateText = done
        ? copy.vaccineTakenOn('${shortDate(doneDate!)}/${doneDate.year}')
        : copy.vaccineDueOn('${shortDate(due)}/${due.year}');

    return Column(
      children: [
        Pressable(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    done ? AppIcons.checkCircle : AppIcons.vaccine,
                    size: 20,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vaccine.name,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.35,
                          fontWeight: FontWeight.w700,
                          color: inkOf(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dateText,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.3,
                          color: mutedInkOf(context),
                        ),
                      ),
                      if (!done && (overdue || isNext)) ...[
                        const SizedBox(height: 8),
                        _Badge(
                          overdue ? copy.vaccineOverdue : copy.upcomingLabel,
                          overdue ? dangerColor : _healthColor,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 62),
            child: Divider(height: 1, thickness: 1, color: hairlineOf(context)),
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
    ),
  );
}

class _DoseRow extends StatelessWidget {
  const _DoseRow({required this.medicine, required this.time, required this.taken, required this.onTap});

  final Medicine medicine;
  final String time;
  final bool taken;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoListTile(
      onTap: onTap,
      leading: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: taken ? _healthColor : Colors.transparent,
          border: Border.all(color: taken ? _healthColor : CupertinoColors.systemGrey3, width: 2),
        ),
        child: taken ? const Icon(AppIcons.check, color: Colors.white, size: 16) : null,
      ),
      title: Text(
        medicine.name,
        style: TextStyle(
          decoration: taken ? TextDecoration.lineThrough : null,
          color: taken ? CupertinoColors.tertiaryLabel : inkOf(context),
        ),
      ),
      subtitle: medicine.dose.isEmpty ? null : Text(medicine.dose),
      additionalInfo: Text(timeLabel(time), style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }
}

class _MedicineCard extends StatelessWidget {
  const _MedicineCard({required this.medicine});

  final Medicine medicine;

  @override
  Widget build(BuildContext context) {
    final m = medicine;
    final now = DateTime.now();
    final copy = currentAppCopy();
    final finished = copy.medFinished;
    final status = m.days == 0
        ? copy.ongoingMed
        : m.activeOn(now)
        ? copy.medDayOf(m.dayNumber(now), m.days)
        : (now.isBefore(m.start) ? copy.medStarts(shortDate(m.start)) : finished);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecorationOf(context),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _healthColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(AppIcons.medicine, color: _healthColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.name,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: inkOf(context)),
                ),
                if (m.dose.isNotEmpty) Text(m.dose, style: TextStyle(color: mutedInkOf(context))),
                const SizedBox(height: 4),
                Text(
                  m.times.map(timeLabel).join('  •  '),
                  style: const TextStyle(fontSize: 13, color: _healthColor, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          _Badge(status, status == finished ? CupertinoColors.systemGrey : _healthColor),
        ],
      ),
    );
  }
}

class _MedicineEditor extends StatefulWidget {
  const _MedicineEditor({this.initial});

  final Medicine? initial;

  @override
  State<_MedicineEditor> createState() => _MedicineEditorState();
}

class _MedicineEditorState extends State<_MedicineEditor> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late final _dose = TextEditingController(text: widget.initial?.dose ?? '');
  late final _times = <String>{
    ...(widget.initial?.times ?? const ['08:00', '20:00']),
  };
  late var _days = widget.initial?.days ?? 5;
  static const _presetTimes = ['08:00', '14:00', '20:00'];
  static const _dayOptions = [3, 5, 7, 10, 14, 0];

  @override
  void dispose() {
    _name.dispose();
    _dose.dispose();
    super.dispose();
  }

  Future<void> _customTime() async {
    final now = DateTime.now();
    final picked = await pickDate(
      context,
      title: currentAppCopy().doseTimeTitle,
      initial: DateTime(now.year, now.month, now.day, 12),
      mode: CupertinoDatePickerMode.time,
    );
    if (picked != null) setState(() => _times.add(_hhmm(picked)));
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty || _times.isEmpty) return;
    Navigator.pop(
      context,
      Medicine(
        id: widget.initial?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        name: name,
        dose: _dose.text.trim(),
        times: _times.toList()..sort(),
        start: widget.initial?.start ?? dateOnly(DateTime.now()),
        days: _days,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    final allTimes = {..._presetTimes, ..._times}.toList()..sort();
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.initial == null ? copy.newMedicine : copy.reviewMedicine,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: inkOf(context)),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            autofocus: true,
            decoration: InputDecoration(labelText: copy.medNameLabel, hintText: copy.medNameHint),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _dose,
            decoration: InputDecoration(labelText: copy.medDoseLabel, hintText: copy.medDoseHint),
          ),
          const SizedBox(height: 16),
          Text(
            copy.medTimesLabel,
            style: TextStyle(fontWeight: FontWeight.w700, color: inkOf(context)),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in allTimes)
                PillChip(
                  label: timeLabel(t),
                  selected: _times.contains(t),
                  color: _healthColor,
                  onTap: () => setState(() => _times.contains(t) ? _times.remove(t) : _times.add(t)),
                ),
              PillChip(label: copy.addAnotherTime, color: _healthColor, onTap: _customTime),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            copy.forDuration,
            style: TextStyle(fontWeight: FontWeight.w700, color: inkOf(context)),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final d in _dayOptions)
                PillChip(
                  label: copy.medDaysChip(d),
                  selected: _days == d,
                  color: _healthColor,
                  onTap: () => setState(() => _days = d),
                ),
            ],
          ),
          const SizedBox(height: 20),
          GlowButton(label: copy.save, colors: const [_healthColor], onTap: _save),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.unit, required this.delta});

  final String label;
  final double? value;
  final String unit;
  final double? delta;

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecorationOf(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: mutedInkOf(context))),
          const SizedBox(height: 4),
          Text(
            value == null ? '—' : '${_num(value!)} $unit',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: inkOf(context)),
          ),
          if (delta != null && delta != 0)
            Text(
              copy.deltaFromLast('${delta! > 0 ? '+' : ''}${_num(delta!)}'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: delta! > 0 ? _healthColor : warningColor,
              ),
            ),
        ],
      ),
    );
  }
}

class _GrowthChart extends StatefulWidget {
  const _GrowthChart({required this.entries});

  final List<GrowthEntry> entries;

  @override
  State<_GrowthChart> createState() => _GrowthChartState();
}

class _GrowthChartState extends State<_GrowthChart> {
  var _weight = true;

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    final points = [
      for (final e in widget.entries)
        if ((_weight ? e.weightKg : e.heightCm) case final v?) (e.date, v),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: cardDecorationOf(context),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                _weight ? copy.weightOverTime : copy.heightOverTime,
                style: TextStyle(fontWeight: FontWeight.w800, color: inkOf(context)),
              ),
              const Spacer(),
              PillChip(
                label: copy.weightShort,
                selected: _weight,
                color: _healthColor,
                onTap: () => setState(() => _weight = true),
              ),
              const SizedBox(width: 6),
              PillChip(
                label: copy.heightShort,
                selected: !_weight,
                color: _healthColor,
                onTap: () => setState(() => _weight = false),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 150,
            child: points.length < 2
                ? Center(
                    child: Text(copy.needTwoMeasurements, style: TextStyle(color: mutedInkOf(context))),
                  )
                : Directionality(
                    textDirection: TextDirection.ltr,
                    child: CustomPaint(size: Size.infinite, painter: _LinePainter(points, mutedInkOf(context))),
                  ),
          ),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.points, this.labelColor);

  final List<(DateTime, double)> points;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    final values = points.map((p) => p.$2);
    var minV = values.reduce((a, b) => a < b ? a : b);
    var maxV = values.reduce((a, b) => a > b ? a : b);
    if (maxV - minV < 1) {
      minV -= 0.5;
      maxV += 0.5;
    }
    final first = points.first.$1.millisecondsSinceEpoch.toDouble();
    final span = (points.last.$1.millisecondsSinceEpoch - first).toDouble();
    const pad = 12.0;
    Offset at((DateTime, double) p) => Offset(
      pad + (span == 0 ? 0 : (p.$1.millisecondsSinceEpoch - first) / span) * (size.width - pad * 2),
      pad + (1 - (p.$2 - minV) / (maxV - minV)) * (size.height - pad * 2 - 14),
    );

    final path = Path()..moveTo(at(points.first).dx, at(points.first).dy);
    for (final p in points.skip(1)) {
      path.lineTo(at(p).dx, at(p).dy);
    }
    final fill = Path.from(path)
      ..lineTo(at(points.last).dx, size.height - 14)
      ..lineTo(at(points.first).dx, size.height - 14)
      ..close();
    canvas.drawPath(fill, Paint()..color = _healthColor.withValues(alpha: 0.12));
    canvas.drawPath(
      path,
      Paint()
        ..color = _healthColor
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (final p in points) {
      canvas.drawCircle(at(p), 5, Paint()..color = Colors.white);
      canvas.drawCircle(at(p), 3.5, Paint()..color = _healthColor);
    }
    for (final p in [points.first, points.last]) {
      final tp = TextPainter(
        text: TextSpan(
          text: _num(p.$2),
          style: TextStyle(fontSize: 12, color: labelColor, fontWeight: FontWeight.w700),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final o = at(p);
      tp.paint(canvas, Offset((o.dx - tp.width / 2).clamp(0, size.width - tp.width), size.height - tp.height));
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.points != points || old.labelColor != labelColor;
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final copy = currentAppCopy();
    final days = dateOnly(a.at).difference(dateOnly(DateTime.now())).inDays;
    final when = days == 0
        ? copy.todayRelative
        : days == 1
        ? copy.tomorrowRelative
        : days > 1
        ? copy.inDaysRelative(days)
        : '${weekdayNames(copy)[a.at.weekday]} ${shortDate(a.at)}';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecorationOf(context),
      child: Row(
        children: [
          Container(
            width: 56,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: _healthColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  '${a.at.day}',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _healthColor),
                ),
                Text(weekdayNames(copy)[a.at.weekday]!, style: TextStyle(fontSize: 12, color: _healthColor)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.title,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: inkOf(context)),
                ),
                Text('$when • ${timeLabel(_hhmm(a.at))}', style: TextStyle(color: mutedInkOf(context))),
                if (a.note.isNotEmpty) Text(a.note, style: TextStyle(fontSize: 13, color: inkOf(context))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppointmentEditor extends StatefulWidget {
  const _AppointmentEditor();

  @override
  State<_AppointmentEditor> createState() => _AppointmentEditorState();
}

class _AppointmentEditorState extends State<_AppointmentEditor> {
  final _title = TextEditingController();
  final _note = TextEditingController();
  late DateTime _at = () {
    final t = addDays(DateTime.now(), 1);
    return DateTime(t.year, t.month, t.day, 17);
  }();

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final picked = await pickDate(
      context,
      title: currentAppCopy().appointmentWhenTitle,
      initial: _at,
      min: DateTime.now().subtract(const Duration(days: 365)),
      mode: CupertinoDatePickerMode.dateAndTime,
    );
    if (picked != null) setState(() => _at = picked);
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    Navigator.pop(
      context,
      Appointment(id: DateTime.now().microsecondsSinceEpoch.toString(), at: _at, title: title, note: _note.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            copy.doctorVisit,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: inkOf(context)),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            autofocus: true,
            decoration: InputDecoration(labelText: copy.doctorOrReason, hintText: copy.doctorOrReasonHint),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            decoration: InputDecoration(labelText: copy.noteOptional),
          ),
          const SizedBox(height: 12),
          Pressable(
            onTap: _pick,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: cardDecorationOf(context),
              child: Row(
                children: [
                  Icon(AppIcons.calendar, color: _healthColor),
                  const SizedBox(width: 10),
                  Text(
                    '${weekdayNames(copy)[_at.weekday]} ${shortDate(_at)} • ${timeLabel(_hhmm(_at))}',
                    style: TextStyle(fontWeight: FontWeight.w700, color: inkOf(context)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          GlowButton(label: copy.save, colors: const [_healthColor], onTap: _save),
        ],
      ),
    );
  }
}

/// Lets mom keep, edit, or drop each medicine the AI read from a photo.
class _PrescriptionReview extends StatefulWidget {
  const _PrescriptionReview({required this.medicines});

  final List<Medicine> medicines;

  @override
  State<_PrescriptionReview> createState() => _PrescriptionReviewState();
}

class _PrescriptionReviewState extends State<_PrescriptionReview> {
  late final _items = [...widget.medicines];

  Future<void> _edit(int index) async {
    final edited = await showModalBottomSheet<Medicine>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _MedicineEditor(initial: _items[index]),
    );
    if (edited != null) setState(() => _items[index] = edited);
  }

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              copy.reviewMedicines,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: inkOf(context)),
            ),
            const SizedBox(height: 6),
            Text(
              copy.reviewMedsHint,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: mutedInkOf(context)),
            ),
            const SizedBox(height: 14),
            for (final (i, m) in _items.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: cardDecorationOf(context),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.name,
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: inkOf(context)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                if (m.dose.isNotEmpty) m.dose,
                                m.times.map(timeLabel).join(' · '),
                                copy.medDaysChip(m.days),
                              ].join('  ·  '),
                              style: TextStyle(fontSize: 13, color: mutedInkOf(context)),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => _edit(i),
                        icon: Icon(AppIcons.edit, color: _healthColor),
                      ),
                      IconButton(
                        onPressed: () => setState(() => _items.removeAt(i)),
                        icon: Icon(AppIcons.close, color: CupertinoColors.systemGrey),
                      ),
                    ],
                  ),
                ),
              ),
            if (_items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  copy.noMedsLeft,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: mutedInkOf(context)),
                ),
              ),
            GlowButton(
              label: _items.isEmpty ? copy.cancel : copy.saveMedsCount(_items.length),
              colors: const [_healthColor],
              onTap: () => Navigator.pop(context, _items.isEmpty ? null : _items),
            ),
          ],
        ),
      ),
    );
  }
}
