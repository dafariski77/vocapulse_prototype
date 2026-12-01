enum VocalStrainTier { optimalBaseline, elevatedStrain, highStressFatigue }

enum SleepAcousticClass { normalBreathing, snoring, apneaEvent, ambientNoise }

class VocalCheckInResult {
  const VocalCheckInResult({
    required this.timestampLabel,
    required this.jitterPercent,
    required this.shimmerPercent,
    required this.f0Hz,
    required this.fatigueProbability,
    required this.tier,
    required this.inferenceMs,
    required this.usedLiveOnnx,
  });

  final String timestampLabel;
  final double jitterPercent;
  final double shimmerPercent;
  final double f0Hz;
  final double fatigueProbability;
  final VocalStrainTier tier;
  final double inferenceMs;
  final bool usedLiveOnnx;
}

class SleepEventResult {
  const SleepEventResult({
    required this.predictedClass,
    required this.confidence,
    required this.inferenceMs,
    required this.usedLiveOnnx,
  });

  final SleepAcousticClass predictedClass;
  final double confidence;
  final double inferenceMs;
  final bool usedLiveOnnx;
}

class SleepAcousticSummary {
  const SleepAcousticSummary({
    required this.dateRangeLabel,
    required this.ahiEventsPerHour,
    required this.snoringMinutes,
    required this.apneaPauseCount,
    required this.batteryUsedPercent,
    required this.sleepHours,
    required this.timelineBins,
  });

  final String dateRangeLabel;
  final double ahiEventsPerHour;
  final int snoringMinutes;
  final int apneaPauseCount;
  final double batteryUsedPercent;
  final double sleepHours;
  /// 36 discrete 12-minute bins: 0=breathing, 1=snoring, 2=apnea, 3=quiet
  final List<int> timelineBins;
}

enum RecoveryActionStatus { pending, blocked, snoozed }

class RecoveryProposal {
  const RecoveryProposal({
    required this.slotLabel,
    required this.reasoning,
    required this.burnoutScore,
    required this.status,
  });

  final String slotLabel;
  final String reasoning;
  final double burnoutScore;
  final RecoveryActionStatus status;

  RecoveryProposal copyWith({
    String? slotLabel,
    String? reasoning,
    double? burnoutScore,
    RecoveryActionStatus? status,
  }) {
    return RecoveryProposal(
      slotLabel: slotLabel ?? this.slotLabel,
      reasoning: reasoning ?? this.reasoning,
      burnoutScore: burnoutScore ?? this.burnoutScore,
      status: status ?? this.status,
    );
  }
}
