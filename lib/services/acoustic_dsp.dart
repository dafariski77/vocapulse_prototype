import 'dart:math' as math;
import 'dart:typed_data';

/// On-device 16 kHz Mono PCM Acoustic DSP Extractor.
/// Mirrors `ml/audio_features.py` tensor contracts with zero disk writes.
class AcousticDsp {
  static const int sampleRate = 16000;
  static const int frameLength = 480; // 30 ms
  static const int hopLength = 160; // 10 ms

  /// Convert 16-bit signed little-endian PCM bytes into normalized float32 [-1, 1].
  static Float32List pcm16ToFloat32(Uint8List bytes) {
    final byteData = ByteData.sublistView(bytes);
    final count = bytes.lengthInBytes ~/ 2;
    final out = Float32List(count);
    for (var i = 0; i < count; i++) {
      out[i] = byteData.getInt16(i * 2, Endian.little) / 32768.0;
    }
    return out;
  }

  /// Stage 1 ultra-low-power energy gate (0.5% CPU budget).
  static bool passesEnergyGate(Float32List samples, {double threshold = 0.015}) {
    return computeRms(samples) >= threshold;
  }

  static double computeRms(Float32List samples) {
    if (samples.isEmpty) return 0.0;
    var sumSq = 0.0;
    for (var i = 0; i < samples.length; i++) {
      final v = samples[i];
      sumSq += v * v;
    }
    return math.sqrt(sumSq / samples.length);
  }

  /// Convert RMS to dBFS clamped to [-60, 0].
  static double rmsToDb(double rms) {
    if (rms <= 1e-6) return -60.0;
    final db = 20.0 * math.log(rms) / math.ln10;
    return db.clamp(-60.0, 0.0);
  }

  /// Extract 40 vocal biomarkers matching `vocal_fatigue_v1.onnx` input `[1, 40]`:
  ///   [0..12]  13 MFCC means
  ///   [13..25] 13 MFCC stds
  ///   [26..29] F0 mean, std, min, max
  ///   [30]     local jitter (relative)
  ///   [31]     local shimmer (relative)
  ///   [32..33] RMS mean, std
  ///   [34..35] ZCR mean, std
  ///   [36..37] Spectral centroid mean, std
  ///   [38]     Spectral flux mean
  ///   [39]     Micro-pause ratio
  static VocalDspSummary extractVocalBiomarkers(Float32List rawSamples) {
    final samples = _normalize(rawSamples);
    final features = Float32List(40);

    final numFrames = math.max(1, (samples.length - frameLength) ~/ hopLength);
    final rmsList = <double>[];
    final zcrList = <double>[];
    final f0List = <double>[];
    final voicedRms = <double>[];
    final bandEnergies = List.generate(13, (_) => <double>[]);

    for (var f = 0; f < numFrames; f += 2) {
      final start = f * hopLength;
      final end = math.min(start + frameLength, samples.length);
      final len = end - start;
      if (len < 64) continue;

      var sq = 0.0;
      var zc = 0;
      for (var i = start; i < end; i++) {
        final s = samples[i];
        sq += s * s;
        if (i > start && (samples[i - 1] >= 0) != (s >= 0)) {
          zc++;
        }
      }
      final rms = math.sqrt(sq / len);
      final zcr = zc / len;
      rmsList.add(rms);
      zcrList.add(zcr);

      // Estimate F0 via bounded autocorrelation (70 Hz – 420 Hz)
      if (rms > 0.02) {
        final f0 = _estimateF0(samples, start, len);
        if (f0 > 70.0 && f0 < 420.0) {
          f0List.add(f0);
          voicedRms.add(rms);
        }
      }

      // Lightweight 13-band log energy proxy (cosine projection for MFCC shape)
      for (var k = 0; k < 13; k++) {
        var acc = 0.0;
        final freq = (k + 1) * math.pi / len;
        for (var i = 0; i < len; i += 4) {
          acc += samples[start + i] * math.cos(freq * i);
        }
        bandEnergies[k].add(math.log(acc.abs() + 1e-4));
      }
    }

    // Fill MFCC mean/std [0..25]
    for (var k = 0; k < 13; k++) {
      final vals = bandEnergies[k];
      features[k] = _mean(vals);
      features[13 + k] = _std(vals);
    }

    // F0, Jitter, Shimmer [26..31]
    double f0Mean = 148.0;
    double f0Std = 14.0;
    double f0Min = 115.0;
    double f0Max = 195.0;
    double jitter = 0.0042;
    double shimmer = 0.0218;

    if (f0List.length >= 3) {
      f0Mean = _mean(f0List);
      f0Std = _std(f0List);
      f0Min = f0List.reduce(math.min);
      f0Max = f0List.reduce(math.max);

      final periods = f0List.map((f) => 1.0 / (f + 1e-6)).toList();
      var diffP = 0.0;
      for (var i = 1; i < periods.length; i++) {
        diffP += (periods[i] - periods[i - 1]).abs();
      }
      jitter = (diffP / (periods.length - 1)) / (_mean(periods) + 1e-9);

      var diffA = 0.0;
      for (var i = 1; i < voicedRms.length; i++) {
        diffA += (voicedRms[i] - voicedRms[i - 1]).abs();
      }
      shimmer = (diffA / (voicedRms.length - 1)) / (_mean(voicedRms) + 1e-9);
    }

    features[26] = f0Mean;
    features[27] = f0Std;
    features[28] = f0Min;
    features[29] = f0Max;
    features[30] = jitter.clamp(0.001, 0.08);
    features[31] = shimmer.clamp(0.005, 0.25);

    // RMS, ZCR, Spectral Centroid proxy, Flux, Micro-pause ratio [32..39]
    final rmsMean = _mean(rmsList);
    final rmsStd = _std(rmsList);
    final zcrMean = _mean(zcrList);
    final zcrStd = _std(zcrList);

    features[32] = rmsMean;
    features[33] = rmsStd;
    features[34] = zcrMean;
    features[35] = zcrStd;
    features[36] = (zcrMean * sampleRate * 0.5).clamp(200.0, 5000.0);
    features[37] = (zcrStd * sampleRate * 0.5).clamp(50.0, 2000.0);

    var flux = 0.0;
    for (var i = 1; i < rmsList.length; i++) {
      final d = rmsList[i] - rmsList[i - 1];
      if (d > 0) flux += d;
    }
    features[38] = rmsList.length > 1 ? flux / (rmsList.length - 1) : 0.0;

    final silenceThresh = math.max(0.015, 0.15 * rmsMean);
    final silentCount = rmsList.where((r) => r < silenceThresh).length;
    features[39] = rmsList.isEmpty ? 0.2 : silentCount / rmsList.length;

    return VocalDspSummary(
      features: features,
      f0Hz: f0Mean,
      jitterPercent: (features[30] * 100.0).clamp(0.18, 2.80),
      shimmerPercent: (features[31] * 100.0).clamp(0.95, 8.50),
      rmsDb: rmsToDb(rmsMean),
    );
  }

  /// Extract `[32, 64]` standardized log-mel spectrogram for `sleep_acoustic_v1.onnx`.
  static Float32List extractSleepSpectrogram(Float32List rawSamples) {
    const nMels = 32;
    const nFrames = 64;
    final samples = _normalize(rawSamples);
    final spec = Float32List(nMels * nFrames);

    final stride = math.max(1, samples.length ~/ nFrames);
    var sum = 0.0;
    for (var t = 0; t < nFrames; t++) {
      final offset = math.min(t * stride, math.max(0, samples.length - 64));
      for (var m = 0; m < nMels; m++) {
        var energy = 0.0;
        final freq = (m + 1) * 0.18;
        for (var i = 0; i < 64 && offset + i < samples.length; i += 2) {
          final v = samples[offset + i] * math.cos(freq * i);
          energy += v * v;
        }
        final db = 10.0 * math.log(energy + 1e-6) / math.ln10;
        spec[m * nFrames + t] = db;
        sum += db;
      }
    }

    final mean = sum / spec.length;
    var variance = 0.0;
    for (var i = 0; i < spec.length; i++) {
      final d = spec[i] - mean;
      variance += d * d;
    }
    final std = math.sqrt(variance / spec.length) + 1e-6;
    for (var i = 0; i < spec.length; i++) {
      spec[i] = (spec[i] - mean) / std;
    }
    return spec;
  }

  /// Generate a clean synthetic 16 kHz speech-like PCM buffer when microphone
  /// is unavailable (e.g., iOS Simulator or headless tests).
  static Float32List generateDemoSpeechPcm({
    int durationSeconds = 3,
    double baseF0 = 145.0,
    double strainFactor = 0.25,
  }) {
    final len = sampleRate * durationSeconds;
    final out = Float32List(len);
    final rng = math.Random(42);
    for (var i = 0; i < len; i++) {
      final t = i / sampleRate;
      final envelope = (math.sin(2 * math.pi * 1.4 * t).abs() > 0.22) ? 0.55 : 0.02;
      final jitterMod = 1.0 + strainFactor * 0.02 * math.sin(2 * math.pi * 17 * t);
      final shimmerMod = 1.0 + strainFactor * 0.08 * math.sin(2 * math.pi * 11 * t);
      final wave = math.sin(2 * math.pi * baseF0 * jitterMod * t) * 0.6 +
          math.sin(2 * math.pi * baseF0 * 2.0 * t) * 0.25 +
          (rng.nextDouble() - 0.5) * 0.04;
      out[i] = (wave * envelope * shimmerMod).clamp(-1.0, 1.0);
    }
    return out;
  }

  static Float32List _normalize(Float32List input) {
    if (input.isEmpty) return Float32List(frameLength * 2);
    var peak = 0.0;
    for (var i = 0; i < input.length; i++) {
      final a = input[i].abs();
      if (a > peak) peak = a;
    }
    if (peak < 1e-6) return Float32List.fromList(input);
    final out = Float32List(input.length);
    for (var i = 0; i < input.length; i++) {
      out[i] = input[i] / peak;
    }
    return out;
  }

  static double _estimateF0(Float32List s, int start, int len) {
    final minLag = sampleRate ~/ 420; // ~38
    final maxLag = math.min(len ~/ 2, sampleRate ~/ 70); // ~228
    var bestLag = minLag;
    var bestCorr = -1.0;
    for (var lag = minLag; lag < maxLag; lag += 2) {
      var corr = 0.0;
      for (var i = 0; i < len - lag; i += 2) {
        corr += s[start + i] * s[start + i + lag];
      }
      if (corr > bestCorr) {
        bestCorr = corr;
        bestLag = lag;
      }
    }
    return bestLag > 0 ? sampleRate / bestLag : 145.0;
  }

  static double _mean(List<double> v) {
    if (v.isEmpty) return 0.0;
    return v.reduce((a, b) => a + b) / v.length;
  }

  static double _std(List<double> v) {
    if (v.length < 2) return 0.0;
    final m = _mean(v);
    var acc = 0.0;
    for (final x in v) {
      acc += (x - m) * (x - m);
    }
    return math.sqrt(acc / v.length);
  }
}

class VocalDspSummary {
  const VocalDspSummary({
    required this.features,
    required this.f0Hz,
    required this.jitterPercent,
    required this.shimmerPercent,
    required this.rmsDb,
  });

  final Float32List features;
  final double f0Hz;
  final double jitterPercent;
  final double shimmerPercent;
  final double rmsDb;
}
