import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/format/time_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../rooms/domain/entities/room.dart';

class PaymentReceipt {
  const PaymentReceipt({
    required this.reference,
    required this.last4,
    required this.totalLabel,
  });

  final String reference;
  final String last4;

  final String totalLabel;
}

class PaymentPage extends StatefulWidget {
  const PaymentPage({
    super.key,
    required this.room,
    required this.start,
    required this.slotCount,
    required this.totalLabel,
    this.processing = const Duration(milliseconds: 1800),
  });

  final Room room;
  final DateTime start;
  final int slotCount;

  final String totalLabel;

  final Duration processing;

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  final _name = TextEditingController();
  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();
  String? _error;
  bool _paying = false;

  @override
  void dispose() {
    _name.dispose();
    _number.dispose();
    _expiry.dispose();
    _cvv.dispose();
    super.dispose();
  }

  void _fillTestCard() {
    setState(() {
      _name.text = 'Test User';
      _number.text = '4242 4242 4242 4242';
      _expiry.text = '12/34';
      _cvv.text = '123';
      _error = null;
    });
  }

  String? _problem() {
    if (_name.text.trim().isEmpty) return 'Enter the name on the card';
    if (_number.text.replaceAll(' ', '').length != 16) {
      return 'The card number must have 16 digits';
    }
    final expiry = _expiry.text;
    final month = expiry.length >= 2
        ? int.tryParse(expiry.substring(0, 2))
        : null;
    if (expiry.length != 5 || month == null || month < 1 || month > 12) {
      return 'Enter the expiry date as MM/YY';
    }
    final year = 2000 + int.parse(expiry.substring(3));
    final now = DateTime.now();
    if (year < now.year || (year == now.year && month < now.month)) {
      return 'This card has expired';
    }
    if (_cvv.text.length != 3) return 'The security code must have 3 digits';
    return null;
  }

  Future<void> _pay() async {
    if (_paying) return;
    FocusScope.of(context).unfocus();
    final problem = _problem();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _error = null;
      _paying = true;
    });
    await Future<void>.delayed(widget.processing);
    if (!mounted) return;
    final digits = _number.text.replaceAll(' ', '');
    final random = math.Random();
    final reference =
        'DB-${List.generate(8, (_) => random.nextInt(10)).join()}';
    Navigator.of(context).pop(
      PaymentReceipt(
        reference: reference,
        last4: digits.substring(digits.length - 4),
        totalLabel: widget.totalLabel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final end = widget.start.add(Duration(minutes: 30 * widget.slotCount));
    return PopScope(
      canPop: !_paying,
      child: AppScaffold(
        appBar: AppBar(title: const Text('Payment')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            AppCard(
              margin: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.room.name,
                    style: text.titleLarge?.copyWith(fontSize: 18),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${formatRange(widget.start, end)} · ${durationLabel(widget.slotCount)}',
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Total',
                          style: text.bodyMedium?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Text(
                        widget.totalLabel,
                        style: text.titleLarge?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(child: SectionLabel('Card details')),
                TextButton(
                  onPressed: _paying ? null : _fillTestCard,
                  child: const Text('Use test card'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            AppTextField(
              controller: _name,
              label: 'Name on card',
              enabled: !_paying,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _number,
              label: 'Card number',
              enabled: !_paying,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(16),
                _GroupFormatter(),
              ],
              decoration: const InputDecoration(
                hintText: '0000 0000 0000 0000',
                prefixIcon: Icon(Icons.credit_card),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _expiry,
                    label: 'Expiry',
                    enabled: !_paying,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                      _ExpiryFormatter(),
                    ],
                    decoration: const InputDecoration(hintText: 'MM/YY'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppTextField(
                    controller: _cvv,
                    label: 'Security code',
                    enabled: !_paying,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    decoration: const InputDecoration(hintText: '123'),
                    onSubmitted: (_) => _pay(),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              ErrorText(_error!),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _paying ? null : _pay,
              child: _paying
                  ? const ButtonSpinner()
                  : Text('Pay ${widget.totalLabel}'),
            ),
            if (_paying) ...[
              const SizedBox(height: 12),
              Center(
                child: Text(
                  'Processing payment…',
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GroupFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(' ', '');
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll('/', '');
    final formatted = digits.length <= 2
        ? digits
        : '${digits.substring(0, 2)}/${digits.substring(2)}';
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
