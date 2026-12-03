import 'package:home_widget/home_widget.dart';

import '../../features/health/data/health_models.dart';
import '../../features/meals/data/meal.dart';
import '../../features/settings/logic/app_copy.dart';
import '../storage/storage.dart';

/// Android AppWidget provider / iOS widget kind name.
const homeScreenWidgetName = 'HomeGlanceWidgetProvider';
const homeScreenIosKind = 'HomeGlanceWidget';

/// Pushes budget + today's meds onto the home-screen widget.
abstract final class HomeScreenWidget {
  static const _budgetTitle = 'widget_budget_title';
  static const _budgetValue = 'widget_budget_value';
  static const _budgetHint = 'widget_budget_hint';
  static const _medsTitle = 'widget_meds_title';
  static const _medsValue = 'widget_meds_value';
  static const _medsHint = 'widget_meds_hint';
  static const _updatedAt = 'widget_updated_at';

  static Future<void> sync({AppCopy? copy}) async {
    if (!Storage.isReady) return;
    try {
      await HomeWidget.setAppGroupId('group.com.home.homeHelper');
      final c = copy ?? currentAppCopy();
      final payload = _build(c);
      await Future.wait([
        HomeWidget.saveWidgetData<String>(_budgetTitle, payload.budgetTitle),
        HomeWidget.saveWidgetData<String>(_budgetValue, payload.budgetValue),
        HomeWidget.saveWidgetData<String>(_budgetHint, payload.budgetHint),
        HomeWidget.saveWidgetData<String>(_medsTitle, payload.medsTitle),
        HomeWidget.saveWidgetData<String>(_medsValue, payload.medsValue),
        HomeWidget.saveWidgetData<String>(_medsHint, payload.medsHint),
        HomeWidget.saveWidgetData<String>(_updatedAt, payload.updatedAt),
      ]);
      await HomeWidget.updateWidget(
        name: homeScreenWidgetName,
        androidName: homeScreenWidgetName,
        iOSName: homeScreenIosKind,
        qualifiedAndroidName: 'com.home.home_helper.$homeScreenWidgetName',
      );
    } catch (_) {
      // Native widget bridge may be unavailable (simulator desktop, first install).
    }
  }

  static _WidgetPayload _build(AppCopy copy) {
    final budget = (Storage.read(StorageKeys.budget) as num?)?.toDouble() ?? 0;
    final shoppingRaw = Storage.read(StorageKeys.shopping) as Map?;
    final shopping = {
      for (final e in (shoppingRaw ?? const {}).entries)
        e.key as String: ShoppingState.fromJson(
          Map<String, dynamic>.from(e.value as Map),
        ),
    };
    final now = DateTime.now();
    final month = DateTime(now.year, now.month);
    final spent = shoppingSpentInMonth(shopping, month);

    final String budgetValue;
    final String budgetHint;
    if (budget <= 0) {
      budgetValue = copy.t('—', '—');
      budgetHint = copy.t('حطي ميزانية', 'Set a budget');
    } else {
      final left = budget - spent;
      final money = _money(left.abs());
      budgetValue = left < 0
          ? copy.t(
              '+${_withCurrency(copy, money)}',
              '+${_withCurrency(copy, money)}',
            )
          : _withCurrency(copy, money);
      budgetHint = copy.t(
        '${_withCurrency(copy, _money(spent))} من ${_withCurrency(copy, _money(budget))}',
        '${_withCurrency(copy, _money(spent))} of ${_withCurrency(copy, _money(budget))}',
      );
    }

    final healthRaw = Storage.read(StorageKeys.health) as Map?;
    final health = healthRaw == null
        ? const HealthData()
        : HealthData.fromJson(Map<String, dynamic>.from(healthRaw));
    final taken = health.dosesOn(now);
    final due = health.dosesDueOn(now);
    final pending = [
      for (final d in due)
        if (!taken.contains('${d.$1.id}@${d.$2}')) d,
    ];

    final String medsValue;
    final String medsHint;
    if (due.isEmpty) {
      medsValue = copy.t('مفيش', 'None');
      medsHint = copy.t('مفيش مواعيد النهارده', 'Nothing due today');
    } else if (pending.isEmpty) {
      medsValue = copy.t('خلص', 'Done');
      medsHint = copy.t('اتاخدوا كلهم', 'All taken');
    } else {
      final next = pending.first;
      final name = next.$1.name.trim();
      final shortName = name.length > 12 ? '${name.substring(0, 12)}…' : name;
      medsValue = copy.t('${pending.length} فاضلين', '${pending.length} left');
      medsHint = '$shortName · ${_timeLabel(copy, next.$2)}';
    }

    return _WidgetPayload(
      budgetTitle: copy.t('فاضل الميزانية', 'Budget left'),
      budgetValue: budgetValue,
      budgetHint: budgetHint,
      medsTitle: copy.t('دوا النهارده', 'Meds today'),
      medsValue: medsValue,
      medsHint: medsHint,
      updatedAt:
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
    );
  }

  static String _money(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  static String _withCurrency(AppCopy copy, String amount) =>
      copy.t('$amount ج', '$amount EGP');

  static String _timeLabel(AppCopy copy, String hhmm) {
    final p = hhmm.split(':');
    if (p.length != 2) return hhmm;
    final h = int.tryParse(p[0]) ?? 0;
    final m = p[1];
    if (!copy.isArabic) {
      final period = h >= 12 ? 'PM' : 'AM';
      final hour12 = h % 12 == 0 ? 12 : h % 12;
      return '$hour12:$m $period';
    }
    if (h == 0) return '12:$m ص';
    if (h < 12) return '$h:$m ص';
    if (h == 12) return '12:$m م';
    return '${h - 12}:$m م';
  }
}

class _WidgetPayload {
  const _WidgetPayload({
    required this.budgetTitle,
    required this.budgetValue,
    required this.budgetHint,
    required this.medsTitle,
    required this.medsValue,
    required this.medsHint,
    required this.updatedAt,
  });

  final String budgetTitle;
  final String budgetValue;
  final String budgetHint;
  final String medsTitle;
  final String medsValue;
  final String medsHint;
  final String updatedAt;
}
