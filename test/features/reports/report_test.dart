import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/reports/domain/report.dart';

void main() {
  group('ReportReason', () {
    test('id round-trip via name', () {
      for (final r in ReportReason.values) {
        expect(ReportReason.values.byName(r.id), r);
      }
    });

    test('label is human readable for every reason', () {
      for (final r in ReportReason.values) {
        expect(r.label, isNotEmpty);
      }
      expect(ReportReason.scam.label, 'Suspected scam');
      expect(ReportReason.notAsDescribed.label, 'Item not as described');
      expect(ReportReason.harassment.label, 'Harassment or abuse');
      expect(ReportReason.unsafe.label, 'Unsafe repair / safety');
      expect(ReportReason.spam.label, 'Spam or duplicate post');
      expect(ReportReason.other.label, 'Something else');
    });
  });

  group('NewReport', () {
    test('stores required + optional fields', () {
      const r = NewReport(
        reason: ReportReason.scam,
        details: 'looks fake',
        subjectUid: 'u1',
        postId: 'p1',
      );
      expect(r.reason, ReportReason.scam);
      expect(r.details, 'looks fake');
      expect(r.subjectUid, 'u1');
      expect(r.postId, 'p1');
    });

    test('subjectUid / postId default to null', () {
      const r = NewReport(reason: ReportReason.other, details: 'x');
      expect(r.subjectUid, isNull);
      expect(r.postId, isNull);
    });
  });
}
