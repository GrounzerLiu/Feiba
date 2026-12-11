import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'login_page.dart';

/// 手动填写 BDUSS/STOKEN 并连接：对话框收集凭据后走 connectRemote 并提示结果。
Future<void> editAccountManually(BuildContext context, FeibaState state) async {
  final bdussController = TextEditingController(text: state.bduss);
  final stokenController = TextEditingController(text: state.stoken);
  final messenger = ScaffoldMessenger.of(context);
  final result = await showDialog<({String bduss, String stoken})>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('连接贴吧账号'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(controller: bdussController, decoration: const InputDecoration(labelText: 'BDUSS'), maxLines: 2),
          const SizedBox(height: 12),
          TextField(controller: stokenController, decoration: const InputDecoration(labelText: 'STOKEN（可选）'), maxLines: 2),
          const SizedBox(height: 8),
          const Align(alignment: Alignment.centerLeft, child: Text('从浏览器登录贴吧后复制对应 Cookie 填入。保存在本机应用数据中，退出登录时清除。', style: TextStyle(fontSize: 12))),
        ],
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('取消')),
        FilledButton(onPressed: () => Navigator.of(context).pop((bduss: bdussController.text, stoken: stokenController.text)), child: const Text('保存并连接')),
      ],
    ),
  );
  bdussController.dispose();
  stokenController.dispose();
  if (result == null) return;
  final connected = await state.connectRemote(bdussInput: result.bduss, stokenInput: result.stoken);
  messenger.showSnackBar(SnackBar(content: Text(connected ? '已连接，推荐流已切换为真实数据' : '连接失败：${state.remoteError ?? ''}')));
}

/// 网页登录：打开内嵌登录页，拿到 BDUSS/STOKEN 后自动连接。
Future<void> loginWithWebView(BuildContext context, FeibaState state) async {
  final messenger = ScaffoldMessenger.of(context);
  final credentials = await Navigator.of(context).push<({String bduss, String stoken})>(
    MaterialPageRoute<({String bduss, String stoken})>(builder: (_) => const TiebaLoginPage()),
  );
  if (credentials == null) return;
  final connected = await state.connectRemote(bdussInput: credentials.bduss, stokenInput: credentials.stoken);
  messenger.showSnackBar(SnackBar(content: Text(connected ? '已登录并连接，推荐流已切换为真实数据' : '已获取登录信息但连接失败：${state.remoteError ?? ''}')));
}

/// 登录方式选择：网页登录（自动获取 BDUSS）或手动填写。
Future<void> showAccountLoginOptions(BuildContext context, FeibaState state) async {
  final choice = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('连接贴吧账号'),
      children: <Widget>[
        SimpleDialogOption(onPressed: () => Navigator.of(context).pop('webview'), child: const Text('网页登录（自动获取 BDUSS）')),
        SimpleDialogOption(onPressed: () => Navigator.of(context).pop('manual'), child: const Text('手动填写 BDUSS/STOKEN')),
      ],
    ),
  );
  if (choice == null || !context.mounted) return;
  if (choice == 'webview') {
    await loginWithWebView(context, state);
  } else {
    await editAccountManually(context, state);
  }
}
