import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:opassage/core/api/dio_provider.dart';
import 'package:opassage/features/support/data/datasource/support_question_remote_datasource.dart';
import 'package:opassage/features/support/data/repository/support_question_repository.dart';
import 'package:opassage/features/support/domain/models/support_question.dart';

final supportQuestionDatasourceProvider =
    Provider<SupportQuestionRemoteDatasource>((ref) {
  return SupportQuestionRemoteDatasource(ref.watch(dioProvider));
});

final supportQuestionRepositoryProvider =
    Provider<SupportQuestionRepository>((ref) {
  return SupportQuestionRepository(ref.watch(supportQuestionDatasourceProvider));
});

final myQuestionsProvider =
    FutureProvider.autoDispose<List<SupportQuestion>>((ref) {
  return ref.watch(supportQuestionRepositoryProvider).getMine();
});

final faqProvider = FutureProvider.autoDispose<List<FaqEntry>>((ref) {
  return ref.watch(supportQuestionRepositoryProvider).getFaq();
});
