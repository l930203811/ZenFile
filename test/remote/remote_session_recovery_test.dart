import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:zenfile/services/remote/remote_session_recovery.dart';

/// 远程会话自愈的两块基石：**失效判定**与**重建后重试一次**。
///
/// 背景（2026-09-20 论坛用户反馈）：SFTP 切后台后删除失败、必须退出连接重进。
/// 判定过宽会让「认证失败 / 文件不存在」也白等一次重连握手；判定过窄则
/// 「会话已被回收」的场景救不回来。重试次数同理必须恰好是 1 次。
void main() {
  group('isRemoteConnectionLostError（连接失效判定）', () {
    test('JSch 会话被回收 → 命中', () {
      expect(isRemoteConnectionLostError(Exception('Session is down')), isTrue);
      expect(
        isRemoteConnectionLostError(Exception('SFTP session not found: abc-123')),
        isTrue,
      );
    });

    test('smbj 会话未建立 → 命中', () {
      expect(
        isRemoteConnectionLostError(
          Exception('SMB session not established. Call connect() first.'),
        ),
        isTrue,
      );
    });

    test('dart:io / dartssh2 的连接类异常 → 命中', () {
      expect(isRemoteConnectionLostError(Exception('Broken pipe')), isTrue);
      expect(
        isRemoteConnectionLostError(Exception('Connection reset by peer')),
        isTrue,
      );
      expect(
        isRemoteConnectionLostError(Exception('SocketException: Connection closed')),
        isTrue,
      );
      expect(isRemoteConnectionLostError(Exception('channel is closed')), isTrue);
      expect(
        isRemoteConnectionLostError(Exception('unexpected end of file')),
        isTrue,
      );
    });

    test('FTP 控制连接被回收 → 命中', () {
      expect(
        isRemoteConnectionLostError(Exception('control connection closed')),
        isTrue,
      );
    });

    test('Dart 侧超时（会话假死的主表现）→ 命中', () {
      // SMB 时序：原生 smbj withSoTimeout(60s) 还没炸、Dart 侧 30s 超时先炸，
      // 到达判定层的就是这个 TimeoutException —— 不纳入的话重连分支永远
      // 不触发（2026-10-02 排查：2f220a88 只补 Java 文案 marker 因此落空）。
      expect(
        isRemoteConnectionLostError(
          TimeoutException('Future not completed', const Duration(seconds: 30)),
        ),
        isTrue,
      );
      // 上层把超时包成普通 Exception 再抛时，靠文案 marker 兜底。
      expect(
        isRemoteConnectionLostError(
          Exception('TimeoutException after 0:00:30.000000: Future not completed'),
        ),
        isTrue,
      );
    });

    test('smbj TransportException（transport is disconnected）→ 命中（2026-12-09 用户截图实锤）', () {
      // 用户实际收到的完整 PlatformException 文案（SMB2_TREE_CONNECT 写入
      // 死 transport）。旧表漏配导致自愈分支不触发、错误直接抛给用户。
      expect(
        isRemoteConnectionLostError(
          Exception(
            "PlatformException(SMB_ERROR, Failed to list directory '/E: "
            'com.hierynomus.protocol.transport.TransportException: Cannot '
            'write Signed(SMB2_TREE_CONNECT with message id <<16721>>) as '
            'transport is disconnected, null, null)',
          ),
        ),
        isTrue,
      );
      // 传输层异常的其他变体（不含完整短语）也要兜住。
      expect(
        isRemoteConnectionLostError(
          Exception('TransportException: Cannot write packet as transport is disconnected'),
        ),
        isTrue,
      );
    });

    test('认证失败 / 权限不足 / 文件不存在 → 不命中（重连救不了，别白等）', () {
      expect(
        isRemoteConnectionLostError(
          Exception("SMB connect failed: STATUS_LOGON_FAILURE"),
        ),
        isFalse,
      );
      expect(
        isRemoteConnectionLostError(Exception('Permission denied (publickey)')),
        isFalse,
      );
      expect(
        isRemoteConnectionLostError(Exception('Failed to list directory: not found')),
        isFalse,
      );
      expect(isRemoteConnectionLostError(null), isFalse);
      expect(isRemoteConnectionLostError(''), isFalse);
    });
  });

  group('retryWithRemoteReconnect（重建后重试一次）', () {
    test('首次成功 → 不触发重连', () async {
      var attempts = 0;
      var reconnects = 0;
      final result = await retryWithRemoteReconnect<String>(
        attempt: () async {
          attempts++;
          return 'ok';
        },
        reconnect: () async {
          reconnects++;
          return true;
        },
      );
      expect(result, 'ok');
      expect(attempts, 1);
      expect(reconnects, 0);
    });

    test('非连接类错误 → 不重连，抛出原始错误', () async {
      var reconnects = 0;
      await expectLater(
        retryWithRemoteReconnect<void>(
          attempt: () async => throw Exception('Permission denied'),
          reconnect: () async {
            reconnects++;
            return true;
          },
        ),
        throwsA(predicate((e) => e.toString().contains('Permission denied'))),
      );
      expect(reconnects, 0);
    });

    test('连接失效 + 重连成功 → 重试一次并成功', () async {
      var attempts = 0;
      var reconnects = 0;
      final retryFlags = <bool>[];
      final result = await retryWithRemoteReconnect<String>(
        attempt: () async {
          attempts++;
          if (attempts == 1) throw Exception('Session is down');
          return 'recovered';
        },
        reconnect: () async {
          reconnects++;
          return true;
        },
        onError: (_, willRetry) => retryFlags.add(willRetry),
      );
      expect(result, 'recovered');
      expect(attempts, 2, reason: '只重试一次');
      expect(reconnects, 1);
      expect(retryFlags, [true], reason: '重连成功时应告知调用方「将重试」');
    });

    test('重连被冷却拦截（reconnect 返回 false）→ 立即抛出原始错误', () async {
      var attempts = 0;
      var reconnects = 0;
      final retryFlags = <bool>[];
      await expectLater(
        retryWithRemoteReconnect<void>(
          attempt: () async {
            attempts++;
            throw Exception('Session is down');
          },
          reconnect: () async {
            reconnects++;
            return false; // 冷却窗口内
          },
          onError: (_, willRetry) => retryFlags.add(willRetry),
        ),
        throwsA(predicate((e) => e.toString().contains('Session is down'))),
      );
      expect(attempts, 1, reason: '重连没成功就不该再试');
      expect(reconnects, 1);
      expect(retryFlags, [false]);
    });

    test('重连成功但重试仍失败 → 抛出第二次的错误，不再重试', () async {
      var attempts = 0;
      var reconnects = 0;
      await expectLater(
        retryWithRemoteReconnect<void>(
          attempt: () async {
            attempts++;
            if (attempts == 1) throw Exception('Session is down');
            throw Exception('Session is down again');
          },
          reconnect: () async {
            reconnects++;
            return true;
          },
        ),
        throwsA(predicate((e) => e.toString().contains('again'))),
      );
      expect(attempts, 2);
      expect(reconnects, 1);
    });

    test('maxRetries=2 → 允许连续两次重建', () async {
      var attempts = 0;
      var reconnects = 0;
      final result = await retryWithRemoteReconnect<String>(
        attempt: () async {
          attempts++;
          if (attempts <= 2) throw Exception('Broken pipe');
          return 'ok-after-2';
        },
        reconnect: () async {
          reconnects++;
          return true;
        },
        maxRetries: 2,
      );
      expect(result, 'ok-after-2');
      expect(attempts, 3);
      expect(reconnects, 2);
    });
  });
}
