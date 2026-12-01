import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/biometric_state.dart';
import '../services/vocapulse_controller.dart';
import '../theme/vocapulse_tokens.dart';

/// Recovery Plan & Interactive `burnout_fusion_v1.onnx` Live Calibration Lab.
class RecoveryPlanScreen extends StatefulWidget {
  const RecoveryPlanScreen({super.key, required this.controller});

  final VocaPulseController controller;

  @override
  State<RecoveryPlanScreen> createState() => _RecoveryPlanScreenState();
}

class _RecoveryPlanScreenState extends State<RecoveryPlanScreen> {
  double _vocalFatigue = 0.58;
  double _apneaIndex = 6.5;
  double _hrvMs = 48.0;
  double _sleepHours = 5.8;

  Future<void> _recompute() async {
    await widget.controller.runFusionSimulation(
      vocalFatigueProb: _vocalFatigue,
      apneaIndex: _apneaIndex,
      hrvMs: _hrvMs,
      sleepHours: _sleepHours,
    );
  }

  @override
  Widget build(BuildContext context) {
    final proposal = widget.controller.recoveryProposal;
    final highRisk = widget.controller.burnoutScore > 70.0;

    return ColoredBox(
      color: VocaPulseTokens.surfaceCanvas,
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
              'Recovery Plan',
              style: VocaPulseText.screenTitle(VocaPulseTokens.inkPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              'AUTONOMOUS AGENT  •  GOOGLE & OUTLOOK CALENDAR',
              style: VocaPulseText.telemetryLabel(VocaPulseTokens.inkSecondary),
            ),
            const SizedBox(height: 18),

            // Today's Soft-Hold Schedule Card
            Container(
              padding: const EdgeInsets.all(VocaPulseLayout.cardPadding),
              decoration: BoxDecoration(
                color: VocaPulseTokens.surfaceCard,
                borderRadius: BorderRadius.circular(VocaPulseLayout.cardRadius),
                border: Border.all(color: VocaPulseTokens.borderHairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CALENDAR SOFT HOLDS',
                    style: VocaPulseText.telemetryLabel(
                      VocaPulseTokens.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _ScheduleRow(
                    time: '07:15',
                    title: '10s Vocal Biomarker Check-In',
                    badge: 'Completed',
                    badgeColor: VocaPulseTokens.statusOptimal,
                  ),
                  const Divider(height: 20, color: VocaPulseTokens.borderHairline),
                  _ScheduleRow(
                    time: '14:00',
                    title: 'Cognitive Reset / Power Nap (15m)',
                    badge: switch (proposal.status) {
                      RecoveryActionStatus.blocked => 'Blocked',
                      RecoveryActionStatus.snoozed => 'Snoozed',
                      RecoveryActionStatus.pending =>
                        highRisk ? 'Recommended' : 'Optional',
                    },
                    badgeColor: proposal.status == RecoveryActionStatus.blocked
                        ? VocaPulseTokens.statusOptimal
                        : highRisk
                            ? VocaPulseTokens.statusCritical
                            : VocaPulseTokens.inkSecondary,
                  ),
                  const Divider(height: 20, color: VocaPulseTokens.borderHairline),
                  const _ScheduleRow(
                    time: '22:30',
                    title: 'Bedside OLED Acoustic Standby',
                    badge: 'Scheduled',
                    badgeColor: VocaPulseTokens.accentAcoustic,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Interactive ONNX Sensor Fusion Simulator
            Container(
              padding: const EdgeInsets.all(VocaPulseLayout.cardPadding),
              decoration: BoxDecoration(
                color: VocaPulseTokens.surfaceCard,
                borderRadius: BorderRadius.circular(VocaPulseLayout.cardRadius),
                border: Border.all(color: VocaPulseTokens.borderHairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'BURNOUT_FUSION_V1.ONNX LIVE TEST',
                          style: VocaPulseText.telemetryLabel(
                            VocaPulseTokens.accentAcoustic,
                          ),
                        ),
                      ),
                      Text(
                        '${widget.controller.burnoutScore.toStringAsFixed(1)} / 100',
                        style: VocaPulseText.cardHeader(
                          highRisk
                              ? VocaPulseTokens.statusCritical
                              : VocaPulseTokens.statusOptimal,
                        ).copyWith(fontFeatures: VocaPulseText.tabular),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    highRisk
                        ? 'Trigger Active (>70): Agent proposes 15-min Cognitive Reset.'
                        : 'Below Threshold (≤70): No calendar intervention needed.',
                    style: VocaPulseText.body(VocaPulseTokens.inkSecondary),
                  ),
                  const SizedBox(height: 12),
                  _FusionSlider(
                    label: 'Vocal Fatigue Prob',
                    valueLabel: '${(_vocalFatigue * 100).round()}%',
                    value: _vocalFatigue,
                    min: 0.05,
                    max: 0.95,
                    onChanged: (v) {
                      setState(() => _vocalFatigue = v);
                      _recompute();
                    },
                  ),
                  _FusionSlider(
                    label: 'Apnea Index (AHI)',
                    valueLabel: '${_apneaIndex.toStringAsFixed(1)} /hr',
                    value: _apneaIndex,
                    min: 0.0,
                    max: 25.0,
                    onChanged: (v) {
                      setState(() => _apneaIndex = v);
                      _recompute();
                    },
                  ),
                  _FusionSlider(
                    label: 'HRV (RMSSD)',
                    valueLabel: '${_hrvMs.round()} ms',
                    value: _hrvMs,
                    min: 20.0,
                    max: 85.0,
                    onChanged: (v) {
                      setState(() => _hrvMs = v);
                      _recompute();
                    },
                  ),
                  _FusionSlider(
                    label: 'Sleep Duration',
                    valueLabel: '${_sleepHours.toStringAsFixed(1)} h',
                    value: _sleepHours,
                    min: 3.0,
                    max: 9.0,
                    onChanged: (v) {
                      setState(() => _sleepHours = v);
                      _recompute();
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _vocalFatigue = 0.84;
                              _apneaIndex = 16.5;
                              _hrvMs = 34.0;
                              _sleepHours = 4.2;
                            });
                            _recompute();
                          },
                          child: const Text('Fatigued Driver Preset'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _vocalFatigue = 0.14;
                              _apneaIndex = 1.2;
                              _hrvMs = 66.0;
                              _sleepHours = 7.8;
                            });
                            _recompute();
                          },
                          child: const Text('Recovered Preset'),
                        ),
                      ),
                    ],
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

class _ScheduleRow extends StatelessWidget {
  const _ScheduleRow({
    required this.time,
    required this.title,
    required this.badge,
    required this.badgeColor,
  });

  final String time;
  final String title;
  final String badge;
  final Color badgeColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 48,
          child: Text(
            time,
            style: VocaPulseText.telemetryLabel(VocaPulseTokens.inkSecondary)
                .copyWith(fontSize: 12),
          ),
        ),
        Expanded(
          child: Text(
            title,
            style: VocaPulseText.body(VocaPulseTokens.inkPrimary)
                .copyWith(fontWeight: FontWeight.w500),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            badge,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: badgeColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _FusionSlider extends StatelessWidget {
  const _FusionSlider({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: VocaPulseTokens.inkPrimary,
              ),
            ),
            Text(
              valueLabel,
              style: VocaPulseText.telemetryLabel(VocaPulseTokens.accentAcoustic)
                  .copyWith(fontSize: 12),
            ),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          activeColor: VocaPulseTokens.accentAcoustic,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
