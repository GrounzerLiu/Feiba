import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:url_launcher/url_launcher.dart';

/// 内置网页：标题随页面更新，更多菜单提供复制链接、在浏览器打开、刷新（对照 TiebaLite WebViewPage）。
class WebViewPage extends StatefulWidget {
  const WebViewPage({super.key, required this.initialUrl});

  final String initialUrl;

  @override
  State<WebViewPage> createState() => _WebViewPageState();
}

class _WebViewPageState extends State<WebViewPage> {
  InAppWebViewController? _controller;
  String _title = '';

  Future<void> _handleMenu(String value) async {
    final url = (await _controller?.getUrl())?.toString() ?? widget.initialUrl;
    if (!mounted) return;
    switch (value) {
      case 'copy':
        await Clipboard.setData(ClipboardData(text: url));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('链接已复制')));
        }
      case 'browser':
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      case 'refresh':
        await _controller?.reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_title.isEmpty ? '网页' : _title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: <Widget>[
          PopupMenuButton<String>(
            tooltip: '更多',
            onSelected: _handleMenu,
            itemBuilder: (context) => const <PopupMenuEntry<String>>[
              PopupMenuItem<String>(value: 'copy', child: Text('复制链接')),
              PopupMenuItem<String>(value: 'browser', child: Text('在浏览器打开')),
              PopupMenuItem<String>(value: 'refresh', child: Text('刷新')),
            ],
          ),
        ],
      ),
      body: InAppWebView(
        initialUrlRequest: URLRequest(url: WebUri(widget.initialUrl)),
        onWebViewCreated: (controller) => _controller = controller,
        onTitleChanged: (controller, title) {
          if (title != null && title.isNotEmpty && mounted) {
            setState(() => _title = title);
          }
        },
      ),
    );
  }
}
