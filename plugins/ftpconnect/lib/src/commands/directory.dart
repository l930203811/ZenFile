import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:charset/charset.dart';

import '../ftp_entry.dart';
import '../ftp_exceptions.dart';
import '../ftp_reply.dart';
import '../ftp_socket.dart';
import '../ftpconnect_base.dart';
import '../utils.dart';

class FTPDirectory {
  final FTPSocket _socket;

  FTPDirectory(this._socket);

  Future<bool> makeDirectory(String sName) async {
    FTPReply sResponse = await (_socket.sendCommand('MKD $sName'));

    return sResponse.isSuccessCode();
  }

  Future<bool> deleteEmptyDirectory(String? sName) async {
    FTPReply sResponse = await (_socket.sendCommand('rmd $sName'));

    return sResponse.isSuccessCode();
  }

  Future<bool> changeDirectory(String? sName) async {
    if (sName == null || sName.isEmpty) return false;
    // ZenFile 补丁（2026-12-20）：含空格路径必须加引号，否则 My Docs /
    // Program Files 这类目录的 CWD 会被服务器当成多个参数而失败。
    final quoted = sName.contains(RegExp(r'\s'))
        ? '"${sName.replaceAll('"', '\\"')}"'
        : sName;
    FTPReply sResponse = await (_socket.sendCommand('CWD $quoted'));

    return sResponse.isSuccessCode();
  }

  Future<String> currentDirectory() async {
    FTPReply sResponse = await _socket.sendCommand('PWD');
    if (!sResponse.isSuccessCode()) {
      throw FTPConnectException(
          'Failed to get current working directory', sResponse.message);
    }

    int iStart = sResponse.message.indexOf('"') + 1;
    int iEnd = sResponse.message.lastIndexOf('"');

    return sResponse.message.substring(iStart, iEnd);
  }

  /// 列目录，带 MLSD → LIST 永久降级重试（ZenFile 补丁 2026-12-20）。
  ///
  /// FEAT 探测可能不准：少数服务器 FEAT 声称支持 MLSD，实际列目录时回 500。
  /// 首次失败后把命令永久降为 LIST 并重试一次；只降不升，避免来回切死循环。
  Future<List<FTPEntry>> directoryContent() async {
    try {
      return await _directoryContentOnce();
    } catch (e) {
      if (_socket.listCommand != ListCommand.mlsd) rethrow;
      _socket.listCommand = ListCommand.list;
      return await _directoryContentOnce();
    }
  }

  Future<List<FTPEntry>> _directoryContentOnce() async {
    // Enter passive mode
    FTPReply response = await _socket.openDataTransferChannel();

    // Directoy content listing, the response will be handled by another socket
    _socket.sendCommandWithoutWaitingResponse(_socket.listCommand.describeEnum);

    // Data transfer socket
    // ZenFile 补丁（2026-09-16）：数据连接改用更短的专用超时（默认 min(命令超时, 8s)）。
    // 上游复用 _socket.timeout（15~30s），被动模式下端口被防火墙丢弃时要白等很久。
    int iPort = Utils.parsePort(response.message, _socket.supportIPV6);
    Socket dataSocket = await _socket.connectDataSocket(iPort,
        _socket.dataConnectTimeout);
    //Test if second socket connection accepted or not
    response = await _socket.readResponse();
    //some server return two lines 125 and 226 for transfer finished
    bool isTransferCompleted = response.isSuccessCode();
    if (!isTransferCompleted && response.code != 125 && response.code != 150) {
      throw FTPConnectException('Connection refused. ', response.message);
    }

    List<int> lstDirectoryListing = [];
    await dataSocket.listen((Uint8List data) {
      lstDirectoryListing.addAll(data);
    }).asFuture();

    await dataSocket.close();

    if (!isTransferCompleted) {
      response = await _socket.readResponse();
      if (!response.isSuccessCode()) {
        throw FTPConnectException('Transfer Error.', response.message);
      }
    }

    // ZenFile 补丁（2026-12-20）：文件名编码三级兜底 + 逐行容错。
    // 中文 Windows FTP 默认用 GBK 输出文件名，严格 UTF-8 解码会在第一个非
    // UTF-8 字节处抛 FormatException，导致整个目录加载失败；LIST 输出里的
    // "total 12" 汇总行、ACL 权限位等也会让单行解析抛异常。逐行 try/catch
    // 保证坏行只被跳过，不影响整页列表。
    final String listing = _decodeListing(lstDirectoryListing);
    final List<FTPEntry> lstFTPEntries = <FTPEntry>[];
    for (final rawLine in listing.split('\n')) {
      final line = rawLine.replaceAll('\r', '').trim();
      if (line.isEmpty) continue;
      if (RegExp(r'^total\s+\d+\s*$', caseSensitive: false).hasMatch(line)) {
        continue;
      }
      try {
        lstFTPEntries.add(FTPEntry.parse(line, _socket.listCommand));
      } catch (_) {
        // 单行坏数据（异常日期 / ACL 标记 / 权限位）跳过，保障整页可用。
      }
    }

    return lstFTPEntries;
  }

  /// 目录列表字节 → 字符串：UTF-8 → GBK → Latin-1 三级兜底。
  String _decodeListing(List<int> bytes) {
    try {
      return const Utf8Codec().decode(bytes);
    } on FormatException {
      try {
        return gbk.decode(bytes);
      } catch (_) {
        // Latin-1 逐字节映射，保住原始字节不丢（最差情况文件名是乱码但可列出）。
        return String.fromCharCodes(bytes);
      }
    }
  }

  Future<List<String>> directoryContentNames() async {
    var list = await directoryContent();
    return list.map((f) => f.name).whereType<String>().toList();
  }
}
