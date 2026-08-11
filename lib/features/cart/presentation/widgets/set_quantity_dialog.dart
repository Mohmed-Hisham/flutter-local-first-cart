import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/app_constants.dart';
import '../../../../core/utils/validators.dart';
import '../../domain/cart_item.dart';
import '../cubit/cart_cubit.dart';

/// Lets the user type an exact quantity instead of tapping the stepper the
/// required number of times — the usual escape hatch for large lines.
///
/// The dialog validates the input and then delegates to [CartCubit]; it does
/// not compute the new cart itself. The [Cart] aggregate remains the only
/// thing that decides what a quantity change means.
Future<void> showSetQuantityDialog(
  BuildContext context, {
  required CartItem item,
}) async {
  final cubit = context.read<CartCubit>();
  final quantity = await showDialog<int>(
    context: context,
    builder: (_) => _SetQuantityDialog(item: item),
  );
  if (quantity != null) {
    await cubit.setQuantity(item.productId, quantity);
  }
}

class _SetQuantityDialog extends StatefulWidget {
  const _SetQuantityDialog({required this.item});

  final CartItem item;

  @override
  State<_SetQuantityDialog> createState() => _SetQuantityDialogState();
}

class _SetQuantityDialogState extends State<_SetQuantityDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller = TextEditingController(
    text: '${widget.item.quantity}',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    // The rule lives in core/utils/validators.dart so it can be unit-tested
    // and reused wherever a quantity is entered.
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(int.parse(_controller.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item.name),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (value) => Validators.quantity(
                value,
                knownStock: widget.item.knownStock,
              ),
              decoration: const InputDecoration(labelText: 'Quantity'),
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppConstants.spacingSm),
            Text(
              '${widget.item.knownStock} in stock, last time we checked.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Update')),
      ],
    );
  }
}
