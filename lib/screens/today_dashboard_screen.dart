import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/biometric_state.dart';
import '../services/vocapulse_controller.dart';
import '../theme/vocapulse_tokens.dart';

/// Screen 01: Today Dashboard (Light Mode — Daytime / Office)
/// Faithfully implements `01_Today_Dashboard_Light` from `design/vocapulse_ui.figcraft`.
class TodayDashboardScreen extends StatelessWidget {
  const TodayDashboardScreen({
    super.key,
    required this.controller,
    required this.onOpenCheckIn,
  });

  final VocaPulseController controller;
  final VoidCallback onOpenCheckIn;

  @override
  Widget build(BuildContext context) {
    final vocal = controller.lastVocalResult;
    final proposal = controller.recoveryProposal;

    final (statusLabel, statusColor, statusBg) = switch (vocal.tier) {
      VocalStrainTier.optimalBaseline => (
          'Steady Baseline',
          VocaPulseTokens.statusOptimal,
          const Color(0xFFE9F7EC),
        ),
      VocalStrainTier.elevatedStrain => (
          'Elevated Strain',
          VocaPulseTokens.statusStrain,
          const Color(0xFFFEF3C7),
        ),
      VocalStrainTier.highStressFatigue => (
          'High Vocal Fatigue',
          VocaPulseTokens.statusCritical,
          const Color(0xFFFDF2F2),
        ),
    };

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
            // Header Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Today',
                        style: VocaPulseText.screenTitle(
                          VocaPulseTokens.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'SELASA, 1 DES  •  ON-DEVICE NPU',
                        style: VocaPulseText.telemetryLabel(
                          VocaPulseTokens.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                // Privacy Badge Pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: VocaPulseTokens.surfaceCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: VocaPulseTokens.borderHairline),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: VocaPulseTokens.statusOptimal,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'LOCAL ONLY',
                        style: VocaPulseText.telemetryLabel(
                          VocaPulseTokens.inkPrimary,
                        ).copyWith(fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Component 2: BiometricSummaryCard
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
                  // Card Header
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEBF4FF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.monitor_heart_outlined,
                          size: 16,
                          color: VocaPulseTokens.accentAcoustic,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Vocal & Neural Readiness',
                          style: VocaPulseText.cardHeader(
                            VocaPulseTokens.inkPrimary,
                          ),
                        ),
                      ),
                      Text(
                        vocal.timestampLabel,
                        style: VocaPulseText.telemetryLabel(
                          VocaPulseTokens.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Hero Metric + 7-Day Baseline Sparkline
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  '${controller.readinessScore}',
                                  style: VocaPulseText.heroMetric(
                                    VocaPulseTokens.inkPrimary,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '/ 100',
                                  style: VocaPulseText.body(
                                    VocaPulseTokens.inkSecondary,
                                  ).copyWith(
                                    fontWeight: FontWeight.w500,
                                    fontFeatures: VocaPulseText.tabular,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: statusBg,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: statusColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      statusLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: statusColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 136,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '7-DAY BASELINE (68–88)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: VocaPulseText.telemetryLabel(
                                VocaPulseTokens.inkSecondary,
                              ).copyWith(fontSize: 10),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              width: 136,
                              height: 40,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: VocaPulseTokens.surfaceCanvas,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: CustomPaint(
                                painter: _SparklinePainter(
                                  values: controller.readiness7DayHistory,
                                  lineColor: VocaPulseTokens.accentAcoustic,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: VocaPulseTokens.borderHairline,
                  ),
                  const SizedBox(height: 12),

                  // 3-Column Biomarker Strip (Concentric 8pt inner tiles)
                  Row(
                    children: [
                      Expanded(
                        child: _BiomarkerTile(
                          label: 'JITTER',
                          value: '${vocal.jitterPercent.toStringAsFixed(2)}%',
                          sub: vocal.jitterPercent < 0.7 ? 'Normal' : 'Elevated',
                          subColor: vocal.jitterPercent < 0.7
                              ? VocaPulseTokens.statusOptimal
                              : VocaPulseTokens.statusStrain,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _BiomarkerTile(
                          label: 'SHIMMER',
                          value: '${vocal.shimmerPercent.toStringAsFixed(2)}%',
                          sub: vocal.shimmerPercent < 3.5 ? 'Normal' : 'Strain',
                          subColor: vocal.shimmerPercent < 3.5
                              ? VocaPulseTokens.statusOptimal
                              : VocaPulseTokens.statusStrain,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _BiomarkerTile(
                          label: 'HRV RMSSD',
                          value: '${controller.hrvRmssdMs.round()} ms',
                          sub: '+4 ms',
                          subColor: VocaPulseTokens.accentAcoustic,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Component 3: Autonomous Agentic Recovery Banner
            Container(
              decoration: BoxDecoration(
                color: VocaPulseTokens.surfaceCard,
                borderRadius: BorderRadius.circular(VocaPulseLayout.cardRadius),
                border: Border.all(
                  color: proposal.status == RecoveryActionStatus.blocked
                      ? VocaPulseTokens.statusOptimal.withValues(alpha: 0.35)
                      : VocaPulseTokens.statusCritical.withValues(alpha: 0.25),
                ),
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 4,
                      margin: const EdgeInsets.symmetric(vertical: 20),
                      decoration: BoxDecoration(
                        color: proposal.status == RecoveryActionStatus.blocked
                            ? VocaPulseTokens.statusOptimal
                            : VocaPulseTokens.statusCritical,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(
                          VocaPulseLayout.cardPadding,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'RECOVERY AGENT  •  CALENDAR SYNC',
                                    style: VocaPulseText.telemetryLabel(
                                      proposal.status ==
                                              RecoveryActionStatus.blocked
                                          ? VocaPulseTokens.statusOptimal
                                          : VocaPulseTokens.statusCritical,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFDF2F2),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    'SCORE ${proposal.burnoutScore.round()}/100',
                                    style: VocaPulseText.telemetryLabel(
                                      VocaPulseTokens.statusCritical,
                                    ).copyWith(fontSize: 10),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              proposal.status == RecoveryActionStatus.blocked
                                  ? 'Soft hold confirmed for ${proposal.slotLabel} WIB ("Cognitive Reset"). Calendar synced.'
                                  : proposal.status ==
                                          RecoveryActionStatus.snoozed
                                      ? 'Recovery reminder snoozed for 1 hour. Agent monitoring vocal & HRV drift.'
                                      : proposal.reasoning,
                              style: VocaPulseText.body(
                                VocaPulseTokens.inkPrimary,
                              ),
                            ),
                            if (proposal.status ==
                                RecoveryActionStatus.pending) ...[
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: SizedBox(
                                      height: VocaPulseLayout.minTouchTarget,
                                      child: ElevatedButton(
                                        onPressed: () {
                                          HapticFeedback.lightImpact();
                                          controller.acceptRecoveryBlock();
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              VocaPulseTokens.accentAcoustic,
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              VocaPulseLayout.innerRadius,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          'Block ${proposal.slotLabel} Reset',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    height: VocaPulseLayout.minTouchTarget,
                                    child: OutlinedButton(
                                      onPressed: () {
                                        HapticFeedback.selectionClick();
                                        controller.snoozeRecoveryBlock();
                                      },
                                      style: OutlinedButton.styleFrom(
                                        backgroundColor:
                                            VocaPulseTokens.surfaceCanvas,
                                        foregroundColor:
                                            VocaPulseTokens.inkPrimary,
                                        side: const BorderSide(
                                          color: VocaPulseTokens.borderHairline,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            VocaPulseLayout.innerRadius,
                                          ),
                                        ),
                                      ),
                                      child: const Text(
                                        'Snooze 1h',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // On-Device Edge AI Telemetry Card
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
                    'ON-DEVICE EDGE AI STATUS',
                    style: VocaPulseText.telemetryLabel(
                      VocaPulseTokens.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    controller.isLiveOnnxReady
                        ? '3 ONNX Models Active (1.77 MB • ${controller.lastFusionInferenceMs.toStringAsFixed(2)} ms)'
                        : '3 ONNX Models Bundled (1.77 MB • Calibrated Ready)',
                    style: VocaPulseText.cardHeader(VocaPulseTokens.inkPrimary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '0 bytes raw audio transmitted  •  AES-256 SQLCipher  •  UU PDP',
                    style: TextStyle(
                      fontSize: 12,
                      color: VocaPulseTokens.inkSecondary,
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

class _BiomarkerTile extends StatelessWidget {
  const _BiomarkerTile({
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
        color: VocaPulseTokens.surfaceCanvas,
        borderRadius: BorderRadius.circular(VocaPulseLayout.innerRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: VocaPulseText.telemetryLabel(VocaPulseTokens.inkSecondary)
                .copyWith(fontSize: 10),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: VocaPulseTokens.inkPrimary,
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

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({required this.values, required this.lineColor});

  final List<int> values;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    const minVal = 55.0;
    const maxVal = 95.0;
    Offset lastPt = Offset.zero;

    for (var i = 0; i < values.length; i++) {
      final x = (i / (values.length - 1)) * (size.width - 6);
      final norm = ((values[i] - minVal) / (maxVal - minVal)).clamp(0.0, 1.0);
      final y = size.height - norm * size.height;
      final pt = Offset(x, y);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
      lastPt = pt;
    }

    canvas.drawPath(path, paint);
    canvas.drawCircle(lastPt, 4.5, Paint()..color = Colors.white);
    canvas.drawCircle(lastPt, 3.2, Paint()..color = lineColor);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.values != values;
}
