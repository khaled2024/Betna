import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:home_helper/app/theme.dart';
import 'package:home_helper/core/ui/app_icons.dart';
import 'package:home_helper/core/ui/app_toast.dart';
import 'package:home_helper/core/ui/ios_dialogs.dart';
import 'package:home_helper/features/kids/games/ui/game_toast.dart';

Widget _harness(Widget child, {Brightness brightness = Brightness.light}) {
  return MaterialApp(
    theme: buildTheme(brightness: brightness),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('showAppToast and showGameToast share one unified overlay slot', (
    tester,
  ) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      _harness(
        Builder(
          builder: (context) {
            ctx = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    showAppToast(ctx, 'أول إشعار', icon: AppIcons.check, tone: AppToastTone.success);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('أول إشعار'), findsOneWidget);

    // Calling showGameToast replaces the active app toast cleanly.
    showGameToast(ctx, emoji: '🎉', message: 'أحسنت يا بطل');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('أول إشعار'), findsNothing);
    expect(find.text('أحسنت يا بطل'), findsOneWidget);

    dismissAppToast();
    await tester.pump();
    expect(find.text('أحسنت يا بطل'), findsNothing);
  });

  testWidgets('showIosConfirm returns true on confirm and false on cancel', (
    tester,
  ) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      _harness(
        Builder(
          builder: (context) {
            ctx = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final confirmFuture = showIosConfirm(
      ctx,
      title: 'حذف العنصر؟',
      message: 'لن يمكن التراجع',
      confirm: 'حذف',
      cancel: 'إلغاء',
      destructive: true,
    );
    await tester.pumpAndSettle();
    expect(find.text('حذف العنصر؟'), findsOneWidget);
    expect(find.text('لن يمكن التراجع'), findsOneWidget);

    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();
    expect(await confirmFuture, isTrue);

    final cancelFuture = showIosConfirm(
      ctx,
      title: 'تأكيد؟',
      confirm: 'موافق',
      cancel: 'إلغاء',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(await cancelFuture, isFalse);
  });

  testWidgets('showAppTextPrompt returns entered text and disposes safely', (
    tester,
  ) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      _harness(
        Builder(
          builder: (context) {
            ctx = context;
            return const SizedBox.shrink();
          },
        ),
        brightness: Brightness.dark,
      ),
    );

    final future = showAppTextPrompt(
      ctx,
      title: 'اسم النسخة',
      initialValue: 'محاولة ١',
      confirm: 'حفظ',
      cancel: 'إلغاء',
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '  محاولة جديدة  ');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(await future, 'محاولة جديدة');
  });

  testWidgets('showAppFieldsDialog collects multi-field values safely', (
    tester,
  ) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      _harness(
        Builder(
          builder: (context) {
            ctx = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final future = showAppFieldsDialog(
      ctx,
      title: 'القياسات',
      confirm: 'حفظ',
      cancel: 'إلغاء',
      fields: const [
        AppFieldSpec(placeholder: 'الطول'),
        AppFieldSpec(placeholder: 'الوزن'),
      ],
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), '110');
    await tester.enterText(fields.at(1), '18');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(await future, ['110', '18']);
  });

  testWidgets('showIosActionSheet returns chosen action value', (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      _harness(
        Builder(
          builder: (context) {
            ctx = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final future = showIosActionSheet<String>(
      ctx,
      title: 'اختار المصدر',
      cancel: 'إلغاء',
      actions: const [
        IosAction('الكاميرا', 'camera', icon: AppIcons.camera),
        IosAction('المعرض', 'gallery', icon: AppIcons.gallery),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.text('اختار المصدر'), findsOneWidget);

    await tester.tap(find.text('المعرض'));
    await tester.pumpAndSettle();
    expect(await future, 'gallery');
  });
}
