import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/transaction_item.dart';
import '../theme/app_theme.dart';

/// Harcama ekleme ve düzenleme alt penceresi.
/// Apple tarzı gömülü segment seçici, güvenli klavye alanı ve satır içi doğrulama içerir.
class ExpenseEditorSheet extends StatefulWidget {
  final TransactionItem? existingItem;
  final TransactionType initialType;
  final List<CreditCardInfo> registeredCards;
  final String currencySymbol;
  final void Function({
    required String title,
    required double amount,
    required TransactionType type,
    required PaymentType paymentType,
    required ExpenseCategory category,
    required DateTime date,
    String? note,
    int installmentCount,
    bool isRecurring,
    String? cardName,
  }) onSave;

  const ExpenseEditorSheet({
    super.key,
    this.existingItem,
    this.initialType = TransactionType.expense,
    this.registeredCards = const [],
    this.currencySymbol = '₺',
    required this.onSave,
  });

  @override
  State<ExpenseEditorSheet> createState() => _ExpenseEditorSheetState();
}

class _ExpenseEditorSheetState extends State<ExpenseEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late final TextEditingController _cardNameController;

  late TransactionType _transactionType;
  late PaymentType _paymentType;
  late ExpenseCategory _category;
  late DateTime _selectedDate;
  late int _installmentCount;
  late bool _isRecurring;

  static final DateFormat _dateFormat = DateFormat('dd MMMM yyyy, HH:mm', 'tr_TR');

  @override
  void initState() {
    super.initState();
    final item = widget.existingItem;
    _titleController = TextEditingController(text: item?.title ?? '');
    _amountController = TextEditingController(
      text: item != null ? item.amount.toStringAsFixed(2) : '',
    );
    _noteController = TextEditingController(text: item?.note ?? '');
    _cardNameController = TextEditingController(text: item?.cardName ?? '');
    _transactionType = item?.type ?? widget.initialType;
    _paymentType = item?.paymentType ??
        (_transactionType == TransactionType.income
            ? PaymentType.debitCard
            : PaymentType.creditCard);
    _category = item?.category ?? ExpenseCategory.market;
    _selectedDate = item?.date ?? DateTime.now();
    _installmentCount = item?.installmentCount ?? 1;
    _isRecurring = item?.isRecurring ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    _cardNameController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      locale: const Locale('tr', 'TR'),
    );
    if (picked == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDate),
    );
    if (!mounted) return;

    setState(() {
      _selectedDate = time != null
          ? DateTime(picked.year, picked.month, picked.day, time.hour, time.minute)
          : picked;
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = double.tryParse(_amountController.text.replaceAll(',', '.').trim()) ?? 0.0;

    HapticFeedback.mediumImpact();
    final isIncome = _transactionType == TransactionType.income;
    final effectiveInstallment =
        !isIncome && _paymentType == PaymentType.creditCard ? _installmentCount : 1;
    widget.onSave(
      title: _titleController.text.trim(),
      amount: amount,
      type: _transactionType,
      paymentType: _paymentType,
      category: _category,
      date: _selectedDate,
      note: _noteController.text.trim(),
      installmentCount: effectiveInstallment,
      isRecurring: effectiveInstallment > 1 ? false : _isRecurring,
      cardName: !isIncome && _paymentType == PaymentType.creditCard
          ? _cardNameController.text.trim()
          : null,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isEditing = widget.existingItem != null;
    final isIncome = _transactionType == TransactionType.income;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 20),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Sürükleme tutamacı
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: tokens.border,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),

                // Başlık satırı
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        isEditing
                            ? (isIncome ? 'Geliri Düzenle' : 'Harcamayı Düzenle')
                            : (isIncome ? 'Gelir Ekle' : 'Yeni Harcama'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Kapat',
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close_rounded, color: tokens.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Gider (-) / Gelir (+) seçici
                _TransactionTypeToggle(
                  selected: _transactionType,
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _transactionType = val;
                      if (val == TransactionType.income) {
                        _installmentCount = 1;
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),

                // Apple tarzı gömülü ödeme türü seçici
                _PaymentSegmentControl(
                  selected: _paymentType,
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    setState(() => _paymentType = val);
                  },
                ),
                const SizedBox(height: 16),

                // Başlık
                TextFormField(
                  controller: _titleController,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: isIncome ? 'Gelir Kaynağı' : 'Harcama Başlığı',
                    hintText: isIncome
                        ? 'Örn: Harçlık, Burs, Maaş, Freelance'
                        : 'Örn: Migros Market, Akaryakıt',
                  ),
                  validator: (val) =>
                      (val == null || val.trim().isEmpty) ? 'Lütfen bir başlık giriniz' : null,
                ),
                const SizedBox(height: 12),

                // Tutar
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: isIncome
                        ? 'Gelen Tutar (${widget.currencySymbol})'
                        : 'Tutar (${widget.currencySymbol})',
                    hintText: '0,00',
                    prefixText: isIncome
                        ? '+ ${widget.currencySymbol} '
                        : '${widget.currencySymbol} ',
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Lütfen tutar giriniz';
                    }
                    final parsed = double.tryParse(val.replaceAll(',', '.'));
                    if (parsed == null || parsed <= 0) {
                      return 'Geçerli bir pozitif tutar giriniz';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                // Kategori (yalnızca giderlerde)
                if (!isIncome) ...[
                  DropdownButtonFormField<ExpenseCategory>(
                    initialValue: _category,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: ExpenseCategory.values
                        .map(
                          (cat) => DropdownMenuItem(
                            value: cat,
                            child: Text(cat.title, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _category = val);
                    },
                  ),
                  const SizedBox(height: 12),
                ],

                // Kredi Kartı Detayları (yalnızca giderlerde)
                if (!isIncome && _paymentType == PaymentType.creditCard) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: widget.registeredCards.isNotEmpty
                            ? DropdownButtonFormField<String>(
                                initialValue: widget.registeredCards
                                        .any((c) => c.cardName == _cardNameController.text)
                                    ? _cardNameController.text
                                    : null,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Kayıtlı Kart'),
                                hint: const Text('Kart Seçin'),
                                items: widget.registeredCards
                                    .map(
                                      (card) => DropdownMenuItem(
                                        value: card.cardName,
                                        child: Text(card.cardName, overflow: TextOverflow.ellipsis),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _cardNameController.text = val);
                                  }
                                },
                              )
                            : TextFormField(
                                controller: _cardNameController,
                                decoration: const InputDecoration(
                                  labelText: 'Kart / Banka',
                                  hintText: 'Örn: Bonus',
                                ),
                              ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<int>(
                          initialValue: _installmentCount,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Taksit'),
                          items: const [1, 2, 3, 4, 6, 9, 12]
                              .map(
                                (count) => DropdownMenuItem(
                                  value: count,
                                  child: Text(
                                    count == 1 ? 'Tek Çekim' : '$count Taksit',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _installmentCount = val;
                                if (_installmentCount > 1) {
                                  _isRecurring = false;
                                }
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  if (!isEditing && _installmentCount > 1) ...[
                    const SizedBox(height: 10),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _amountController,
                      builder: (context, value, _) {
                        final total =
                            double.tryParse(value.text.replaceAll(',', '.').trim()) ?? 0.0;
                        final perMonth = total > 0 ? total / _installmentCount : 0.0;
                        final previewText = total > 0
                            ? 'Aylık ${widget.currencySymbol}${perMonth.toStringAsFixed(2)} x $_installmentCount ay olarak otomatik dağıtılacak'
                            : 'Girilen toplam tutar $_installmentCount aya otomatik bölünür';
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(
                            color: tokens.cardToneSubtle,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_month_outlined,
                                size: 15,
                                color: tokens.cardTone,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  previewText,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: tokens.cardTone,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                ],

                // Tarih
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'İşlem Tarihi',
                      suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                    ),
                    child: Text(
                      _dateFormat.format(_selectedDate),
                      style: TextStyle(fontSize: 14, color: tokens.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Düzenli işlem (taksitli harcamalarda kapalı)
                if (!(!isIncome && _paymentType == PaymentType.creditCard && _installmentCount > 1))
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      isIncome ? 'Düzenli / Sabit Gelir' : 'Düzenli / Sabit Ödeme',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      'Sonraki aylara otomatik olarak yansıtılır',
                      style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                    ),
                    value: _isRecurring,
                    onChanged: (val) {
                      HapticFeedback.selectionClick();
                      setState(() => _isRecurring = val);
                    },
                  ),
                const SizedBox(height: 8),

                // Not
                TextFormField(
                  controller: _noteController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Not (Opsiyonel)',
                    hintText: 'Kısa açıklama...',
                  ),
                ),
                const SizedBox(height: 20),

                // Kaydet
                ElevatedButton(
                  onPressed: _submit,
                  style: isIncome
                      ? ElevatedButton.styleFrom(backgroundColor: tokens.cashTone)
                      : null,
                  child: Text(
                    isEditing
                        ? 'Değişiklikleri Kaydet'
                        : (isIncome ? 'Geliri Bakiyeye Ekle' : 'Harcamayı Kaydet'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TransactionTypeToggle extends StatelessWidget {
  final TransactionType selected;
  final ValueChanged<TransactionType> onChanged;

  const _TransactionTypeToggle({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isIncome = selected == TransactionType.income;

    return Container(
      height: 42,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.border, width: 0.7),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            alignment: isIncome ? Alignment.centerRight : Alignment.centerLeft,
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
                  border: Border.all(
                    color: isIncome ? tokens.cashTone : tokens.border,
                    width: 0.8,
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _SegmentItem(
                  label: 'Gider (-)',
                  dotColor: tokens.accent,
                  isSelected: !isIncome,
                  onTap: () => onChanged(TransactionType.expense),
                ),
              ),
              Expanded(
                child: _SegmentItem(
                  label: 'Gelir (+)',
                  dotColor: tokens.cashTone,
                  isSelected: isIncome,
                  onTap: () => onChanged(TransactionType.income),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentSegmentControl extends StatelessWidget {
  final PaymentType selected;
  final ValueChanged<PaymentType> onChanged;

  const _PaymentSegmentControl({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final alignment = switch (selected) {
      PaymentType.creditCard => Alignment.centerLeft,
      PaymentType.debitCard => Alignment.center,
      PaymentType.cash => Alignment.centerRight,
    };

    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.border, width: 0.7),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            alignment: alignment,
            duration: context.reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: FractionallySizedBox(
              widthFactor: 1 / 3,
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
                child: _SegmentItem(
                  label: 'Kredi Kartı',
                  dotColor: tokens.cardTone,
                  isSelected: selected == PaymentType.creditCard,
                  onTap: () => onChanged(PaymentType.creditCard),
                ),
              ),
              Expanded(
                child: _SegmentItem(
                  label: 'Banka Kartı',
                  dotColor: tokens.debitTone,
                  isSelected: selected == PaymentType.debitCard,
                  onTap: () => onChanged(PaymentType.debitCard),
                ),
              ),
              Expanded(
                child: _SegmentItem(
                  label: 'Nakit',
                  dotColor: tokens.cashTone,
                  isSelected: selected == PaymentType.cash,
                  onTap: () => onChanged(PaymentType.cash),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SegmentItem extends StatelessWidget {
  final String label;
  final Color dotColor;
  final bool isSelected;
  final VoidCallback onTap;

  const _SegmentItem({
    required this.label,
    required this.dotColor,
    required this.isSelected,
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
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? tokens.textPrimary : tokens.textSecondary,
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
