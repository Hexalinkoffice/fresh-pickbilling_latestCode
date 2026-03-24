import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../Provider/ReportsProvider.dart';

// ─── Helpers ──────────────────────────────────────────────────────────────────

const _months = [
  '',
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];

String _fmtMonth(String key) {
  final p = key.split('-');
  if (p.length != 2) return key;
  final m = int.tryParse(p[1]) ?? 0;
  return '${_months[m]} ${p[0]}';
}

String _fmtDay(String dateStr) {
  final d = DateTime.tryParse(dateStr);
  if (d == null) return dateStr;
  return '${d.day} ${_months[d.month]}';
}

String _fmtAmt(double v) =>
    v >= 1000 ? '₹${(v / 1000).toStringAsFixed(1)}k' : '₹${v.toStringAsFixed(0)}';

// ─── Main Page ────────────────────────────────────────────────────────────────

class ReportsPage extends StatefulWidget {
  const ReportsPage({Key? key}) : super(key: key);

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 5, vsync: this);
    _tab.addListener(() {
      if (!_tab.indexIsChanging && _tab.index >= 4) {
        Provider.of<ReportsProvider>(context, listen: false)
            .fetchItemDetails();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ReportsProvider>(context, listen: false).fetchReports();
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ReportsProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: DropdownButton<ReportRange>(
              value: provider.range,
              underline: const SizedBox(),
              icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
              dropdownColor: Colors.blue.shade700,
              items: ReportRange.values
                  .map((r) => DropdownMenuItem(
                        value: r,
                        child: Text(r.label,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 13)),
                      ))
                  .toList(),
              onChanged: (r) {
                if (r != null) provider.setRange(r);
              },
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: 'Overview'),
            Tab(icon: Icon(Icons.today), text: 'Daily'),
            Tab(icon: Icon(Icons.calendar_month), text: 'Monthly'),
            Tab(icon: Icon(Icons.account_balance), text: 'Profit & Tax'),
            Tab(icon: Icon(Icons.inventory_2), text: 'Items'),
          ],
        ),
      ),
      body: provider.loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tab,
              children: [
                _OverviewTab(p: provider),
                _DailyTab(p: provider),
                _MonthlyTab(p: provider),
                _ProfitTaxTab(p: provider),
                _ItemsTab(p: provider),
              ],
            ),
    );
  }
}

// ─── Tab 1: Overview ──────────────────────────────────────────────────────────

class _OverviewTab extends StatelessWidget {
  final ReportsProvider p;
  const _OverviewTab({required this.p});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Range label
          Center(
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Text(p.range.label,
                  style: TextStyle(
                      color: Colors.blue.shade700,
                      fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(height: 14),

          // KPI Grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.6,
            children: [
              _KpiCard(
                label: 'Total Revenue',
                value: _fmtAmt(p.totalRevenue),
                icon: Icons.currency_rupee,
                color: Colors.blue,
              ),
              _KpiCard(
                label: 'Total Bills',
                value: '${p.totalBills}',
                icon: Icons.receipt_long,
                color: Colors.teal,
                sub: '${p.paidBills} paid · ${p.pendingBills} pending',
              ),
              _KpiCard(
                label: 'Est. Profit',
                value: _fmtAmt(p.estimatedProfit),
                icon: Icons.trending_up,
                color: Colors.green,
                sub: '${p.profitMarginPct.toStringAsFixed(1)}% margin',
              ),
              _KpiCard(
                label: 'Tax Collected',
                value: _fmtAmt(p.totalTax),
                icon: Icons.account_balance,
                color: Colors.orange,
                sub: '${(p.taxRate * 100).toStringAsFixed(0)}% rate',
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Revenue Breakdown bar
          const _SectionTitle('Revenue Breakdown'),
          const SizedBox(height: 10),
          _RevenueBreakdown(p: p),
          const SizedBox(height: 20),

          // Recent Bills
          const _SectionTitle('Recent Bills'),
          const SizedBox(height: 8),
          if (p.filteredBills.isEmpty)
            const _EmptyNote('No bills in this period')
          else
            ...p.filteredBills.take(5).map((b) => _BillRow(
                  name: b.name,
                  date: b.billDate,
                  total: b.total,
                  paid: b.paid,
                )),
        ],
      ),
    );
  }
}

class _RevenueBreakdown extends StatelessWidget {
  final ReportsProvider p;
  const _RevenueBreakdown({required this.p});

  @override
  Widget build(BuildContext context) {
    if (p.totalRevenue == 0) return const _EmptyNote('No revenue data');
    final items = [
      _BreakItem(
          'Cost (Est.)', p.estimatedCost, p.totalRevenue, Colors.red.shade300),
      _BreakItem('Profit (Est.)', p.estimatedProfit, p.totalRevenue,
          Colors.green.shade400),
      _BreakItem('Tax', p.totalTax, p.totalRevenue, Colors.orange.shade400),
    ];
    return Column(
      children: items
          .map((i) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(i.label,
                            style: const TextStyle(fontSize: 13)),
                        Text(_fmtAmt(i.value),
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: i.color,
                                fontSize: 13)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: p.totalRevenue > 0
                            ? (i.value / p.totalRevenue).clamp(0.0, 1.0)
                            : 0,
                        minHeight: 8,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation(i.color),
                      ),
                    ),
                  ],
                ),
              ))
          .toList(),
    );
  }
}

class _BreakItem {
  final String label;
  final double value;
  final double total;
  final Color color;
  _BreakItem(this.label, this.value, this.total, this.color);
}

// ─── Tab 2: Daily Sales ───────────────────────────────────────────────────────

class _DailyTab extends StatelessWidget {
  final ReportsProvider p;
  const _DailyTab({required this.p});

  @override
  Widget build(BuildContext context) {
    final data = p.dailySales;
    if (data.isEmpty) {
      return const Center(child: _EmptyNote('No sales in this period'));
    }
    final maxVal = data.map((e) => e.value).reduce((a, b) => a > b ? a : b);

    return Column(
      children: [
        // Summary row
        _SummaryStrip(children: [
          _StripItem('Days', '${data.length}', Colors.blue),
          _StripItem('Total', _fmtAmt(p.totalRevenue), Colors.teal),
          _StripItem(
              'Avg/Day',
              _fmtAmt(data.isNotEmpty ? p.totalRevenue / data.length : 0),
              Colors.purple),
          _StripItem('Best Day',
              _fmtAmt(maxVal), Colors.green),
        ]),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: data.length,
            itemBuilder: (ctx, i) {
              final e = data[i];
              final pct = maxVal > 0 ? e.value / maxVal : 0.0;
              final billsOnDay = p.filteredBills
                  .where((b) => b.billDate == e.key)
                  .toList();
              return _BarRow(
                label: _fmtDay(e.key),
                value: e.value,
                pct: pct.toDouble(),
                color: Colors.blue.shade400,
                sub: '${billsOnDay.length} bill(s)'
                    '${billsOnDay.any((b) => !b.paid) ? ' · ${billsOnDay.where((b) => !b.paid).length} pending' : ''}',
              );
            },
          ),
        ),
      ],
    );
  }
}

// ─── Tab 3: Monthly Sales ─────────────────────────────────────────────────────

class _MonthlyTab extends StatelessWidget {
  final ReportsProvider p;
  const _MonthlyTab({required this.p});

  @override
  Widget build(BuildContext context) {
    final data = p.monthlySales;
    if (data.isEmpty) {
      return const Center(child: _EmptyNote('No monthly data available'));
    }
    final maxVal = data.map((e) => e.value).reduce((a, b) => a > b ? a : b);
    final grandTotal = data.fold(0.0, (s, e) => s + e.value);

    return Column(
      children: [
        _SummaryStrip(children: [
          _StripItem('Months', '${data.length}', Colors.teal),
          _StripItem('All-Time', _fmtAmt(grandTotal), Colors.blue),
          _StripItem('Best Month', _fmtAmt(maxVal), Colors.green),
          _StripItem('Avg/Month',
              _fmtAmt(data.isNotEmpty ? grandTotal / data.length : 0),
              Colors.purple),
        ]),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: data.length,
            itemBuilder: (ctx, i) {
              final e = data[i];
              final pct = maxVal > 0 ? e.value / maxVal : 0.0;
              // MoM change
              String? change;
              if (i + 1 < data.length) {
                final prev = data[i + 1].value;
                if (prev > 0) {
                  final pctChange = ((e.value - prev) / prev) * 100;
                  change = '${pctChange >= 0 ? '+' : ''}${pctChange.toStringAsFixed(1)}%';
                }
              }
              return _BarRow(
                label: _fmtMonth(e.key),
                value: e.value,
                pct: pct.toDouble(),
                color: Colors.teal.shade400,
                sub: change != null
                    ? 'vs prev month: $change'
                    : 'All-time: ${(e.value / grandTotal * 100).toStringAsFixed(1)}%',
                changePositive:
                    change != null && change.startsWith('+') ? true : null,
              );
            },
          ),
        ),
      ],
    );
  }
}

// ─── Tab 4: Profit & Tax ──────────────────────────────────────────────────────

class _ProfitTaxTab extends StatefulWidget {
  final ReportsProvider p;
  const _ProfitTaxTab({required this.p});

  @override
  State<_ProfitTaxTab> createState() => _ProfitTaxTabState();
}

class _ProfitTaxTabState extends State<_ProfitTaxTab> {
  @override
  Widget build(BuildContext context) {
    final p = widget.p;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Profit Summary ──
          const _SectionTitle('Profit Summary'),
          const SizedBox(height: 10),
          _FinancialCard(
            gradient: [Colors.green.shade700, Colors.green.shade400],
            children: [
              _FinRow('Gross Revenue', p.totalRevenue, Colors.white),
              _FinRow('Est. Cost (${(p.costRatio * 100).toStringAsFixed(0)}%)',
                  -p.estimatedCost, Colors.red.shade200),
              const Divider(color: Colors.white38, height: 16),
              _FinRow('Net Profit', p.estimatedProfit, Colors.white,
                  bold: true, large: true),
              _FinRow(
                  'Profit Margin',
                  p.profitMarginPct,
                  Colors.white70,
                  isPercent: true),
            ],
          ),
          const SizedBox(height: 8),
          // Cost ratio slider
          Row(
            children: [
              const Text('Cost Ratio:', style: TextStyle(fontSize: 13)),
              Expanded(
                child: Slider(
                  value: p.costRatio,
                  min: 0.3,
                  max: 0.95,
                  divisions: 13,
                  label: '${(p.costRatio * 100).toStringAsFixed(0)}%',
                  onChanged: (v) => p.setCostRatio(v),
                ),
              ),
              Text('${(p.costRatio * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),

          // ── Tax Summary ──
          const _SectionTitle('Tax Report'),
          const SizedBox(height: 10),
          _FinancialCard(
            gradient: [Colors.orange.shade700, Colors.orange.shade400],
            children: [
              _FinRow('Gross Amount', p.totalRevenue, Colors.white),
              _FinRow(
                  'Taxable Amount (excl. tax)', p.taxableAmount, Colors.white70),
              const Divider(color: Colors.white38, height: 16),
              _FinRow(
                  'GST @ ${(p.taxRate * 100).toStringAsFixed(0)}%',
                  p.totalTax,
                  Colors.white,
                  bold: true,
                  large: true),
            ],
          ),
          const SizedBox(height: 8),
          // Tax rate slider
          Row(
            children: [
              const Text('Tax Rate:', style: TextStyle(fontSize: 13)),
              Expanded(
                child: Slider(
                  value: p.taxRate,
                  min: 0.0,
                  max: 0.28,
                  divisions: 14,
                  label: '${(p.taxRate * 100).toStringAsFixed(0)}%',
                  activeColor: Colors.orange,
                  onChanged: (v) => p.setTaxRate(v),
                ),
              ),
              Text('${(p.taxRate * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),

          // ── Period Tax Breakdown ──
          const _SectionTitle('Monthly Tax Breakdown'),
          const SizedBox(height: 8),
          ...p.monthlySales.take(6).map((e) => _TaxBreakRow(
                month: _fmtMonth(e.key),
                revenue: e.value,
                tax: e.value * p.taxRate,
                taxRate: p.taxRate,
              )),
        ],
      ),
    );
  }
}

class _FinancialCard extends StatelessWidget {
  final List<Color> gradient;
  final List<Widget> children;

  const _FinancialCard({required this.gradient, required this.children});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: gradient),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children),
      );
}

class _FinRow extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  final bool bold;
  final bool large;
  final bool isPercent;

  const _FinRow(this.label, this.value, this.color,
      {this.bold = false, this.large = false, this.isPercent = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: large ? 15 : 13,
                    fontWeight:
                        bold ? FontWeight.bold : FontWeight.normal)),
            Text(
              isPercent
                  ? '${value.toStringAsFixed(1)}%'
                  : value < 0
                      ? '-₹${(-value).toStringAsFixed(2)}'
                      : '₹${value.toStringAsFixed(2)}',
              style: TextStyle(
                  color: color,
                  fontSize: large ? 18 : 13,
                  fontWeight:
                      bold ? FontWeight.bold : FontWeight.normal),
            ),
          ],
        ),
      );
}

class _TaxBreakRow extends StatelessWidget {
  final String month;
  final double revenue;
  final double tax;
  final double taxRate;

  const _TaxBreakRow(
      {required this.month,
      required this.revenue,
      required this.tax,
      required this.taxRate});

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Text(month,
                    style:
                        const TextStyle(fontWeight: FontWeight.w600)),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('₹${revenue.toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontSize: 13, color: Colors.grey)),
                  Text('Tax: ₹${tax.toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.orange)),
                ],
              ),
            ],
          ),
        ),
      );
}

// ─── Tab 5: Items ─────────────────────────────────────────────────────────────

class _ItemsTab extends StatelessWidget {
  final ReportsProvider p;
  const _ItemsTab({required this.p});

  @override
  Widget build(BuildContext context) {
    if (p.loadingItems) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Loading item details...'),
          ],
        ),
      );
    }

    if (!p.hasItemData) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inventory_2_outlined,
                size: 56, color: Colors.grey),
            const SizedBox(height: 12),
            const Text('Item-wise data requires loading bill details.',
                style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () =>
                  Provider.of<ReportsProvider>(context, listen: false)
                      .fetchItemDetails(),
              icon: const Icon(Icons.download),
              label: const Text('Load Item Details'),
            ),
          ],
        ),
      );
    }

    final items = p.itemSales;
    final cats = p.categorySales;
    final maxItemRev =
        items.isNotEmpty ? items.first.totalRevenue : 1.0;
    final maxCatRev = cats.isNotEmpty ? cats.first.value : 1.0;
    final itemTotal =
        items.fold(0.0, (s, i) => s + i.totalRevenue);

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(text: 'Item-wise Sales'),
              Tab(text: 'Category-wise'),
            ],
            labelColor: Colors.blue,
            unselectedLabelColor: Colors.grey,
          ),
          Expanded(
            child: TabBarView(
              children: [
                // ── Item-wise ──
                items.isEmpty
                    ? const Center(
                        child: _EmptyNote('No item data available'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: items.length + 1,
                        itemBuilder: (ctx, i) {
                          if (i == 0) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _SummaryStrip(children: [
                                _StripItem('Products',
                                    '${items.length}', Colors.blue),
                                _StripItem('Total Qty',
                                    '${items.fold(0, (s, it) => s + it.totalQty)}',
                                    Colors.teal),
                                _StripItem(
                                    'Revenue', _fmtAmt(itemTotal), Colors.green),
                              ]),
                            );
                          }
                          final it = items[i - 1];
                          final rank = i;
                          return _ItemRow(
                            rank: rank,
                            name: it.productName,
                            qty: it.totalQty,
                            revenue: it.totalRevenue,
                            pct: maxItemRev > 0
                                ? it.totalRevenue / maxItemRev
                                : 0,
                            totalRevenue: itemTotal,
                          );
                        },
                      ),

                // ── Category-wise ──
                cats.isEmpty
                    ? const Center(
                        child: _EmptyNote('No category data'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: cats.length,
                        itemBuilder: (ctx, i) {
                          final e = cats[i];
                          return _BarRow(
                            label: e.key,
                            value: e.value,
                            pct: maxCatRev > 0 ? e.value / maxCatRev : 0,
                            color: Colors.purple.shade300,
                            sub:
                                '${(e.value / (cats.fold(0.0, (s, c) => s + c.value)) * 100).toStringAsFixed(1)}% of total',
                          );
                        },
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  final int rank;
  final String name;
  final int qty;
  final double revenue;
  final double pct;
  final double totalRevenue;

  const _ItemRow({
    required this.rank,
    required this.name,
    required this.qty,
    required this.revenue,
    required this.pct,
    required this.totalRevenue,
  });

  @override
  Widget build(BuildContext context) {
    final shareOfTotal =
        totalRevenue > 0 ? revenue / totalRevenue * 100 : 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Rank badge
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: rank <= 3
                        ? [
                            Colors.amber,
                            Colors.grey.shade400,
                            Colors.brown.shade300
                          ][rank - 1]
                        : Colors.blue.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text('$rank',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: rank <= 3
                                ? Colors.white
                                : Colors.blue.shade700)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14)),
                ),
                Text(_fmtAmt(revenue),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Colors.green)),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: Colors.grey.shade200,
                valueColor:
                    AlwaysStoppedAnimation(Colors.green.shade400),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Qty sold: $qty',
                    style:
                        const TextStyle(color: Colors.grey, fontSize: 12)),
                Text(
                    '${shareOfTotal.toStringAsFixed(1)}% of revenue',
                    style: const TextStyle(
                        color: Colors.grey, fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Shared Widgets ───────────────────────────────────────────────────────────

class _BarRow extends StatelessWidget {
  final String label;
  final double value;
  final double pct;
  final Color color;
  final String? sub;
  final bool? changePositive;

  const _BarRow({
    required this.label,
    required this.value,
    required this.pct,
    required this.color,
    this.sub,
    this.changePositive,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(label,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                Text(_fmtAmt(value),
                    style: TextStyle(
                        color: color, fontWeight: FontWeight.bold)),
                if (changePositive != null) ...[
                  const SizedBox(width: 6),
                  Icon(
                    changePositive! ? Icons.arrow_upward : Icons.arrow_downward,
                    size: 14,
                    color: changePositive! ? Colors.green : Colors.red,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct.clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
            if (sub != null) ...[
              const SizedBox(height: 4),
              Text(sub!,
                  style: const TextStyle(
                      color: Colors.grey, fontSize: 11)),
            ],
          ],
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? sub;

  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 6),
              Flexible(
                child: Text(label,
                    style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          const Spacer(),
          Text(value,
              style: TextStyle(
                  color: color,
                  fontSize: 20,
                  fontWeight: FontWeight.bold)),
          if (sub != null)
            Text(sub!,
                style: TextStyle(
                    color: color.withOpacity(0.7), fontSize: 10)),
        ],
      ),
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  final List<Widget> children;
  const _SummaryStrip({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: children,
      ),
    );
  }
}

class _StripItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StripItem(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 15)),
        Text(label,
            style: const TextStyle(color: Colors.grey, fontSize: 10)),
      ],
    );
  }
}

class _BillRow extends StatelessWidget {
  final String name;
  final String date;
  final double total;
  final bool paid;

  const _BillRow(
      {required this.name,
      required this.date,
      required this.total,
      required this.paid});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        radius: 18,
        backgroundColor:
            paid ? Colors.green.shade100 : Colors.orange.shade100,
        child: Icon(
          paid ? Icons.check : Icons.pending,
          size: 16,
          color: paid ? Colors.green : Colors.orange,
        ),
      ),
      title: Text(name,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
      subtitle: Text(date,
          style: const TextStyle(fontSize: 11)),
      trailing: Text(_fmtAmt(total),
          style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold));
}

class _EmptyNote extends StatelessWidget {
  final String text;
  const _EmptyNote(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Text(text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey)),
      );
}
