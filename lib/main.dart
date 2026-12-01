import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'screens/bedside_oled_screen.dart';
import 'screens/recovery_plan_screen.dart';
import 'screens/sleep_acoustics_screen.dart';
import 'screens/today_dashboard_screen.dart';
import 'screens/vocal_checkin_sheet.dart';
import 'services/vocapulse_controller.dart';
import 'theme/vocapulse_tokens.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VocaPulseApp());
}

class VocaPulseApp extends StatefulWidget {
  const VocaPulseApp({super.key, this.controller});

  final VocaPulseController? controller;

  @override
  State<VocaPulseApp> createState() => _VocaPulseAppState();
}

class _VocaPulseAppState extends State<VocaPulseApp> {
  late final VocaPulseController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? VocaPulseController();
    _controller.initialize();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VocaPulse Health',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: VocaPulseTokens.surfaceCanvas,
        colorScheme: ColorScheme.fromSeed(
          seedColor: VocaPulseTokens.accentAcoustic,
          surface: VocaPulseTokens.surfaceCanvas,
        ),
      ),
      home: VocaPulseShell(controller: _controller),
    );
  }
}

class VocaPulseShell extends StatefulWidget {
  const VocaPulseShell({super.key, required this.controller});

  final VocaPulseController controller;

  @override
  State<VocaPulseShell> createState() => _VocaPulseShellState();
}

class _VocaPulseShellState extends State<VocaPulseShell> {
  int _selectedTab = 0;

  void _openVocalCheckIn() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VocalCheckInSheet(controller: widget.controller),
    );
  }

  void _openBedsideOled() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BedsideOledScreen(controller: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkTab = _selectedTab == 1;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDarkTab ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: isDarkTab
            ? VocaPulseTokensDark.surfaceCanvas
            : VocaPulseTokens.surfaceCanvas,
        body: AnimatedBuilder(
          animation: widget.controller,
          builder: (context, _) {
            return Stack(
              children: [
                IndexedStack(
                  index: _selectedTab,
                  children: [
                    TodayDashboardScreen(
                      controller: widget.controller,
                      onOpenCheckIn: _openVocalCheckIn,
                    ),
                    SleepAcousticsScreen(
                      controller: widget.controller,
                      onStartBedsideMode: _openBedsideOled,
                    ),
                    RecoveryPlanScreen(controller: widget.controller),
                  ],
                ),

                // Floating Liquid Glass Navigation Chrome (Strictly ONLY on floating nav)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 18,
                  child: SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(31),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                              child: Container(
                                height: 62,
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: isDarkTab
                                      ? VocaPulseTokensDark.glassChrome
                                      : VocaPulseTokens.glassChrome,
                                  borderRadius: BorderRadius.circular(31),
                                  border: Border.all(
                                    color: isDarkTab
                                        ? VocaPulseTokensDark.borderHairline
                                        : VocaPulseTokens.borderHairline,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    _NavPill(
                                      label: 'Today',
                                      selected: _selectedTab == 0,
                                      isDark: isDarkTab,
                                      onTap: () =>
                                          setState(() => _selectedTab = 0),
                                    ),
                                    _NavPill(
                                      label: 'Sleep',
                                      selected: _selectedTab == 1,
                                      isDark: isDarkTab,
                                      onTap: () =>
                                          setState(() => _selectedTab = 1),
                                    ),
                                    _NavPill(
                                      label: 'Plan',
                                      selected: _selectedTab == 2,
                                      isDark: isDarkTab,
                                      onTap: () =>
                                          setState(() => _selectedTab = 2),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        // Floating 1-Tap 10s Voice Check-In Capsule
                        SizedBox(
                          height: 62,
                          child: ElevatedButton(
                            onPressed: _openVocalCheckIn,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isDarkTab
                                  ? VocaPulseTokensDark.accentAcoustic
                                  : VocaPulseTokens.accentAcoustic,
                              foregroundColor: Colors.white,
                              elevation: 4,
                              shadowColor: VocaPulseTokens.accentAcoustic
                                  .withValues(alpha: 0.3),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 18),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(31),
                              ),
                            ),
                            child: const Text(
                              '10s Voice',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NavPill extends StatelessWidget {
  const _NavPill({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeBg = isDark
        ? VocaPulseTokensDark.accentAcoustic.withValues(alpha: 0.18)
        : const Color(0xFFEBF4FF);
    final activeText = isDark
        ? VocaPulseTokensDark.accentAcoustic
        : VocaPulseTokens.accentAcoustic;
    final inactiveText = isDark
        ? VocaPulseTokensDark.inkSecondary
        : VocaPulseTokens.inkSecondary;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? activeText : inactiveText,
            ),
          ),
        ),
      ),
    );
  }
}
