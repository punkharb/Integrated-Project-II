import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/report_firestore_datasource.dart';
import '../data/report_repository_impl.dart';
import '../domain/report_repository.dart';

part 'report_providers.g.dart';

@Riverpod(keepAlive: true)
ReportFirestoreDatasource reportDatasource(ReportDatasourceRef ref) =>
    ReportFirestoreDatasource();

@Riverpod(keepAlive: true)
ReportRepository reportRepository(ReportRepositoryRef ref) =>
    ReportRepositoryImpl(ds: ref.watch(reportDatasourceProvider));
