/// Pure BigInt conversion and human-readable formatting for ERC-20 and native
/// token amounts. Never uses floating-point arithmetic so base-unit math
/// remains exact across 6-decimal stablecoins and 18-decimal ETH.
abstract final class TokenAmount {
  static final RegExp _decimalPattern = RegExp(r'^\d+(\.\d+)?$');

  /// Parses a human-readable decimal [input] (e.g. "12.50") into token base
  /// units using [decimals]. Returns null if [input] is empty, malformed,
  /// negative, or exceeds [decimals] fractional digits.
  static BigInt? tryParse(String input, {required int decimals}) {
    final trimmed = input.trim();
    if (trimmed.isEmpty || decimals < 0) return null;
    if (!_decimalPattern.hasMatch(trimmed)) return null;

    final parts = trimmed.split('.');
    final wholePart = parts[0];
    final fracPart = parts.length > 1 ? parts[1] : '';

    if (fracPart.length > decimals) {
      return null;
    }

    final paddedFrac = fracPart.padRight(decimals, '0');
    final combined = '$wholePart$paddedFrac'.replaceFirst(RegExp(r'^0+'), '');
    if (combined.isEmpty) {
      return BigInt.zero;
    }

    return BigInt.tryParse(combined);
  }

  /// Formats [baseUnits] with [decimals] into a decimal string, capping visible
  /// fractional digits at [maxDisplayDecimals] and optionally trimming trailing
  /// zeros.
  static String format(
    BigInt baseUnits, {
    required int decimals,
    int maxDisplayDecimals = 6,
    int minDisplayDecimals = 0,
    bool trimTrailingZeros = true,
    bool includeGrouping = true,
  }) {
    if (decimals <= 0) {
      final whole = includeGrouping
          ? _groupDigits(baseUnits.abs().toString())
          : baseUnits.abs().toString();
      return baseUnits.isNegative ? '-$whole' : whole;
    }

    final negative = baseUnits.isNegative;
    final absValue = baseUnits.abs();
    final divisor = BigInt.from(10).pow(decimals);
    final whole = absValue ~/ divisor;
    final remainder = absValue % divisor;

    final fullFrac = remainder.toString().padLeft(decimals, '0');
    final effectiveMax = maxDisplayDecimals.clamp(0, decimals);
    var frac = fullFrac.substring(0, effectiveMax);

    if (trimTrailingZeros) {
      frac = frac.replaceFirst(RegExp(r'0+$'), '');
      if (frac.length < minDisplayDecimals) {
        frac = frac.padRight(minDisplayDecimals, '0');
      }
    }

    final wholeStr = includeGrouping
        ? _groupDigits(whole.toString())
        : whole.toString();
    final sign = negative ? '-' : '';

    if (frac.isEmpty) {
      return '$sign$wholeStr';
    }
    return '$sign$wholeStr.$frac';
  }

  /// Formats [baseUnits] for compact editable input fields without thousands
  /// separators so the result can be parsed back cleanly.
  static String formatForInput(BigInt baseUnits, {required int decimals}) {
    return format(
      baseUnits,
      decimals: decimals,
      maxDisplayDecimals: decimals,
      trimTrailingZeros: true,
      includeGrouping: false,
    );
  }

  /// Shortens a hex address or transaction hash for readable UI display.
  static String shortenHex(String hex, {int prefix = 6, int suffix = 4}) {
    final trimmed = hex.trim();
    if (trimmed.length <= prefix + suffix + 3) {
      return trimmed;
    }
    return '${trimmed.substring(0, prefix)}...${trimmed.substring(trimmed.length - suffix)}';
  }

  static String _groupDigits(String digits) {
    if (digits.length <= 3) return digits;
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}
