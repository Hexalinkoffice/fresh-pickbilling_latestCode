import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Model/CustomerModel.dart';
import '../Provider/CustomerProvider.dart';
import 'Bill/BillHistoryPage.dart';
import 'Login/LoginPage.dart';
import 'Orders/OrderListPage.dart';
import 'Customer/CustomerManagementPage.dart';
import 'Customer/CustomerDetailPage.dart';
import 'Payment/PaymentCreditsPage.dart';
import 'Poducts/ProductListPage.dart';
import 'Poducts/ProductManagementPage.dart';
import 'Purchase/PurchasePage.dart';
import 'Reports/ReportsPage.dart';

// ─── Nav item descriptor ──────────────────────────────────────────────────────

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem(this.icon, this.label);
}

// ─── Shell ────────────────────────────────────────────────────────────────────

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  static const _navItems = [
    _NavItem(Icons.people_alt_outlined,          'Customers'),
    _NavItem(Icons.shopping_bag_outlined,         'Products'),
    _NavItem(Icons.receipt_long_outlined,         'Bill History'),
    _NavItem(Icons.payment_outlined,              'Payments'),
    _NavItem(Icons.list_alt_outlined,             'Orders'),
    _NavItem(Icons.shopping_cart_outlined,        'Purchase'),
    _NavItem(Icons.bar_chart_rounded,             'Reports'),
    _NavItem(Icons.manage_accounts_outlined,      'Customer Mgmt'),
    _NavItem(Icons.admin_panel_settings_outlined, 'Users & Roles'),
  ];

  Widget _pageForIndex(int index) {
    switch (index) {
      case 0: return const _CustomersContent();
      case 1: return const ProductManagementPage();
      case 2: return const BillHistoryPage();
      case 3: return const PaymentCreditsPage();
      case 4: return const OrderListPage();
      case 5: return const PurchasePage();
      case 6: return const ReportsPage();
      case 7: return const CustomerManagementPage();
      default:
        return const Center(
          child: Text('Coming soon', style: TextStyle(color: Colors.grey)),
        );
    }
  }

  void _onSelect(int i) {
    setState(() => _selectedIndex = i);
  }

  void _logout() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => LoginPage()),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CustomerProvider>().fetchCustomers();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Row(
        children: [
          _Sidebar(
            selectedIndex: _selectedIndex,
            navItems: _navItems,
            onSelect: _onSelect,
            onLogout: _logout,
          ),
          const VerticalDivider(width: 1, thickness: 1, color: Color(0xFFE2E8F0)),
          Expanded(
            child: Navigator(
              key: ValueKey(_selectedIndex),
              onGenerateRoute: (_) => MaterialPageRoute(
                builder: (_) => _pageForIndex(_selectedIndex),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Sidebar ──────────────────────────────────────────────────────────────────

class _Sidebar extends StatelessWidget {
  final int selectedIndex;
  final List<_NavItem> navItems;
  final ValueChanged<int> onSelect;
  final VoidCallback onLogout;

  const _Sidebar({
    required this.selectedIndex,
    required this.navItems,
    required this.onSelect,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    const bg        = Color(0xFF0F172A);
    const selBg     = Color(0xFF1D4ED8);
    const textClr   = Color(0xFF94A3B8);
    const selText   = Colors.white;
    const divClr    = Color(0xFF1E293B);

    return Container(
      width: 224,
      color: bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Logo ──
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: 34, height: 34, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.storefront, color: Colors.white, size: 32,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Fresh & Picks',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2)),
                      Text('Billing System',
                          style: TextStyle(color: textClr, fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: divClr, height: 1),
          const SizedBox(height: 8),

          // ── Nav items ──
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: navItems.length,
              itemBuilder: (_, i) {
                final item = navItems[i];
                final sel  = selectedIndex == i;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Material(
                    color: sel ? selBg : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => onSelect(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        child: Row(
                          children: [
                            Icon(item.icon,
                                color: sel ? selText : textClr, size: 18),
                            const SizedBox(width: 12),
                            Text(item.label,
                                style: TextStyle(
                                    color: sel ? selText : textClr,
                                    fontSize: 13,
                                    fontWeight: sel
                                        ? FontWeight.w600
                                        : FontWeight.normal)),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const Divider(color: divClr, height: 1),

          // ── Logout ──
          Padding(
            padding: const EdgeInsets.all(8),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onLogout,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      Icon(Icons.logout, color: Color(0xFFF87171), size: 18),
                      SizedBox(width: 12),
                      Text('Logout',
                          style: TextStyle(
                              color: Color(0xFFF87171),
                              fontSize: 13,
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Customers content ────────────────────────────────────────────────────────

class _CustomersContent extends StatefulWidget {
  const _CustomersContent();

  @override
  State<_CustomersContent> createState() => _CustomersContentState();
}

class _CustomersContentState extends State<_CustomersContent> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final provider  = context.watch<CustomerProvider>();
    final customers = provider.customers.where((c) {
      final q = _query.toLowerCase();
      return q.isEmpty ||
          c.name.toLowerCase().contains(q) ||
          c.phone.contains(q) ||
          c.email.toLowerCase().contains(q);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Top bar ──
        _PageHeader(
          title: 'Customers',
          subtitle: '${provider.customers.length} total',
          trailing: SizedBox(
            width: 280,
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search name, phone or email…',
                hintStyle: const TextStyle(fontSize: 13),
                prefixIcon: const Icon(Icons.search, size: 18),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ),
        ),

        // ── Body ──
        Expanded(
          child: provider.loading
              ? const Center(child: CircularProgressIndicator())
              : customers.isEmpty
                  ? const Center(
                      child: Text('No customers found',
                          style: TextStyle(color: Colors.grey)))
                  : _CustomerGrid(customers: customers),
        ),
      ],
    );
  }
}

class _CustomerGrid extends StatelessWidget {
  final List<CustomerModel> customers;
  const _CustomerGrid({required this.customers});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final cols = (constraints.maxWidth / 280).floor().clamp(1, 5);
      return GridView.builder(
        padding: const EdgeInsets.all(20),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 2.2,
        ),
        itemCount: customers.length,
        itemBuilder: (_, i) => _CustomerCard(customer: customers[i]),
      );
    });
  }
}

class _CustomerCard extends StatelessWidget {
  final CustomerModel customer;
  const _CustomerCard({required this.customer});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductListPage(user: customer.toUserModel()),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: const Color(0xFFEFF6FF),
                child: Text(
                  customer.name.isNotEmpty
                      ? customer.name[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                      color: Color(0xFF1D4ED8),
                      fontWeight: FontWeight.bold,
                      fontSize: 16),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(customer.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14)),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.phone_outlined,
                            size: 12, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(customer.phone,
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey)),
                      ],
                    ),
                    Row(
                      children: [
                        const Icon(Icons.email_outlined,
                            size: 12, color: Colors.grey),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(customer.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.grey)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right,
                  color: Color(0xFFCBD5E1), size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Shared page header ───────────────────────────────────────────────────────

class _PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const _PageHeader({required this.title, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A))),
              if (subtitle != null)
                Text(subtitle!,
                    style: const TextStyle(
                        fontSize: 12, color: Colors.grey)),
            ],
          ),
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
