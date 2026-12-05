import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../core/error/failures.dart';
import '../models/transaction_item.dart';
import '../repositories/transaction_repository.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';

enum FilterPaymentType { all, income, creditCard, debitCard, cash }
enum SortOrder { dateDesc, dateAsc, amountDesc, amountAsc, titleAsc }

class TransactionController extends ChangeNotifier {
  final ITransactionRepository _repository;
  final INotificationService _notificationService;
  final Uuid _uuid = const Uuid();

  List<TransactionItem> _transactions = [];
  List<CreditCardInfo> _creditCards = [];
  AppSettings _settings = const AppSettings();
  double _monthlyLimit = 30000.0;
  bool _isLoading = true;
  String? _lastError;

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
    INotificationService? notificationService,
  })  : _repository = repository ??
            TransactionRepository(storageService: storageService ?? StorageService()),
        _notificationService = notificationService ?? NotificationService.instance;

  ITransactionRepository get repository => _repository;

  bool get isLoading => _isLoading;
  String? get lastError => _lastError;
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

  List<TransactionItem> get currentMonthExpenses {
    return currentMonthTransactions.where((t) => !t.isIncome).toList();
  }

  List<TransactionItem> get currentMonthIncomes {
    return currentMonthTransactions.where((t) => t.isIncome).toList();
  }

  List<TransactionItem> get installmentTransactions {
    return currentMonthExpenses.where((t) => t.installmentCount > 1).toList();
  }

  double get installmentMonthlyTotal {
    return installmentTransactions.fold(0.0, (sum, item) => sum + item.amount);
  }

  List<TransactionItem> get recurringTransactions {
    return currentMonthExpenses.where((t) => t.isRecurring).toList();
  }

  double get recurringMonthlyTotal {
    return recurringTransactions.fold(0.0, (sum, item) => sum + item.amount);
  }

  /// Seçili ay için hesap kesim gününe (cutOffDay) göre dönem başlangıç ve bitişini döndürür.
  ({DateTime start, DateTime end}) periodRangeForMonth(DateTime monthAnchor) {
    final cutOff = _settings.cutOffDay.clamp(1, 31);
    if (cutOff <= 1) {
      final start = DateTime(monthAnchor.year, monthAnchor.month, 1);
      final end = DateTime(monthAnchor.year, monthAnchor.month + 1, 0, 23, 59, 59);
      return (start: start, end: end);
    }

    final lastDayInStartMonth =
        DateTime(monthAnchor.year, monthAnchor.month + 1, 0).day;
    final startDay = cutOff > lastDayInStartMonth ? lastDayInStartMonth : cutOff;
    final start = DateTime(monthAnchor.year, monthAnchor.month, startDay);

    final nextMonthAnchor = DateTime(monthAnchor.year, monthAnchor.month + 1, 1);
    final lastDayInNextMonth =
        DateTime(nextMonthAnchor.year, nextMonthAnchor.month + 1, 0).day;
    final nextCutOffDay = cutOff > lastDayInNextMonth ? lastDayInNextMonth : cutOff;
    final nextStart =
        DateTime(nextMonthAnchor.year, nextMonthAnchor.month, nextCutOffDay);
    final end = nextStart.subtract(const Duration(seconds: 1));
    return (start: start, end: end);
  }

  /// Verilen ay ve kesim/son ödeme gününe göre gerçek kesim ve son ödeme tarihlerini hesaplar.
  /// Son ödeme günü kesim gününden küçükse (ör. kesim 25, son ödeme 5) bir sonraki aya yerleşir.
  static ({DateTime cutOffDate, DateTime paymentDueDate}) statementDatesForMonth({
    required DateTime monthAnchor,
    required int cutOffDay,
    required int paymentDueDay,
  }) {
    final safeCutOff = cutOffDay.clamp(1, 31);
    final safeDue = paymentDueDay.clamp(1, 31);

    final lastDayCutOffMonth =
        DateTime(monthAnchor.year, monthAnchor.month + 1, 0).day;
    final cutOffDate = DateTime(
      monthAnchor.year,
      monthAnchor.month,
      safeCutOff > lastDayCutOffMonth ? lastDayCutOffMonth : safeCutOff,
    );

    final dueMonthOffset = safeDue >= safeCutOff ? 0 : 1;
    final dueMonthAnchor =
        DateTime(monthAnchor.year, monthAnchor.month + dueMonthOffset, 1);
    final lastDayDueMonth =
        DateTime(dueMonthAnchor.year, dueMonthAnchor.month + 1, 0).day;
    final paymentDueDate = DateTime(
      dueMonthAnchor.year,
      dueMonthAnchor.month,
      safeDue > lastDayDueMonth ? lastDayDueMonth : safeDue,
    );

    return (cutOffDate: cutOffDate, paymentDueDate: paymentDueDate);
  }

  DateTime get currentCutOffDate => statementDatesForMonth(
        monthAnchor: _selectedMonth,
        cutOffDay: _settings.cutOffDay,
        paymentDueDay: _settings.paymentDueDay,
      ).cutOffDate;

  DateTime get currentPaymentDueDate => statementDatesForMonth(
        monthAnchor: _selectedMonth,
        cutOffDay: _settings.cutOffDay,
        paymentDueDay: _settings.paymentDueDay,
      ).paymentDueDate;

  /// Seçili dönemin son ödeme tarihine kalan gün sayısı (yalnızca güncel dönem için anlamlıdır).
  int? get daysUntilCurrentPaymentDue {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final range = periodRangeForMonth(_selectedMonth);
    final isActivePeriod = !now.isBefore(range.start) && !now.isAfter(range.end);
    if (!isActivePeriod) return null;
    final due = currentPaymentDueDate;
    return DateTime(due.year, due.month, due.day).difference(today).inDays;
  }

  List<TransactionItem> get currentMonthTransactions {
    final range = periodRangeForMonth(_selectedMonth);
    return _transactions.where((item) {
      return !item.date.isBefore(range.start) && !item.date.isAfter(range.end);
    }).toList();
  }

  List<TransactionItem> get previousMonthTransactions {
    final prevMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1, 1);
    final range = periodRangeForMonth(prevMonth);
    return _transactions.where((item) {
      return !item.date.isBefore(range.start) && !item.date.isAfter(range.end);
    }).toList();
  }

  double get previousMonthTotal {
    return previousMonthTransactions
        .where((item) => !item.isIncome)
        .fold(0.0, (sum, item) => sum + item.amount);
  }

  List<TransactionItem> get filteredTransactions {
    var list = currentMonthTransactions.where((item) {
      final matchesFilter = switch (_selectedFilter) {
        FilterPaymentType.all => true,
        FilterPaymentType.income => item.isIncome,
        FilterPaymentType.creditCard => !item.isIncome && item.paymentType == PaymentType.creditCard,
        FilterPaymentType.debitCard => !item.isIncome && item.paymentType == PaymentType.debitCard,
        FilterPaymentType.cash => !item.isIncome && item.paymentType == PaymentType.cash,
      };
      if (!matchesFilter) return false;

      if (_selectedCategoryFilter != null &&
          (item.isIncome || item.category != _selectedCategoryFilter)) {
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
    double incomeTotal = 0;

    for (final item in currentMonthTransactions) {
      if (item.isIncome) {
        incomeTotal += item.amount;
        continue;
      }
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

    final range = periodRangeForMonth(_selectedMonth);
    final daysInPeriod =
        (DateTime(range.end.year, range.end.month, range.end.day)
                    .difference(DateTime(range.start.year, range.start.month, range.start.day))
                    .inDays +
                1)
            .clamp(1, 31);
    final now = DateTime.now();
    final isCurrentRealPeriod = !now.isBefore(range.start) && !now.isAfter(range.end);
    final currentDay = isCurrentRealPeriod
        ? (DateTime(now.year, now.month, now.day)
                    .difference(DateTime(range.start.year, range.start.month, range.start.day))
                    .inDays +
                1)
            .clamp(1, daysInPeriod)
        : daysInPeriod;

    return BudgetSummary(
      creditCardTotal: ccTotal,
      debitCardTotal: debitTotal,
      cashTotal: cashTotal,
      incomeTotal: incomeTotal,
      monthlyLimit: _monthlyLimit,
      useFixedBudget: _settings.useFixedBudget,
      daysInMonth: daysInPeriod,
      currentDay: currentDay,
      previousMonthTotal: previousMonthTotal,
    );
  }

  Map<ExpenseCategory, double> get categoryDistribution {
    final map = <ExpenseCategory, double>{};
    for (final item in currentMonthExpenses) {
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
    if (currentMonthExpenses.isEmpty) return null;
    final sorted = List<TransactionItem>.from(currentMonthExpenses)
      ..sort((a, b) => b.amount.compareTo(a.amount));
    return sorted.first;
  }

  double get thisWeekTotal {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final start = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
    return currentMonthExpenses
        .where((t) => t.date.isAfter(start.subtract(const Duration(seconds: 1))))
        .fold(0.0, (sum, item) => sum + item.amount);
  }

  double getSpentAmountForCard(String cardName) {
    return currentMonthExpenses
        .where((t) => t.paymentType == PaymentType.creditCard && t.cardName == cardName)
        .fold(0.0, (sum, item) => sum + item.amount);
  }

  Map<int, double> get dailyExpenditureMap {
    final daysInMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0).day;
    final map = <int, double>{};
    for (int i = 1; i <= daysInMonth; i++) {
      map[i] = 0.0;
    }
    for (final item in currentMonthExpenses) {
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

  void clearError() {
    if (_lastError != null) {
      _lastError = null;
      notifyListeners();
    }
  }

  void _recordIfFailure(Result<dynamic, StorageFailure> result) {
    if (result.isFailure) {
      _lastError = result.failureOrNull?.message ?? 'Depolama işlemi başarısız oldu.';
      notifyListeners();
    }
  }

  Future<void> initialize() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();

    final txRes = await _repository.getTransactions();
    _recordIfFailure(txRes);
    _transactions = txRes.dataOrNull ?? [];

    final limitRes = await _repository.getMonthlyLimit();
    _recordIfFailure(limitRes);
    _monthlyLimit = limitRes.dataOrNull ?? 30000.0;

    final settingsRes = await _repository.getSettings();
    _recordIfFailure(settingsRes);
    _settings = settingsRes.dataOrNull ?? const AppSettings();

    final cardsRes = await _repository.getCreditCards();
    _recordIfFailure(cardsRes);
    _creditCards = cardsRes.dataOrNull ?? [];

    await _ensureRecurringForMonth(_selectedMonth, persist: true);

    _isLoading = false;
    notifyListeners();
    await _syncNotifications();
  }

  Future<void> _syncNotifications() async {
    await _notificationService.syncScheduledNotifications(
      settings: _settings,
      transactions: _transactions,
      creditCards: _creditCards,
      summary: summary,
    );
  }

  Future<bool> requestNotificationPermission() =>
      _notificationService.requestPermission();

  Future<void> sendTestNotification() => _notificationService.showTestNotification(
        currencySymbol: _settings.currencySymbol,
      );

  /// Ay taşmalarını önleyerek (ör. 31 Ocak + 1 ay -> 28 Şubat) güvenli ay ekler.
  static DateTime addMonthsClamped(DateTime date, int monthsToAdd) {
    final targetMonthStart = DateTime(date.year, date.month + monthsToAdd, 1);
    final lastDayOfTarget =
        DateTime(targetMonthStart.year, targetMonthStart.month + 1, 0).day;
    final clampedDay = date.day > lastDayOfTarget ? lastDayOfTarget : date.day;
    return DateTime(
      targetMonthStart.year,
      targetMonthStart.month,
      clampedDay,
      date.hour,
      date.minute,
      date.second,
    );
  }

  static String _monthKey(DateTime dt) => '${dt.year}-${dt.month}';

  static int _monthSerial(DateTime dt) => dt.year * 12 + dt.month;

  /// Seçili ayda eksik olan aktif sabit/düzenli ödemeleri önceki şablonlardan otomatik üretir.
  Future<bool> _ensureRecurringForMonth(
    DateTime targetMonth, {
    bool persist = true,
  }) async {
    final targetSerial = _monthSerial(targetMonth);
    final targetKey = _monthKey(targetMonth);

    // Önceki aylardaki aktif sabit ödemelerin en güncel şablonlarını grupla
    final templatesByGroup = <String, TransactionItem>{};
    for (final item in _transactions) {
      if (!item.isRecurring) continue;
      if (_monthSerial(item.date) >= targetSerial) continue;
      final groupId = item.recurringGroupId ?? item.id;
      final existing = templatesByGroup[groupId];
      if (existing == null || item.date.isAfter(existing.date)) {
        templatesByGroup[groupId] = item;
      }
    }

    if (templatesByGroup.isEmpty) return false;

    final newItems = <TransactionItem>[];
    for (final entry in templatesByGroup.entries) {
      final groupId = entry.key;
      final template = entry.value;

      // Kullanıcı bu ayı özellikle sildiyse tekrar üretme
      final skipKey = '$groupId:$targetKey';
      if (_settings.skippedRecurringKeys.contains(skipKey)) continue;

      // Hedef ayda aynı gruba ait kayıt zaten varsa tekrar üretme
      final alreadyExists = _transactions.any((t) {
        final tGroup = t.recurringGroupId ?? t.id;
        return tGroup == groupId &&
            t.date.year == targetMonth.year &&
            t.date.month == targetMonth.month;
      });
      if (alreadyExists) continue;

      final monthDiff = targetSerial - _monthSerial(template.date);
      final targetDate = addMonthsClamped(template.date, monthDiff);

      newItems.add(
        TransactionItem(
          id: _uuid.v4(),
          title: template.title,
          amount: template.amount,
          type: template.type,
          paymentType: template.paymentType,
          category: template.category,
          date: targetDate,
          note: template.note,
          installmentCount: 1,
          installmentIndex: 1,
          isRecurring: true,
          recurringGroupId: groupId,
          cardName: template.cardName,
        ),
      );
    }

    if (newItems.isEmpty) return false;

    _transactions.addAll(newItems);
    _transactions.sort((a, b) => b.date.compareTo(a.date));
    if (persist) {
      _recordIfFailure(await _repository.saveTransactions(_transactions));
    }
    return true;
  }

  void setSelectedMonth(DateTime month) {
    _selectedMonth = DateTime(month.year, month.month, 1);
    _selectedDayFilter = null;
    _ensureRecurringForMonth(_selectedMonth).then((added) {
      if (added) notifyListeners();
    });
    notifyListeners();
  }

  void nextMonth() {
    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 1);
    _selectedDayFilter = null;
    _ensureRecurringForMonth(_selectedMonth).then((added) {
      if (added) notifyListeners();
    });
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
    TransactionType type = TransactionType.expense,
    required PaymentType paymentType,
    required ExpenseCategory category,
    required DateTime date,
    String? note,
    int installmentCount = 1,
    bool splitInstallmentAmount = true,
    bool isRecurring = false,
    String? cardName,
  }) async {
    final cleanTitle = title.trim();
    final cleanNote = note?.trim().isEmpty == true ? null : note?.trim();
    final cleanCard = cardName?.trim().isEmpty == true ? null : cardName?.trim();
    final effectiveInstallments = type == TransactionType.expense &&
            paymentType == PaymentType.creditCard &&
            installmentCount > 1
        ? installmentCount
        : 1;

    if (effectiveInstallments > 1) {
      final groupId = _uuid.v4();
      final totalCents = (amount * 100).round();
      final baseCents =
          splitInstallmentAmount ? totalCents ~/ effectiveInstallments : totalCents;
      final remainderCents = splitInstallmentAmount
          ? totalCents - (baseCents * effectiveInstallments)
          : 0;

      for (int i = 0; i < effectiveInstallments; i++) {
        final installmentCents = i == 0 ? baseCents + remainderCents : baseCents;
        final installmentDate = addMonthsClamped(date, i);
        _transactions.add(
          TransactionItem(
            id: _uuid.v4(),
            title: cleanTitle,
            amount: installmentCents / 100.0,
            type: TransactionType.expense,
            paymentType: paymentType,
            category: category,
            date: installmentDate,
            note: cleanNote,
            installmentCount: effectiveInstallments,
            installmentIndex: i + 1,
            installmentGroupId: groupId,
            isRecurring: false,
            cardName: cleanCard,
          ),
        );
      }
    } else {
      final recurringGroupId = isRecurring ? _uuid.v4() : null;
      final newItem = TransactionItem(
        id: _uuid.v4(),
        title: cleanTitle,
        amount: amount,
        type: type,
        paymentType: paymentType,
        category: category,
        date: date,
        note: cleanNote,
        installmentCount: 1,
        installmentIndex: 1,
        isRecurring: isRecurring,
        recurringGroupId: recurringGroupId,
        cardName: cleanCard,
      );
      _transactions.insert(0, newItem);

      // Eğer geçmiş bir aya sabit işlem eklendiyse seçili aya da otomatik yansıt
      if (isRecurring && _monthSerial(date) < _monthSerial(_selectedMonth)) {
        await _ensureRecurringForMonth(_selectedMonth, persist: false);
      }
    }

    _transactions.sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
    _recordIfFailure(await _repository.saveTransactions(_transactions));
    await _syncNotifications();
    if (type == TransactionType.expense) {
      await _notificationService.checkAndNotifyBudgetAlert(
        settings: _settings,
        summary: summary,
      );
    }
  }

  Future<void> updateTransaction(TransactionItem updatedItem) async {
    final index = _transactions.indexWhere((e) => e.id == updatedItem.id);
    if (index != -1) {
      var itemToSave = updatedItem;
      if (itemToSave.isRecurring && itemToSave.recurringGroupId == null) {
        itemToSave = itemToSave.copyWith(recurringGroupId: itemToSave.id);
      }
      _transactions[index] = itemToSave;
      _transactions.sort((a, b) => b.date.compareTo(a.date));
      notifyListeners();
      _recordIfFailure(await _repository.saveTransactions(_transactions));
      await _syncNotifications();
    }
  }

  Future<void> deleteTransaction(String id) async {
    final idx = _transactions.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    final removed = _transactions.removeAt(idx);

    if (removed.isRecurring) {
      final groupId = removed.recurringGroupId ?? removed.id;
      final skipKey = '$groupId:${_monthKey(removed.date)}';
      if (!_settings.skippedRecurringKeys.contains(skipKey)) {
        _settings = _settings.copyWith(
          skippedRecurringKeys: [..._settings.skippedRecurringKeys, skipKey],
        );
        _recordIfFailure(await _repository.saveSettings(_settings));
      }
    }

    notifyListeners();
    _recordIfFailure(await _repository.saveTransactions(_transactions));
  }

  /// Aynı taksit planındaki tüm aylara yayılmış taksitleri siler.
  Future<void> deleteInstallmentGroup(String groupId) async {
    _transactions.removeWhere((e) => e.installmentGroupId == groupId);
    notifyListeners();
    _recordIfFailure(await _repository.saveTransactions(_transactions));
  }

  /// Sabit ödemeyi bu aydan itibaren durdurur: bu ve sonraki aylardaki kopyaları siler,
  /// geçmiş aylardaki kayıtların tekrarlamasını kapatır.
  Future<void> stopRecurringSeries(TransactionItem item) async {
    final groupId = item.recurringGroupId ?? item.id;
    final cutoffSerial = _monthSerial(item.date);

    _transactions.removeWhere((t) {
      final tGroup = t.recurringGroupId ?? t.id;
      return tGroup == groupId && _monthSerial(t.date) >= cutoffSerial;
    });

    for (int i = 0; i < _transactions.length; i++) {
      final t = _transactions[i];
      final tGroup = t.recurringGroupId ?? t.id;
      if (tGroup == groupId && t.isRecurring) {
        _transactions[i] = t.copyWith(isRecurring: false);
      }
    }

    notifyListeners();
    _recordIfFailure(await _repository.saveTransactions(_transactions));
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
    _recordIfFailure(await _repository.saveCreditCards(_creditCards));
    await _syncNotifications();
  }

  Future<void> deleteCreditCard(String cardId) async {
    _creditCards.removeWhere((c) => c.id == cardId);
    notifyListeners();
    _recordIfFailure(await _repository.saveCreditCards(_creditCards));
    await _syncNotifications();
  }

  Future<void> clearAllTransactions() async {
    _transactions.clear();
    _creditCards.clear();
    _selectedFilter = FilterPaymentType.all;
    _selectedCategoryFilter = null;
    _selectedDayFilter = null;
    _searchQuery = '';
    if (_settings.skippedRecurringKeys.isNotEmpty) {
      _settings = _settings.copyWith(skippedRecurringKeys: const []);
      _recordIfFailure(await _repository.saveSettings(_settings));
    }
    notifyListeners();
    _recordIfFailure(await _repository.clearAllData());
    await _notificationService.cancelAll();
  }

  Future<void> updateMonthlyLimit(double newLimit) async {
    _monthlyLimit = newLimit;
    notifyListeners();
    _recordIfFailure(await _repository.saveMonthlyLimit(newLimit));
    await _syncNotifications();
  }

  Future<void> updateSettings(AppSettings newSettings) async {
    _settings = newSettings;
    notifyListeners();
    _recordIfFailure(await _repository.saveSettings(newSettings));
    await _syncNotifications();
  }

  static String _escapeCsv(String value) {
    return value
        .replaceAll('"', '""')
        .replaceAll('\r\n', ' ')
        .replaceAll('\n', ' ')
        .replaceAll('\r', ' ');
  }

  String exportDataAsCsv() {
    final buffer = StringBuffer();
    buffer.writeln('Tarih,IslemTuru,Baslik,Tutar,OdemeTuru,Kategori,Taksit,Kart,Sabit,Not');
    for (final item in _transactions) {
      final dateStr = DateFormat('yyyy-MM-dd HH:mm').format(item.date);
      final installmentLabel = item.installmentCount > 1
          ? '${item.installmentIndex}/${item.installmentCount}'
          : '1';
      buffer.writeln(
        '"$dateStr","${item.type.displayName}","${_escapeCsv(item.title)}",${item.amount},"${_escapeCsv(item.paymentType.displayName)}","${_escapeCsv(item.category.title)}","$installmentLabel","${_escapeCsv(item.cardName ?? '')}","${item.isRecurring ? 'Evet' : 'Hayir'}","${_escapeCsv(item.note ?? '')}"',
      );
    }
    return buffer.toString();
  }
}
