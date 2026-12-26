/// Status of a medicine barcode/QR scan attempt.
enum ScanStatus {
  success,
  cancelled,
  permissionDenied,
  unavailable,
  error,
}

/// Strictly parsed result from a medicine barcode or QR label scan.
/// Fields not explicitly encoded in the scan payload remain `null`.
class ScanResult {
  const ScanResult({
    required this.status,
    this.rawValue,
    this.format,
    this.barcode,
    this.name,
    this.strength,
    this.batchNumber,
    this.expiryDate,
    this.errorMessage,
  });

  final ScanStatus status;
  final String? rawValue;
  final String? format;
  final String? barcode;
  final String? name;
  final String? strength;
  final String? batchNumber;
  final DateTime? expiryDate;
  final String? errorMessage;

  bool get isSuccess => status == ScanStatus.success;

  /// Number of structured fields actually extracted (excluding raw value/format).
  int get extractedFieldCount {
    int count = 0;
    if (barcode != null && barcode!.isNotEmpty) count++;
    if (name != null && name!.isNotEmpty) count++;
    if (strength != null && strength!.isNotEmpty) count++;
    if (batchNumber != null && batchNumber!.isNotEmpty) count++;
    if (expiryDate != null) count++;
    return count;
  }
}

/// Pure-Dart parser for medicine barcodes, GS1 strings, and structured QR labels.
/// Never invents or guesses fields that are absent from the scanned payload.
abstract final class MedicineCodeParser {
  /// Parses [raw] into a [ScanResult], keeping unknown fields `null`.
  static ScanResult parse(String raw, {String? format}) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const ScanResult(
        status: ScanStatus.error,
        errorMessage: 'The scanned code was empty. Please try again or enter details manually.',
      );
    }

    // 1. Structured JSON QR payload (only reads explicitly provided keys)
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      final ScanResult? jsonResult = _tryParseJsonLike(trimmed, format: format);
      if (jsonResult != null) return jsonResult;
    }

    // 2. GS1 parenthesized format, e.g. (01)08901234567890(17)270630(10)B123
    if (trimmed.contains('(01)') ||
        trimmed.contains('(17)') ||
        trimmed.contains('(10)')) {
      final ScanResult gs1 = _parseGs1Parenthesized(trimmed, format: format);
      if (gs1.extractedFieldCount > 0) return gs1;
    }

    // 3. Plain numeric barcode (EAN-8, UPC-A, EAN-13, GTIN-14)
    final RegExp numericBarcode = RegExp(r'^\d{8,14}$');
    if (numericBarcode.hasMatch(trimmed)) {
      return ScanResult(
        status: ScanStatus.success,
        rawValue: trimmed,
        format: format ?? _guessNumericFormat(trimmed.length),
        barcode: trimmed,
      );
    }

    // 4. Unstructured code: preserve strictly as raw barcode/identifier only
    return ScanResult(
      status: ScanStatus.success,
      rawValue: trimmed,
      format: format ?? 'Barcode / QR',
      barcode: trimmed,
    );
  }

  static String _guessNumericFormat(int length) {
    switch (length) {
      case 8:
        return 'EAN-8';
      case 12:
        return 'UPC-A';
      case 13:
        return 'EAN-13';
      case 14:
        return 'GTIN-14';
      default:
        return 'Numeric Barcode';
    }
  }

  static ScanResult _parseGs1Parenthesized(String input, {String? format}) {
    String? gtin;
    String? batch;
    DateTime? expiry;

    final RegExp aiRegex = RegExp(r'\((\d{2})\)([^\(]+)');
    for (final RegExpMatch match in aiRegex.allMatches(input)) {
      final String ai = match.group(1)!;
      final String value = match.group(2)!.trim();
      if (value.isEmpty) continue;

      switch (ai) {
        case '01':
          gtin = value;
          break;
        case '10':
          batch = value;
          break;
        case '17':
          expiry = _parseGs1Date(value);
          break;
      }
    }

    return ScanResult(
      status: ScanStatus.success,
      rawValue: input,
      format: format ?? 'GS1 DataMatrix / QR',
      barcode: gtin,
      batchNumber: batch,
      expiryDate: expiry,
    );
  }

  static DateTime? _parseGs1Date(String yymmdd) {
    if (!RegExp(r'^\d{6}$').hasMatch(yymmdd)) return null;
    final int yy = int.parse(yymmdd.substring(0, 2));
    final int mm = int.parse(yymmdd.substring(2, 4));
    final int dd = int.parse(yymmdd.substring(4, 6));
    if (mm < 1 || mm > 12) return null;
    final int year = 2000 + yy;
    // In GS1 AI 17, day '00' means last day of the month.
    final int day = dd == 0 ? DateTime(year, mm + 1, 0).day : dd;
    if (day < 1 || day > DateTime(year, mm + 1, 0).day) return null;
    return DateTime(year, mm, day);
  }

  static ScanResult? _tryParseJsonLike(String input, {String? format}) {
    String? extractString(List<String> keys) {
      for (final String key in keys) {
        final RegExp re = RegExp('"$key"\\s*:\\s*"([^"]*)"', caseSensitive: false);
        final RegExpMatch? match = re.firstMatch(input);
        if (match != null) {
          final String value = match.group(1)!.trim();
          if (value.isNotEmpty) return value;
        }
      }
      return null;
    }

    final String? barcode = extractString(<String>['barcode', 'gtin', 'code']);
    final String? name = extractString(<String>['name', 'medicine', 'product']);
    final String? strength = extractString(<String>['strength', 'dose']);
    final String? batch = extractString(<String>['batch', 'batchNumber', 'lot']);
    final String? rawExpiry =
        extractString(<String>['expiry', 'expiryDate', 'exp']);

    DateTime? expiry;
    if (rawExpiry != null) {
      final DateTime? parsed = DateTime.tryParse(rawExpiry);
      if (parsed != null) {
        expiry = DateTime(parsed.year, parsed.month, parsed.day);
      }
    }

    final ScanResult candidate = ScanResult(
      status: ScanStatus.success,
      rawValue: input,
      format: format ?? 'QR JSON',
      barcode: barcode,
      name: name,
      strength: strength,
      batchNumber: batch,
      expiryDate: expiry,
    );
    return candidate.extractedFieldCount > 0 ? candidate : null;
  }
}
