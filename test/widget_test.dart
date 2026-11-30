import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hesaptakip/controllers/theme_controller.dart';
import 'package:hesaptakip/controllers/transaction_controller.dart';
import 'package:hesaptakip/main.dart';
import 'package:hesaptakip/models/transaction_item.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('tr_TR', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Hesap Takip Çekirdek Özellik Testi', () {
    test('BudgetSummary günlük güvenli harcama ve MoM değişimini hesaplar', () {
      const summary = BudgetSummary(
        creditCardTotal: 6000.0,
        cashTotal: 4000.0,
        monthlyLimit: 20000.0,
        daysInMonth: 30,
        currentDay: 15,
        previousMonthTotal: 8000.0,
      );

      expect(summary.grandTotal, 10000.0);
      expect(summary.remainingBudget, 10000.0);
      expect(summary.dailySafeBudget, closeTo(625.0, 1.0));
      expect(summary.projectedMonthEndTotal, closeTo(20000.0, 10.0));
      expect(summary.monthOverMonthChangePercent, closeTo(25.0, 0.1));
    });

    test('Ay değiştirme ve aya göre filtreleme doğru çalışır', () async {
      final controller = TransactionController();
      await controller.initialize();

      final now = DateTime.now();
      final lastMonth = DateTime(now.year, now.month - 1, 15);

      await controller.addTransaction(
        title: 'Bu Ayki Harcama',
        amount: 500.0,
        paymentType: PaymentType.creditCard,
        category: ExpenseCategory.market,
        date: now,
      );

      await controller.addTransaction(
        title: 'Geçen Ayki Harcama',
        amount: 800.0,
        paymentType: PaymentType.cash,
        category: ExpenseCategory.fatura,
        date: lastMonth,
      );

      expect(controller.currentMonthTransactions.length, 1);
      expect(controller.currentMonthTransactions.first.title, 'Bu Ayki Harcama');

      controller.previousMonth();
      expect(controller.currentMonthTransactions.length, 1);
      expect(controller.currentMonthTransactions.first.title, 'Geçen Ayki Harcama');
    });

    test('Kredi Kartı Cüzdanı yönetimi ve CSV dışa aktarma çalışır', () async {
      final controller = TransactionController();
      await controller.initialize();

      await controller.addCreditCard(
        cardName: 'Ziraat Platinum',
        bankName: 'Ziraat',
        cardLimit: 40000.0,
        cutOffDay: 10,
        paymentDueDay: 20,
      );

      expect(controller.creditCards.any((c) => c.cardName == 'Ziraat Platinum'), isTrue);

      await controller.addTransaction(
        title: 'Migros Süpermarket',
        amount: 1200.0,
        paymentType: PaymentType.creditCard,
        category: ExpenseCategory.market,
        date: DateTime.now(),
        cardName: 'Ziraat Platinum',
      );

      final csv = controller.exportDataAsCsv();
      expect(csv.contains('Migros Süpermarket'), isTrue);
    });
  });

  group('Yeni Tasarım UI, Tema ve Responsive Testleri', () {
    testWidgets('Alt navigasyon ile Harcamalar, Analiz ve Ayarlar sekmeleri ve tema geçişi çalışır', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final themeController = ThemeController();
      await themeController.initialize();

      await tester.pumpWidget(KrediKartiHesapTakipApp(themeController: themeController));
      await tester.pumpAndSettle();

      expect(find.text('TOPLAM HARCAMA'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);

      await tester.tap(find.text('Analiz'));
      await tester.pumpAndSettle();
      expect(find.text('ÖZET METRİKLER'), findsOneWidget);

      await tester.tap(find.text('Ayarlar'));
      await tester.pumpAndSettle();
      expect(find.text('BÜTÇE & DÖNEM'), findsOneWidget);
      expect(find.text('Açık Tema'), findsOneWidget);
      expect(find.text('Koyu Tema'), findsOneWidget);

      final initialMode = themeController.themeMode;
      await tester.tap(find.text('Koyu Tema'));
      await tester.pumpAndSettle();
      if (initialMode == ThemeMode.light) {
        expect(themeController.themeMode, ThemeMode.dark);
      }
    });

    testWidgets('Dar ekranda (360x640) Harcama Ekleme penceresi taşmadan açılır', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const KrediKartiHesapTakipApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expect(find.text('Yeni Harcama'), findsOneWidget);
      expect(find.text('Kredi Kartı'), findsWidgets);
      expect(find.text('Banka Kartı'), findsWidgets);
      expect(find.text('Nakit'), findsWidgets);
      expect(find.text('Taksit'), findsOneWidget);
    });

    testWidgets('Geniş ekranda (1024x768) responsive NavigationRail kullanılır', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const KrediKartiHesapTakipApp());
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });
  });
}
