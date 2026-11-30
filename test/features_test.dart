import 'package:flutter_test/flutter_test.dart';
import 'package:hesaptakip/controllers/transaction_controller.dart';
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
      expect(controller.installmentMonthlyTotal, 4500.0);

      final csv = controller.exportDataAsCsv();
      expect(csv.contains('MacBook Taksit'), isTrue);
      expect(csv.contains('Kira'), isTrue);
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
  });
}
