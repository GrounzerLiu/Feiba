import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

/// TiebaLite LoginPage 使用的登录地址（passport 登录后跳回 tieba mine 页并下发 BDUSS）。
const String tiebaLoginUrl = 'https://wappass.baidu.com/passport?login&u=https%3A%2F%2Ftieba.baidu.com%2Findex%2Ftbwise%2Fmine';

/// 备用登录入口：wappass 主框架加载失败时切到 passport 网页版。
const String tiebaLoginFallbackUrl = 'https://passport.baidu.com/v2/?login&tpl=tb&u=https%3A%2F%2Ftieba.baidu.com%2Findex%2Ftbwise%2Fmine';

/// 从 Cookie 列表中提取 BDUSS/STOKEN；没有 BDUSS 返回 null。
({String bduss, String stoken})? extractTiebaLoginCookies(List<Cookie> cookies) {
  String? bduss;
  String? stoken;
  for (final cookie in cookies) {
    if (cookie.name == 'BDUSS') bduss = cookie.value?.toString() ?? '';
    if (cookie.name == 'STOKEN') stoken = cookie.value?.toString() ?? '';
  }
  if (bduss == null || bduss.isEmpty) return null;
  return (bduss: bduss, stoken: stoken ?? '');
}

/// 网页登录页：内嵌贴吧登录页（Windows 上为 WebView2），登录成功后自动读 Cookie 返回。
class TiebaLoginPage extends StatefulWidget {
  const TiebaLoginPage({super.key});

  @override
  State<TiebaLoginPage> createState() => _TiebaLoginPageState();
}

class _TiebaLoginPageState extends State<TiebaLoginPage> {
  Timer? _timer;
  bool _checking = false;
  bool _finished = false;
  InAppWebViewController? _controller;
  bool _loadFailed = false;
  String _errorDescription = '';
  bool _triedFallback = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      unawaited(_tryFinish());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _handleError(InAppWebViewController controller, WebResourceRequest request, WebResourceError error) {
    if (request.isForMainFrame == false) return;
    if (!_triedFallback) {
      _triedFallback = true;
      unawaited(controller.loadUrl(urlRequest: URLRequest(url: WebUri(tiebaLoginFallbackUrl))));
      return;
    }
    if (mounted) {
      setState(() {
        _loadFailed = true;
        _errorDescription = error.description;
      });
    }
  }

  Future<void> _tryFinish() async {
    if (_checking || _finished || !mounted) return;
    _checking = true;
    try {
      final manager = CookieManager.instance();
      final cookies = <Cookie>[];
      for (final host in const <String>['https://tieba.baidu.com', 'https://wappass.baidu.com', 'https://passport.baidu.com']) {
        try {
          cookies.addAll(await manager.getCookies(url: WebUri(host)));
        } catch (_) {
          // 单个域名读取失败不影响其余域名。
        }
      }
      final credentials = extractTiebaLoginCookies(cookies);
      if (credentials != null && mounted) {
        _finished = true;
        _timer?.cancel();
        Navigator.of(context).pop(credentials);
      }
    } catch (_) {
      // WebView 平台不支持读 Cookie 时保持等待，用户可返回改手动填写。
    } finally {
      _checking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('登录贴吧')),
      body: Column(
        children: <Widget>[
          Expanded(
            child: Stack(
              children: <Widget>[
                InAppWebView(
                  initialUrlRequest: URLRequest(url: WebUri(tiebaLoginUrl)),
                  initialSettings: InAppWebViewSettings(
                    javaScriptEnabled: true,
                    domStorageEnabled: true,
                    userAgent: 'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36',
                  ),
                  onWebViewCreated: (controller) {
                    _controller = controller;
                  },
                  onLoadStart: (controller, url) {
                    if (_loadFailed && mounted) {
                      setState(() => _loadFailed = false);
                    }
                  },
                  onLoadStop: (controller, url) {
                    unawaited(_tryFinish());
                  },
                  onReceivedError: _handleError,
                ),
                if (_loadFailed)
                  Positioned.fill(
                    child: ColoredBox(
                      color: scheme.surface,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(Icons.cloud_off_outlined, size: 48, color: scheme.onSurfaceVariant),
                              const SizedBox(height: 16),
                              Text('登录页加载失败', style: Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 8),
                              Text(_errorDescription, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                              const SizedBox(height: 20),
                              Wrap(
                                spacing: 12,
                                children: <Widget>[
                                  FilledButton(
                                    onPressed: () {
                                      setState(() => _loadFailed = false);
                                      unawaited(_controller?.reload() ?? Future<void>.value());
                                    },
                                    child: const Text('重试'),
                                  ),
                                  FilledButton.tonal(
                                    onPressed: () {
                                      setState(() => _loadFailed = false);
                                      unawaited(_controller?.loadUrl(urlRequest: URLRequest(url: WebUri(tiebaLoginFallbackUrl))) ?? Future<void>.value());
                                    },
                                    child: const Text('备用登录页'),
                                  ),
                                  TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('返回')),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            color: scheme.surfaceContainerHighest,
            child: Text('在上方页面完成登录（扫码或密码均可），成功后会自动获取 BDUSS 并返回。', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}
