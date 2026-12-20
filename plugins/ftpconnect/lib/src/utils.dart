import 'dart:async';

class Utils {
  Utils._();

  static int parsePort(String response, bool isIPV6) {
    return isIPV6 ? parsePortEPSV(response) : parsePortPASV(response);
  }

  /// Parse the Passive Mode Port from the Servers [sResponse]
  /// port format (|||xxxxx|)
  ///
  /// ZenFile 补丁（2026-12-20）：用正则直接抓 `|||port|`，同时兼容标准
  /// `229 Entering Extended Passive Mode (|||6446|)` 与无括号变体。
  static int parsePortEPSV(String sResponse) {
    final match = RegExp(r'\|\|\|(\d+)\|').firstMatch(sResponse);
    if (match == null) {
      throw FormatException('Invalid EPSV response: $sResponse');
    }
    return int.parse(match.group(1)!);
  }

  /// Parse the Passive Mode Port from the Servers [sResponse]
  /// format 227 Entering Passive Mode (192,168,8,36,8,75).
  ///
  /// ZenFile 补丁（2026-12-20）：兼容无括号格式。老服务器（IIS / Serv-U /
  /// 路由器内置）常回 `227 Entering Passive Mode 192,168,1,5,19,137`，
  /// 原实现强依赖括号，无括号时 substring(0, -1) 直接抛 RangeError → 列目录失败。
  static int parsePortPASV(String sResponse) {
    final match = RegExp(
      r'(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})',
    ).firstMatch(sResponse);
    if (match == null) {
      throw FormatException('Invalid PASV response: $sResponse');
    }
    final iPort1 = int.parse(match.group(5)!);
    final iPort2 = int.parse(match.group(6)!);
    return (iPort1 * 256) + iPort2;
  }

  ///retry a function [retryCount] times, until exceed [retryCount] or execute the function successfully
  ///Return true if the future executed successfully , false other wises
  static Future<bool> retryAction(
      FutureOr<bool> Function() action, retryCount) async {
    int lAttempts = 1;
    bool result = true;
    await Future.doWhile(() async {
      try {
        result = await action();
        //if there is no exception we exit the loop (return false to exit)
        return false;
      } catch (e) {
        if (lAttempts++ >= retryCount) {
          rethrow;
        }
      }
      //return true to loop again
      return true;
    });
    return result;
  }
}
