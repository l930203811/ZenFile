# -*- coding: utf-8 -*-
"""Issue #83 v3.8.8 反馈修复：测试连接弹窗的路由标签词条（幂等，可直接重跑）。

2 个 getter：dual_host_test_direct / dual_host_test_fallback。
沿用项目惯例：手工合并进 10 个 app_*.arb 与 9 个 generated dart，
不重跑 flutter gen-l10n。
"""
import io
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARB_DIR = os.path.join(ROOT, 'lib', 'l10n')
GEN_DIR = os.path.join(ROOT, 'lib', 'l10n', 'generated')

LANGS = ['zh', 'zh_TW', 'en', 'ja', 'ko', 'de', 'es', 'fr', 'ru', 'ar']

KEYS = [
    ('dual_host_test_direct', 'get'),
    ('dual_host_test_fallback', 'get'),
]

TABLES = {
    'zh': {
        'dual_host_test_direct': '直连',
        'dual_host_test_fallback': '备用线路',
    },
    'zh_TW': {
        'dual_host_test_direct': '直連',
        'dual_host_test_fallback': '備用線路',
    },
    'en': {
        'dual_host_test_direct': 'Direct',
        'dual_host_test_fallback': 'Fallback',
    },
    'ja': {
        'dual_host_test_direct': '直接接続',
        'dual_host_test_fallback': '代替回線',
    },
    'ko': {
        'dual_host_test_direct': '직접 연결',
        'dual_host_test_fallback': '대체 회선',
    },
    'de': {
        'dual_host_test_direct': 'Direkt',
        'dual_host_test_fallback': 'Fallback',
    },
    'es': {
        'dual_host_test_direct': 'Directo',
        'dual_host_test_fallback': 'Alternativa',
    },
    'fr': {
        'dual_host_test_direct': 'Direct',
        'dual_host_test_fallback': 'Secours',
    },
    'ru': {
        'dual_host_test_direct': 'Напрямую',
        'dual_host_test_fallback': 'Резервный канал',
    },
    'ar': {
        'dual_host_test_direct': 'مباشر',
        'dual_host_test_fallback': 'احتياطي',
    },
}


def parse_spec(spec):
    return ('get', [])


def esc(s):
    # Dart 单引号字符串：换行必须转义（裸换行会直接产生非法源码）。
    return (s.replace('\\', r'\\')
             .replace("'", r"\'")
             .replace('\n', r'\n')
             .replace('\r', r'\r'))


def json_escape(s):
    return (s.replace('\\', '\\\\')
             .replace('"', '\\"')
             .replace('\n', '\\n'))


def read_bytes(path):
    with io.open(path, 'rb') as f:
        return f.read()


def write_bytes(path, data):
    with io.open(path, 'wb') as f:
        f.write(data)


def newline_of(data):
    return b'\r\n' if b'\r\n' in data else b'\n'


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
    for key, spec in KEYS:
        if ('"%s":' % key) in text:
            continue  # 已存在，跳过（幂等）
        lines.append('  "%s": "%s",' % (key, json_escape(TABLES[lang][key])))
        lines.append('  "@%s": {' % key)
        lines.append('    "description": "issue 83 dual route test: %s"' % key)
        lines.append('  },')
    if not lines:
        print('ARB  %-8s skipped (all present)' % lang)
        return
    block = '\n'.join(lines).replace('\n', nl)

    text = text[:end] + nl + block + text[end:]
    json.loads(text)  # 写盘前校验，失败即中止
    write_bytes(path, text.encode('utf-8'))
    print('ARB  %-8s +%d keys' % (lang, len(KEYS)))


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
    added = 0
    for key, spec in KEYS:
        if ('get %s;' % key) in text:
            continue
        lines.append('')
        lines.append('  /// No description provided for @%s.' % key)
        lines.append('  String get %s;' % key)
        added += 1
    if added == 0:
        print('BASE skipped (all present)')
        return
    block = '\n'.join(lines).replace('\n', nl)
    text = text[:end] + block + text[end:]
    write_bytes(path, text.encode('utf-8'))
    print('BASE app_localizations.dart +%d keys' % added)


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

    seg_ends = [occurrences[i + 1] if i + 1 < len(occurrences) else len(text)
                for i in range(len(occurrences))]

    for i in range(len(occurrences) - 1, -1, -1):
        start = occurrences[i]
        end = text.find("';", start)
        if end < 0:
            raise SystemExit('end not found in %s' % path)
        end += len("';")
        table = tables[i]
        segment = text[start:seg_ends[i]]
        lines = []
        for key, spec in KEYS:
            if ('get %s =>' % key) in segment:
                continue
            lines.append('')
            lines.append('  @override')
            lines.append("  String get %s => '%s';" % (key, esc(table[key])))
        if not lines:
            continue
        block = '\n'.join(lines).replace('\n', nl)
        text = text[:end] + block + text[end:]

    write_bytes(path, text.encode('utf-8'))
    print('DART %-8s (x%d)' % (lang, len(occurrences)))


def main():
    for lang in LANGS:
        insert_arb(lang)
    insert_base()
    # zh / zh_TW 共用 app_localizations_zh.dart（内含两个语言类）。
    for lang in ['zh', 'en', 'ja', 'ko', 'de', 'es', 'fr', 'ru', 'ar']:
        insert_locale(lang)
    print('DONE')


if __name__ == '__main__':
    main()
