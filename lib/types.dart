import 'core/enums.dart';
import 'shared/utilities.dart';

/// Data model for course class
class ImportData {
  final String courseClassCode;
  final String courseId;
  final String courseName;
  final List<String> studentIds;
  final List<String> studentNames;
  late final List<String> studentEmails;

  ImportData({
    required this.courseClassCode,
    required this.courseId,
    required this.courseName,
    required this.studentIds,
    required this.studentNames,
    List<String>? studentEmails,
  }) : studentEmails =
           studentEmails ??
           autoStudentEmails(
             studentNames: studentNames,
             studentIds: studentIds,
           );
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

  /// Get the tier (1, 0, -1 or -2) of a student from their
  /// [attendendanceStatus] in session order.
  ///
  /// Tier `i` is violated when the number of absences, the longest absence
  /// streak or the longest late streak reaches its `i`-th count.
  /// [AttendanceStatus.unknown] sessions are skipped, and other statuses
  /// break the streaks.
  int getTier({required List<AttendanceStatus> attendendanceStatus}) {
    var absentCount = 0;
    var absentStreak = 0;
    var maxAbsentStreak = 0;
    var lateStreak = 0;
    var maxLateStreak = 0;
    for (final status in attendendanceStatus) {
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

    var tier = 1;
    for (var i = 0; i < 3; i++) {
      if (reaches(absentCounts, i, absentCount) ||
          reaches(consecutiveAbsentCounts, i, maxAbsentStreak) ||
          reaches(consecutiveLates, i, maxLateStreak)) {
        tier--;
      }
    }
    return tier;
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

  double score(int contributionCount) {
    if (contributionCount >= secondTierRequirement) {
      return 1;
    }
    if (contributionCount >= firstTierRequirement) {
      return 0.5;
    }
    return 0.0;
  }
}
