import 'package:shared_preferences/shared_preferences.dart';
import '../models/transaction_item.dart';

class StorageService {
  static const String _transactionsKey = 'app_transactions_list';
  static const String _monthlyLimitKey = 'app_monthly_budget_limit';
  static const String _settingsKey = 'app_user_settings';
  static const String _creditCardsKey = 'app_credit_cards';

  Future<List<TransactionItem>> loadTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_transactionsKey);
    if (jsonList == null) return [];

    final items = <TransactionItem>[];
    for (final raw in jsonList) {
      try {
        items.add(TransactionItem.fromJson(raw));
      } catch (_) {
        // Bozuk tekil kayıt tüm listenin kaybolmasına yol açmasın.
      }
    }
    items.sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  Future<void> saveTransactions(List<TransactionItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = items.map((item) => item.toJson()).toList();
    await prefs.setStringList(_transactionsKey, jsonList);
  }

  Future<double> loadMonthlyLimit() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_monthlyLimitKey) ?? 30000.0;
  }

  Future<void> saveMonthlyLimit(double limit) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_monthlyLimitKey, limit);
  }

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_settingsKey);
    if (jsonString != null) {
      try {
        return AppSettings.fromJson(jsonString);
      } catch (_) {}
    }
    return const AppSettings();
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, settings.toJson());
  }

  Future<List<CreditCardInfo>> loadCreditCards() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_creditCardsKey);
    if (jsonList == null) return [];
    try {
      return jsonList.map((item) => CreditCardInfo.fromJson(item)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCreditCards(List<CreditCardInfo> cards) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = cards.map((item) => item.toJson()).toList();
    await prefs.setStringList(_creditCardsKey, jsonList);
  }

  Future<void> clearAllData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_transactionsKey);
    await prefs.remove(_creditCardsKey);
  }
}
