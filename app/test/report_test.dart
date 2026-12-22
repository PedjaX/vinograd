import 'package:flutter_test/flutter_test.dart';
import 'package:vinograd/data/remote_repository.dart';
import 'package:vinograd/data/repository.dart';

void main() {
  test('izveštaj za organsku kontrolu je na serveru, na jeziku aplikacije', () {
    final repo = RemoteRepository(Uri.parse('https://primer.rs/'));
    expect(repo.organicReportUri('sr').toString(), 'https://primer.rs/api/report/organic?lang=sr-Latn');
    expect(repo.organicReportUri('en').toString(), 'https://primer.rs/api/report/organic?lang=en');
    expect(SampleRepository().organicReportUri('sr'), isNull);
  });
}
