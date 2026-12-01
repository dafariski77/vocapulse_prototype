import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../services/vocapulse_controller.dart';
import '../theme/vocapulse_tokens.dart';

/// Screen 03: Sleep Acoustics & Apnea Timeline (Dark Mode — Evening / Cabin)
/// Faithfully implements `03_Sleep_Acoustics_Dark` from `design/vocapulse_ui.figcraft`.
class SleepAcousticsScreen extends StatelessWidget {
  const SleepAcousticsScreen({
    super.key,
    required this.controller,
    required this.onStartBedsideMode,
  });

  final VocaPulseController controller;
  final VoidCallback onStartBedsideMode;

  @override
  Widget build(BuildContext context) {
    final sleep = controller.sleepSummary;

    return ColoredBox(
      color: VocaPulseTokensDark.surfaceCanvas,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            VocaPulseLayout.screenMargin,
            12,
            VocaPulseLayout.screenMargin,
            112,
          ),
          children: [
            Text(
              'Sleep Acoustics',
              style: VocaPulseText.screenTitle(VocaPulseTokensDark.inkPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              sleep.dateRangeLabel,
              style: VocaPulseText.telemetryLabel(
                VocaPulseTokensDark.inkSecondary,
              ),
            ),
            const SizedBox(height: 18),

            // Hero AHI & Nocturnal Timeline Card
            Container(
              padding: const EdgeInsets.all(VocaPulseLayout.cardPadding),
              decoration: BoxDecoration(
                color: VocaPulseTokensDark.surfaceCard,
                borderRadius: BorderRadius.circular(VocaPulseLayout.cardRadius),
                border: Border.all(color: VocaPulseTokensDark.borderHairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'APNEA-HYPOPNEA INDEX (EST.)',
                    style: VocaPulseText.telemetryLabel(
                      VocaPulseTokensDark.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        sleep.ahiEventsPerHour.toStringAsFixed(1),
                        style: VocaPulseText.heroMetric(
                          VocaPulseTokensDark.inkPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            'events / hr',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: VocaPulseText.body(
                              VocaPulseTokensDark.inkSecondary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: VocaPulseTokensDark.statusOptimal
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: VocaPulseTokensDark.statusOptimal,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Flexible(
                                child: Text(
                                  'Normal (<5/hr)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: VocaPulseTokensDark.statusOptimal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  Text(
                    'NOCTURNAL ACOUSTIC TIMELINE',
                    style: VocaPulseText.telemetryLabel(
                      VocaPulseTokensDark.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 36-bin Discrete Nocturnal Acoustic Bar Chart
                  Container(
                    height: 98,
                    padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
                    decoration: BoxDecoration(
                      color: VocaPulseTokensDark.surfaceCanvas,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final b in sleep.timelineBins)
                          Container(
                            width: 5,
                            height: switch (b) {
                              0 => 26.0,
                              1 => 44.0,
                              2 => 64.0,
                              _ => 14.0,
                            },
                            decoration: BoxDecoration(
                              color: switch (b) {
                                0 => VocaPulseTokensDark.statusOptimal,
                                1 => VocaPulseTokensDark.statusStrain,
                                2 => VocaPulseTokensDark.statusCritical,
                                _ => const Color(0xFF3F3F46),
                              },
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final t in ['22:30', '02:00', '05:45'])
                        Text(
                          t,
                          style: VocaPulseText.telemetryLabel(
                            const Color(0xFF71717A),
                          ).copyWith(fontSize: 10),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Accessible Legend (Shape + Color + Text)
                  const Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    children: [
                      _LegendItem(
                        color: VocaPulseTokensDark.statusOptimal,
                        label: 'Breathing',
                      ),
                      _LegendItem(
                        color: VocaPulseTokensDark.statusStrain,
                        label: 'Snoring',
                      ),
                      _LegendItem(
                        color: VocaPulseTokensDark.statusCritical,
                        label: 'Apnea ≥10s',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 3-Column Nocturnal Telemetry Card
            Container(
              padding: const EdgeInsets.all(VocaPulseLayout.cardPadding),
              decoration: BoxDecoration(
                color: VocaPulseTokensDark.surfaceCard,
                borderRadius: BorderRadius.circular(VocaPulseLayout.cardRadius),
                border: Border.all(color: VocaPulseTokensDark.borderHairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'EDGE DSP & BATTERY TELEMETRY',
                    style: VocaPulseText.telemetryLabel(
                      VocaPulseTokensDark.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _DarkStatTile(
                          label: 'SNORING',
                          value: '${sleep.snoringMinutes} min',
                          sub: 'Mild',
                          subColor: VocaPulseTokensDark.statusStrain,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _DarkStatTile(
                          label: 'PAUSES',
                          value: '${sleep.apneaPauseCount} events',
                          sub: '≥10s gap',
                          subColor: VocaPulseTokensDark.statusCritical,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _DarkStatTile(
                          label: 'BATTERY',
                          value: '${sleep.batteryUsedPercent}%',
                          sub: 'Budget ≤8%',
                          subColor: VocaPulseTokensDark.statusOptimal,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Bedside Night Mode Launch Card
            Container(
              padding: const EdgeInsets.all(VocaPulseLayout.cardPadding),
              decoration: BoxDecoration(
                color: VocaPulseTokensDark.surfaceCard,
                borderRadius: BorderRadius.circular(VocaPulseLayout.cardRadius),
                border: Border.all(color: VocaPulseTokensDark.borderHairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "TONIGHT'S MONITOR",
                    style: VocaPulseText.telemetryLabel(
                      VocaPulseTokensDark.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Place phone on nightstand. Screen switches to true OLED black after 15s.',
                    style: VocaPulseText.body(const Color(0xFFD4D4D8)),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: VocaPulseLayout.minTouchTarget,
                    child: ElevatedButton(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        onStartBedsideMode();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: VocaPulseTokensDark.accentAcoustic,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Start Bedside Night Mode',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: VocaPulseTokensDark.inkSecondary,
          ),
        ),
      ],
    );
  }
}

class _DarkStatTile extends StatelessWidget {
  const _DarkStatTile({
    required this.label,
    required this.value,
    required this.sub,
    required this.subColor,
  });

  final String label;
  final String value;
  final String sub;
  final Color subColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: VocaPulseTokensDark.surfaceCanvas,
        borderRadius: BorderRadius.circular(VocaPulseLayout.innerRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: VocaPulseText.telemetryLabel(VocaPulseTokensDark.inkSecondary)
                .copyWith(fontSize: 10),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: VocaPulseTokensDark.inkPrimary,
              fontFeatures: VocaPulseText.tabular,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: subColor,
            ),
          ),
        ],
      ),
    );
  }
}
