import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../posts/domain/post.dart';

/// Shows a bottom sheet where the mechanic enters their quoted price.
/// Returns the price they entered, or null if dismissed.
Future<double?> showQuoteSheet({
  required BuildContext context,
  required Post post,
}) {
  return showAppBottomSheet<double>(
    context: context,
    title: 'Quote this job',
    child: _QuoteForm(post: post),
  );
}

class _QuoteForm extends ConsumerStatefulWidget {
  const _QuoteForm({required this.post});
  final Post post;

  @override
  ConsumerState<_QuoteForm> createState() => _QuoteFormState();
}

class _QuoteFormState extends ConsumerState<_QuoteForm> {
  final _priceCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _priceCtrl.dispose();
    super.dispose();
  }

  void _onSend() {
    final raw = _priceCtrl.text.trim();
    final price = double.tryParse(raw);
    if (price == null || price <= 0) {
      setState(() => _error = 'Enter a valid price greater than 0');
      return;
    }
    Navigator.of(context).pop(price);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.post;
    final budgetLabel = p.priceMin == p.priceMax
        ? '\$${p.priceMax.toStringAsFixed(0)}'
        : '\$${p.priceMin.toStringAsFixed(0)} – \$${p.priceMax.toStringAsFixed(0)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "Customer's budget: $budgetLabel",
          style: AppTypography.bodyM.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.l),
        TextField(
          controller: _priceCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          decoration: InputDecoration(
            labelText: 'Your quoted price',
            prefixText: '\$ ',
            errorText: _error,
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.m),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(label: 'Send Quote', onPressed: _onSend),
      ],
    );
  }
}
