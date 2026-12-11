import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:feiba/app.dart';
import 'package:feiba/repositories/tieba_repository.dart';

void main() {
  testWidgets('shows home feed with seeded threads', (tester) async {
    await tester.pumpWidget(FeibaApp(repository: SeedTiebaRepository()));
    await tester.pump();

    expect(find.text('首页'), findsWidgets);
    expect(find.text('动态'), findsWidgets);
    expect(find.text('消息'), findsWidgets);
    expect(find.text('我'), findsWidgets);
    expect(find.text('搜索吧、主题帖和用户'), findsOneWidget);
    expect(find.byType(GridView), findsWidgets);
  });

  testWidgets('home followed forum grid opens forum detail', (tester) async {
    await tester.pumpWidget(FeibaApp(repository: SeedTiebaRepository()));
    await tester.pump();

    expect(find.text('签到'), findsNothing);
    await tester.tap(find.text('技术分享吧'));
    await tester.pumpAndSettle();

    expect(find.text('签到'), findsOneWidget);
    expect(find.text('技术分享吧'), findsWidgets);
  });

  testWidgets('reply flow appends a reply on thread page', (tester) async {
    await tester.pumpWidget(FeibaApp(repository: SeedTiebaRepository()));
    await tester.pump();

    await tester.tap(find.text('动态').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('推荐'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Flutter 3.x 状态管理选型记录：先别急着上框架'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flutter 3.x 状态管理选型记录：先别急着上框架'));
    await tester.pumpAndSettle();

    expect(find.text('共 3 条回复'), findsOneWidget);

    await tester.tap(find.text('写下你的回复…'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '这是测试回复内容');
    await tester.tap(find.text('发送'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('共 4 条回复'), findsOneWidget);

    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pump();
    }

    expect(find.text('这是测试回复内容'), findsWidgets);
  });
}
