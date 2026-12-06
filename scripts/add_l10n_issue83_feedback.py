# -*- coding: utf-8 -*-
"""Issue #83 用户反馈修复的 l10n 词条合并脚本（幂等，可直接重跑）。

新增 3 个 getter 型词条：
* transfer_mode_title / transfer_mode_desc —— 设置页「单文件顺序传输」开关
* remote_download_progress —— 远程文件打开/安装时的下载进度弹窗标题

沿用项目惯例：手工合并进 10 个 app_*.arb 与 9 个 generated dart，
不重跑 flutter gen-l10n（generated 含 zh/zh_TW 双类手工合并内容）。
"""
import io
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARB_DIR = os.path.join(ROOT, 'lib', 'l10n')
GEN_DIR = os.path.join(ROOT, 'lib', 'l10n', 'generated')

LANGS = ['zh', 'zh_TW', 'en', 'ja', 'ko', 'de', 'es', 'fr', 'ru', 'ar']

TABLES = {
    'zh': {
        'transfer_mode_title': '单文件顺序传输',
        'transfer_mode_desc':
            '开启后多个文件逐个顺序上传，每个传完立即保存到服务器，网络中断时'
            '已完成的文件不丢失（适合移动网络 / VPN 隧道）；关闭为多文件并发，'
            '峰值速度更快',
        'remote_download_progress': '正在下载到本地缓存',
    },
    'zh_TW': {
        'transfer_mode_title': '單檔案順序傳輸',
        'transfer_mode_desc':
            '開啟後多個檔案逐個順序上傳，每個傳完立即儲存到伺服器，網路中斷時'
            '已完成的檔案不會遺失（適合行動網路 / VPN 隧道）；關閉為多檔案並行，'
            '峰值速度更快',
        'remote_download_progress': '正在下載到本機快取',
    },
    'en': {
        'transfer_mode_title': 'Sequential file transfer',
        'transfer_mode_desc':
            'When enabled, files are uploaded one by one and each is committed '
            'to the server immediately, so files already finished survive a '
            'dropped connection (great on mobile data / VPN tunnels); disabled '
            '= concurrent uploads for maximum speed',
        'remote_download_progress': 'Downloading to local cache',
    },
    'ja': {
        'transfer_mode_title': '逐次転送（1ファイルずつ）',
        'transfer_mode_desc':
            '有効にするとファイルを1つずつ順番にアップロードし、完了したものから'
            '即座にサーバーへ保存します。回線が途切れても完了済みのファイルは'
            '失われません（モバイル回線 / VPN トンネルに最適）。無効時は並行転送で'
            '最大速度を発揮します',
        'remote_download_progress': 'ローカルキャッシュへダウンロード中',
    },
    'ko': {
        'transfer_mode_title': '파일 순차 전송',
        'transfer_mode_desc':
            '사용 시 파일을 하나씩 순서대로 업로드하며 완료되는 대로 서버에 즉시 '
            '저장합니다. 연결이 끊겨도 완료된 파일은 손실되지 않습니다(모바일 '
            '데이터 / VPN 터널에 적합). 비활성화 시 동시 전송으로 최대 속도를 냅니다',
        'remote_download_progress': '로컬 캐시에 다운로드 중',
    },
    'de': {
        'transfer_mode_title': 'Sequenzielle Übertragung',
        'transfer_mode_desc':
            'Bei Aktivierung werden Dateien nacheinander hochgeladen und jede '
            'sofort auf dem Server gespeichert. Bei einem Verbindungsabbruch '
            'bleiben bereits übertragene Dateien erhalten (ideal für mobile '
            'Daten / VPN-Tunnel). Bei Deaktivierung: parallele Übertragung für '
            'maximale Geschwindigkeit',
        'remote_download_progress': 'Wird in lokalen Cache heruntergeladen',
    },
    'es': {
        'transfer_mode_title': 'Transferencia secuencial',
        'transfer_mode_desc':
            'Al activarlo, los archivos se suben uno a uno y cada uno se guarda '
            'en el servidor de inmediato; si se corta la conexión, los archivos '
            'completados no se pierden (ideal para datos móviles / túneles VPN). '
            'Desactivado = subidas concurrentes para máxima velocidad',
        'remote_download_progress': 'Descargando a la caché local',
    },
    'fr': {
        'transfer_mode_title': 'Transfert séquentiel',
        'transfer_mode_desc':
            "Une fois activé, les fichiers sont envoyés un par un et chacun est "
            "immédiatement enregistré sur le serveur ; en cas de coupure, les "
            "fichiers terminés sont conservés (idéal en données mobiles / tunnel "
            "VPN). Désactivé = envois simultanés pour une vitesse maximale",
        'remote_download_progress': 'Téléchargement vers le cache local',
    },
    'ru': {
        'transfer_mode_title': 'Последовательная передача',
        'transfer_mode_desc':
            'При включении файлы передаются по одному, и каждый сразу сохраняется '
            'на сервере; при обрыве связи уже переданные файлы не теряются '
            '(удобно для мобильного интернета / VPN-туннелей). Выключено — '
            'параллельная передача для максимальной скорости',
        'remote_download_progress': 'Загрузка в локальный кэш',
    },
    'ar': {
        'transfer_mode_title': 'نقل تسلسلي للملفات',
        'transfer_mode_desc':
            'عند التفعيل يتم رفع الملفات واحدا تلو الآخر ويُحفظ كل ملف على الخادم '
            'فور اكتماله؛ إذا انقطع الاتصال تبقى الملفات المكتملة محفوظة (مناسب '
            'للبيانات الخلوية / أنفاق VPN). عند الإيقاف: رفع متزامن لأقصى سرعة',
        'remote_download_progress': 'جارٍ التنزيل إلى ذاكرة التخزين المؤقت المحلية',
    },
}

KEYS = ['transfer_mode_title', 'transfer_mode_desc', 'remote_download_progress']


def read_bytes(path):
    with io.open(path, 'rb') as f:
        return f.read()


def write_bytes(path, data):
    with io.open(path, 'wb') as f:
        f.write(data)


def newline_of(data):
    return b'\r\n' if b'\r\n' in data else b'\n'


def esc(s):
    return s.replace('\\', r'\\').replace("'", r"\'")


def insert_arb(lang):
    path = os.path.join(ARB_DIR, 'app_%s.arb' % lang)
    data = read_bytes(path)
    nl = newline_of(data).decode('utf-8')
    text = data.decode('utf-8')

    anchor = '"@crypt_settings_title"'
    idx = text.find(anchor)
    if idx < 0:
        raise SystemExit('anchor not found in %s' % path)
    end = text.find('\n  },', idx)
    if end < 0:
        raise SystemExit('meta end not found in %s' % path)
    end += len('\n  },')

    lines = []
    for key in KEYS:
        if ('"%s":' % key) in text:
            continue  # 已存在，跳过（幂等）
        lines.append('  "%s": "%s",' % (key, TABLES[lang][key].replace('"', '\\"')))
        lines.append('  "@%s": {' % key)
        lines.append('    "description": "issue 83 feedback: %s"' % key)
        lines.append('  },')
    if not lines:
        print('ARB  %-8s skipped (all present)' % lang)
        return
    block = '\n'.join(lines).replace('\n', nl)

    text = text[:end] + nl + block + text[end:]
    json.loads(text)  # 写盘前校验，失败即中止
    write_bytes(path, text.encode('utf-8'))
    print('ARB  %-8s + keys' % lang)


def insert_base():
    path = os.path.join(GEN_DIR, 'app_localizations.dart')
    data = read_bytes(path)
    nl = newline_of(data).decode('utf-8')
    text = data.decode('utf-8')

    anchor = '  String get crypt_settings_title;'
    idx = text.find(anchor)
    if idx < 0:
        raise SystemExit('anchor not found in base')
    end = idx + len(anchor)

    lines = []
    for key in KEYS:
        if (' %s;' % key) in text:
            continue  # 幂等
        lines.append('')
        lines.append('  /// No description provided for @%s.' % key)
        lines.append('  String get %s;' % key)
    if not lines:
        print('BASE skipped (all present)')
        return
    block = '\n'.join(lines).replace('\n', nl)
    text = text[:end] + block + text[end:]
    write_bytes(path, text.encode('utf-8'))
    print('BASE app_localizations.dart + keys')


def insert_locale(lang):
    path = os.path.join(GEN_DIR, 'app_localizations_%s.dart' % lang)
    data = read_bytes(path)
    nl = newline_of(data).decode('utf-8')
    text = data.decode('utf-8')

    anchor = "  String get crypt_settings_title => '"
    occurrences = []
    pos = text.find(anchor)
    while pos >= 0:
        occurrences.append(pos)
        pos = text.find(anchor, pos + 1)
    if not occurrences:
        raise SystemExit('anchor not found in %s' % path)

    if len(occurrences) == 1:
        tables = [TABLES[lang]]
    elif len(occurrences) == 2 and lang == 'zh':
        tables = [TABLES['zh'], TABLES['zh_TW']]
    else:
        raise SystemExit('unexpected %d occurrences in %s'
                         % (len(occurrences), path))

    # 每个类段的范围：本类锚点起点 → 下一类锚点起点（末类到文件尾）。
    # 从后往前插入：后面类的插入点都在前面类段边界之后，偏移不受影响。
    seg_ends = [occurrences[i + 1] if i + 1 < len(occurrences) else len(text)
                for i in range(len(occurrences))]

    for i in range(len(occurrences) - 1, -1, -1):
        start = occurrences[i]
        end = text.find("';", start)
        if end < 0:
            raise SystemExit('end not found in %s' % path)
        end += len("';")
        table = tables[i]
        # 幂等检查必须限定在本类段内 —— 全文件检查会把「另一类已插入」误判为
        # 「本类已插入」，导致 zh 双类只插进一个（首版踩过的坑）。
        segment = text[start:seg_ends[i]]
        lines = []
        for key in KEYS:
            if ('get %s =>' % key) in segment:
                continue  # 本类已有，跳过
            lines.append('')
            lines.append('  @override')
            lines.append("  String get %s => '%s';" % (key, esc(table[key])))
        if not lines:
            continue
        block = '\n'.join(lines).replace('\n', nl)
        text = text[:end] + block + text[end:]

    write_bytes(path, text.encode('utf-8'))
    print('DART %-8s + keys (x%d)' % (lang, len(occurrences)))


def main():
    for lang in LANGS:
        insert_arb(lang)
    insert_base()
    # zh / zh_TW 共用 app_localizations_zh.dart（内含两个语言类，insert_locale 内处理）。
    for lang in ['zh', 'en', 'ja', 'ko', 'de', 'es', 'fr', 'ru', 'ar']:
        insert_locale(lang)
    print('DONE')


if __name__ == '__main__':
    main()
