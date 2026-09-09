import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

const _kGreen = Color(0xFF006948);
const _kInactive = Color(0xFF6D7A72);

/// Shared bottom nav used across the 5 main tabs. Products/Invoices/
/// Reports don't have screens yet (BACKLOG M-030/M-080/M-110) — tapping
/// those shows a snackbar instead of navigating to a broken route.
/// TODO: migrate to a go_router StatefulShellRoute once all 5 tabs are
/// real screens, to avoid full-screen rebuilds on tab switch.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.currentIndex});

  final int currentIndex;

  static const _tabs = [
    (icon: Icons.dashboard_outlined, label: 'Dashboard', route: '/'),
    (icon: Icons.inventory_2_outlined, label: 'Products', route: '/products'),
    (icon: Icons.receipt_long_outlined, label: 'Invoices', route: '/invoices'),
    (icon: Icons.bar_chart_outlined, label: 'Reports', route: '/reports'),
    (icon: Icons.settings_outlined, label: 'Settings', route: '/settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, -2))],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              for (var i = 0; i < _tabs.length; i++)
                Expanded(
                  child: _NavItem(
                    icon: _tabs[i].icon,
                    label: _tabs[i].label,
                    selected: i == currentIndex,
                    onTap: () {
                      final route = _tabs[i].route;
                      if (route == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('${_tabs[i].label} — coming soon')),
                        );
                      } else if (route != GoRouterState.of(context).matchedLocation) {
                        context.go(route);
                      }
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? _kGreen : _kInactive;
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFE1F5EC) : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 10, color: color, fontWeight: selected ? FontWeight.w600 : FontWeight.normal)),
        ],
      ),
    );
  }
}
