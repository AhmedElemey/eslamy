import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../quran/presentation/controllers/quran_providers.dart';
import '../../models/zakat_calculation.dart';
import '../../service/zakat_preferences_service.dart';

enum _Field {
  goldPrice21,
  silverPrice,
  cash,
  tradeGoods,
  receivables,
  gold24,
  gold21,
  gold18,
  silver,
  debts,
}

class ZakatPage extends ConsumerStatefulWidget {
  const ZakatPage({super.key});

  @override
  ConsumerState<ZakatPage> createState() => _ZakatPageState();
}

class _ZakatPageState extends ConsumerState<ZakatPage> {
  static const _basisKey = 'basis';

  final _service = ZakatPreferencesService();
  final _controllers = {
    for (final field in _Field.values) field: TextEditingController(),
  };
  NisabBasis _basis = NisabBasis.gold21;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final saved = await _service.load();
    if (!mounted) return;
    setState(() {
      for (final field in _Field.values) {
        _controllers[field]!.text = saved[field.name] ?? '';
      }
      _basis = NisabBasis.values.asNameMap()[saved[_basisKey]] ?? _basis;
    });
  }

  void _changed() {
    setState(() {});
    _service.save({
      for (final field in _Field.values) field.name: _controllers[field]!.text,
      _basisKey: _basis.name,
    });
  }

  void _clear() {
    for (final controller in _controllers.values) {
      controller.clear();
    }
    _changed();
  }

  double _value(_Field field) => parseAmount(_controllers[field]!.text);

  ZakatInput get _input => ZakatInput(
    basis: _basis,
    goldPrice21: _value(_Field.goldPrice21),
    silverPrice: _value(_Field.silverPrice),
    cash: _value(_Field.cash),
    tradeGoods: _value(_Field.tradeGoods),
    receivables: _value(_Field.receivables),
    gold24: _value(_Field.gold24),
    gold21: _value(_Field.gold21),
    gold18: _value(_Field.gold18),
    silver: _value(_Field.silver),
    debts: _value(_Field.debts),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Reserve room below the list for the global mini player.
    final miniPlayerActive =
        ref.watch(currentMediaItemProvider).valueOrNull != null;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(l10n.zakatTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: l10n.zakatClear,
            onPressed: _clear,
          ),
        ],
      ),
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: _ResultCard(input: _input),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    4,
                    16,
                    miniPlayerActive ? 190 : 24,
                  ),
                  children: [
                    _note(l10n.zakatIntro),
                    const SizedBox(height: 12),
                    _section(l10n.zakatSectionPrices, [
                      _field(_Field.goldPrice21, l10n.zakatGoldPrice21),
                      _field(_Field.silverPrice, l10n.zakatSilverPrice),
                    ]),
                    _section(l10n.zakatSectionMoney, [
                      _field(_Field.cash, l10n.zakatCash),
                      _field(_Field.tradeGoods, l10n.zakatTradeGoods),
                      _field(_Field.receivables, l10n.zakatReceivables),
                    ]),
                    _section(l10n.zakatSectionMetals, [
                      _field(_Field.gold24, l10n.zakatGold24),
                      _field(_Field.gold21, l10n.zakatGold21),
                      _field(_Field.gold18, l10n.zakatGold18),
                      _field(_Field.silver, l10n.zakatSilverGrams),
                      _note(l10n.zakatJewelleryNote),
                    ]),
                    _section(l10n.zakatSectionDebts, [
                      _field(_Field.debts, l10n.zakatDebts),
                    ]),
                    _section(l10n.zakatSectionNisab, [
                      for (final basis in NisabBasis.values)
                        _basisTile(basis, l10n),
                    ]),
                    _note(l10n.zakatDisclaimer),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _note(String text) => Text(
    text,
    style: TextStyle(
      fontSize: 13,
      height: 1.5,
      color: AppColors.mutedText(context),
    ),
  );

  Widget _section(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
  );

  Widget _field(_Field field, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      key: ValueKey(field.name),
      controller: _controllers[field],
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩۰-۹.,٫٬،]')),
      ],
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      onChanged: (_) => _changed(),
    ),
  );

  Widget _basisTile(NisabBasis basis, AppLocalizations l10n) {
    final selected = basis == _basis;
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        selected: selected,
        leading: Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_off,
          color:
              selected
                  ? AppColors.primaryOnBg(context)
                  : AppColors.mutedText(context),
        ),
        title: Text(switch (basis) {
          NisabBasis.gold21 => l10n.zakatNisabGold21,
          NisabBasis.gold24 => l10n.zakatNisabGold24,
          NisabBasis.silver => l10n.zakatNisabSilver,
        }),
        onTap: () {
          _basis = basis;
          _changed();
        },
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.input});

  final ZakatInput input;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final result = calculateZakat(input);
    final money = NumberFormat('#,##0.##', 'en');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDeepest, AppColors.primaryDeep],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.5),
        child:
            result == null
                ? Text(switch (missingZakatPrice(input)!) {
                  ZakatMissingPrice.gold => l10n.zakatNeedGoldPrice,
                  ZakatMissingPrice.silver => l10n.zakatNeedSilverPrice,
                })
                : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.zakatDueLabel),
                    Text(
                      money.format(result.due),
                      key: const ValueKey('zakatDue'),
                      style: const TextStyle(
                        fontSize: 30,
                        height: 1.3,
                        fontWeight: FontWeight.w800,
                        color: AppColors.gold,
                      ),
                    ),
                    Text(
                      result.reachesNisab
                          ? l10n.zakatRateNote
                          : l10n.zakatBelowNisab,
                    ),
                    const SizedBox(height: 8),
                    _row(l10n.zakatNetWealth, money.format(result.netWealth)),
                    _row(l10n.zakatNisabValue, money.format(result.nisab)),
                  ],
                ),
      ),
    );
  }

  Widget _row(String label, String value) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Expanded(child: Text(label)),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
    ],
  );
}
