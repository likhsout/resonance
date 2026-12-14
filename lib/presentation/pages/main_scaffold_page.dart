import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_shapes.dart';
import '../blocs/library_bloc.dart';
import '../blocs/library_event.dart';
import '../widgets/expressive/floating_nav_dock.dart';
import '../widgets/player_panel.dart';
import 'home_page.dart';
import 'library_page.dart';
import 'search_page.dart';
import 'settings_page.dart';

/// Top-level Material 3 Expressive Main Scaffold with [FloatingNavDock]
/// and continuous floating [PlayerPanel].
class MainScaffoldPage extends StatefulWidget {
  const MainScaffoldPage({super.key});

  @override
  State<MainScaffoldPage> createState() => _MainScaffoldPageState();
}

class _MainScaffoldPageState extends State<MainScaffoldPage>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  int _previousIndex = 0;
  final PageStorageBucket _bucket = PageStorageBucket();
  late final AnimationController _playerPanelController;

  static const _destinations = [
    FloatingNavDestination(
      icon: Icons.play_circle_outline_rounded,
      selectedIcon: Icons.play_circle_filled_rounded,
      label: 'Home',
    ),
    FloatingNavDestination(
      icon: Icons.library_music_outlined,
      selectedIcon: Icons.library_music_rounded,
      label: 'Library',
    ),
    FloatingNavDestination(
      icon: Icons.search_rounded,
      selectedIcon: Icons.search_rounded,
      label: 'Search',
    ),
    FloatingNavDestination(
      icon: Icons.tune_rounded,
      selectedIcon: Icons.tune_rounded,
      label: 'Settings',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _playerPanelController = AnimationController(
      vsync: this,
      duration: AppMotion.medium,
    );
  }

  @override
  void dispose() {
    _playerPanelController.dispose();
    super.dispose();
  }

  void _onDestinationSelected(int index) {
    if (_selectedIndex == index) return;
    setState(() {
      _previousIndex = _selectedIndex;
      _selectedIndex = index;
    });

    if (index == 1) {
      context.read<LibraryBloc>().add(const FilterCategoryEvent('Tracks'));
    }
  }

  Widget _buildTabPage(int index) {
    switch (index) {
      case 0:
        return HomePage(
          key: const PageStorageKey<String>('tab_home'),
          onNavigateToLibrary: () => _onDestinationSelected(1),
        );
      case 1:
        return const LibraryPage(
          key: PageStorageKey<String>('tab_library'),
          initialCategory: 'Tracks',
        );
      case 2:
        return const SearchPage(key: PageStorageKey<String>('tab_search'));
      case 3:
        return const SettingsPage(key: PageStorageKey<String>('tab_settings'));
      default:
        return HomePage(
          key: const PageStorageKey<String>('tab_home'),
          onNavigateToLibrary: () => _onDestinationSelected(1),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomBarHeight =
        AppShapes.navDockHeight +
        AppShapes.navDockMarginBottom +
        MediaQuery.of(context).padding.bottom;

    return Scaffold(
      body: PageStorage(
        bucket: _bucket,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Tab Content with directional Material 3 SharedAxis Transition
            Positioned.fill(
              child: PageTransitionSwitcher(
                duration: AppMotion.medium,
                reverse: _selectedIndex < _previousIndex,
                transitionBuilder:
                    (child, primaryAnimation, secondaryAnimation) {
                      return SharedAxisTransition(
                        animation: primaryAnimation,
                        secondaryAnimation: secondaryAnimation,
                        transitionType: SharedAxisTransitionType.horizontal,
                        child: child,
                      );
                    },
                child: KeyedSubtree(
                  key: ValueKey<int>(_selectedIndex),
                  child: _buildTabPage(_selectedIndex),
                ),
              ),
            ),

            // Floating Expressive Nav Dock (slides down when player expands)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AnimatedBuilder(
                animation: _playerPanelController,
                builder: (context, child) {
                  final t = _playerPanelController.value;
                  return Transform.translate(
                    offset: Offset(0, t * 120),
                    child: Opacity(
                      opacity: (1.0 - t * 2.0).clamp(0.0, 1.0),
                      child: IgnorePointer(ignoring: t > 0.1, child: child),
                    ),
                  );
                },
                child: FloatingNavDock(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _onDestinationSelected,
                  destinations: _destinations,
                ),
              ),
            ),

            // Continuous Draggable Floating Player Panel
            PlayerPanel(
              controller: _playerPanelController,
              bottomBarHeight: bottomBarHeight,
            ),
          ],
        ),
      ),
    );
  }
}
