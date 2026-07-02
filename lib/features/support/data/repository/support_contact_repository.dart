import 'package:opassage/features/support/data/datasource/support_contact_remote_datasource.dart';
import 'package:opassage/features/support/domain/models/support_contact.dart';

class SupportContactRepository {
  final SupportContactRemoteDatasource _datasource;

  SupportContactRepository(this._datasource);

  Future<SupportContact> getSupportContact() async {
    final json = await _datasource.getSupportContact();
    return SupportContact(
      phoneNumber: json['phoneNumber']?.toString(),
      email: json['email']?.toString(),
      whatsappNumber: json['whatsappNumber']?.toString(),
    );
  }
}
