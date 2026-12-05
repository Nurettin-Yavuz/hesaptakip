import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/theme_controller.dart';
import '../controllers/transaction_controller.dart';
import '../models/transaction_item.dart';
import '../theme/app_theme.dart';
import '../widgets/expense_editor_sheet.dart';
import 'analytics_tab.dart';
import 'expenses_tab.dart';
import 'settings_tab.dart';

/// Responsive uygulama kabuğu:
/// Dar ekranlarda alt navigasyon, geniş ekranlarda (>680px) yan NavigationRail kullanır.
class AppShell extends StatefulWidget {
  final ThemeController themeController;

  const AppShell({super.key, required this.themeController});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const double _wideBreakpoint = 680;

  late final TransactionController _controller;
  final TextEditingController _searchController = TextEditingController();
  int _navIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller = TransactionController();
    _controller.addListener(_onControllerChanged);
    _controller.initialize();
  }

  void _onControllerChanged() {
    final err = _controller.lastError;
    if (err != null && mounted) {
      _controller.clearError();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err)),
        );
      });
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _openEditor([
    TransactionItem? itemToEdit,
    TransactionType initialType = TransactionType.expense,
  ]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => ExpenseEditorSheet(
        existingItem: itemToEdit,
        initialType: initialType,
        registeredCards: _controller.creditCards,
        currencySymbol: _controller.settings.currencySymbol,
        onSave: ({
          required String title,
          required double amount,
          required TransactionType type,
          required PaymentType paymentType,
          required ExpenseCategory category,
          required DateTime date,
          String? note,
          int installmentCount = 1,
          bool isRecurring = false,
          String? cardName,
        }) {
          if (itemToEdit != null) {
            _controller.updateTransaction(
              itemToEdit.copyWith(
                title: title,
                amount: amount,
                type: type,
                paymentType: paymentType,
                category: category,
                date: date,
                note: note,
                installmentCount: installmentCount,
                isRecurring: isRecurring,
                cardName: cardName,
              ),
            );
          } else {
            _controller.addTransaction(
              title: title,
              amount: amount,
              type: type,
              paymentType: paymentType,
              category: category,
              date: date,
              note: note,
              installmentCount: installmentCount,
              isRecurring: isRecurring,
              cardName: cardName,
            );
            final symbol = _controller.settings.currencySymbol;
            if (type == TransactionType.income) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('+$symbol${amount.toStringAsFixed(0)} bakiyeye eklendi.'),
                ),
              );
            } else if (paymentType == PaymentType.creditCard && installmentCount > 1) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('$installmentCount taksit takip eden aylara otomatik dağıtıldı.'),
                ),
              );
            } else if (isRecurring) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Sabit ödeme sonraki aylara otomatik yansıtılacak.'),
                ),
              );
            }
          }
        },
      ),
    );
  }

  void _openEditLimitDialog() {
    showDialog<void>(
      context: context,
      builder: (_) => _EditLimitDialog(
        initialLimit: _controller.monthlyLimit,
        currencySymbol: _controller.settings.currencySymbol,
        onSave: (parsed) => _controller.updateMonthlyLimit(parsed),
      ),
    );
  }

  void _openSortSheet() {
    final tokens = context.tokens;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SIRALAMA', style: eyebrowStyle(tokens)),
              const SizedBox(height: 10),
              _buildSortOption(ctx, 'Tarihe Göre (En Yeni)', SortOrder.dateDesc),
              _buildSortOption(ctx, 'Tarihe Göre (En Eski)', SortOrder.dateAsc),
              _buildSortOption(ctx, 'Tutara Göre (En Yüksek)', SortOrder.amountDesc),
              _buildSortOption(ctx, 'Tutara Göre (En Düşük)', SortOrder.amountAsc),
              _buildSortOption(ctx, 'İsme Göre (A-Z)', SortOrder.titleAsc),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSortOption(BuildContext ctx, String label, SortOrder order) {
    final tokens = context.tokens;
    final selected = _controller.currentSortOrder == order;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? tokens.accent : tokens.textPrimary,
        ),
      ),
      trailing: selected
          ? Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: tokens.accent, shape: BoxShape.circle),
            )
          : null,
      onTap: () {
        HapticFeedback.selectionClick();
        _controller.setSortOrder(order);
        Navigator.pop(ctx);
      },
    );
  }

  String get _pageTitle => switch (_navIndex) {
        0 => 'Harcamalar',
        1 => 'Analiz',
        _ => 'Ayarlar',
      };

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (_controller.isLoading) {
          return Scaffold(
            body: Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: tokens.accent,
              ),
            ),
          );
        }

        final settings = _controller.settings;

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > _wideBreakpoint;
            final gutter = isWide ? 24.0 : 16.0;

            final content = Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: IndexedStack(
                  index: _navIndex,
                  children: [
                    ExpensesTab(
                      controller: _controller,
                      searchController: _searchController,
                      horizontalGutter: gutter,
                      onEditLimit: _openEditLimitDialog,
                      onAddIncome: () => _openEditor(null, TransactionType.income),
                      onOpenEditor: _openEditor,
                    ),
                    AnalyticsTab(
                      controller: _controller,
                      horizontalGutter: gutter,
                    ),
                    SettingsTab(
                      controller: _controller,
                      themeController: widget.themeController,
                      horizontalGutter: gutter,
                    ),
                  ],
                ),
              ),
            );

            return Scaffold(
              appBar: AppBar(
                title: AnimatedSwitcher(
                  duration: context.reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.15),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: Text(
                    _pageTitle,
                    key: ValueKey<String>(_pageTitle),
                  ),
                ),
                actions: [
                  IconButton(
                    tooltip: settings.hideSensitiveAmounts
                        ? 'Bakiyeleri göster'
                        : 'Bakiyeleri gizle',
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      _controller.updateSettings(
                        settings.copyWith(hideSensitiveAmounts: !settings.hideSensitiveAmounts),
                      );
                    },
                    icon: AnimatedSwitcher(
                      duration: context.reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) => ScaleTransition(
                        scale: Tween<double>(begin: 0.72, end: 1.0).animate(animation),
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                      child: Icon(
                        settings.hideSensitiveAmounts
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        key: ValueKey<bool>(settings.hideSensitiveAmounts),
                        size: 20,
                        color:
                            settings.hideSensitiveAmounts ? tokens.danger : tokens.textSecondary,
                      ),
                    ),
                  ),
                  if (_navIndex == 0)
                    IconButton(
                      tooltip: 'Sırala',
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        _openSortSheet();
                      },
                      icon: Icon(Icons.sort_rounded, size: 20, color: tokens.textSecondary),
                    ),
                  IconButton(
                    tooltip: isDark ? 'Açık temaya geç' : 'Koyu temaya geç',
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      widget.themeController.toggleTheme();
                    },
                    icon: AnimatedSwitcher(
                      duration: context.reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 320),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) {
                        if (context.reduceMotion) return child;
                        final rotate = Tween<double>(begin: 0.75, end: 1.0).animate(animation);
                        final scale = Tween<double>(begin: 0.65, end: 1.0).animate(animation);
                        return RotationTransition(
                          turns: rotate,
                          child: ScaleTransition(
                            scale: scale,
                            child: FadeTransition(opacity: animation, child: child),
                          ),
                        );
                      },
                      child: Icon(
                        isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                        key: ValueKey<bool>(isDark),
                        size: 20,
                        color: isDark ? tokens.warning : tokens.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
              body: isWide
                  ? Row(
                      children: [
                        NavigationRail(
                          selectedIndex: _navIndex,
                          onDestinationSelected: (idx) {
                            HapticFeedback.selectionClick();
                            setState(() => _navIndex = idx);
                          },
                          backgroundColor: tokens.surface,
                          indicatorColor: tokens.accentSubtle,
                          labelType: NavigationRailLabelType.all,
                          selectedIconTheme: IconThemeData(color: tokens.accent),
                          unselectedIconTheme: IconThemeData(color: tokens.textSecondary),
                          selectedLabelTextStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: tokens.accent,
                          ),
                          unselectedLabelTextStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: tokens.textSecondary,
                          ),
                          destinations: const [
                            NavigationRailDestination(
                              icon: Icon(Icons.receipt_long_outlined),
                              selectedIcon: Icon(Icons.receipt_long_rounded),
                              label: Text('Harcamalar'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.donut_small_outlined),
                              selectedIcon: Icon(Icons.donut_small_rounded),
                              label: Text('Analiz'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.tune_outlined),
                              selectedIcon: Icon(Icons.tune_rounded),
                              label: Text('Ayarlar'),
                            ),
                          ],
                        ),
                        VerticalDivider(width: 1, thickness: 0.7, color: tokens.divider),
                        Expanded(child: content),
                      ],
                    )
                  : content,
              bottomNavigationBar: isWide
                  ? null
                  : Container(
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        border: Border(top: BorderSide(color: tokens.divider, width: 0.7)),
                      ),
                      child: NavigationBar(
                        selectedIndex: _navIndex,
                        onDestinationSelected: (idx) {
                          HapticFeedback.selectionClick();
                          setState(() => _navIndex = idx);
                        },
                        height: 64,
                        backgroundColor: Colors.transparent,
                        surfaceTintColor: Colors.transparent,
                        elevation: 0,
                        indicatorColor: tokens.accentSubtle,
                        destinations: [
                          NavigationDestination(
                            icon: Icon(Icons.receipt_long_outlined, color: tokens.textSecondary),
                            selectedIcon: Icon(Icons.receipt_long_rounded, color: tokens.accent),
                            label: 'Harcamalar',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.donut_small_outlined, color: tokens.textSecondary),
                            selectedIcon: Icon(Icons.donut_small_rounded, color: tokens.accent),
                            label: 'Analiz',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.tune_outlined, color: tokens.textSecondary),
                            selectedIcon: Icon(Icons.tune_rounded, color: tokens.accent),
                            label: 'Ayarlar',
                          ),
                        ],
                      ),
                    ),
              floatingActionButton: AnimatedSwitcher(
                duration: context.reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: animation,
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: _navIndex == 0
                    ? FloatingActionButton.extended(
                        key: const ValueKey<String>('add_expense_fab'),
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          _openEditor();
                        },
                        backgroundColor: tokens.accent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        highlightElevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        icon: const Icon(Icons.add_rounded, size: 20),
                        label: const Text(
                          'Harcama Ekle',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            letterSpacing: -0.2,
                          ),
                        ),
                      )
                    : const SizedBox.shrink(key: ValueKey<String>('empty_fab')),
              ),
            );
          },
        );
      },
    );
  }
}

class _EditLimitDialog extends StatefulWidget {
  final double initialLimit;
  final String currencySymbol;
  final ValueChanged<double> onSave;

  const _EditLimitDialog({
    required this.initialLimit,
    this.currencySymbol = '₺',
    required this.onSave,
  });

  @override
  State<_EditLimitDialog> createState() => _EditLimitDialogState();
}

class _EditLimitDialogState extends State<_EditLimitDialog> {
  late final TextEditingController _limitCtrl;

  @override
  void initState() {
    super.initState();
    _limitCtrl = TextEditingController(text: widget.initialLimit.toStringAsFixed(0));
  }

  @override
  void dispose() {
    _limitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AlertDialog(
      title: Text(
        'Aylık Bütçe Limiti',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          color: tokens.textPrimary,
        ),
      ),
      content: TextField(
        controller: _limitCtrl,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: 'Hedef Bütçe (${widget.currencySymbol})',
          hintText: 'Örn: 30000',
          prefixText: '${widget.currencySymbol} ',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        ElevatedButton(
          onPressed: () {
            final parsed = double.tryParse(_limitCtrl.text.trim()) ?? widget.initialLimit;
            if (parsed > 0) {
              widget.onSave(parsed);
            }
            Navigator.pop(context);
          },
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
