/// What the minimum amount (nisab) is measured against.
enum NisabBasis {
  /// 85 g of 21 karat gold, the standard Dar al-Ifta in Egypt uses.
  gold21,

  /// 85 g of pure gold.
  gold24,

  /// 595 g of silver.
  silver,
}

/// Everything the person enters. Amounts are in one currency of their choice,
/// weights in grams, prices per gram.
class ZakatInput {
  const ZakatInput({
    this.basis = NisabBasis.gold21,
    this.goldPrice21 = 0,
    this.silverPrice = 0,
    this.cash = 0,
    this.tradeGoods = 0,
    this.receivables = 0,
    this.gold24 = 0,
    this.gold21 = 0,
    this.gold18 = 0,
    this.silver = 0,
    this.debts = 0,
  });

  final NisabBasis basis;
  final double goldPrice21;
  final double silverPrice;
  final double cash;
  final double tradeGoods;
  final double receivables;
  final double gold24;
  final double gold21;
  final double gold18;
  final double silver;
  final double debts;
}

enum ZakatMissingPrice { gold, silver }

class ZakatResult {
  const ZakatResult({
    required this.netWealth,
    required this.nisab,
    required this.due,
  });

  final double netWealth;
  final double nisab;

  /// Zero when [netWealth] is below [nisab].
  final double due;

  bool get reachesNisab => netWealth >= nisab;
}

const _goldNisabGrams = 85;
const _silverNisabGrams = 595;

/// A quarter of a tenth, for a lunar year.
const _zakatRate = 0.025;

/// The price still needed before [calculateZakat] can answer, or null.
ZakatMissingPrice? missingZakatPrice(ZakatInput input) {
  final needsGold =
      input.basis != NisabBasis.silver ||
      input.gold24 + input.gold21 + input.gold18 > 0;
  if (needsGold && input.goldPrice21 <= 0) return ZakatMissingPrice.gold;
  final needsSilver = input.basis == NisabBasis.silver || input.silver > 0;
  if (needsSilver && input.silverPrice <= 0) return ZakatMissingPrice.silver;
  return null;
}

/// Null while a price is missing (see [missingZakatPrice]).
ZakatResult? calculateZakat(ZakatInput input) {
  if (missingZakatPrice(input) != null) return null;

  final pureGoldPrice = input.goldPrice21 * 24 / 21;
  final gold =
      input.gold24 * pureGoldPrice +
      input.gold21 * input.goldPrice21 +
      input.gold18 * pureGoldPrice * 18 / 24;
  final assets =
      input.cash +
      input.tradeGoods +
      input.receivables +
      gold +
      input.silver * input.silverPrice;
  final net = assets > input.debts ? assets - input.debts : 0.0;
  final nisab = switch (input.basis) {
    NisabBasis.gold21 => _goldNisabGrams * input.goldPrice21,
    NisabBasis.gold24 => _goldNisabGrams * pureGoldPrice,
    NisabBasis.silver => _silverNisabGrams * input.silverPrice,
  };
  return ZakatResult(
    netWealth: net,
    nisab: nisab,
    due: net >= nisab ? net * _zakatRate : 0,
  );
}

/// Reads an amount typed with Western or Arabic digits and separators, such
/// as "1,250.5" or "١٬٢٥٠٫٥". Anything unreadable counts as zero.
double parseAmount(String text) {
  final normalized = text
      .replaceAllMapped(
        RegExp('[٠-٩]'),
        (m) => '${m[0]!.codeUnitAt(0) - 0x0660}',
      )
      .replaceAllMapped(
        RegExp('[۰-۹]'),
        (m) => '${m[0]!.codeUnitAt(0) - 0x06F0}',
      )
      .replaceAll('٫', '.')
      .replaceAll(RegExp(r'[,٬،\s]'), '');
  final value = double.tryParse(normalized) ?? 0;
  return value.isFinite && value > 0 ? value : 0;
}
