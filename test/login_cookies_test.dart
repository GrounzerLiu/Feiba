import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:feiba/pages/login_page.dart';

void main() {
  test('extracts bduss and stoken from cookies', () {
    final credentials = extractTiebaLoginCookies(<Cookie>[Cookie(name: 'OTHER', value: 'x'), Cookie(name: 'BDUSS', value: 'B123'), Cookie(name: 'STOKEN', value: 'S456')]);
    expect(credentials?.bduss, 'B123');
    expect(credentials?.stoken, 'S456');
  });

  test('returns null when bduss missing', () {
    expect(extractTiebaLoginCookies(<Cookie>[Cookie(name: 'STOKEN', value: 'S')]), isNull);
  });

  test('stoken defaults to empty when absent', () {
    final credentials = extractTiebaLoginCookies(<Cookie>[Cookie(name: 'BDUSS', value: 'B')]);
    expect(credentials?.bduss, 'B');
    expect(credentials?.stoken, '');
  });
}
