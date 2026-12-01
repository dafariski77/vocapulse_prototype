import 'package:flutter/foundation.dart';

import '../models/biometric_state.dart';
import 'acoustic_dsp.dart';
import 'onnx_inference_service.dart';

class VocaPulseController extends ChangeNotifier {
  VocaPulseController({OnnxInferenceService? inferenceService})
      : _inference = inferenceService ?? OnnxInferenceService();

  final OnnxInferenceService _inference;

  bool _isReady = false;
  bool get isReady => _isReady;
  bool get isLiveOnnxReady => _inference.isLiveOnnxReady;
  int get loadedModelCount => _inference.loadedModelCount;

  // Baseline dashboard metrics (updated live whenever ONNX models run)
  int readinessScore = 82;
  double burnoutScore = 74.0;
  double hrvRmssdMs = 56.0;
  double heartRateBpm = 62.0;
  double lastFusionInferenceMs = 0.01;
  List<int> readiness7DayHistory = [74, 77, 71, 80, 76, 84, 82];

  VocalCheckInResult lastVocalResult = const VocalCheckInResult(
    timestampLabel: '07:14 WIB',
    jitterPercent: 0.41,
    shimmerPercent: 2.18,
    f0Hz: 142.0,
    fatigueProbability: 0.24,
    tier: VocalStrainTier.optimalBaseline,
    inferenceMs: 0.02,
    usedLiveOnnx: false,
  );

  SleepAcousticSummary sleepSummary = const SleepAcousticSummary(
    dateRangeLabel: 'LAST NIGHT  •  22:30 – 05:42 WIB (7H 12M)',
    ahiEventsPerHour: 2.1,
    snoringMinutes: 14,
    apneaPauseCount: 4,
    batteryUsedPercent: 6.2,
    sleepHours: 7.2,
    timelineBins: [
      3, 0, 0, 0, 0, 1, 1, 0, 0, 0, 2, 1, 0, 0, 0, 3, 0, 0,
      1, 1, 2, 1, 0, 0, 0, 0, 2, 0, 0, 1, 0, 0, 2, 0, 0, 3,
    ],
  );

  SleepEventResult? lastBedsideEvent;

  RecoveryProposal recoveryProposal = const RecoveryProposal(
    slotLabel: '14:00 – 14:15',
    reasoning:
        'Vocal shimmer rose 18% and 4 breathing pauses were detected overnight. Your 14:00–15:00 slot is open.',
    burnoutScore: 74.0,
    status: RecoveryActionStatus.pending,
  );

  Future<void> initialize() async {
    await _inference.initialize();
    _isReady = true;
    notifyListeners();
  }

  /// Process raw 16kHz float32 PCM from the 10-second Vocal Check-In
  /// strictly in RAM (zero disk writes), run `vocal_fatigue_v1.onnx`,
  /// then fuse with overnight metrics via `burnout_fusion_v1.onnx`.
  Future<VocalCheckInResult> processVocalCheckIn(Float32List pcmSamples) async {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final timestamp = '$hh:$mm WIB';

    final dsp = AcousticDsp.extractVocalBiomarkers(pcmSamples);
    final vocalRes = await _inference.inferVocalFatigue(
      dsp,
      timestampLabel: timestamp,
    );
    lastVocalResult = vocalRes;

    // Stage 3: Fuse with nocturnal sleep + HRV via burnout_fusion_v1.onnx
    final fusion = await _inference.inferBurnoutScore(
      vocalFatigueProb: vocalRes.fatigueProbability,
      snoringRate: 48.0 + sleepSummary.snoringMinutes * 0.9,
      respirationRate: 17.5,
      apneaIndexEst: sleepSummary.ahiEventsPerHour,
      heartRateBpm: heartRateBpm,
      hrvRmssdMs: hrvRmssdMs,
      accelMovementVar: 8.4,
      sleepHours: sleepSummary.sleepHours,
    );

    burnoutScore = fusion.burnoutScore;
    lastFusionInferenceMs = fusion.inferenceMs;
    readinessScore = (100.0 - burnoutScore).round().clamp(15, 99);
    readiness7DayHistory = [
      ...readiness7DayHistory.skip(1),
      readinessScore,
    ];

    if (burnoutScore > 70.0) {
      recoveryProposal = RecoveryProposal(
        slotLabel: '14:00 – 14:15',
        reasoning:
            'Vocal fatigue probability ${(vocalRes.fatigueProbability * 100).round()}% and ${sleepSummary.apneaPauseCount} overnight breathing pauses. Your 14:00–15:00 slot is open.',
        burnoutScore: burnoutScore,
        status: RecoveryActionStatus.pending,
      );
    } else {
      recoveryProposal = recoveryProposal.copyWith(burnoutScore: burnoutScore);
    }

    notifyListeners();
    return vocalRes;
  }

  /// Run `sleep_acoustic_v1.onnx` on a 5-second bedside window after Stage 1 gate.
  Future<SleepEventResult> analyzeBedsideWindow(Float32List pcmWindow) async {
    final spec = AcousticDsp.extractSleepSpectrogram(pcmWindow);
    final res = await _inference.inferSleepAcoustic(spec);
    lastBedsideEvent = res;
    notifyListeners();
    return res;
  }

  /// Interactive sensor fusion simulation for the Recovery Plan tab.
  Future<void> runFusionSimulation({
    required double vocalFatigueProb,
    required double apneaIndex,
    required double hrvMs,
    required double sleepHours,
  }) async {
    hrvRmssdMs = hrvMs;
    final fusion = await _inference.inferBurnoutScore(
      vocalFatigueProb: vocalFatigueProb,
      snoringRate: 46.0 + apneaIndex * 2.2,
      respirationRate: 16.0 + apneaIndex * 0.4,
      apneaIndexEst: apneaIndex,
      heartRateBpm: 88.0 - hrvMs * 0.35,
      hrvRmssdMs: hrvMs,
      accelMovementVar: 6.0 + vocalFatigueProb * 10.0,
      sleepHours: sleepHours,
    );
    burnoutScore = fusion.burnoutScore;
    lastFusionInferenceMs = fusion.inferenceMs;
    readinessScore = (100.0 - burnoutScore).round().clamp(10, 99);
    recoveryProposal = recoveryProposal.copyWith(
      burnoutScore: burnoutScore,
      status: RecoveryActionStatus.pending,
    );
    notifyListeners();
  }

  void acceptRecoveryBlock() {
    recoveryProposal = recoveryProposal.copyWith(
      status: RecoveryActionStatus.blocked,
    );
    notifyListeners();
  }

  void snoozeRecoveryBlock() {
    recoveryProposal = recoveryProposal.copyWith(
      status: RecoveryActionStatus.snoozed,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _inference.dispose();
    super.dispose();
  }
}
