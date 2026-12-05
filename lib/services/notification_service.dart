import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../controllers/transaction_controller.dart';
import '../models/transaction_item.dart';

/// Bildirim servisi soyut kontratı (test edilebilirlik ve Clean Architecture için).
abstract interface class INotificationService {
  Future<void> initialize();
  Future<bool> requestPermission();
  Future<void> syncScheduledNotifications({
    required AppSettings settings,
    required List<TransactionItem> transactions,
    required List<CreditCardInfo> creditCards,
    required BudgetSummary summary,
  });
  Future<void> checkAndNotifyBudgetAlert({
    required AppSettings settings,
    required BudgetSummary summary,
  });
  Future<void> showTestNotification({required String currencySymbol});
  Future<void> cancelAll();
}

/// Yerel bildirim servisi:
/// - Hesap kesim ve son ödeme hatırlatmaları (3 gün kala + günü)
/// - Yaklaşan taksit ve sabit ödeme hatırlatmaları
/// - Bütçe/fiyat eşiği (%80 ve %100 aşım) anlık uyarıları
class NotificationService implements INotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String _channelRemindersId = 'hesaptakip_reminders';
  static const String _channelRemindersName = 'Ödeme ve Taksit Hatırlatmaları';
  static const String _channelAlertsId = 'hesaptakip_budget_alerts';
  static const String _channelAlertsName = 'Bütçe ve Fiyat Uyarıları';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  int? _lastBudgetAlertLevel; // 80 veya 100 — aynı seviyede tekrar spam yapmamak için

  static final NumberFormat _amountFormat = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '',
    decimalDigits: 0,
  );

  @override
  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
        macOS: darwinInit,
      );
      await _plugin.initialize(settings: settings);
      _initialized = true;
    } catch (_) {
      // Test ortamı veya desteklenmeyen platformlarda sessiz devam et.
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await initialize();
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        final granted = await android.requestNotificationsPermission();
        return granted ?? true;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        final granted = await ios.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  NotificationDetails _reminderDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _channelRemindersId,
        _channelRemindersName,
        channelDescription: 'Ekstre kesim, son ödeme, taksit ve sabit ödeme hatırlatmaları',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
  }

  NotificationDetails _alertDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _channelAlertsId,
        _channelAlertsName,
        channelDescription: 'Aylık bütçe limiti ve harcama eşiği uyarıları',
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
  }

  @override
  Future<void> cancelAll() async {
    if (!_initialized || kIsWeb) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }

  @override
  Future<void> syncScheduledNotifications({
    required AppSettings settings,
    required List<TransactionItem> transactions,
    required List<CreditCardInfo> creditCards,
    required BudgetSummary summary,
  }) async {
    if (kIsWeb) return;
    await initialize();
    if (!_initialized) return;

    try {
      await _plugin.cancelAll();
      if (!settings.notificationsEnabled) return;

      final now = DateTime.now();
      final symbol = settings.currencySymbol;
      int nextId = 1000;

      // 1. Genel Ekstre Kesim ve Son Ödeme Hatırlatmaları
      if (settings.notifyPaymentDue) {
        final currentMonthAnchor = DateTime(now.year, now.month, 1);
        final nextMonthAnchor = DateTime(now.year, now.month + 1, 1);

        for (final anchor in [currentMonthAnchor, nextMonthAnchor]) {
          final dates = TransactionController.statementDatesForMonth(
            monthAnchor: anchor,
            cutOffDay: settings.cutOffDay,
            paymentDueDay: settings.paymentDueDay,
          );

          final cutOffAtNine = DateTime(
            dates.cutOffDate.year,
            dates.cutOffDate.month,
            dates.cutOffDate.day,
            9,
            0,
          );
          if (cutOffAtNine.isAfter(now)) {
            await _scheduleAt(
              id: nextId++,
              when: cutOffAtNine,
              title: 'Hesap Kesim Günü',
              body: 'Bugün ekstre kesim gününüz. Dönem harcamanızı kontrol edebilirsiniz.',
            );
          }

          final threeDaysBefore = DateTime(
            dates.paymentDueDate.year,
            dates.paymentDueDate.month,
            dates.paymentDueDate.day,
            9,
            0,
          ).subtract(const Duration(days: 3));
          if (threeDaysBefore.isAfter(now)) {
            await _scheduleAt(
              id: nextId++,
              when: threeDaysBefore,
              title: 'Son Ödeme Yaklaşıyor',
              body: 'Ekstre son ödeme tarihinize 3 gün kaldı.',
            );
          }

          final dueAtNine = DateTime(
            dates.paymentDueDate.year,
            dates.paymentDueDate.month,
            dates.paymentDueDate.day,
            9,
            0,
          );
          if (dueAtNine.isAfter(now)) {
            await _scheduleAt(
              id: nextId++,
              when: dueAtNine,
              title: 'Son Ödeme Günü',
              body: 'Bugün ekstre son ödeme gününüz. Ödemenizi unutmayın.',
            );
          }
        }

        // Kayıtlı kredi kartlarının son ödeme hatırlatmaları
        for (final card in creditCards) {
          final dates = TransactionController.statementDatesForMonth(
            monthAnchor: currentMonthAnchor,
            cutOffDay: card.cutOffDay,
            paymentDueDay: card.paymentDueDay,
          );
          final cardDue = DateTime(
            dates.paymentDueDate.year,
            dates.paymentDueDate.month,
            dates.paymentDueDate.day,
            9,
            15,
          );
          final cardDue3Days = cardDue.subtract(const Duration(days: 3));
          if (cardDue3Days.isAfter(now)) {
            await _scheduleAt(
              id: nextId++,
              when: cardDue3Days,
              title: '${card.cardName} • Son Ödeme',
              body: '${card.cardName} son ödeme tarihine 3 gün kaldı.',
            );
          }
          if (cardDue.isAfter(now)) {
            await _scheduleAt(
              id: nextId++,
              when: cardDue,
              title: '${card.cardName} • Bugün Son Ödeme',
              body: '${card.cardName} kartınızın son ödeme günü bugün.',
            );
          }
        }
      }

      // 2. Yaklaşan Taksit ve Sabit Ödeme Hatırlatmaları (gelecek 30 gün)
      if (settings.notifyInstallmentsAndRecurring) {
        final horizon = now.add(const Duration(days: 30));
        final upcoming = transactions.where((t) {
          if (t.isIncome) return false;
          if (t.installmentCount <= 1 && !t.isRecurring) return false;
          return t.date.isAfter(now) && t.date.isBefore(horizon);
        }).take(25);

        for (final item in upcoming) {
          final formatted = _amountFormat.format(item.amount).trim();
          final fireDate = DateTime(
            item.date.year,
            item.date.month,
            item.date.day,
            9,
            30,
          );
          if (!fireDate.isAfter(now)) continue;

          if (item.installmentCount > 1) {
            await _scheduleAt(
              id: nextId++,
              when: fireDate,
              title: 'Taksit Ödemesi (${item.installmentIndex}/${item.installmentCount})',
              body: '${item.title} için $symbol$formatted taksit ödemeniz bugün.',
            );
          } else if (item.isRecurring) {
            await _scheduleAt(
              id: nextId++,
              when: fireDate,
              title: 'Sabit Ödeme Hatırlatması',
              body: '${item.title} ($symbol$formatted) düzenli ödemeniz bugün.',
            );
          }
        }
      }
    } catch (_) {
      // Zamanlama hataları uygulama akışını kesmesin.
    }
  }

  Future<void> _scheduleAt({
    required int id,
    required DateTime when,
    required String title,
    required String body,
  }) async {
    final scheduled = tz.TZDateTime.from(when, tz.local);
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduled,
      notificationDetails: _reminderDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> checkAndNotifyBudgetAlert({
    required AppSettings settings,
    required BudgetSummary summary,
  }) async {
    if (kIsWeb) return;
    if (!settings.notificationsEnabled || !settings.notifyBudgetAlerts) return;
    if (summary.effectiveBudget <= 0) return;

    await initialize();
    if (!_initialized) return;

    final ratioPercent = (summary.grandTotal / summary.effectiveBudget) * 100;
    final symbol = settings.currencySymbol;

    try {
      if (ratioPercent >= 100 && _lastBudgetAlertLevel != 100) {
        _lastBudgetAlertLevel = 100;
        final over = _amountFormat.format(summary.remainingBudget.abs()).trim();
        await _plugin.show(
          id: 9001,
          title: summary.useFixedBudget ? 'Bütçe Limiti Aşıldı' : 'Bakiye Aşıldı',
          body: 'Dönem harcamanız mevcut bütçenizi $symbol$over aştı.',
          notificationDetails: _alertDetails(),
        );
      } else if (ratioPercent >= 80 && ratioPercent < 100 && _lastBudgetAlertLevel != 80) {
        _lastBudgetAlertLevel = 80;
        final rem = _amountFormat.format(summary.remainingBudget).trim();
        await _plugin.show(
          id: 9002,
          title: 'Bütçe Uyarısı (%${ratioPercent.toStringAsFixed(0)})',
          body: 'Dönem bütçenizin %${ratioPercent.toStringAsFixed(0)} kadarını harcadınız. Kalan: $symbol$rem',
          notificationDetails: _alertDetails(),
        );
      } else if (ratioPercent < 80) {
        _lastBudgetAlertLevel = null;
      }
    } catch (_) {}
  }

  @override
  Future<void> showTestNotification({required String currencySymbol}) async {
    if (kIsWeb) return;
    await initialize();
    if (!_initialized) return;
    try {
      await _plugin.show(
        id: 9999,
        title: 'Hesap Takip Bildirimleri Aktif',
        body: 'Kesim, son ödeme, taksit ve bütçe ($currencySymbol) uyarıları hazır.',
        notificationDetails: _alertDetails(),
      );
    } catch (_) {}
  }
}
