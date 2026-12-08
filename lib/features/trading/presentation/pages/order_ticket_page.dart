import 'package:flutter/material.dart';

import '../../../../core/constants/market_stocks.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/indian_number_formatter.dart';
import '../../../../core/value_objects/money.dart';
import '../../../../core/widgets/price_flash_badge.dart';
import '../../../../core/widgets/stock_avatar.dart';
import '../../../market/domain/entities/stock_quote.dart';
import '../../domain/entities/order_side.dart';
import '../../domain/repositories/portfolio_repository.dart';
import '../controllers/order_ticket_controller.dart';
import 'order_confirmation_page.dart';

/// Simulated market Buy/Sell order ticket displaying real-time LTP, projected
/// order value, and inline balance/holdings validation.
class OrderTicketPage extends StatefulWidget {
  const OrderTicketPage({
    super.key,
    required this.controller,
    this.onNavigateToHoldings,
  });

  final OrderTicketController controller;
  final VoidCallback? onNavigateToHoldings;

  @override
  State<OrderTicketPage> createState() => _OrderTicketPageState();
}

class _OrderTicketPageState extends State<OrderTicketPage> {
  late final TextEditingController _qtyController;

  OrderTicketController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _qtyController = TextEditingController(text: _c.rawQuantity);
  }

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  void _applyQuickQuantity(int qty) {
    final text = qty.toString();
    _qtyController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _c.setRawQuantity(text);
  }

  Future<void> _handleSubmit() async {
    final outcome = await _c.submit();
    if (!mounted) return;
    if (outcome.isSuccess && outcome.order != null) {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => OrderConfirmationPage(
            order: outcome.order!,
            updatedBalance: _c.walletBalance,
            onViewHoldings: widget.onNavigateToHoldings,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final metadata = MarketStocks.bySymbol(_c.symbol);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Order Ticket'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _c.symbol,
                    dropdownColor: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    items: MarketStocks.symbols
                        .map(
                          (sym) => DropdownMenuItem(
                            value: sym,
                            child: Text(
                              sym,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) _c.setSymbol(value);
                    },
                  ),
                ),
              ),
            ],
          ),
          body: ValueListenableBuilder<PortfolioSnapshot>(
            valueListenable: _c.portfolioListenable,
            builder: (context, snapshot, _) {
              return ValueListenableBuilder<StockQuote>(
                valueListenable: _c.quoteListenable,
                builder: (context, quote, _) {
                  final validation = _c.validateFor(
                    ltp: quote.ltp,
                    snapshot: snapshot,
                  );
                  final heldQty = snapshot.heldQuantityFor(_c.symbol);
                  final holding = snapshot.holdingFor(_c.symbol);
                  final isBuy = _c.side == OrderSide.buy;
                  final accentColor = isBuy ? AppColors.gain : AppColors.loss;
                  final showError = (_c.hasInteracted && !validation.isValid) ||
                      _c.submissionError != null;
                  final errorText =
                      _c.submissionError ?? validation.errorMessage;
                  final maxQty = isBuy ? _c.maxBuyQuantity(quote.ltp) : heldQty;

                  return Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            _StockHeaderCard(
                              symbol: _c.symbol,
                              companyName: metadata.companyName,
                              sector: metadata.sector,
                              quote: quote,
                            ),
                            const SizedBox(height: 14),
                            _SideSelector(
                              selected: _c.side,
                              onChanged: _c.setSide,
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _qtyController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                signed: false,
                                decimal: true,
                              ),
                              style: AppTheme.tabularNumber.copyWith(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                              decoration: InputDecoration(
                                labelText: 'Quantity (Shares)',
                                hintText: 'Enter whole shares',
                                errorText: showError ? errorText : null,
                                errorMaxLines: 2,
                                suffixText: 'NSE · Market',
                              ),
                              onChanged: _c.setRawQuantity,
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final preset in const [1, 5, 10, 25])
                                  ActionChip(
                                    label: Text('+$preset'),
                                    onPressed: () {
                                      final current =
                                          int.tryParse(_qtyController.text.trim()) ??
                                              0;
                                      _applyQuickQuantity(
                                        (current > 0 ? current : 0) + preset,
                                      );
                                    },
                                  ),
                                ActionChip(
                                  label: Text(
                                    isBuy
                                        ? 'Max (${IndianNumberFormatter.formatQuantity(maxQty)})'
                                        : 'All ($heldQty)',
                                  ),
                                  onPressed: maxQty > 0
                                      ? () => _applyQuickQuantity(maxQty)
                                      : null,
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            _OrderBreakdownCard(
                              side: _c.side,
                              ltp: quote.ltp,
                              projectedValue: validation.projectedValue,
                              walletBalance: snapshot.walletBalance,
                              heldQty: heldQty,
                              avgCost: holding?.averageCost,
                            ),
                          ],
                        ),
                      ),
                      SafeArea(
                        top: false,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          decoration: const BoxDecoration(
                            color: AppColors.surface,
                            border: Border(
                              top: BorderSide(color: AppColors.border),
                            ),
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: accentColor,
                                foregroundColor:
                                    isBuy ? Colors.black : Colors.white,
                                disabledBackgroundColor:
                                    AppColors.surfaceElevated,
                                disabledForegroundColor: AppColors.textMuted,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed:
                                  (!_c.isSubmitting && validation.isValid)
                                      ? _handleSubmit
                                      : null,
                              child: _c.isSubmitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      '${_c.side.label} ${_c.symbol}'
                                      '${validation.projectedValue != null ? ' · ${IndianNumberFormatter.formatMoney(validation.projectedValue!)}' : ''}',
                                      style: AppTheme.tabularNumber.copyWith(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}

class _StockHeaderCard extends StatelessWidget {
  const _StockHeaderCard({
    required this.symbol,
    required this.companyName,
    required this.sector,
    required this.quote,
  });

  final String symbol;
  final String companyName;
  final String sector;
  final StockQuote quote;

  @override
  Widget build(BuildContext context) {
    final deltaColor = AppColors.trendColor(quote.change.paise);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            StockAvatar(symbol: symbol, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    symbol,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$companyName · $sector',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                PriceFlashBadge(price: quote.ltp, fontSize: 17),
                const SizedBox(height: 2),
                Text(
                  '${IndianNumberFormatter.formatMoney(quote.change, showSign: true)} '
                  '(${IndianNumberFormatter.formatPercent(quote.changePercent)})',
                  style: AppTheme.tabularNumber.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: deltaColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SideSelector extends StatelessWidget {
  const _SideSelector({required this.selected, required this.onChanged});

  final OrderSide selected;
  final ValueChanged<OrderSide> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _SegmentButton(
            label: 'BUY',
            selected: selected == OrderSide.buy,
            activeColor: AppColors.gain,
            activeTextColor: Colors.black,
            onTap: () => onChanged(OrderSide.buy),
          ),
          const SizedBox(width: 4),
          _SegmentButton(
            label: 'SELL',
            selected: selected == OrderSide.sell,
            activeColor: AppColors.loss,
            activeTextColor: Colors.white,
            onTap: () => onChanged(OrderSide.sell),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.activeTextColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final Color activeTextColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: selected ? activeTextColor : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderBreakdownCard extends StatelessWidget {
  const _OrderBreakdownCard({
    required this.side,
    required this.ltp,
    required this.projectedValue,
    required this.walletBalance,
    required this.heldQty,
    required this.avgCost,
  });

  final OrderSide side;
  final Money ltp;
  final Money? projectedValue;
  final Money walletBalance;
  final int heldQty;
  final Money? avgCost;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            _MetricRow(
              label: 'Order Type',
              value: 'Market (Executes at live LTP)',
            ),
            const Divider(height: 20),
            _MetricRow(
              label: 'Live LTP',
              value: IndianNumberFormatter.formatMoney(ltp),
            ),
            const SizedBox(height: 10),
            _MetricRow(
              label: side == OrderSide.buy
                  ? 'Required Margin'
                  : 'Estimated Credit',
              value: projectedValue != null
                  ? IndianNumberFormatter.formatMoney(projectedValue!)
                  : '—',
              highlight: true,
            ),
            const Divider(height: 20),
            _MetricRow(
              label: 'Available Cash',
              value: IndianNumberFormatter.formatMoney(walletBalance),
            ),
            const SizedBox(height: 10),
            _MetricRow(
              label: 'Current Position',
              value: heldQty > 0 && avgCost != null
                  ? '$heldQty shares @ ${IndianNumberFormatter.formatMoney(avgCost!)}'
                  : '0 shares',
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: AppTheme.tabularNumber.copyWith(
            fontSize: highlight ? 15 : 13.5,
            fontWeight: highlight ? FontWeight.w700 : FontWeight.w600,
            color: highlight ? AppColors.textPrimary : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
