import 'dart:convert';

enum TransactionType {
  expense,
  income;

  String get displayName => this == TransactionType.income ? 'Gelir' : 'Gider';
}

enum PaymentType {
  creditCard,
  debitCard,
  cash;

  String get displayName {
    switch (this) {
      case PaymentType.creditCard:
        return 'Kredi Kartı';
      case PaymentType.debitCard:
        return 'Banka Kartı';
      case PaymentType.cash:
        return 'Nakit';
    }
  }
}

enum ExpenseCategory {
  market('Market / Gıda', 'market', 'shopping_bag_outlined'),
  fatura('Faturalar / Sabit', 'fatura', 'receipt_long_outlined'),
  akaryakit('Ulaşım / Akaryakıt', 'akaryakit', 'local_gas_station_outlined'),
  restoran('Yeme / İçme', 'restoran', 'restaurant_outlined'),
  saglik('Sağlık / İlaç', 'saglik', 'local_hospital_outlined'),
  eglence('Eğlence / Sosyal', 'eglence', 'sports_esports_outlined'),
  giyim('Giyim / Alışveriş', 'giyim', 'checkroom_outlined'),
  egitim('Eğitim / Kitap', 'egitim', 'menu_book_outlined'),
  yatirim('Tasarruf / Yatırım', 'yatirim', 'savings_outlined'),
  diger('Diğer', 'diger', 'more_horiz_outlined');

  final String title;
  final String key;
  final String iconName;
  const ExpenseCategory(this.title, this.key, this.iconName);

  static ExpenseCategory fromKey(String? key) {
    return ExpenseCategory.values.firstWhere(
      (e) => e.key == key,
      orElse: () => ExpenseCategory.diger,
    );
  }
}

class TransactionItem {
  final String id;
  final String title;
  final double amount;
  final TransactionType type;
  final PaymentType paymentType;
  final ExpenseCategory category;
  final DateTime date;
  final String? note;
  final int installmentCount;
  final int installmentIndex;
  final String? installmentGroupId;
  final bool isRecurring;
  final String? recurringGroupId;
  final String? cardName;

  const TransactionItem({
    required this.id,
    required this.title,
    required this.amount,
    this.type = TransactionType.expense,
    required this.paymentType,
    required this.category,
    required this.date,
    this.note,
    this.installmentCount = 1,
    this.installmentIndex = 1,
    this.installmentGroupId,
    this.isRecurring = false,
    this.recurringGroupId,
    this.cardName,
  });

  bool get isIncome => type == TransactionType.income;

  TransactionItem copyWith({
    String? id,
    String? title,
    double? amount,
    TransactionType? type,
    PaymentType? paymentType,
    ExpenseCategory? category,
    DateTime? date,
    String? note,
    int? installmentCount,
    int? installmentIndex,
    String? installmentGroupId,
    bool? isRecurring,
    String? recurringGroupId,
    String? cardName,
  }) {
    return TransactionItem(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      paymentType: paymentType ?? this.paymentType,
      category: category ?? this.category,
      date: date ?? this.date,
      note: note ?? this.note,
      installmentCount: installmentCount ?? this.installmentCount,
      installmentIndex: installmentIndex ?? this.installmentIndex,
      installmentGroupId: installmentGroupId ?? this.installmentGroupId,
      isRecurring: isRecurring ?? this.isRecurring,
      recurringGroupId: recurringGroupId ?? this.recurringGroupId,
      cardName: cardName ?? this.cardName,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'type': type.name,
      'paymentType': paymentType.name,
      'category': category.key,
      'date': date.toIso8601String(),
      'note': note,
      'installmentCount': installmentCount,
      'installmentIndex': installmentIndex,
      'installmentGroupId': installmentGroupId,
      'isRecurring': isRecurring,
      'recurringGroupId': recurringGroupId,
      'cardName': cardName,
    };
  }

  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    return TransactionItem(
      id: map['id'] as String,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      type: TransactionType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => TransactionType.expense,
      ),
      paymentType: PaymentType.values.firstWhere(
        (e) => e.name == map['paymentType'],
        orElse: () => PaymentType.cash,
      ),
      category: ExpenseCategory.fromKey(map['category'] as String?),
      date: DateTime.parse(map['date'] as String),
      note: map['note'] as String?,
      installmentCount: (map['installmentCount'] as num?)?.toInt() ?? 1,
      installmentIndex: (map['installmentIndex'] as num?)?.toInt() ?? 1,
      installmentGroupId: map['installmentGroupId'] as String?,
      isRecurring: map['isRecurring'] as bool? ?? false,
      recurringGroupId: map['recurringGroupId'] as String?,
      cardName: map['cardName'] as String?,
    );
  }

  String toJson() => json.encode(toMap());

  factory TransactionItem.fromJson(String source) =>
      TransactionItem.fromMap(json.decode(source) as Map<String, dynamic>);
}

class CreditCardInfo {
  final String id;
  final String cardName;
  final String bankName;
  final double cardLimit;
  final int cutOffDay;
  final int paymentDueDay;
  final String colorHex;

  const CreditCardInfo({
    required this.id,
    required this.cardName,
    required this.bankName,
    required this.cardLimit,
    required this.cutOffDay,
    required this.paymentDueDay,
    this.colorHex = '4F46E5',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'cardName': cardName,
        'bankName': bankName,
        'cardLimit': cardLimit,
        'cutOffDay': cutOffDay,
        'paymentDueDay': paymentDueDay,
        'colorHex': colorHex,
      };

  factory CreditCardInfo.fromMap(Map<String, dynamic> map) => CreditCardInfo(
        id: map['id'] as String,
        cardName: map['cardName'] as String,
        bankName: map['bankName'] as String,
        cardLimit: (map['cardLimit'] as num).toDouble(),
        cutOffDay: (map['cutOffDay'] as num).toInt(),
        paymentDueDay: (map['paymentDueDay'] as num).toInt(),
        colorHex: map['colorHex'] as String? ?? '4F46E5',
      );

  String toJson() => json.encode(toMap());
  factory CreditCardInfo.fromJson(String s) => CreditCardInfo.fromMap(json.decode(s));
}

class AppSettings {
  final String currencySymbol;
  final int cutOffDay;
  final int paymentDueDay;
  final double defaultMonthlyLimit;
  final bool useFixedBudget;
  final bool hideSensitiveAmounts;
  final bool notificationsEnabled;
  final bool notifyPaymentDue;
  final bool notifyInstallmentsAndRecurring;
  final bool notifyBudgetAlerts;
  final List<String> skippedRecurringKeys;

  const AppSettings({
    this.currencySymbol = '₺',
    this.cutOffDay = 1,
    this.paymentDueDay = 10,
    this.defaultMonthlyLimit = 30000.0,
    this.useFixedBudget = true,
    this.hideSensitiveAmounts = false,
    this.notificationsEnabled = true,
    this.notifyPaymentDue = true,
    this.notifyInstallmentsAndRecurring = true,
    this.notifyBudgetAlerts = true,
    this.skippedRecurringKeys = const [],
  });

  Map<String, dynamic> toMap() => {
        'currencySymbol': currencySymbol,
        'cutOffDay': cutOffDay,
        'paymentDueDay': paymentDueDay,
        'defaultMonthlyLimit': defaultMonthlyLimit,
        'useFixedBudget': useFixedBudget,
        'hideSensitiveAmounts': hideSensitiveAmounts,
        'notificationsEnabled': notificationsEnabled,
        'notifyPaymentDue': notifyPaymentDue,
        'notifyInstallmentsAndRecurring': notifyInstallmentsAndRecurring,
        'notifyBudgetAlerts': notifyBudgetAlerts,
        'skippedRecurringKeys': skippedRecurringKeys,
      };

  factory AppSettings.fromMap(Map<String, dynamic> map) => AppSettings(
        currencySymbol: map['currencySymbol'] as String? ?? '₺',
        cutOffDay: (map['cutOffDay'] as num?)?.toInt() ?? 1,
        paymentDueDay: (map['paymentDueDay'] as num?)?.toInt() ?? 10,
        defaultMonthlyLimit: (map['defaultMonthlyLimit'] as num?)?.toDouble() ?? 30000.0,
        useFixedBudget: map['useFixedBudget'] as bool? ?? true,
        hideSensitiveAmounts: map['hideSensitiveAmounts'] as bool? ?? false,
        notificationsEnabled: map['notificationsEnabled'] as bool? ?? true,
        notifyPaymentDue: map['notifyPaymentDue'] as bool? ?? true,
        notifyInstallmentsAndRecurring:
            map['notifyInstallmentsAndRecurring'] as bool? ?? true,
        notifyBudgetAlerts: map['notifyBudgetAlerts'] as bool? ?? true,
        skippedRecurringKeys: (map['skippedRecurringKeys'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
      );

  String toJson() => json.encode(toMap());

  factory AppSettings.fromJson(String source) =>
      AppSettings.fromMap(json.decode(source) as Map<String, dynamic>);

  AppSettings copyWith({
    String? currencySymbol,
    int? cutOffDay,
    int? paymentDueDay,
    double? defaultMonthlyLimit,
    bool? useFixedBudget,
    bool? hideSensitiveAmounts,
    bool? notificationsEnabled,
    bool? notifyPaymentDue,
    bool? notifyInstallmentsAndRecurring,
    bool? notifyBudgetAlerts,
    List<String>? skippedRecurringKeys,
  }) {
    return AppSettings(
      currencySymbol: currencySymbol ?? this.currencySymbol,
      cutOffDay: cutOffDay ?? this.cutOffDay,
      paymentDueDay: paymentDueDay ?? this.paymentDueDay,
      defaultMonthlyLimit: defaultMonthlyLimit ?? this.defaultMonthlyLimit,
      useFixedBudget: useFixedBudget ?? this.useFixedBudget,
      hideSensitiveAmounts: hideSensitiveAmounts ?? this.hideSensitiveAmounts,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      notifyPaymentDue: notifyPaymentDue ?? this.notifyPaymentDue,
      notifyInstallmentsAndRecurring:
          notifyInstallmentsAndRecurring ?? this.notifyInstallmentsAndRecurring,
      notifyBudgetAlerts: notifyBudgetAlerts ?? this.notifyBudgetAlerts,
      skippedRecurringKeys: skippedRecurringKeys ?? this.skippedRecurringKeys,
    );
  }
}

class BudgetSummary {
  final double creditCardTotal;
  final double debitCardTotal;
  final double cashTotal;
  final double incomeTotal;
  final double monthlyLimit;
  final bool useFixedBudget;
  final int daysInMonth;
  final int currentDay;
  final double previousMonthTotal;

  const BudgetSummary({
    required this.creditCardTotal,
    this.debitCardTotal = 0.0,
    required this.cashTotal,
    this.incomeTotal = 0.0,
    required this.monthlyLimit,
    this.useFixedBudget = true,
    this.daysInMonth = 30,
    this.currentDay = 1,
    this.previousMonthTotal = 0.0,
  });

  double get grandTotal => creditCardTotal + debitCardTotal + cashTotal;

  /// Sabit bütçe açıksa: sabit limit + eklenen gelirler.
  /// Sabit bütçe kapalıysa (esnek bakiye modu): yalnızca eklenen gelirlerin toplamı.
  double get effectiveBudget => (useFixedBudget ? monthlyLimit : 0.0) + incomeTotal;

  double get creditCardRatio =>
      grandTotal > 0 ? (creditCardTotal / grandTotal) * 100 : 0.0;

  double get debitCardRatio =>
      grandTotal > 0 ? (debitCardTotal / grandTotal) * 100 : 0.0;

  double get cashRatio =>
      grandTotal > 0 ? (cashTotal / grandTotal) * 100 : 0.0;

  double get remainingBudget => effectiveBudget - grandTotal;

  double get budgetUsageRatio => effectiveBudget > 0
      ? (grandTotal / effectiveBudget).clamp(0.0, 1.0)
      : (grandTotal > 0 ? 1.0 : 0.0);

  double get dailySafeBudget {
    final remainingDays = (daysInMonth - currentDay + 1).clamp(1, 31);
    if (remainingBudget <= 0) return 0.0;
    return remainingBudget / remainingDays;
  }

  double get dailyAverageSpent {
    final passedDays = currentDay.clamp(1, 31);
    return grandTotal / passedDays;
  }

  double get projectedMonthEndTotal => dailyAverageSpent * daysInMonth;

  double get monthOverMonthChangePercent {
    if (previousMonthTotal <= 0) return 0.0;
    return ((grandTotal - previousMonthTotal) / previousMonthTotal) * 100;
  }
}
