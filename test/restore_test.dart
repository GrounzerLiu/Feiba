import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:feiba/app.dart';
import 'package:feiba/state/app_state.dart';

void main() {
  testWidgets('restores saved bduss and uid on startup', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{'feiba_bduss': 'SAVEDBDUSS', 'feiba_stoken': 'SAVEDSTOKEN', 'feiba_uid': '777'});
    await tester.pumpWidget(const FeibaApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final element = tester.element(find.byType(MaterialApp));
    final state = FeibaScope.of(element);
    expect(state.bduss, 'SAVEDBDUSS');
    expect(state.uid, '777');
  });
}
