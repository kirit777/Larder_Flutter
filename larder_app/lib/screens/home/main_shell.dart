import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/larder_widgets.dart';

typedef TabScreenBuilder = Widget Function(void Function(int index) switchTab);

class MainShell extends StatefulWidget {
  final List<TabScreenBuilder> tabBuilders;

  const MainShell({
    super.key,
    required this.tabBuilders,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late final List<Widget> _pages;
  late final AnimationController _tabAnim;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _pages = widget.tabBuilders.map((builder) => builder(_switchTab)).toList();
    _tabAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1.0,
    );
    _fadeAnim = Tween<double>(begin: 0.78, end: 1.0).animate(
      CurvedAnimation(parent: _tabAnim, curve: Curves.easeOutCubic),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.015),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _tabAnim, curve: Curves.easeOutCubic),
    );
  }

  void _switchTab(int index) {
    if (index == _currentIndex) return;
    if (index < 0 || index >= _pages.length) return;
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = index);
    _tabAnim.forward(from: 0.0);
  }

  @override
  void dispose() {
    _tabAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final isTablet = Responsive.isTablet(context);

    final navItems = [
      (
        icon: Icons.explore_outlined,
        activeIcon: Icons.explore_rounded,
        label: loc.t('tab_discover'),
      ),
      (
        icon: Icons.kitchen_outlined,
        activeIcon: Icons.kitchen_rounded,
        label: loc.t('tab_pantry'),
      ),
      (
        icon: Icons.calendar_today_outlined,
        activeIcon: Icons.calendar_month_rounded,
        label: loc.t('tab_planner'),
      ),
      (
        icon: Icons.bookmark_border_rounded,
        activeIcon: Icons.bookmark_rounded,
        label: loc.t('tab_saved'),
      ),
    ];

    final body = FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: IndexedStack(
          index: _currentIndex,
          children: _pages,
        ),
      ),
    );

    if (isTablet) {
      return Scaffold(
        backgroundColor: LarderColors.background,
        body: Row(
          children: [
            Container(
              width: Responsive.isLargeTablet(context) ? 116 : 98,
              decoration: const BoxDecoration(
                color: LarderColors.surface,
                border: BorderDirectional(
                  end: BorderSide(color: LarderColors.borderSubtle),
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    const SizedBox(height: 18),
                    const LarderLogoMark(size: 44, pulse: false),
                    const SizedBox(height: 24),
                    Expanded(
                      child: NavigationRail(
                        backgroundColor: Colors.transparent,
                        selectedIndex: _currentIndex,
                        onDestinationSelected: _switchTab,
                        labelType: NavigationRailLabelType.all,
                        indicatorColor: LarderColors.terracottaSoft,
                        selectedIconTheme: const IconThemeData(
                          color: LarderColors.terracotta,
                          size: 24,
                        ),
                        unselectedIconTheme: const IconThemeData(
                          color: LarderColors.textMuted,
                          size: 22,
                        ),
                        selectedLabelTextStyle: LarderTheme.sans(
                          size: 11.5,
                          weight: FontWeight.w700,
                          color: LarderColors.terracotta,
                        ),
                        unselectedLabelTextStyle: LarderTheme.sans(
                          size: 11.5,
                          weight: FontWeight.w500,
                          color: LarderColors.textMuted,
                        ),
                        destinations: navItems
                            .map(
                              (item) => NavigationRailDestination(
                                icon: Icon(item.icon),
                                selectedIcon: Icon(item.activeIcon),
                                label: FittedBox(fit: BoxFit.scaleDown, child: Text(item.label, maxLines: 1)),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: LarderCircleButton(
                        icon: Icons.add_rounded,
                        size: 44,
                        backgroundColor: LarderColors.terracotta,
                        iconColor: Colors.white,
                        onTap: () => Navigator.of(context).pushNamed('/new-recipe'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(child: body),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: LarderColors.background,
      body: body,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: LarderColors.surface,
          border: Border(
            top: BorderSide(color: LarderColors.borderSubtle, width: 1),
          ),
        ),
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 68),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Row(
                children: List.generate(navItems.length, (index) {
                  final item = navItems[index];
                  final selected = index == _currentIndex;
                  return Expanded(
                    child: InkWell(
                      onTap: () => _switchTab(index),
                      borderRadius: BorderRadius.circular(14),
                      splashColor: LarderColors.terracottaSoft,
                      highlightColor: Colors.transparent,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutBack,
                              padding: EdgeInsets.symmetric(
                                horizontal: selected ? 16 : 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? LarderColors.terracottaSoft
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: AnimatedScale(
                                scale: selected ? 1.12 : 1.0,
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOutBack,
                                child: Icon(
                                  selected ? item.activeIcon : item.icon,
                                  size: 22,
                                  color: selected
                                      ? LarderColors.terracotta
                                      : LarderColors.textMuted,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                item.label,
                                maxLines: 1,
                                style: LarderTheme.sans(
                                  size: 11,
                                  weight: selected ? FontWeight.w700 : FontWeight.w500,
                                  color: selected
                                      ? LarderColors.terracotta
                                      : LarderColors.textMuted,
                                  height: 1.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
