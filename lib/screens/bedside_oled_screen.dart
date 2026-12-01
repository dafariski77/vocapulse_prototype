import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/biometric_state.dart';
import '../services/acoustic_dsp.dart';
import '../services/vocapulse_controller.dart';
import '../theme/vocapulse_tokens.dart';

/// Screen 04: Bedside Standby — True OLED Black (`#000000`)
/// Faithfully implements `04_Bedside_OLED_Standby` from `design/vocapulse_ui.figcraft`.
/// Zero bedroom glare, low-nit indicators, and 56pt Slide-to-Stop control.
class BedsideOledScreen extends StatefulWidget {
  const BedsideOledScreen({super.key, required this.controller});

  final VocaPulseController controller;

  @override
  State<BedsideOledScreen> createState() => _BedsideOledScreenState();
}

class _BedsideOledScreenState extends State<BedsideOledScreen> {
  Timer? _clockTimer;
  Timer? _gateTimer;
  DateTime _now = DateTime.now();
  double _slideProgress = 0.0;
  int _pulsePhase = 0;

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _now = DateTime.now();
          _pulsePhase = (_pulsePhase + 1) % 4;
        });
      }
    });

    // Periodic Stage 1 gated ONNX acoustic check every 6 seconds
    _gateTimer = Timer.periodic(const Duration(seconds: 6), (_) async {
      final demoWindow = AcousticDsp.generateDemoSpeechPcm(
        durationSeconds: 2,
        baseF0: 110.0,
        strainFactor: 0.1,
      );
      await widget.controller.analyzeBedsideWindow(demoWindow);
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _gateTimer?.cancel();
    super.dispose();
  }

  String _stageText(SleepEventResult? ev) {
    if (ev == null) return 'ALARM 05:30 WIB  •  SLEEP STAGE: QUIET';
    final label = switch (ev.predictedClass) {
      SleepAcousticClass.normalBreathing => 'NORMAL BREATHING',
      SleepAcousticClass.snoring => 'SNORING DETECTED',
      SleepAcousticClass.apneaEvent => 'APNEA PAUSE LOGGED',
      SleepAcousticClass.ambientNoise => 'AMBIENT NOISE FILTERED',
    };
    return 'ALARM 05:30 WIB  •  $label';
  }

  @override
  Widget build(BuildContext context) {
    final hh = _now.hour.toString().padLeft(2, '0');
    final mm = _now.minute.toString().padLeft(2, '0');
    final barBase = [6.0, 12.0, 18.0, 12.0, 6.0];

    return Scaffold(
      backgroundColor: VocaPulseTokensBedsideOLED.surfaceCanvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: [
              // Top Ultra-Dim Mic Gate Transparency Pill
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: VocaPulseTokensBedsideOLED.surfaceCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: VocaPulseTokensBedsideOLED.borderHairline,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: VocaPulseTokensBedsideOLED.accentAcoustic,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'MIC GATE ACTIVE  •  STANDBY MODE',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: VocaPulseText.telemetryLabel(
                          VocaPulseTokensBedsideOLED.inkSecondary,
                        ).copyWith(fontSize: 10, letterSpacing: 0.7),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Center Dimmed Bedside Clock
              Text(
                '$hh:$mm',
                style: TextStyle(
                  fontSize: 76,
                  fontWeight: FontWeight.w300,
                  letterSpacing: -2.0,
                  color: VocaPulseTokensBedsideOLED.inkPrimary,
                  fontFeatures: VocaPulseText.tabular,
                ),
              ),
              const SizedBox(height: 8),
              AnimatedBuilder(
                animation: widget.controller,
                builder: (context, _) => Text(
                  _stageText(widget.controller.lastBedsideEvent),
                  textAlign: TextAlign.center,
                  style: VocaPulseText.telemetryLabel(
                    VocaPulseTokensBedsideOLED.inkSecondary,
                  ).copyWith(fontWeight: FontWeight.w500, letterSpacing: 0.8),
                ),
              ),
              const SizedBox(height: 36),

              // Minimal 5-bar Low-Nit Acoustic Gate Pulse (No glow)
              SizedBox(
                height: 24,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < 5; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 450),
                        width: 3,
                        height: barBase[i] + ((_pulsePhase + i) % 2 == 0 ? 4 : 0),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: VocaPulseTokensBedsideOLED.accentAcoustic
                              .withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                  ],
                ),
              ),

              const Spacer(),

              // Bottom Ultra-Dim Telemetry Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: VocaPulseTokensBedsideOLED.surfaceCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: VocaPulseTokensBedsideOLED.borderHairline,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      'Battery Drain Est: 6%  •  Raw Audio: RAM Only',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: VocaPulseTokensBedsideOLED.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Stage 1 RMS Gate: 0.4% CPU  •  ML Sleeping',
                      style: TextStyle(
                        fontSize: 11,
                        color: VocaPulseTokensBedsideOLED.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 56pt Slide-to-Stop Control
              LayoutBuilder(
                builder: (context, constraints) {
                  const thumbWidth = 52.0;
                  const pad = 6.0;
                  final maxDrag =
                      (constraints.maxWidth - thumbWidth - pad * 2).clamp(1.0, 9999.0);

                  return GestureDetector(
                    onHorizontalDragUpdate: (details) {
                      setState(() {
                        _slideProgress =
                            (_slideProgress + details.delta.dx / maxDrag)
                                .clamp(0.0, 1.0);
                      });
                    },
                    onHorizontalDragEnd: (_) {
                      if (_slideProgress >= 0.78) {
                        HapticFeedback.mediumImpact();
                        Navigator.of(context).pop();
                      } else {
                        setState(() => _slideProgress = 0.0);
                      }
                    },
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: VocaPulseTokensBedsideOLED.surfaceCard,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: const Color(0x14FFFFFF),
                        ),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Text(
                            'SLIDE TO STOP MONITORING',
                            style: VocaPulseText.telemetryLabel(
                              VocaPulseTokensBedsideOLED.inkSecondary,
                            ).copyWith(fontSize: 12, letterSpacing: 0.8),
                          ),
                          Positioned(
                            left: pad + _slideProgress * maxDrag,
                            top: pad,
                            bottom: pad,
                            child: Container(
                              width: thumbWidth,
                              decoration: BoxDecoration(
                                color: VocaPulseTokensDark.surfaceCard,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: const Color(0x14FFFFFF),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                '»',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: VocaPulseTokensBedsideOLED.inkPrimary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
