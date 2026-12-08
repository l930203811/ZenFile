# -*- coding: utf-8 -*-
"""更新 ui_remember_playback_position_desc 文案（幂等，直接覆盖旧值）。

新语义：关闭后不记住播放进度，但仍记录最后播放的文件（从头播放）。
10 个 app_*.arb + 9 个 generated dart 直接替换该词条值。
"""
import io
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARB_DIR = os.path.join(ROOT, 'lib', 'l10n')
GEN_DIR = os.path.join(ROOT, 'lib', 'l10n', 'generated')

LANGS = ['zh', 'zh_TW', 'en', 'ja', 'ko', 'de', 'es', 'fr', 'ru', 'ar']

KEY = 'ui_remember_playback_position_desc'

TABLES = {
    'zh': '关闭后不记住播放进度，但仍记录最后播放的文件（从头播放）',
    'zh_TW': '關閉後不記住播放進度，但仍記錄最後播放的檔案（從頭播放）',
    'en': 'When off, the playback position is not remembered, but the last played file is kept (plays from the start)',
    'ja': 'オフにすると再生位置は記憶されませんが、最後に再生したファイルは記録されます（最初から再生）',
    'ko': '끄면 재생 위치는 기억하지 않지만 마지막 재생 파일은 기록합니다(처음부터 재생)',
    'de': 'Aus: Die Position wird nicht gemerkt, die zuletzt gespielte Datei bleibt erhalten (Wiedergabe beginnt von vorn)',
    'es': 'Al desactivar, no se recuerda la posición, pero se conserva el último archivo reproducido (se reproduce desde el principio)',
    'fr': 'Désactivé, la position n’est pas mémorisée mais le dernier fichier lu est conservé (lecture depuis le début)',
    'ru': 'При выключении позиция не запоминается, но последний воспроизведённый файл сохраняется (воспроизведение с начала)',
    'ar': 'عند الإيقاف لن يتم تذكر الموضع، لكن سيتم الاحتفاظ بآخر ملف تم تشغيله (التشغيل من البداية)',
}


def esc(s):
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


def update_arb(lang):
    path = os.path.join(ARB_DIR, 'app_%s.arb' % lang)
    data = read_bytes(path)
    nl = newline_of(data).decode('utf-8')
    text = data.decode('utf-8')

    pattern = re.compile(r'"%s": "[^"]*"' % KEY)
    if not pattern.search(text):
        raise SystemExit('key not found in %s' % path)
    text = pattern.sub('"%s": "%s"' % (KEY, json_escape(TABLES[lang])), text)
    json.loads(text)  # 写盘前校验
    write_bytes(path, text.encode('utf-8'))
    print('ARB  %-8s updated' % lang)


def update_dart(lang):
    path = os.path.join(GEN_DIR, 'app_localizations_%s.dart' % lang)
    data = read_bytes(path)
    nl = newline_of(data).decode('utf-8')
    text = data.decode('utf-8')

    # getter 可能被 dart format 折行（=> 与字符串字面量不同行），正则须容忍换行
    pattern = re.compile(r"String get %s =>\s*'((?:[^'\\]|\\.)*)';" % KEY)
    count = len(pattern.findall(text))
    if count == 0:
        raise SystemExit('key not found in %s' % path)
    text = pattern.sub(
        lambda m: "String get %s => '%s';" % (KEY, esc(TABLES[lang])), text)
    write_bytes(path, text.encode('utf-8'))
    print('DART %-8s updated (x%d)' % (lang, count))


def main():
    for lang in LANGS:
        update_arb(lang)
    for lang in ['zh', 'en', 'ja', 'ko', 'de', 'es', 'fr', 'ru', 'ar']:
        update_dart(lang)
    print('DONE')


if __name__ == '__main__':
    main()
