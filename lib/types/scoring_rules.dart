import 'enums.dart';

/// The attendance and contribution scoring rules, with the date range of
/// the scored sessions.
///
/// Only sessions from [startDate] to [endDate] are scored; a `null` date
/// leaves that end of the range open. Both are `null` when the date range is
/// not limited.
typedef ScoringRules = ({
  AttendanceScoringRule attendance,
  ContributionScoringRule contribution,
  DateTime? startDate,
  DateTime? endDate,
});

typedef AttendanceStats = List<AttendanceStatus>;

/// The attendance result of a student, by the number of absences in the
/// university's regulation:
///
/// | Absences | 0 | 1-2 | 3-4 | >= 5 |
/// |----------|---|-----|-----|------|
/// | Score    | 1 | 0   | -1  | -2   |
///
/// These are "logical" absences given by the [AttendanceScoringRule], not the
/// number of missed sessions.
enum AttendanceTier {
  noPenalty,
  absent1,
  absent2,
  absent3,
  absent4,
  absent5;

  /// The number of logical absences of this tier.
  int get absentCount => switch (this) {
    noPenalty => 0,
    absent1 => 1,
    absent2 => 2,
    absent3 => 3,
    absent4 => 4,
    absent5 => 5,
  };

  /// The attendance score of this tier.
  int get toScore => switch (this) {
    noPenalty => 1,
    absent1 || absent2 => 0,
    absent3 || absent4 => -1,
    absent5 => -2,
  };
}

/// The contribution result of a student, which is the highest requirement
/// of the [ContributionScoringRule] that is met.
enum ContributionTier {
  none,
  first,
  second;

  /// The contribution score of this tier.
  double get toScore => switch (this) {
    none => 0.0,
    first => 0.5,
    second => 1.0,
  };
}

/// Luật tính điểm chuyên cần
/// Các tier bao gồm:
///     1, 0, -1, -2
/// Mỗi lần vi phạm một tier sẽ bị đẩy xuống một mức
/// Vi phạm 1 tier tức là hoặc:
///     - số lần nghỉ *liên tiếp* quá mức cho phép
///     - số lần nghỉ quá mức cho phép
class AttendanceScoringRule {
  final List<int> consecutiveAbsentCounts;
  final List<int> consecutiveLates;
  final List<int> absentCounts;

  const AttendanceScoringRule({
    required this.absentCounts,
    required this.consecutiveLates,
    required this.consecutiveAbsentCounts,
  }) : assert(absentCounts.length <= 3 && consecutiveAbsentCounts.length <= 3);

  /// [2, 3, 4]
  /// [3, 4, 5]
  factory AttendanceScoringRule.defaultRule() {
    return AttendanceScoringRule(
      absentCounts: [3, 4, 5],
      consecutiveLates: [3, 4, 5],
      consecutiveAbsentCounts: [2, 3, 4],
    );
  }

  /// Get the [AttendanceTier] of a student from their [attendanceStatus] in
  /// session order.
  ///
  /// Tier `i` is violated when the number of absences, the longest absence
  /// streak or the longest late streak reaches its `i`-th count.
  /// [AttendanceStatus.unknown] sessions are skipped, and other statuses
  /// break the streaks.
  ///
  /// Each violated tier lowers the score by one, so the result is the lowest
  /// number of absences that has the score.
  AttendanceTier getTier({required List<AttendanceStatus> attendanceStatus}) {
    var absentCount = 0;
    var absentStreak = 0;
    var maxAbsentStreak = 0;
    var lateStreak = 0;
    var maxLateStreak = 0;
    for (final status in attendanceStatus) {
      switch (status) {
        case AttendanceStatus.unknown:
          continue;
        case AttendanceStatus.absent:
          absentCount++;
          absentStreak++;
        case AttendanceStatus.late:
          lateStreak++;
          absentStreak = 0;
        case AttendanceStatus.present:
          absentStreak = 0;
          lateStreak = 0;
        case AttendanceStatus.excused:
      }
      if (absentStreak > maxAbsentStreak) maxAbsentStreak = absentStreak;
      if (lateStreak > maxLateStreak) maxLateStreak = lateStreak;
    }

    /// Whether [value] reaches the [i]-th count of [counts].
    bool reaches(List<int> counts, int i, int value) {
      return i < counts.length && value >= counts[i];
    }

    var violatedTiers = 0;
    for (var i = 0; i < 3; i++) {
      if (reaches(absentCounts, i, absentCount) ||
          reaches(consecutiveAbsentCounts, i, maxAbsentStreak) ||
          reaches(consecutiveLates, i, maxLateStreak)) {
        violatedTiers++;
      }
    }
    return switch (violatedTiers) {
      0 => AttendanceTier.noPenalty,
      1 => AttendanceTier.absent1,
      2 => AttendanceTier.absent3,
      _ => AttendanceTier.absent5,
    };
  }
}

/// Luật tính điểm chuyên cần
/// - Số lần lên bảng >= tier 1 thì được 0.5
/// - Số lần lên bảng >= tier 2 thì được 1.0
class ContributionScoringRule({
  required final int firstTierRequirement,
  required final int secondTierRequirement,
}) {
  factory ContributionScoringRule.strict() =>
      .new(firstTierRequirement: 1, secondTierRequirement: 3);
  factory ContributionScoringRule.relax() =>
      .new(firstTierRequirement: 1, secondTierRequirement: 2);

  /// Get the [ContributionTier] of a student from their total number of
  /// contributions.
  ContributionTier getTier(int contributionCount) {
    if (contributionCount >= secondTierRequirement) {
      return ContributionTier.second;
    }
    if (contributionCount >= firstTierRequirement) {
      return ContributionTier.first;
    }
    return ContributionTier.none;
  }
}
