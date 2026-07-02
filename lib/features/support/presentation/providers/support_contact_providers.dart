import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/features/support/data/datasource/support_contact_remote_datasource.dart';
import 'package:opassage/features/support/data/repository/support_contact_repository.dart';
import 'package:opassage/features/support/domain/models/support_contact.dart';

final supportContactDatasourceProvider =
    Provider<SupportContactRemoteDatasource>((ref) {
  return SupportContactRemoteDatasource(ref.watch(dioProvider));
});

final supportContactRepositoryProvider =
    Provider<SupportContactRepository>((ref) {
  return SupportContactRepository(ref.watch(supportContactDatasourceProvider));
});

final supportContactProvider =
    FutureProvider.autoDispose<SupportContact>((ref) {
  return ref.watch(supportContactRepositoryProvider).getSupportContact();
});
