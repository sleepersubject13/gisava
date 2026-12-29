import 'package:flutter/services.dart';
import 'package:gisava/core/theme/gisava_colors.dart';
import 'package:gisava/core/theme/gisava_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Tactile numeric keypad for entering deposit and withdrawal amounts with
/// accessible hit targets and decimal precision control.
class AmountKeypad extends StatelessWidget {
  const AmountKeypad({
    super.key,
    required this.onDigit,
    required this.onDecimal,
    required this.onBackspace,
    this.enabled = true,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onDecimal;
  final VoidCallback onBackspace;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['.', '0', '<'],
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                for (var i = 0; i < row.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _KeypadButton(
                      symbol: row[i],
                      enabled: enabled,
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        final key = row[i];
                        if (key == '.') {
                          onDecimal();
                        } else if (key == '<') {
                          onBackspace();
                        } else {
                          onDigit(key);
                        }
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _KeypadButton extends StatelessWidget {
  const _KeypadButton({
    required this.symbol,
    required this.enabled,
    required this.onPressed,
  });

  final String symbol;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    final isBackspace = symbol == '<';
    final semanticLabel = isBackspace
        ? 'Delete digit'
        : symbol == '.'
        ? 'Decimal point'
        : 'Digit $symbol';

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: Material(
        key: ValueKey('keypad_$symbol'),
        color: colors.surfaceMuted.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(GisavaRadii.md),
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(GisavaRadii.md),
          child: SizedBox(
            height: 48,
            child: Center(
              child: isBackspace
                  ? Icon(
                      Icons.backspace_outlined,
                      size: 20,
                      color: enabled ? colors.ink : colors.inkMuted,
                    )
                  : Text(
                      symbol,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: enabled ? colors.ink : colors.inkMuted,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Applies keypad input to a decimal text buffer while enforcing [maxDecimals].
String appendAmountKey(String current, String key, {required int maxDecimals}) {
  if (key == '.') {
    if (maxDecimals <= 0 || current.contains('.')) {
      return current;
    }
    return current.isEmpty ? '0.' : '$current.';
  }

  if (current == '0') {
    return key == '0' ? '0' : key;
  }

  final dotIndex = current.indexOf('.');
  if (dotIndex != -1) {
    final decimalsSoFar = current.length - dotIndex - 1;
    if (decimalsSoFar >= maxDecimals) {
      return current;
    }
  }

  if (current.length >= 18) {
    return current;
  }

  return '$current$key';
}

String removeLastAmountKey(String current) {
  if (current.isEmpty) return '';
  return current.substring(0, current.length - 1);
}
