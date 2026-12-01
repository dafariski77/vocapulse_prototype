import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import '../models/biometric_state.dart';
import 'acoustic_dsp.dart';

/// On-device ONNX Runtime inference engine loading all 3 bundled VocaPulse models:
///   1. `assets/models/vocal_fatigue_v1.onnx`  -> input `vocal_features` [1, 40]
///   2. `assets/models/sleep_acoustic_v1.onnx` -> input `log_mel_spectrogram` [1, 32, 64]
///   3. `assets/models/burnout_fusion_v1.onnx` -> input `sensor_fusion_features` [1, 8]
class OnnxInferenceService {
  static const vocalAsset = 'assets/models/vocal_fatigue_v1.onnx';
  static const sleepAsset = 'assets/models/sleep_acoustic_v1.onnx';
  static const burnoutAsset = 'assets/models/burnout_fusion_v1.onnx';

  final OnnxRuntime _ort = OnnxRuntime();
  OrtSession? _vocalSession;
  OrtSession? _sleepSession;
  OrtSession? _burnoutSession;

  bool _initialized = false;
  bool get isLiveOnnxReady =>
      _vocalSession != null && _sleepSession != null && _burnoutSession != null;

  int get loadedModelCount =>
      (_vocalSession != null ? 1 : 0) +
      (_sleepSession != null ? 1 : 0) +
      (_burnoutSession != null ? 1 : 0);

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      _vocalSession = await _ort.createSessionFromAsset(vocalAsset);
      _sleepSession = await _ort.createSessionFromAsset(sleepAsset);
      _burnoutSession = await _ort.createSessionFromAsset(burnoutAsset);
    } catch (e) {
      // Headless widget tests or platforms without native ORT binding
      // gracefully fall back to calibrated deterministic scoring.
      debugPrint('[VocaPulse ONNX] Native runtime unavailable, using calibrated fallback: $e');
    }
  }

  /// Stage 2A: Run `vocal_fatigue_v1.onnx` on 40 extracted vocal biomarkers.
  Future<VocalCheckInResult> inferVocalFatigue(
    VocalDspSummary dsp, {
    required String timestampLabel,
  }) async {
    final sw = Stopwatch()..start();
    if (_vocalSession != null) {
      OrtValue? inputTensor;
      Map<String, OrtValue>? outputs;
      try {
        final inputName = _vocalSession!.inputNames.isNotEmpty
            ? _vocalSession!.inputNames.first
            : 'vocal_features';
        inputTensor = await OrtValue.fromList(dsp.features, [1, 40]);
        outputs = await _vocalSession!.run({inputName: inputTensor});

        // Parse class label & probabilities
        int labelIdx = 0;
        double fatigueProb = 0.25;

        for (final entry in outputs.entries) {
          final flat = await entry.value.asFlattenedList();
          if (flat.length == 1) {
            labelIdx = (flat.first as num).toInt().clamp(0, 2);
          } else if (flat.length >= 3) {
            final p0 = (flat[0] as num).toDouble();
            final p1 = (flat[1] as num).toDouble();
            final p2 = (flat[2] as num).toDouble();
            fatigueProb = (0.5 * p1 + 1.0 * p2).clamp(0.02, 0.99);
            if (p2 >= p1 && p2 >= p0) {
              labelIdx = 2;
            } else if (p1 >= p0) {
              labelIdx = 1;
            } else {
              labelIdx = 0;
            }
          }
        }
        sw.stop();
        return VocalCheckInResult(
          timestampLabel: timestampLabel,
          jitterPercent: dsp.jitterPercent,
          shimmerPercent: dsp.shimmerPercent,
          f0Hz: dsp.f0Hz,
          fatigueProbability: fatigueProb,
          tier: VocalStrainTier.values[labelIdx],
          inferenceMs: sw.elapsedMicroseconds / 1000.0,
          usedLiveOnnx: true,
        );
      } catch (e) {
        debugPrint('[VocaPulse ONNX] vocal_fatigue inference error: $e');
      } finally {
        await inputTensor?.dispose();
        if (outputs != null) {
          for (final v in outputs.values) {
            await v.dispose();
          }
        }
      }
    }

    // Calibrated fallback when native ORT is absent (e.g. flutter test)
    sw.stop();
    final prob = ((dsp.jitterPercent - 0.25) * 0.28 +
            (dsp.shimmerPercent - 1.5) * 0.14)
        .clamp(0.08, 0.92);
    final tier = prob > 0.65
        ? VocalStrainTier.highStressFatigue
        : prob > 0.38
            ? VocalStrainTier.elevatedStrain
            : VocalStrainTier.optimalBaseline;
    return VocalCheckInResult(
      timestampLabel: timestampLabel,
      jitterPercent: dsp.jitterPercent,
      shimmerPercent: dsp.shimmerPercent,
      f0Hz: dsp.f0Hz,
      fatigueProbability: prob,
      tier: tier,
      inferenceMs: sw.elapsedMicroseconds / 1000.0,
      usedLiveOnnx: false,
    );
  }

  /// Stage 2B: Run `sleep_acoustic_v1.onnx` on a `[1, 32, 64]` log-mel window.
  Future<SleepEventResult> inferSleepAcoustic(Float32List logMel) async {
    final sw = Stopwatch()..start();
    if (_sleepSession != null) {
      OrtValue? inputTensor;
      Map<String, OrtValue>? outputs;
      try {
        final inputName = _sleepSession!.inputNames.isNotEmpty
            ? _sleepSession!.inputNames.first
            : 'log_mel_spectrogram';
        inputTensor = await OrtValue.fromList(logMel, [1, 32, 64]);
        outputs = await _sleepSession!.run({inputName: inputTensor});
        final flat = await outputs.values.first.asFlattenedList();
        final logits = flat.map((e) => (e as num).toDouble()).toList();
        final probs = _softmax(logits);

        var bestIdx = 0;
        for (var i = 1; i < probs.length; i++) {
          if (probs[i] > probs[bestIdx]) bestIdx = i;
        }
        sw.stop();
        return SleepEventResult(
          predictedClass: SleepAcousticClass.values[bestIdx.clamp(0, 3)],
          confidence: probs[bestIdx],
          inferenceMs: sw.elapsedMicroseconds / 1000.0,
          usedLiveOnnx: true,
        );
      } catch (e) {
        debugPrint('[VocaPulse ONNX] sleep_acoustic inference error: $e');
      } finally {
        await inputTensor?.dispose();
        if (outputs != null) {
          for (final v in outputs.values) {
            await v.dispose();
          }
        }
      }
    }

    sw.stop();
    return SleepEventResult(
      predictedClass: SleepAcousticClass.normalBreathing,
      confidence: 0.91,
      inferenceMs: sw.elapsedMicroseconds / 1000.0,
      usedLiveOnnx: false,
    );
  }

  /// Stage 3: Run `burnout_fusion_v1.onnx` on 8 fused physiological features:
  /// `[vocal_fatigue_prob, snoring_rate, respiration_rate, apnea_index_est,
  ///   heart_rate_bpm, hrv_rmssd_ms, accel_movement_var, sleep_hours]`
  Future<({double burnoutScore, double inferenceMs, bool usedLiveOnnx})>
      inferBurnoutScore({
    required double vocalFatigueProb,
    required double snoringRate,
    required double respirationRate,
    required double apneaIndexEst,
    required double heartRateBpm,
    required double hrvRmssdMs,
    required double accelMovementVar,
    required double sleepHours,
  }) async {
    final sw = Stopwatch()..start();
    final vector = Float32List.fromList([
      vocalFatigueProb,
      snoringRate,
      respirationRate,
      apneaIndexEst,
      heartRateBpm,
      hrvRmssdMs,
      accelMovementVar,
      sleepHours,
    ]);

    if (_burnoutSession != null) {
      OrtValue? inputTensor;
      Map<String, OrtValue>? outputs;
      try {
        final inputName = _burnoutSession!.inputNames.isNotEmpty
            ? _burnoutSession!.inputNames.first
            : 'sensor_fusion_features';
        inputTensor = await OrtValue.fromList(vector, [1, 8]);
        outputs = await _burnoutSession!.run({inputName: inputTensor});
        final flat = await outputs.values.first.asFlattenedList();
        final score = (flat.first as num).toDouble().clamp(0.0, 100.0);
        sw.stop();
        return (
          burnoutScore: score,
          inferenceMs: sw.elapsedMicroseconds / 1000.0,
          usedLiveOnnx: true,
        );
      } catch (e) {
        debugPrint('[VocaPulse ONNX] burnout_fusion inference error: $e');
      } finally {
        await inputTensor?.dispose();
        if (outputs != null) {
          for (final v in outputs.values) {
            await v.dispose();
          }
        }
      }
    }

    // Calibrated linear approximation fallback for headless test runs
    sw.stop();
    final score = (vocalFatigueProb * 52.0 +
            apneaIndexEst * 1.4 +
            math.max(0.0, 7.5 - sleepHours) * 7.5 +
            math.max(0.0, 62.0 - hrvRmssdMs) * 0.45)
        .clamp(4.0, 96.0);
    return (
      burnoutScore: score,
      inferenceMs: sw.elapsedMicroseconds / 1000.0,
      usedLiveOnnx: false,
    );
  }

  List<double> _softmax(List<double> logits) {
    if (logits.isEmpty) return [1.0];
    final maxVal = logits.reduce(math.max);
    final exps = logits.map((x) => math.exp(x - maxVal)).toList();
    final sum = exps.reduce((a, b) => a + b);
    return exps.map((e) => e / sum).toList();
  }

  Future<void> dispose() async {
    await _vocalSession?.close();
    await _sleepSession?.close();
    await _burnoutSession?.close();
  }
}
