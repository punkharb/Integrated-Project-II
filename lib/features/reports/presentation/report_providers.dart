import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/report_firestore_datasource.dart';

part 'report_providers.g.dart';

@Riverpod(keepAlive: true)
ReportFirestoreDatasource reportDatasource(ReportDatasourceRef ref) =>
    ReportFirestoreDatasource();
