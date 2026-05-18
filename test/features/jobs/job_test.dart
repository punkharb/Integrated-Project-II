import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/jobs/domain/job.dart';
import 'package:repairapp/features/jobs/domain/job_status.dart';

void main() {
  group('Job', () {
    test('bothConfirmed true only when both flags set', () {
      Job make(bool c, bool m) => Job(
        id: 'a',
        postId: 'p',
        customerUid: 'cu',
        mechanicUid: 'mu',
        title: 't',
        agreedPrice: 50,
        status: JobStatus.inProgress,
        customerConfirmedDone: c,
        mechanicConfirmedDone: m,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );
      expect(make(false, false).bothConfirmed, false);
      expect(make(true, false).bothConfirmed, false);
      expect(make(false, true).bothConfirmed, false);
      expect(make(true, true).bothConfirmed, true);
    });
  });

  group('JobStatus', () {
    test('id round-trip', () {
      for (final s in JobStatus.values) {
        expect(JobStatus.fromId(s.id), s);
      }
    });
  });
}
