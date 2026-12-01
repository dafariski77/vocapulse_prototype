import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vocapulse_app/main.dart';
import 'package:vocapulse_app/services/acoustic_dsp.dart';

void main() {
  test('AcousticDsp extracts exact 40 vocal features and 32x64 sleep spectrogram', () {
    final pcm = AcousticDsp.generateDemoSpeechPcm(durationSeconds: 2);
    expect(AcousticDsp.passesEnergyGate(pcm), isTrue);

    final vocal = AcousticDsp.extractVocalBiomarkers(pcm);
    expect(vocal.features.length, 40);
    expect(vocal.features.every((v) => v.isFinite), isTrue);
    expect(vocal.f0Hz, inInclusiveRange(70.0, 420.0));

    final spec = AcousticDsp.extractSleepSpectrogram(pcm);
    expect(spec.length, 32 * 64);
    expect(spec.every((v) => v.isFinite), isTrue);
  });

  testWidgets('Today Dashboard, Agentic Recovery CTA, 10s Voice Sheet, and Sleep/Bedside OLED flow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const VocaPulseApp());
    await tester.pumpAndSettle();

    // Screen 1: Today Dashboard
    expect(find.text('Today'), findsWidgets);
    expect(find.text('Vocal & Neural Readiness'), findsOneWidget);
    expect(find.text('JITTER'), findsOneWidget);
    expect(find.text('SHIMMER'), findsOneWidget);
    expect(find.text('HRV RMSSD'), findsOneWidget);
    expect(find.text('Block 14:00 – 14:15 Reset'), findsOneWidget);

    // Confirm Agentic Recovery soft-hold block
    await tester.tap(find.text('Block 14:00 – 14:15 Reset'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Soft hold confirmed'), findsOneWidget);

    // Screen 2: 10-Second Vocal Teleprompter Sheet
    await tester.tap(find.text('10s Voice'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Morning Vocal Check-In'), findsOneWidget);
    expect(find.text('ON-DEVICE NPU  •  NO AUDIO SAVED'), findsOneWidget);

    // Complete Check-In (runs vocal_fatigue_v1 -> burnout_fusion_v1)
    await tester.ensureVisible(find.text('Complete Check-In'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Complete Check-In'));
    await tester.pumpAndSettle();
    expect(find.text('Vocal & Neural Readiness'), findsOneWidget);

    // Screen 3: Sleep Acoustics (Dark Mode)
    await tester.tap(find.text('Sleep'));
    await tester.pumpAndSettle();
    expect(find.text('Sleep Acoustics'), findsOneWidget);
    expect(find.text('2.1'), findsOneWidget);
    expect(find.text('Start Bedside Night Mode'), findsOneWidget);

    // Screen 4: Bedside OLED Standby (#000000)
    await tester.dragFrom(const Offset(200, 500), const Offset(0, -350));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Bedside Night Mode'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('MIC GATE ACTIVE  •  STANDBY MODE'), findsOneWidget);
    expect(find.text('SLIDE TO STOP MONITORING'), findsOneWidget);
  });
}
