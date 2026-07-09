import 'package:opassage/features/support/data/datasource/support_question_remote_datasource.dart';
import 'package:opassage/features/support/domain/models/support_question.dart';

class SupportQuestionRepository {
  final SupportQuestionRemoteDatasource _datasource;

  SupportQuestionRepository(this._datasource);

  Future<void> createQuestion({
    required String subject,
    required String message,
  }) {
    return _datasource.createQuestion(subject: subject, message: message);
  }

  Future<List<SupportQuestion>> getMine() async {
    final items = await _datasource.getMine();
    return items.map(SupportQuestion.fromJson).toList(growable: false);
  }

  Future<List<FaqEntry>> getFaq() async {
    final items = await _datasource.getFaq();
    return items.map(FaqEntry.fromJson).toList(growable: false);
  }
}
