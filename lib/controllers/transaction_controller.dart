import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction_item.dart';
import '../repositories/transaction_repository.dart';
import '../services/storage_service.dart';

enum FilterPaymentType { all, creditCard, debitCard, cash }
enum SortOrder { dateDesc, dateAsc, amountDesc, amountAsc, titleAsc }

class TransactionController extends ChangeNotifier {
  final ITransactionRepository _repository;
  final Uuid _uuid = const Uuid();

  List<TransactionItem> _transactions = [];
  List<CreditCardInfo> _creditCards = [];
  AppSettings _settings = const AppSettings();
  double _monthlyLimit = 30000.0;
  bool _isLoading = true;

  FilterPaymentType _selectedFilter = FilterPaymentType.all;
  String _searchQuery = '';
  ExpenseCategory? _selectedCategoryFilter;
  SortOrder _currentSortOrder = SortOrder.dateDesc;
  bool _showOnlyRecurring = false;
  bool _showOnlyInstallments = false;
  int? _selectedDayFilter;

  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);

  TransactionController({
    StorageService? storageService,
    ITransactionRepository? repository,
  }) : _repository = repository ??
            TransactionRepository(storageService: storageService ?? StorageService());

  ITransactionRepository get repository => _repository;

  bool get isLoading => _isLoading;
  AppSettings get settings => _settings;
  double get monthlyLimit => _monthlyLimit;
  FilterPaymentType get selectedFilter => _selectedFilter;
  String get searchQuery => _searchQuery;
  ExpenseCategory? get selectedCategoryFilter => _selectedCategoryFilter;
  DateTime get selectedMonth => _selectedMonth;
  SortOrder get currentSortOrder => _currentSortOrder;
  bool get showOnlyRecurring => _showOnlyRecurring;
  bool get showOnlyInstallments => _showOnlyInstallments;
  int? get selectedDayFilter => _selectedDayFilter;

  List<TransactionItem> get allTransactions => List.unmodifiable(_transactions);
  List<CreditCardInfo> get creditCards => List.unmodifiable(_creditCards);

  List<TransactionItem> get installmentTransactions {
    return currentMonthTransactions.where((t) => t.installmentCount > 1).toList();
  }

  double get installmentMonthlyTotal {
    return installmentTransactions.fold(0.0, (sum, item) => sum + item.amount);
  }

  List<TransactionItem> get recurringTransactions {
    return currentMonthTransactions.where((t) => t.isRecurring).toList();
  }

  double get recurringMonthlyTotal {
    return recurringTransactions.fold(0.0, (sum, item) => sum + item.amount);
  }

  List<TransactionItem> get currentMonthTransactions {
    final startOfMonth = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    final endOfMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0, 23, 59, 59);

    return _transactions.where((item) {
      return item.date.isAfter(startOfMonth.subtract(const Duration(seconds: 1))) &&
          item.date.isBefore(endOfMonth.add(const Duration(seconds: 1)));
    }).toList();
  }

  List<TransactionItem> get previousMonthTransactions {
    final prevMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1, 1);
    final startOfPrevMonth = DateTime(prevMonth.year, prevMonth.month, 1);
    final endOfPrevMonth = DateTime(prevMonth.year, prevMonth.month + 1, 0, 23, 59, 59);

    return _transactions.where((item) {
      return item.date.isAfter(startOfPrevMonth.subtract(const Duration(seconds: 1))) &&
          item.date.isBefore(endOfPrevMonth.add(const Duration(seconds: 1)));
    }).toList();
  }

  double get previousMonthTotal {
    return previousMonthTransactions.fold(0.0, (sum, item) => sum + item.amount);
  }

  List<TransactionItem> get filteredTransactions {
    var list = currentMonthTransactions.where((item) {
      final matchesFilter = switch (_selectedFilter) {
        FilterPaymentType.all => true,
        FilterPaymentType.creditCard => item.paymentType == PaymentType.creditCard,
        FilterPaymentType.debitCard => item.paymentType == PaymentType.debitCard,
        FilterPaymentType.cash => item.paymentType == PaymentType.cash,
      };
      if (!matchesFilter) return false;

      if (_selectedCategoryFilter != null && item.category != _selectedCategoryFilter) {
        return false;
      }

      if (_selectedDayFilter != null && item.date.day != _selectedDayFilter) {
        return false;
      }

      if (_showOnlyRecurring && !item.isRecurring) return false;
      if (_showOnlyInstallments && item.installmentCount <= 1) return false;

      if (_searchQuery.trim().isEmpty) return true;
      final query = _searchQuery.toLowerCase().trim();
      final titleMatch = item.title.toLowerCase().contains(query);
      final noteMatch = item.note?.toLowerCase().contains(query) ?? false;
      final cardMatch = item.cardName?.toLowerCase().contains(query) ?? false;
      final categoryMatch = item.category.title.toLowerCase().contains(query);

      return titleMatch || noteMatch || cardMatch || categoryMatch;
    }).toList();

    switch (_currentSortOrder) {
      case SortOrder.dateDesc:
        list.sort((a, b) => b.date.compareTo(a.date));
        break;
      case SortOrder.dateAsc:
        list.sort((a, b) => a.date.compareTo(b.date));
        break;
      case SortOrder.amountDesc:
        list.sort((a, b) => b.amount.compareTo(a.amount));
        break;
      case SortOrder.amountAsc:
        list.sort((a, b) => a.amount.compareTo(b.amount));
        break;
      case SortOrder.titleAsc:
        list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
    }

    return list;
  }

  BudgetSummary get summary {
    double ccTotal = 0;
    double debitTotal = 0;
    double cashTotal = 0;

    for (final item in currentMonthTransactions) {
      switch (item.paymentType) {
        case PaymentType.creditCard:
          ccTotal += item.amount;
          break;
        case PaymentType.debitCard:
          debitTotal += item.amount;
          break;
        case PaymentType.cash:
          cashTotal += item.amount;
          break;
      }
    }

    final daysInMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0).day;
    final now = DateTime.now();
    final isCurrentRealMonth = now.year == _selectedMonth.year && now.month == _selectedMonth.month;
    final currentDay = isCurrentRealMonth ? now.day : daysInMonth;

    return BudgetSummary(
      creditCardTotal: ccTotal,
      debitCardTotal: debitTotal,
      cashTotal: cashTotal,
      monthlyLimit: _monthlyLimit,
      daysInMonth: daysInMonth,
      currentDay: currentDay,
      previousMonthTotal: previousMonthTotal,
    );
  }

  Map<ExpenseCategory, double> get categoryDistribution {
    final map = <ExpenseCategory, double>{};
    for (final item in currentMonthTransactions) {
      map[item.category] = (map[item.category] ?? 0.0) + item.amount;
    }
    return map;
  }

  MapEntry<ExpenseCategory, double>? get topExpenseCategory {
    final map = categoryDistribution;
    if (map.isEmpty) return null;
    final sorted = map.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return sorted.first;
  }

  TransactionItem? get peakExpense {
    if (currentMonthTransactions.isEmpty) return null;
    final sorted = List<TransactionItem>.from(currentMonthTransactions)
      ..sort((a, b) => b.amount.compareTo(a.amount));
    return sorted.first;
  }

  double get thisWeekTotal {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final start = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
    return currentMonthTransactions
        .where((t) => t.date.isAfter(start.subtract(const Duration(seconds: 1))))
        .fold(0.0, (sum, item) => sum + item.amount);
  }

  double getSpentAmountForCard(String cardName) {
    return currentMonthTransactions
        .where((t) => t.paymentType == PaymentType.creditCard && t.cardName == cardName)
        .fold(0.0, (sum, item) => sum + item.amount);
  }

  Map<int, double> get dailyExpenditureMap {
    final daysInMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0).day;
    final map = <int, double>{};
    for (int i = 1; i <= daysInMonth; i++) {
      map[i] = 0.0;
    }
    for (final item in currentMonthTransactions) {
      final day = item.date.day;
      map[day] = (map[day] ?? 0.0) + item.amount;
    }
    return map;
  }

  List<DateTime> get availableMonths {
    final set = <String, DateTime>{};
    final now = DateTime.now();
    for (int i = 0; i < 6; i++) {
      final m = DateTime(now.year, now.month - i, 1);
      final key = '${m.year}-${m.month}';
      set[key] = m;
    }
    for (final item in _transactions) {
      final m = DateTime(item.date.year, item.date.month, 1);
      final key = '${m.year}-${m.month}';
      set[key] = m;
    }
    final list = set.values.toList();
    list.sort((a, b) => b.compareTo(a));
    return list;
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    final txRes = await _repository.getTransactions();
    _transactions = txRes.dataOrNull ?? [];

    final limitRes = await _repository.getMonthlyLimit();
    _monthlyLimit = limitRes.dataOrNull ?? 30000.0;

    final settingsRes = await _repository.getSettings();
    _settings = settingsRes.dataOrNull ?? const AppSettings();

    final cardsRes = await _repository.getCreditCards();
    _creditCards = cardsRes.dataOrNull ?? [];

    _isLoading = false;
    notifyListeners();
  }

  void setSelectedMonth(DateTime month) {
    _selectedMonth = DateTime(month.year, month.month, 1);
    _selectedDayFilter = null;
    notifyListeners();
  }

  void nextMonth() {
    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 1);
    _selectedDayFilter = null;
    notifyListeners();
  }

  void previousMonth() {
    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1, 1);
    _selectedDayFilter = null;
    notifyListeners();
  }

  void setFilter(FilterPaymentType filter) {
    _selectedFilter = filter;
    notifyListeners();
  }

  void setCategoryFilter(ExpenseCategory? category) {
    _selectedCategoryFilter = category;
    notifyListeners();
  }

  void setSelectedDayFilter(int? day) {
    if (_selectedDayFilter == day) {
      _selectedDayFilter = null;
    } else {
      _selectedDayFilter = day;
    }
    notifyListeners();
  }

  void setSortOrder(SortOrder order) {
    _currentSortOrder = order;
    notifyListeners();
  }

  void toggleOnlyRecurring() {
    _showOnlyRecurring = !_showOnlyRecurring;
    notifyListeners();
  }

  void toggleOnlyInstallments() {
    _showOnlyInstallments = !_showOnlyInstallments;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> addTransaction({
    required String title,
    required double amount,
    required PaymentType paymentType,
    required ExpenseCategory category,
    required DateTime date,
    String? note,
    int installmentCount = 1,
    bool isRecurring = false,
    String? cardName,
  }) async {
    final newItem = TransactionItem(
      id: _uuid.v4(),
      title: title.trim(),
      amount: amount,
      paymentType: paymentType,
      category: category,
      date: date,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      installmentCount: installmentCount,
      isRecurring: isRecurring,
      cardName: cardName?.trim().isEmpty == true ? null : cardName?.trim(),
    );

    _transactions.insert(0, newItem);
    _transactions.sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
    await _repository.saveTransactions(_transactions);
  }

  Future<void> updateTransaction(TransactionItem updatedItem) async {
    final index = _transactions.indexWhere((e) => e.id == updatedItem.id);
    if (index != -1) {
      _transactions[index] = updatedItem;
      _transactions.sort((a, b) => b.date.compareTo(a.date));
      notifyListeners();
      await _repository.saveTransactions(_transactions);
    }
  }

  Future<void> deleteTransaction(String id) async {
    _transactions.removeWhere((e) => e.id == id);
    notifyListeners();
    await _repository.saveTransactions(_transactions);
  }

  Future<void> addCreditCard({
    required String cardName,
    required String bankName,
    required double cardLimit,
    required int cutOffDay,
    required int paymentDueDay,
    String colorHex = '4F46E5',
  }) async {
    final card = CreditCardInfo(
      id: _uuid.v4(),
      cardName: cardName.trim(),
      bankName: bankName.trim(),
      cardLimit: cardLimit,
      cutOffDay: cutOffDay,
      paymentDueDay: paymentDueDay,
      colorHex: colorHex,
    );
    _creditCards.add(card);
    notifyListeners();
    await _repository.saveCreditCards(_creditCards);
  }

  Future<void> deleteCreditCard(String cardId) async {
    _creditCards.removeWhere((c) => c.id == cardId);
    notifyListeners();
    await _repository.saveCreditCards(_creditCards);
  }

  Future<void> clearAllTransactions() async {
    _transactions.clear();
    _creditCards.clear();
    _selectedFilter = FilterPaymentType.all;
    _selectedCategoryFilter = null;
    _selectedDayFilter = null;
    _searchQuery = '';
    notifyListeners();
    await _repository.clearAllData();
  }

  Future<void> updateMonthlyLimit(double newLimit) async {
    _monthlyLimit = newLimit;
    notifyListeners();
    await _repository.saveMonthlyLimit(newLimit);
  }

  Future<void> updateSettings(AppSettings newSettings) async {
    _settings = newSettings;
    notifyListeners();
    await _repository.saveSettings(newSettings);
  }

  String exportDataAsCsv() {
    final buffer = StringBuffer();
    buffer.writeln('Tarih,Baslik,Tutar,OdemeTuru,Kategori,Taksit,Kart,Sabit,Not');
    for (final item in _transactions) {
      final dateStr = DateFormat('yyyy-MM-dd HH:mm').format(item.date);
      buffer.writeln(
        '"$dateStr","${item.title}",${item.amount},"${item.paymentType.displayName}","${item.category.title}",${item.installmentCount},"${item.cardName ?? ''}","${item.isRecurring ? 'Evet' : 'Hayir'}","${item.note ?? ''}"',
      );
    }
    return buffer.toString();
  }
}
