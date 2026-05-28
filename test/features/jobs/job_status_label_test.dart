import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/jobs/domain/job_status.dart';

void main() {
  group('JobStatus.label', () {
    test('every status returns a non-empty label', () {
      for (final s in JobStatus.values) {
        expect(s.label, isNotEmpty);
      }
    });

    test('canonical labels', () {
      expect(JobStatus.matched.label, 'Matched');
      expect(JobStatus.inProgress.label, 'In progress');
      expect(JobStatus.done.label, 'Done');
      expect(JobStatus.cancelled.label, 'Cancelled');
    });

    test('fromId defaults to matched on unknown', () {
      expect(JobStatus.fromId(null), JobStatus.matched);
      expect(JobStatus.fromId('alien'), JobStatus.matched);
    });
  });
}
