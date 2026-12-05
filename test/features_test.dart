import 'package:flutter_test/flutter_test.dart';
import 'package:hesaptakip/controllers/transaction_controller.dart';
import 'package:hesaptakip/models/transaction_item.dart';
import 'package:hesaptakip/services/notification_service.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SpyNotificationService implements INotificationService {
  int syncCalls = 0;
  int budgetAlertCalls = 0;
  int cancelCalls = 0;
  int testCalls = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> syncScheduledNotifications({
    required AppSettings settings,
    required List<TransactionItem> transactions,
    required List<CreditCardInfo> creditCards,
    required BudgetSummary summary,
  }) async {
    syncCalls++;
  }

  @override
  Future<void> checkAndNotifyBudgetAlert({
    required AppSettings settings,
    required BudgetSummary summary,
  }) async {
    budgetAlertCalls++;
  }

  @override
  Future<void> showTestNotification({required String currencySymbol}) async {
    testCalls++;
  }

  @override
  Future<void> cancelAll() async {
    cancelCalls++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('tr_TR', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Çekirdek Özellikler Bütünsel Doğrulama Testi', () {
    test('Kart Cüzdanı, Limit Takibi ve Kart Harcama Hesabı', () async {
      final controller = TransactionController();
      await controller.initialize();

      await controller.addCreditCard(
        cardName: 'Bonus Genç',
        bankName: 'Garanti BBVA',
        cardLimit: 25000.0,
        cutOffDay: 15,
        paymentDueDay: 25,
      );
      expect(controller.creditCards.any((c) => c.cardName == 'Bonus Genç'), isTrue);

      await controller.addTransaction(
        title: 'Teknoloji Market',
        amount: 5000.0,
        paymentType: PaymentType.creditCard,
        category: ExpenseCategory.giyim,
        date: DateTime.now(),
        cardName: 'Bonus Genç',
      );
      expect(controller.getSpentAmountForCard('Bonus Genç'), 5000.0);
    });

    test('MoM Kıyaslaması, Haftalık Özet, En Yüksek Harcama ve Projeksiyon', () async {
      final controller = TransactionController();
      await controller.initialize();

      final lastMonth = DateTime(DateTime.now().year, DateTime.now().month - 1, 10);
      await controller.addTransaction(
        title: 'Geçen Ay Fatura',
        amount: 5000.0,
        paymentType: PaymentType.cash,
        category: ExpenseCategory.fatura,
        date: lastMonth,
      );

      await controller.addTransaction(
        title: 'Uçak Bileti',
        amount: 9000.0,
        paymentType: PaymentType.creditCard,
        category: ExpenseCategory.akaryakit,
        date: DateTime.now(),
      );
      await controller.addTransaction(
        title: 'Kahve',
        amount: 150.0,
        paymentType: PaymentType.cash,
        category: ExpenseCategory.restoran,
        date: DateTime.now(),
      );

      expect(controller.previousMonthTotal, 5000.0);
      expect(controller.summary.monthOverMonthChangePercent, greaterThan(0));
      expect(controller.thisWeekTotal, greaterThanOrEqualTo(9150.0));
      expect(controller.peakExpense?.title, 'Uçak Bileti');
      expect(controller.topExpenseCategory?.key, ExpenseCategory.akaryakit);
      expect(controller.summary.dailySafeBudget, greaterThan(0));
      expect(controller.summary.projectedMonthEndTotal, greaterThan(0));
    });

    test('Sabit Giderler, Taksitli Harcamalar ve CSV Export', () async {
      final controller = TransactionController();
      await controller.initialize();

      await controller.addTransaction(
        title: 'MacBook Taksit',
        amount: 4500.0,
        paymentType: PaymentType.creditCard,
        category: ExpenseCategory.giyim,
        date: DateTime.now(),
        installmentCount: 6,
      );
      await controller.addTransaction(
        title: 'Kira',
        amount: 12000.0,
        paymentType: PaymentType.cash,
        category: ExpenseCategory.fatura,
        date: DateTime.now(),
        isRecurring: true,
      );

      expect(controller.recurringTransactions.length, 1);
      expect(controller.recurringMonthlyTotal, 12000.0);
      expect(controller.installmentTransactions.length, 1);
      // 4500 TL 6 taksite otomatik bolunur -> bu ay 750 TL, toplamda 6 ay
      expect(controller.installmentMonthlyTotal, closeTo(750.0, 0.01));
      expect(
        controller.allTransactions.where((t) => t.title == 'MacBook Taksit').length,
        6,
      );

      final csv = controller.exportDataAsCsv();
      expect(csv.contains('MacBook Taksit'), isTrue);
      expect(csv.contains('1/6'), isTrue);
      expect(csv.contains('Kira'), isTrue);
    });

    test('Taksitli harcama kurus hassasiyetiyle aylara dagitilir ve ay sonu guvenli hesaplanir', () async {
      final controller = TransactionController();
      await controller.initialize();

      // 31 Ocak 2026 tarihli 100 TL 3 taksit -> 31 Ocak (33.34), 28 Subat (33.33), 31 Mart (33.33)
      await controller.addTransaction(
        title: 'Kulaklik',
        amount: 100.0,
        paymentType: PaymentType.creditCard,
        category: ExpenseCategory.giyim,
        date: DateTime(2026, 1, 31, 14, 30),
        installmentCount: 3,
      );

      final items = controller.allTransactions
          .where((t) => t.title == 'Kulaklik')
          .toList()
        ..sort((a, b) => a.installmentIndex.compareTo(b.installmentIndex));

      expect(items.length, 3);
      expect(items[0].date.month, 1);
      expect(items[0].date.day, 31);
      expect(items[0].amount, closeTo(33.34, 0.001));
      expect(items[0].installmentIndex, 1);

      expect(items[1].date.month, 2);
      expect(items[1].date.day, 28);
      expect(items[1].amount, closeTo(33.33, 0.001));
      expect(items[1].installmentIndex, 2);

      expect(items[2].date.month, 3);
      expect(items[2].date.day, 31);
      expect(items[2].amount, closeTo(33.33, 0.001));
      expect(items[2].installmentIndex, 3);

      // Toplam kurus kurusuna 100.0
      final sum = items.fold<double>(0.0, (s, e) => s + e.amount);
      expect(sum, closeTo(100.0, 0.001));

      // Tum taksit grubunu tek seferde silme
      final groupId = items.first.installmentGroupId!;
      await controller.deleteInstallmentGroup(groupId);
      expect(controller.allTransactions.where((t) => t.title == 'Kulaklik'), isEmpty);
    });

    test('Sabit odeme sonraki aylara otomatik yansitilir, tek ay silme ve seri durdurma calisir', () async {
      final controller = TransactionController();
      await controller.initialize();

      final baseMonth = DateTime(2026, 5, 1);
      controller.setSelectedMonth(baseMonth);

      await controller.addTransaction(
        title: 'Ev Kirasi',
        amount: 15000.0,
        paymentType: PaymentType.cash,
        category: ExpenseCategory.fatura,
        date: DateTime(2026, 5, 5),
        isRecurring: true,
      );

      expect(controller.currentMonthTransactions.length, 1);

      // Haziran 2026'ya gec -> otomatik olusmali
      controller.nextMonth();
      await Future<void>.delayed(Duration.zero);
      expect(controller.selectedMonth.month, 6);
      expect(controller.currentMonthTransactions.length, 1);
      expect(controller.currentMonthTransactions.first.title, 'Ev Kirasi');
      expect(controller.currentMonthTransactions.first.amount, 15000.0);

      // Haziran ayini tekil sil -> tekrar Haziran'a gelindiginde yeniden olusmamali
      final juneItem = controller.currentMonthTransactions.first;
      await controller.deleteTransaction(juneItem.id);
      expect(controller.currentMonthTransactions, isEmpty);

      controller.previousMonth();
      controller.nextMonth();
      await Future<void>.delayed(Duration.zero);
      expect(controller.currentMonthTransactions, isEmpty);

      // Temmuz 2026'ya gec -> aktif oldugu icin otomatik olusmali
      controller.nextMonth();
      await Future<void>.delayed(Duration.zero);
      expect(controller.selectedMonth.month, 7);
      expect(controller.currentMonthTransactions.length, 1);

      // Temmuz'dan itibaren seriyi durdur -> Agustos'ta artik olusmamali
      await controller.stopRecurringSeries(controller.currentMonthTransactions.first);
      expect(controller.currentMonthTransactions, isEmpty);

      controller.nextMonth();
      await Future<void>.delayed(Duration.zero);
      expect(controller.selectedMonth.month, 8);
      expect(controller.currentMonthTransactions, isEmpty);
    });

    test('Sıralama, Arama, Günlük Filtre, Güncelleme ve Sıfırlama', () async {
      final controller = TransactionController();
      await controller.initialize();

      await controller.addTransaction(
        title: 'Zzz Harcaması',
        amount: 100.0,
        paymentType: PaymentType.cash,
        category: ExpenseCategory.diger,
        date: DateTime.now(),
      );
      await controller.addTransaction(
        title: 'Aaa Harcaması',
        amount: 999.0,
        paymentType: PaymentType.creditCard,
        category: ExpenseCategory.diger,
        date: DateTime.now(),
      );
      await controller.addTransaction(
        title: 'Banka Kartı Alışverişi',
        amount: 400.0,
        paymentType: PaymentType.debitCard,
        category: ExpenseCategory.market,
        date: DateTime.now(),
      );

      controller.setFilter(FilterPaymentType.debitCard);
      expect(controller.filteredTransactions.length, 1);
      expect(controller.filteredTransactions.first.title, 'Banka Kartı Alışverişi');
      controller.setFilter(FilterPaymentType.all);

      expect(controller.summary.debitCardTotal, 400.0);
      expect(controller.summary.debitCardRatio, greaterThan(0));

      controller.setSortOrder(SortOrder.titleAsc);
      expect(controller.filteredTransactions.first.title, 'Aaa Harcaması');

      controller.setSearchQuery('Zzz');
      expect(controller.filteredTransactions.length, 1);
      expect(controller.filteredTransactions.first.title, 'Zzz Harcaması');
      controller.setSearchQuery('');

      final today = DateTime.now().day;
      controller.setSelectedDayFilter(today);
      expect(controller.selectedDayFilter, today);
      controller.setSelectedDayFilter(today);
      expect(controller.selectedDayFilter, isNull);

      expect(controller.summary.creditCardRatio, greaterThan(0));
      expect(controller.summary.cashRatio, greaterThan(0));

      final first = controller.allTransactions.first;
      await controller.updateTransaction(first.copyWith(title: 'Güncellenmiş Başlık'));
      expect(controller.allTransactions.first.title, 'Güncellenmiş Başlık');

      await controller.clearAllTransactions();
      expect(controller.allTransactions.isEmpty, isTrue);
      expect(controller.creditCards.isEmpty, isTrue);
    });

    test('Hesap kesim gunu (cutOffDay) ekstre donemine gore harcamalari filtreler', () async {
      final controller = TransactionController();
      await controller.initialize();

      await controller.updateSettings(
        controller.settings.copyWith(cutOffDay: 15, currencySymbol: '\$'),
      );
      expect(controller.settings.currencySymbol, '\$');

      controller.setSelectedMonth(DateTime(2026, 1, 1));

      // 14 Ocak -> bir onceki ekstre donemine ait
      await controller.addTransaction(
        title: 'Onceki Donem',
        amount: 200.0,
        paymentType: PaymentType.creditCard,
        category: ExpenseCategory.market,
        date: DateTime(2026, 1, 14, 23, 0),
      );
      // 15 Ocak -> Ocak doneminin ilk gunu
      await controller.addTransaction(
        title: 'Ocak Donem Basi',
        amount: 300.0,
        paymentType: PaymentType.creditCard,
        category: ExpenseCategory.market,
        date: DateTime(2026, 1, 15, 10, 0),
      );
      // 14 Subat -> Ocak ekstre doneminin son gunu (15 Oca - 14 Sub)
      await controller.addTransaction(
        title: 'Ocak Donem Sonu',
        amount: 400.0,
        paymentType: PaymentType.cash,
        category: ExpenseCategory.restoran,
        date: DateTime(2026, 2, 14, 18, 0),
      );
      // 15 Subat -> Subat ekstre doneminin ilk gunu
      await controller.addTransaction(
        title: 'Subat Donem Basi',
        amount: 500.0,
        paymentType: PaymentType.debitCard,
        category: ExpenseCategory.fatura,
        date: DateTime(2026, 2, 15, 9, 0),
      );

      final janTitles = controller.currentMonthTransactions.map((e) => e.title).toSet();
      expect(janTitles, equals({'Ocak Donem Basi', 'Ocak Donem Sonu'}));

      // Kategori filtresi
      controller.setCategoryFilter(ExpenseCategory.restoran);
      expect(controller.filteredTransactions.length, 1);
      expect(controller.filteredTransactions.first.title, 'Ocak Donem Sonu');
      controller.setCategoryFilter(null);
    });

    test('Kesim tarihi ve son odeme tarihi ayni ay ve sonraki ay gecislerinde dogru hesaplanir', () async {
      // Ayni ay: Kesim 15, Son Odeme 25 -> 15 Subat / 25 Subat
      final sameMonth = TransactionController.statementDatesForMonth(
        monthAnchor: DateTime(2026, 2, 1),
        cutOffDay: 15,
        paymentDueDay: 25,
      );
      expect(sameMonth.cutOffDate, DateTime(2026, 2, 15));
      expect(sameMonth.paymentDueDate, DateTime(2026, 2, 25));

      // Sonraki aya sarkan: Kesim 25, Son Odeme 5 -> 25 Ocak / 5 Subat
      final nextMonth = TransactionController.statementDatesForMonth(
        monthAnchor: DateTime(2026, 1, 1),
        cutOffDay: 25,
        paymentDueDay: 5,
      );
      expect(nextMonth.cutOffDate, DateTime(2026, 1, 25));
      expect(nextMonth.paymentDueDate, DateTime(2026, 2, 5));

      // Ay sonu clamp: 31 Subat -> 28 Subat
      final febClamped = TransactionController.statementDatesForMonth(
        monthAnchor: DateTime(2026, 2, 1),
        cutOffDay: 31,
        paymentDueDay: 10,
      );
      expect(febClamped.cutOffDate, DateTime(2026, 2, 28));
      expect(febClamped.paymentDueDate, DateTime(2026, 3, 10));

      // AppSettings paymentDueDay kaliciligi
      final controller = TransactionController();
      await controller.initialize();
      await controller.updateSettings(
        controller.settings.copyWith(cutOffDay: 12, paymentDueDay: 22),
      );
      expect(controller.settings.paymentDueDay, 22);
      controller.setSelectedMonth(DateTime(2026, 6, 1));
      expect(controller.currentCutOffDate, DateTime(2026, 6, 12));
      expect(controller.currentPaymentDueDate, DateTime(2026, 6, 22));
    });

    test('Sabit butce kapatildiginda esnek bakiye modu ve gelir ekleme/cikarma dogru calisir', () async {
      final controller = TransactionController();
      await controller.initialize();

      // Sabit butceyi kapat (ogrenci / esnek gelir modu)
      await controller.updateSettings(
        controller.settings.copyWith(useFixedBudget: false),
      );
      expect(controller.summary.useFixedBudget, isFalse);
      expect(controller.summary.effectiveBudget, 0.0);

      // +4000 harclik/burs ve +1500 ek gelir ekle
      await controller.addTransaction(
        title: 'Burs',
        amount: 4000.0,
        type: TransactionType.income,
        paymentType: PaymentType.debitCard,
        category: ExpenseCategory.diger,
        date: DateTime.now(),
      );
      await controller.addTransaction(
        title: 'Harclik',
        amount: 1500.0,
        type: TransactionType.income,
        paymentType: PaymentType.cash,
        category: ExpenseCategory.diger,
        date: DateTime.now(),
      );

      // -1200 harcama yap
      await controller.addTransaction(
        title: 'Market',
        amount: 1200.0,
        type: TransactionType.expense,
        paymentType: PaymentType.debitCard,
        category: ExpenseCategory.market,
        date: DateTime.now(),
      );

      expect(controller.summary.incomeTotal, 5500.0);
      expect(controller.summary.effectiveBudget, 5500.0);
      expect(controller.summary.grandTotal, 1200.0);
      expect(controller.summary.remainingBudget, 4300.0);

      // Gelirler filtresi yalnizca gelirleri getirir
      controller.setFilter(FilterPaymentType.income);
      expect(controller.filteredTransactions.length, 2);
      controller.setFilter(FilterPaymentType.all);

      // Sabit butce tekrar acilirsa: limit (30000) + gelir (5500) = 35500
      await controller.updateSettings(
        controller.settings.copyWith(useFixedBudget: true),
      );
      expect(controller.summary.effectiveBudget, 35500.0);
      expect(controller.summary.remainingBudget, 34300.0);
    });

    test('Bildirim servisi harcama, ayar degisimi ve sifirlama akislarinda dogru tetiklenir', () async {
      final spy = _SpyNotificationService();
      final controller = TransactionController(notificationService: spy);
      await controller.initialize();
      expect(spy.syncCalls, 1);

      // Harcama eklendiginde hem zamanlama hem butce uyarisi tetiklenir
      await controller.addTransaction(
        title: 'Yuksek Harcama',
        amount: 26000.0,
        paymentType: PaymentType.creditCard,
        category: ExpenseCategory.giyim,
        date: DateTime.now(),
      );
      expect(spy.syncCalls, 2);
      expect(spy.budgetAlertCalls, 1);

      // Test bildirimi
      await controller.sendTestNotification();
      expect(spy.testCalls, 1);

      // Bildirim ayarlari kaliciligi
      await controller.updateSettings(
        controller.settings.copyWith(
          notificationsEnabled: false,
          notifyBudgetAlerts: false,
        ),
      );
      expect(controller.settings.notificationsEnabled, isFalse);
      expect(controller.settings.notifyBudgetAlerts, isFalse);

      // Tum veriler sifirlandiginda bildirimler iptal edilir
      await controller.clearAllTransactions();
      expect(spy.cancelCalls, 1);
    });
  });
}
