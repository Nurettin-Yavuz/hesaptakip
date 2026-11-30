import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/transaction_controller.dart';
import '../theme/app_theme.dart';

class SettingsView extends StatefulWidget {
  final TransactionController controller;

  const SettingsView({super.key, required this.controller});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late TextEditingController _limitController;
  late TextEditingController _cutOffController;

  @override
  void initState() {
    super.initState();
    _limitController = TextEditingController(
      text: widget.controller.monthlyLimit.toStringAsFixed(0),
    );
    _cutOffController = TextEditingController(
      text: widget.controller.settings.cutOffDay.toString(),
    );
  }

  @override
  void dispose() {
    _limitController.dispose();
    _cutOffController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = widget.controller.settings;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Uygulama & Bütçe Ayarları',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 16),

          // 1. Kart: Bütçe ve Kart Tercihleri
          _buildSettingsCard(
            isDark: isDark,
            title: 'Bütçe & Kart Tercihleri',
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.account_balance_wallet_outlined, color: AppColors.primary),
                title: const Text(
                  'Varsayılan Aylık Bütçe',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Şu anki: ₺${widget.controller.monthlyLimit.toStringAsFixed(0)}',
                  style: const TextStyle(fontSize: 11),
                ),
                trailing: SizedBox(
                  width: 90,
                  child: TextField(
                    controller: _limitController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.end,
                    decoration: const InputDecoration(
                      isDense: true,
                      suffixText: ' ₺',
                    ),
                    onSubmitted: (val) {
                      final parsed = double.tryParse(val);
                      if (parsed != null && parsed > 0) {
                        widget.controller.updateMonthlyLimit(parsed);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Bütçe limiti güncellendi.')),
                        );
                      }
                    },
                  ),
                ),
              ),
              const Divider(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_outlined, color: AppColors.primary),
                title: const Text(
                  'Hesap Kesim Günü',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Ekstre döngünüzün başladığı gün',
                  style: TextStyle(fontSize: 11),
                ),
                trailing: SizedBox(
                  width: 50,
                  child: TextField(
                    controller: _cutOffController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(
                      isDense: true,
                      hintText: '1',
                    ),
                    onSubmitted: (val) {
                      final day = int.tryParse(val) ?? 1;
                      widget.controller.updateSettings(
                        settings.copyWith(cutOffDay: day.clamp(1, 31)),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 2. Kart: Gizlilik
          _buildSettingsCard(
            isDark: isDark,
            title: 'Gizlilik',
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.visibility_off_outlined, color: AppColors.primary),
                title: const Text(
                  'Gizlilik Modu (Gizli Bakiye)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Toplu alanlarda harcama tutarlarını gizle (₺••••)',
                  style: TextStyle(fontSize: 11),
                ),
                value: settings.hideSensitiveAmounts,
                onChanged: (val) {
                  HapticFeedback.selectionClick();
                  widget.controller.updateSettings(settings.copyWith(hideSensitiveAmounts: val));
                },
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 3. Kart: Dışa Aktarma
          _buildSettingsCard(
            isDark: isDark,
            title: 'Veri Aktarımı',
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.table_chart_outlined, color: Color(0xFF10B981)),
                title: const Text(
                  'CSV / Excel Olarak Dışa Aktar',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Tüm harcamaları pano ve Excel formatına kopyala',
                  style: TextStyle(fontSize: 11),
                ),
                trailing: const Icon(Icons.copy_rounded, size: 16),
                onTap: () {
                  final csv = widget.controller.exportDataAsCsv();
                  Clipboard.setData(ClipboardData(text: csv));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('CSV verisi panoya kopyalandı! Excel\'e yapıştırabilirsiniz.'),
                    ),
                  );
                },
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 4. Kart: Tehlikeli Bölge (Sıfırla)
          _buildSettingsCard(
            isDark: isDark,
            title: 'Sıfırlama',
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_forever_rounded, color: Color(0xFFEF4444)),
                title: const Text(
                  'Tüm Verileri Sıfırla',
                  style: TextStyle(
                    color: Color(0xFFEF4444),
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                subtitle: const Text(
                  'Tüm harcamaları ve kartları yerel bellekten temizler',
                  style: TextStyle(fontSize: 11),
                ),
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                      title: const Text(
                        'Tüm Verileri Sıfırla',
                        style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.w800),
                      ),
                      content: const Text(
                        'Tüm kayıtlar silinecektir. Bu işlem geri alınamaz. Devam etmek istiyor musunuz?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Vazgeç'),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            widget.controller.clearAllTransactions();
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Tüm veriler temizlendi.')),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEF4444),
                          ),
                          child: const Text('Evet, Sıfırla', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsCard({
    required bool isDark,
    required String title,
    required List<Widget> children,
  }) {
    return Material(
      color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: isDark ? AppColors.iceBlue : AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}
