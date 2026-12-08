# -*- coding: utf-8 -*-
"""类别设置页「播放与续播」卡片词条（幂等，可直接重跑）。

4 个 getter：ui_playback_resume_group / ui_show_player_controller_desc /
ui_remember_playback_position / ui_remember_playback_position_desc。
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
    ('ui_playback_resume_group', 'get'),
    ('ui_show_player_controller_desc', 'get'),
    ('ui_remember_playback_position', 'get'),
    ('ui_remember_playback_position_desc', 'get'),
]

TABLES = {
    'zh': {
        'ui_playback_resume_group': '播放与续播',
        'ui_show_player_controller_desc': '在列表顶部显示「继续播放」控制条',
        'ui_remember_playback_position': '记住播放位置',
        'ui_remember_playback_position_desc': '关闭后不再记住播放进度，并清除已保存的记录',
    },
    'zh_TW': {
        'ui_playback_resume_group': '播放與續播',
        'ui_show_player_controller_desc': '在列表頂部顯示「繼續播放」控制列',
        'ui_remember_playback_position': '記住播放位置',
        'ui_remember_playback_position_desc': '關閉後不再記住播放進度，並清除已儲存的記錄',
    },
    'en': {
        'ui_playback_resume_group': 'Playback & Resume',
        'ui_show_player_controller_desc': 'Show the resume bar at the top of the list',
        'ui_remember_playback_position': 'Remember playback position',
        'ui_remember_playback_position_desc': 'When off, playback progress is no longer saved and existing records are cleared',
    },
    'ja': {
        'ui_playback_resume_group': '再生と再開',
        'ui_show_player_controller_desc': 'リスト上部に「続きから再生」バーを表示',
        'ui_remember_playback_position': '再生位置を記憶',
        'ui_remember_playback_position_desc': 'オフにすると再生位置を記憶せず、保存済みの記録を消去します',
    },
    'ko': {
        'ui_playback_resume_group': '재생 및 이어 재생',
        'ui_show_player_controller_desc': '목록 상단에 ‘이어 재생’ 표시줄 표시',
        'ui_remember_playback_position': '재생 위치 기억',
        'ui_remember_playback_position_desc': '끄면 재생 진행을 기억하지 않으며 저장된 기록을 지웁니다',
    },
    'de': {
        'ui_playback_resume_group': 'Wiedergabe & Fortsetzen',
        'ui_show_player_controller_desc': 'Fortsetzungsleiste oben in der Liste anzeigen',
        'ui_remember_playback_position': 'Wiedergabeposition merken',
        'ui_remember_playback_position_desc': 'Aus: Fortschritt wird nicht gespeichert und vorhandene Einträge werden gelöscht',
    },
    'es': {
        'ui_playback_resume_group': 'Reproducción y reanudación',
        'ui_show_player_controller_desc': 'Mostrar la barra de reanudación en la parte superior de la lista',
        'ui_remember_playback_position': 'Recordar posición de reproducción',
        'ui_remember_playback_position_desc': 'Al desactivar, no se guarda el progreso y se borran los registros guardados',
    },
    'fr': {
        'ui_playback_resume_group': 'Lecture et reprise',
        'ui_show_player_controller_desc': 'Afficher la barre de reprise en haut de la liste',
        'ui_remember_playback_position': 'Mémoriser la position de lecture',
        'ui_remember_playback_position_desc': 'Désactivé, la progression n’est plus enregistrée et les données existantes sont effacées',
    },
    'ru': {
        'ui_playback_resume_group': 'Воспроизведение и продолжение',
        'ui_show_player_controller_desc': 'Показывать панель продолжения вверху списка',
        'ui_remember_playback_position': 'Запоминать позицию воспроизведения',
        'ui_remember_playback_position_desc': 'При выключении прогресс не сохраняется, а имеющиеся записи удаляются',
    },
    'ar': {
        'ui_playback_resume_group': 'التشغيل والاستئناف',
        'ui_show_player_controller_desc': 'إظهار شريط الاستئناف أعلى القائمة',
        'ui_remember_playback_position': 'تذكر موضع التشغيل',
        'ui_remember_playback_position_desc': 'عند الإيقاف لن يتم حفظ التقدم وسيتم مسح السجلات المحفوظة',
    },
}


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
        lines.append('    "description": "media category settings: %s"' % key)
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
