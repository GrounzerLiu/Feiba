import 'dart:convert';

import 'package:crypto/crypto.dart';

/// TiebaLite 签名密钥，写在 RetrofitTiebaApi.kt 中：SortAndSignInterceptor('tiebaclient!!!')。
const String tiebaSignSecret = 'tiebaclient!!!';

String tiebaMd5Hex(String input) => md5.convert(utf8.encode(input)).toString();

/// 对表单参数排序并签名（对照 SortAndSignInterceptor 的 FormBody 分支）：
/// 把全部键值拼成 key=value 后按字符串排序，无分隔拼接，再 MD5(拼接结果 + 密钥)。
Map<String, String> signTiebaParams(Map<String, String> params) {
  final pairs = params.entries.map((entry) => '${entry.key}=${entry.value}').toList()..sort();
  final sign = tiebaMd5Hex('${pairs.join()}$tiebaSignSecret');
  return <String, String>{...params, 'sign': sign};
}
