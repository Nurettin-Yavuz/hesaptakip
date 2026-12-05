import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/theme_controller.dart';
import '../controllers/transaction_controller.dart';
import '../theme/app_theme.dart';

class SettingsTab extends StatefulWidget {
  final TransactionController controller;
  final ThemeController themeController;
  final double horizontalGutter;

  const SettingsTab({
    super.key,
    required this.controller,
    required this.themeController,
    required this.horizontalGutter,
  });

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  late final TextEditingController _limitController;
  late final TextEditingController _cutOffController;
  late final TextEditingController _paymentDueController;

  @override
  void initState() {
    super.initState();
    _limitController = TextEditingController(
      text: widget.controller.monthlyLimit.toStringAsFixed(0),
    );
    _cutOffController = TextEditingController(
      text: widget.controller.settings.cutOffDay.toString(),
    );
    _paymentDueController = TextEditingController(
      text: widget.controller.settings.paymentDueDay.toString(),
    );
    widget.controller.addListener(_syncControllers);
  }

  void _syncControllers() {
    final limitText = widget.controller.monthlyLimit.toStringAsFixed(0);
    if (_limitController.text != limitText) {
      _limitController.text = limitText;
    }
    final cutOffText = widget.controller.settings.cutOffDay.toString();
    if (_cutOffController.text != cutOffText) {
      _cutOffController.text = cutOffText;
    }
    final dueText = widget.controller.settings.paymentDueDay.toString();
    if (_paymentDueController.text != dueText) {
      _paymentDueController.text = dueText;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncControllers);
    _limitController.dispose();
    _cutOffController.dispose();
    _paymentDueController.dispose();
    super.dispose();
  }

  void _confirmReset(BuildContext context) {
    final tokens = context.tokens;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Tüm Verileri Sıfırla',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: tokens.danger,
          ),
        ),
        content: Text(
          'Tüm harcama ve kredi kartı kayıtları kalıcı olarak silinecektir. Devam etmek istiyor musunuz?',
          style: TextStyle(fontSize: 13, color: tokens.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            onPressed: () {
              HapticFeedback.mediumImpact();
              widget.controller.clearAllTransactions();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Tüm veriler temizlendi.')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: tokens.danger),
            child: const Text('Evet, Sıfırla'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final settings = widget.controller.settings;
    final currencySymbol = settings.currencySymbol;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      key: const PageStorageKey<String>('settings_tab_scroll'),
      padding: EdgeInsets.fromLTRB(widget.horizontalGutter, 8, widget.horizontalGutter, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Bütçe & Dönem
          Text('BÜTÇE & DÖNEM', style: eyebrowStyle(tokens)),
          const SizedBox(height: AppSpacing.sm),
          _SettingsGroup(
            children: [
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                title: Text(
                  'Sabit Aylık Bütçe',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
                subtitle: Text(
                  settings.useFixedBudget
                      ? 'Her ay belirlediğiniz sabit limit baz alınır'
                      : 'Kapalı: Bütçeniz yalnızca eklediğiniz gelirlerden (+$currencySymbol) oluşur',
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                ),
                value: settings.useFixedBudget,
                onChanged: (val) {
                  HapticFeedback.selectionClick();
                  widget.controller.updateSettings(
                    settings.copyWith(useFixedBudget: val),
                  );
                },
              ),
              if (settings.useFixedBudget) ...[
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: Text(
                    'Varsayılan Aylık Bütçe',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'Aktif limit: $currencySymbol${widget.controller.monthlyLimit.toStringAsFixed(0)}',
                    style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                  ),
                  trailing: SizedBox(
                    width: 100,
                    child: TextField(
                      controller: _limitController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.end,
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        suffixText: ' $currencySymbol',
                      ),
                      onSubmitted: (val) {
                        final parsed = double.tryParse(val);
                        if (parsed != null && parsed > 0) {
                          widget.controller.updateMonthlyLimit(parsed);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Aylık bütçe limiti güncellendi.')),
                          );
                        }
                      },
                    ),
                  ),
                ),
              ],
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                title: Text(
                  'Hesap Kesim Günü',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Ekstre döneminizin başladığı gün (1-31)',
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                ),
                trailing: SizedBox(
                  width: 64,
                  child: TextField(
                    controller: _cutOffController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      hintText: '1',
                    ),
                    onSubmitted: (val) {
                      final day = (int.tryParse(val) ?? 1).clamp(1, 31);
                      widget.controller.updateSettings(
                        settings.copyWith(cutOffDay: day),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Hesap kesim günü $day olarak güncellendi.')),
                      );
                    },
                  ),
                ),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                title: Text(
                  'Son Ödeme Günü',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Ekstre son ödeme tarihiniz (1-31)',
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                ),
                trailing: SizedBox(
                  width: 64,
                  child: TextField(
                    controller: _paymentDueController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      hintText: '10',
                    ),
                    onSubmitted: (val) {
                      final day = (int.tryParse(val) ?? 10).clamp(1, 31);
                      widget.controller.updateSettings(
                        settings.copyWith(paymentDueDay: day),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Son ödeme günü $day olarak güncellendi.')),
                      );
                    },
                  ),
                ),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                title: Text(
                  'Para Birimi',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Tutar gösteriminde kullanılan sembol',
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                ),
                trailing: SegmentedButton<String>(
                  showSelectedIcon: false,
                  style: ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  segments: const [
                    ButtonSegment(value: '₺', label: Text('₺')),
                    ButtonSegment(value: '\$', label: Text('\$')),
                    ButtonSegment(value: '€', label: Text('€')),
                  ],
                  selected: {currencySymbol},
                  onSelectionChanged: (selection) {
                    if (selection.isEmpty) return;
                    HapticFeedback.selectionClick();
                    widget.controller.updateSettings(
                      settings.copyWith(currencySymbol: selection.first),
                    );
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.xl),

          // 2. Görünüm & Gizlilik
          Text('GÖRÜNÜM & GİZLİLİK', style: eyebrowStyle(tokens)),
          const SizedBox(height: AppSpacing.sm),
          _SettingsGroup(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            isDark
                                ? 'assets/icon/app_icon.png'
                                : 'assets/icon/app_icon_light.png',
                            width: 36,
                            height: 36,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tema Modu',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Uygulama logosu seçili temaya göre değişir',
                                style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      height: 44,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: tokens.surfaceElevated,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: tokens.border, width: 0.7),
                      ),
                      child: Stack(
                        children: [
                          AnimatedAlign(
                            alignment: isDark ? Alignment.centerRight : Alignment.centerLeft,
                            duration: context.reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            child: FractionallySizedBox(
                              widthFactor: 0.5,
                              heightFactor: 1.0,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: tokens.surface,
                                  borderRadius: BorderRadius.circular(AppRadius.sm),
                                  border: Border.all(color: tokens.border, width: 0.7),
                                ),
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: _ThemeOption(
                                  label: 'Açık Tema',
                                  icon: Icons.light_mode_outlined,
                                  selected: !isDark,
                                  onTap: () {
                                    if (isDark) {
                                      HapticFeedback.selectionClick();
                                      widget.themeController.setThemeMode(ThemeMode.light);
                                    }
                                  },
                                ),
                              ),
                              Expanded(
                                child: _ThemeOption(
                                  label: 'Koyu Tema',
                                  icon: Icons.dark_mode_outlined,
                                  selected: isDark,
                                  onTap: () {
                                    if (!isDark) {
                                      HapticFeedback.selectionClick();
                                      widget.themeController.setThemeMode(ThemeMode.dark);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                title: Text(
                  'Gizlilik Modu',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Ekrandaki tüm tutarları gizle ($currencySymbol ••••)',
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                ),
                value: settings.hideSensitiveAmounts,
                onChanged: (val) {
                  HapticFeedback.selectionClick();
                  widget.controller.updateSettings(settings.copyWith(hideSensitiveAmounts: val));
                },
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.xl),

          // 3. Bildirimler
          Text('BİLDİRİMLER', style: eyebrowStyle(tokens)),
          const SizedBox(height: AppSpacing.sm),
          _SettingsGroup(
            children: [
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                title: Text(
                  'Bildirimleri Etkinleştir',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Ödeme, taksit ve bütçe uyarılarını telefonda al',
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                ),
                value: settings.notificationsEnabled,
                onChanged: (val) async {
                  HapticFeedback.selectionClick();
                  if (val) {
                    await widget.controller.requestNotificationPermission();
                  }
                  await widget.controller.updateSettings(
                    settings.copyWith(notificationsEnabled: val),
                  );
                },
              ),
              if (settings.notificationsEnabled) ...[
                const Divider(height: 1, indent: 16, endIndent: 16),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: Text(
                    'Ekstre ve Son Ödeme',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'Kesim günü ve son ödemeye 3 gün kala hatırlat',
                    style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                  ),
                  value: settings.notifyPaymentDue,
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    widget.controller.updateSettings(
                      settings.copyWith(notifyPaymentDue: val),
                    );
                  },
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: Text(
                    'Taksit ve Sabit Ödemeler',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'Yaklaşan taksit ve düzenli gider gününde hatırlat',
                    style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                  ),
                  value: settings.notifyInstallmentsAndRecurring,
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    widget.controller.updateSettings(
                      settings.copyWith(notifyInstallmentsAndRecurring: val),
                    );
                  },
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: Text(
                    'Bütçe ve Fiyat Uyarıları',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'Bütçe %80 dolduğunda veya aşıldığında uyar',
                    style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                  ),
                  value: settings.notifyBudgetAlerts,
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    widget.controller.updateSettings(
                      settings.copyWith(notifyBudgetAlerts: val),
                    );
                  },
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: Text(
                    'Test Bildirimi Gönder',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: tokens.accent,
                    ),
                  ),
                  subtitle: Text(
                    'Bildirimlerin çalıştığını anında doğrula',
                    style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                  ),
                  trailing: Icon(
                    Icons.notifications_active_outlined,
                    size: 19,
                    color: tokens.accent,
                  ),
                  onTap: () async {
                    HapticFeedback.lightImpact();
                    await widget.controller.requestNotificationPermission();
                    await widget.controller.sendTestNotification();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Test bildirimi gönderildi.')),
                    );
                  },
                ),
              ],
            ],
          ),

          const SizedBox(height: AppSpacing.xl),

          // 4. Veri Aktarımı
          Text('VERİ AKTARIMI', style: eyebrowStyle(tokens)),
          const SizedBox(height: AppSpacing.sm),
          _SettingsGroup(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                title: Text(
                  'CSV / Excel Olarak Dışa Aktar',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Tüm harcamaları Excel uyumlu CSV formatında panoya kopyala',
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                ),
                trailing: Icon(Icons.copy_rounded, size: 18, color: tokens.textSecondary),
                onTap: () {
                  HapticFeedback.lightImpact();
                  final csv = widget.controller.exportDataAsCsv();
                  Clipboard.setData(ClipboardData(text: csv));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('CSV verisi panoya kopyalandı.')),
                  );
                },
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.xl),

          // 4. Sıfırlama
          Text('SIFIRLAMA', style: eyebrowStyle(tokens)),
          const SizedBox(height: AppSpacing.sm),
          _SettingsGroup(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                title: Text(
                  'Tüm Verileri Sıfırla',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.danger,
                  ),
                ),
                subtitle: Text(
                  'Tüm harcamaları ve kart kayıtlarını yerel bellekten siler',
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                ),
                trailing: Icon(Icons.delete_outline_rounded, size: 19, color: tokens.danger),
                onTap: () => _confirmReset(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final List<Widget> children;

  const _SettingsGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      color: tokens.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: tokens.border, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? tokens.accent : tokens.textSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? tokens.textPrimary : tokens.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
