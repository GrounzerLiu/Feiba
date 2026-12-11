import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'signing.dart';

/// 贴吧接口异常：网络失败、HTTP 状态异常或响应 error_code 非 0 时抛出。
class TiebaApiException implements Exception {
  TiebaApiException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'TiebaApiException($code): $message';
}

/// 本地生成的设备标识，对应 TiebaLite 里的 CuidUtils / UIDUtil / ClientUtils。
/// 每次连接账号时生成一组，仅用于接口公共参数，不落盘。
class TiebaDeviceIds {
  TiebaDeviceIds({
    required this.cuid,
    required this.cuidGalaxy2,
    required this.androidId,
    required this.baiduid,
    required this.c3Aid,
    required this.sampleId,
    required this.clientId,
    required this.oaidJson,
    required this.firstInstallTimeMs,
  });

  factory TiebaDeviceIds.generate({Random? random}) {
    final rnd = random ?? Random.secure();
    String hex(int length) {
      const chars = '0123456789abcdef';
      return List<String>.generate(length, (_) => chars[rnd.nextInt(chars.length)]).join();
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    return TiebaDeviceIds(
      cuid: hex(32),
      cuidGalaxy2: hex(32),
      androidId: base64Encode(utf8.encode(hex(16))),
      baiduid: hex(32).toUpperCase(),
      c3Aid: hex(32),
      sampleId: nowMs.toString(),
      clientId: hex(32),
      oaidJson: jsonEncode(<String, String>{'oaid': hex(32)}),
      firstInstallTimeMs: nowMs,
    );
  }

  final String cuid;
  final String cuidGalaxy2;
  final String androidId;
  final String baiduid;
  final String c3Aid;
  final String sampleId;
  final String clientId;
  final String oaidJson;
  final int firstInstallTimeMs;
}

/// 贴吧官方 JSON 接口客户端：公共参数 + 排序签名 + BDUSS/STOKEN 鉴权。
/// 对照 TiebaLite 的 RetrofitTiebaApi.OFFICIAL_TIEBA_API、CommonParamInterceptor
/// 与 SortAndSignInterceptor。签名在发送前对合并后的全部参数计算。
class TiebaHttpClient {
  TiebaHttpClient({
    required this.bduss,
    this.stoken = '',
    this.uid = '',
    http.Client? client,
    TiebaDeviceIds? deviceIds,
  })  : _client = client ?? http.Client(),
        deviceIds = deviceIds ?? TiebaDeviceIds.generate();

  static const String clientVersion = '12.52.1.0';
  static const String _baseUrl = 'http://c.tieba.baidu.com';
  static const String _webBaseUrl = 'https://tieba.baidu.com';

  final String bduss;
  final String stoken;

  /// 当前登录用户 uid（连接成功后由状态层回填，部分接口的 header/参数需要）。
  String uid;
  final http.Client _client;
  final TiebaDeviceIds deviceIds;

  /// OFFICIAL_TIEBA_API 的公共参数全集（设备相关项取本地生成值）。
  Map<String, String> _commonParams() {
    final now = DateTime.now();
    final nowMs = now.millisecondsSinceEpoch.toString();
    final eventDay = '${now.year}${now.month}${now.day.toString().padLeft(2, '0')}';
    return <String, String>{
      'active_timestamp': nowMs,
      'android_id': deviceIds.androidId,
      'baiduid': deviceIds.baiduid,
      'brand': 'Xiaomi',
      'cmode': '1',
      'cuid': deviceIds.cuid,
      'cuid_galaxy2': deviceIds.cuidGalaxy2,
      'cuid_gid': '',
      'event_day': eventDay,
      'extra': '',
      'first_install_time': deviceIds.firstInstallTimeMs.toString(),
      'framework_ver': '3340042',
      'from': 'tieba',
      'is_teenager': '0',
      'last_update_time': deviceIds.firstInstallTimeMs.toString(),
      'mac': '02:00:00:00:00:00',
      'sample_id': deviceIds.sampleId,
      'sdk_ver': '2.34.0',
      'start_scheme': '',
      'start_type': '1',
      'swan_game_ver': '1038000',
      '_client_version': clientVersion,
      'c3_aid': deviceIds.c3Aid,
      'oaid': deviceIds.oaidJson,
      '_client_type': '2',
      '_client_id': deviceIds.clientId,
    };
  }

  /// POST 表单到 c.tieba.baidu.com，参数自动合并公共参数、鉴权参数并签名。
  Future<Map<String, dynamic>> postForm(String path, Map<String, String> params, {bool common = true, Map<String, String> headers = const <String, String>{}, bool signed = true, bool includeBduss = true, bool stParams = false}) async {
    final merged = <String, String>{if (common) ..._commonParams(), ...params};
    if (includeBduss && bduss.isNotEmpty) merged['BDUSS'] = bduss;
    if (stoken.isNotEmpty) merged['stoken'] = stoken;
    if (stParams) merged.addAll(_stParams());
    final body = signed ? signTiebaParams(merged) : merged;
    final http.Response response;
    try {
      response = await _client.post(
        Uri.parse('$_baseUrl$path'),
        headers: <String, String>{
          'User-Agent': 'bdtb for Android 12.52.1.0',
          'Content-Type': 'application/x-www-form-urlencoded',
          ...headers,
        },
        body: body,
      ).timeout(const Duration(seconds: 25));
    } catch (error) {
      throw TiebaApiException('网络请求失败：$error');
    }
    return _decode(response);
  }

  /// 获取登录态 tbs。TiebaLite 内部来自 LoginInfo.tbs，这里走网页端只读接口。
  Future<String> fetchTbs() async {
    if (bduss.isEmpty) return '';
    try {
      final response = await _client.get(
        Uri.parse('$_webBaseUrl/dc/common/tbs'),
        headers: <String, String>{
          'User-Agent': 'tieba/12.52.1.0',
          'Cookie': 'BDUSS=$bduss; STOKEN=$stoken',
        },
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return '';
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return decoded['tbs']?.toString() ?? '';
      }
    } catch (_) {
      return '';
    }
    return '';
  }

  /// 网页端 JSON 接口（tieba.baidu.com）：带 BDUSS Cookie，不签名（对照 WEB_TIEBA_API）。
  Future<Map<String, dynamic>> getWebJson(String path, {Map<String, String> query = const <String, String>{}}) async {
    final uri = Uri.parse('$_webBaseUrl$path').replace(queryParameters: query.isEmpty ? null : query);
    final http.Response response;
    try {
      response = await _client.get(
        uri,
        headers: <String, String>{
          'User-Agent': 'tieba/11.10.8.6',
          'Cookie': <String>['BDUSS=$bduss', if (stoken.isNotEmpty) 'STOKEN=$stoken'].join('; '),
          'Referer': 'https://tieba.baidu.com/',
        },
      ).timeout(const Duration(seconds: 25));
    } catch (error) {
      throw TiebaApiException('网络请求失败：$error');
    }
    return _decode(response);
  }

  Map<String, String> _stParams() {
    final num = 100 + Random().nextInt(750);
    if (num <= 120) return const <String, String>{'stErrorNums': '0'};
    final stSize = ((Random().nextDouble() * 8 + 0.4) * num).round().toString();
    return <String, String>{'stErrorNums': '1', 'stMethod': '1', 'stMode': '1', 'stTimesNum': '1', 'stTime': '$num', 'stSize': stSize};
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.statusCode != 200) {
      throw TiebaApiException('HTTP ${response.statusCode}', code: '${response.statusCode}');
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw TiebaApiException('响应不是 JSON');
    }
    if (decoded is Map<String, dynamic>) {
      final code = decoded['error_code']?.toString();
      if (code != null && code.isNotEmpty && code != '0') {
        throw TiebaApiException(decoded['error_msg']?.toString() ?? '接口返回错误', code: code);
      }
      return decoded;
    }
    throw TiebaApiException('响应结构不符合预期');
  }

  void close() => _client.close();
}
