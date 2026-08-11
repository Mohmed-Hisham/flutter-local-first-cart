import 'package:flutter/material.dart';

import '../../../core/di/service_locator.dart';
import '../../../mock_server/mock_server.dart';

/// In-app switch for the mock server's behaviour.
///
/// Reconciliation is only interesting when the server actually disagrees with
/// the client, so the demo needs a way to make that happen on demand. Picking
/// a scenario mutates the server-side catalog; the local cart is untouched,
/// so the *next* validation surfaces the conflict.
class ServerScenarioSheet extends StatefulWidget {
  const ServerScenarioSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => const ServerScenarioSheet(),
    );
  }

  @override
  State<ServerScenarioSheet> createState() => _ServerScenarioSheetState();
}

class _ServerScenarioSheetState extends State<ServerScenarioSheet> {
  static const Map<ServerScenario, (String, String)> _labels = {
    ServerScenario.normal: (
      'Everything in sync',
      'Server agrees with the catalog the app fetched.',
    ),
    ServerScenario.stockConflict: (
      'Stock conflict',
      'Wireless Headphones drop to 1 unit on the server.',
    ),
    ServerScenario.priceChange: (
      'Price change',
      'Mechanical Keyboard goes up to \$107.00 on the server.',
    ),
    ServerScenario.productUnavailable: (
      'Product unavailable',
      'USB-C Hub is discontinued on the server.',
    ),
    ServerScenario.networkError: (
      'Network error',
      'Every server call fails. The local cart must survive.',
    ),
  };

  late ServerScenario _selected = getIt<MockServer>().scenario;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      // Scrollable so the sheet still fits when the list is taller than the
      // available height on short screens.
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text('Mock server', style: theme.textTheme.titleMedium),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                'Choose what the server should say the next time the cart is '
                'validated. Your local cart is not affected.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            RadioGroup<ServerScenario>(
              groupValue: _selected,
              onChanged: (value) {
                if (value == null) return;
                getIt<MockServer>().applyScenario(value);
                setState(() => _selected = value);
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final entry in _labels.entries)
                    RadioListTile<ServerScenario>(
                      value: entry.key,
                      title: Text(entry.value.$1),
                      subtitle: Text(entry.value.$2),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
