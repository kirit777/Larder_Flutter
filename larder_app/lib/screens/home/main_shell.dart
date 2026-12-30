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

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = widget.tabBuilders.map((builder) => builder(_switchTab)).toList();
  }

  void _switchTab(int index) {
    if (index == _currentIndex) return;
    if (index < 0 || index >= _pages.length) return;
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = index);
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

    final body = Stack(
      children: List.generate(_pages.length, (i) {
        final active = i == _currentIndex;
        return IgnorePointer(
          ignoring: !active,
          child: TickerMode(
            enabled: active,
            child: AnimatedOpacity(
              opacity: active ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: AnimatedSlide(
                offset: active ? Offset.zero : const Offset(0, 0.02),
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                child: _pages[i],
              ),
            ),
          ),
        );
      }),
    );

    if (isTablet) {
      return Scaffold(
        backgroundColor: LarderColors.background,
        body: Row(
          children: [
            Container(
              width: Responsive.isLargeTablet(context) ? 104 : 88,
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
                    const LarderLogoMark(size: 44),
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
                                label: Text(item.label),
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
          child: SizedBox(
            height: 66,
            child: Row(
              children: List.generate(navItems.length, (index) {
                final item = navItems[index];
                final selected = index == _currentIndex;
                return Expanded(
                  child: InkWell(
                    onTap: () => _switchTab(index),
                    splashColor: LarderColors.terracottaSoft,
                    highlightColor: Colors.transparent,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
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
                            duration: const Duration(milliseconds: 220),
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
                        const SizedBox(height: 3),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LarderTheme.sans(
                            size: 11,
                            weight: selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? LarderColors.terracotta
                                : LarderColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
