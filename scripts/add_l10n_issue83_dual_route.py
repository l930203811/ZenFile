# -*- coding: utf-8 -*-
"""Issue #83 双路由补丁的 l10n 词条合并脚本（幂等，可直接重跑）。

21 个词条（19 getter + 2 带占位符方法型），覆盖外部补丁中的俄语硬编码：
* dual_host_* —— 连接向导的「双路由（远程访问）」配置区
* remote_shortcut_* / remote_intent_* —— 桌面快捷方式 + 自动化 Intent 帮助弹窗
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

# (key, spec)；spec: 'get' 或 'method:类型:参数名[,类型:参数名]'
KEYS = [
    ('dual_host_title', 'get'),
    ('dual_host_desc', 'get'),
    ('dual_host_fallback_host', 'get'),
    ('dual_host_fallback_port', 'get'),
    ('dual_host_use_proxy', 'get'),
    ('dual_host_route_indicator', 'get'),
    ('dual_host_route_indicator_desc', 'get'),
    ('dual_host_vpn_indicator', 'get'),
    ('dual_host_vpn_indicator_desc', 'get'),
    ('dual_host_ping_interval', 'get'),
    ('dual_host_seconds', 'get'),
    ('remote_shortcut_pin_title', 'get'),
    ('remote_shortcut_pin_sent', 'method:String:name'),
    ('remote_intent_dialog_title', 'get'),
    ('remote_intent_dialog_body_intent', 'get'),
    ('remote_intent_dialog_body_url', 'get'),
    ('remote_intent_label_action', 'get'),
    ('remote_intent_label_conn_id', 'get'),
    ('remote_intent_label_remote_path', 'get'),
    ('remote_intent_label_uri', 'get'),
    ('remote_shortcut_open_failed', 'method:String:name,String:error'),
]

TABLES = {
    'zh': {
        'dual_host_title': '双路由（远程访问）',
        'dual_host_desc': '主地址在局域网内直连（不经过代理）；若 1.2 秒内不可达，ZenFile 自动切换到下方备用地址',
        'dual_host_fallback_host': '备用远程地址（如 Tailscale IP）',
        'dual_host_fallback_port': '备用端口',
        'dual_host_use_proxy': '备用地址使用 SOCKS5 代理',
        'dual_host_route_indicator': '显示路由状态指示器',
        'dual_host_route_indicator_desc': '绿色房子 = 局域网直连，蓝色隧道 = SOCKS5，黄色转动 = 探测中',
        'dual_host_vpn_indicator': '系统 VPN 激活时显示 VPN 徽标',
        'dual_host_vpn_indicator_desc': '连接图标左上角的紧凑 VPN 徽标',
        'dual_host_ping_interval': 'NAS 探测间隔',
        'dual_host_seconds': '秒',
        'remote_shortcut_pin_title': '添加到主屏幕',
        'remote_shortcut_pin_sent': '已向主屏幕发送「{name}」的快捷方式创建请求',
        'remote_intent_dialog_title': '自动化 Intent（MacroDroid）',
        'remote_intent_dialog_body_intent': '1. 使用「发送 Intent」动作：\n• 目标：Activity\n• 包名和类名：留空\n• 附加数据（Extras）— 类型选「字符串」：',
        'remote_intent_dialog_body_url': '2. 或通过「打开网址 / URL」：',
        'remote_intent_label_action': 'Action（动作）',
        'remote_intent_label_conn_id': 'Extra 1：connection_id（名称或 ID）',
        'remote_intent_label_remote_path': 'Extra 2：remote_path（目标文件夹路径）',
        'remote_intent_label_uri': 'URI 链接',
        'remote_shortcut_open_failed': '无法打开 {name}：{error}',
    },
    'zh_TW': {
        'dual_host_title': '雙路由（遠端存取）',
        'dual_host_desc': '主位址在區域網路內直連（不經代理）；若 1.2 秒內不可達，ZenFile 自動切換到下方備用位址',
        'dual_host_fallback_host': '備用遠端位址（如 Tailscale IP）',
        'dual_host_fallback_port': '備用連接埠',
        'dual_host_use_proxy': '備用位址使用 SOCKS5 代理',
        'dual_host_route_indicator': '顯示路由狀態指示器',
        'dual_host_route_indicator_desc': '綠色房子 = 區網直連，藍色隧道 = SOCKS5，黃色轉動 = 探測中',
        'dual_host_vpn_indicator': '系統 VPN 作用中時顯示 VPN 徽章',
        'dual_host_vpn_indicator_desc': '連線圖示左上角的緊湊 VPN 徽章',
        'dual_host_ping_interval': 'NAS 探測間隔',
        'dual_host_seconds': '秒',
        'remote_shortcut_pin_title': '新增到主畫面',
        'remote_shortcut_pin_sent': '已向主畫面發送「{name}」的捷徑建立請求',
        'remote_intent_dialog_title': '自動化 Intent（MacroDroid）',
        'remote_intent_dialog_body_intent': '1. 使用「傳送 Intent」動作：\n• 目標：Activity\n• 套件與類別：留空\n• 附加資料（Extras）— 類型選「字串」：',
        'remote_intent_dialog_body_url': '2. 或透過「開啟網址 / URL」：',
        'remote_intent_label_action': 'Action（動作）',
        'remote_intent_label_conn_id': 'Extra 1：connection_id（名稱或 ID）',
        'remote_intent_label_remote_path': 'Extra 2：remote_path（目標資料夾路徑）',
        'remote_intent_label_uri': 'URI 連結',
        'remote_shortcut_open_failed': '無法開啟 {name}：{error}',
    },
    'en': {
        'dual_host_title': 'Dual route (remote access)',
        'dual_host_desc': 'The primary address connects directly over the local network (LAN). If it is unreachable within 1.2 s, ZenFile switches to the fallback address below.',
        'dual_host_fallback_host': 'Fallback remote address (e.g. Tailscale IP)',
        'dual_host_fallback_port': 'Fallback port',
        'dual_host_use_proxy': 'Use SOCKS5 proxy for the fallback address',
        'dual_host_route_indicator': 'Show route status indicator',
        'dual_host_route_indicator_desc': 'Green home = LAN direct, blue tunnel = SOCKS5, yellow sync = probing',
        'dual_host_vpn_indicator': 'Show VPN badge when a system VPN is active',
        'dual_host_vpn_indicator_desc': 'Compact VPN badge at the top-left of the connection icon',
        'dual_host_ping_interval': 'NAS probe interval',
        'dual_host_seconds': 's',
        'remote_shortcut_pin_title': 'Add to home screen',
        'remote_shortcut_pin_sent': 'Shortcut request for "{name}" sent to the home screen',
        'remote_intent_dialog_title': 'Automation Intent (MacroDroid)',
        'remote_intent_dialog_body_intent': '1. Use a \u201cSend Intent\u201d action:\n\u2022 Target: Activity\n\u2022 Package and class: leave empty\n\u2022 Extras \u2014 type \u201cString\u201d:',
        'remote_intent_dialog_body_url': '2. Or via \u201cOpen URL\u201d:',
        'remote_intent_label_action': 'Action',
        'remote_intent_label_conn_id': 'Extra 1: connection_id (name or ID)',
        'remote_intent_label_remote_path': 'Extra 2: remote_path (target folder path)',
        'remote_intent_label_uri': 'URI link',
        'remote_shortcut_open_failed': 'Failed to open {name}: {error}',
    },
    'ja': {
        'dual_host_title': 'デュアルルート（リモートアクセス）',
        'dual_host_desc': 'プライマリアドレスはローカルネットワーク（LAN）で直接接続します。1.2 秒以内に到達できない場合、ZenFile は下記のフォールバックアドレスへ自動的に切り替えます',
        'dual_host_fallback_host': 'フォールバックリモートアドレス（例：Tailscale IP）',
        'dual_host_fallback_port': 'フォールバックポート',
        'dual_host_use_proxy': 'フォールバックアドレスに SOCKS5 プロキシを使用',
        'dual_host_route_indicator': 'ルート状態インジケーターを表示',
        'dual_host_route_indicator_desc': '緑の家 = LAN 直接、青いトンネル = SOCKS5、黄色の同期 = 探索中',
        'dual_host_vpn_indicator': 'システム VPN 有効時に VPN バッジを表示',
        'dual_host_vpn_indicator_desc': '接続アイコン左上のコンパクトな VPN バッジ',
        'dual_host_ping_interval': 'NAS 探索間隔',
        'dual_host_seconds': '秒',
        'remote_shortcut_pin_title': 'ホーム画面に追加',
        'remote_shortcut_pin_sent': '「{name}」のショートカット作成リクエストをホーム画面に送信しました',
        'remote_intent_dialog_title': '自動化 Intent（MacroDroid）',
        'remote_intent_dialog_body_intent': '1.「Intent を送信」アクションを使用：\n• ターゲット：Activity\n• パッケージとクラス：空のまま\n• Extras — タイプ「文字列」：',
        'remote_intent_dialog_body_url': '2. または「URL を開く」から：',
        'remote_intent_label_action': 'Action（アクション）',
        'remote_intent_label_conn_id': 'Extra 1：connection_id（名前または ID）',
        'remote_intent_label_remote_path': 'Extra 2：remote_path（対象フォルダーのパス）',
        'remote_intent_label_uri': 'URI リンク',
        'remote_shortcut_open_failed': '{name} を開けませんでした：{error}',
    },
    'ko': {
        'dual_host_title': '듀얼 라우트(원격 접속)',
        'dual_host_desc': '기본 주소는 로컬 네트워크(LAN)로 직접 연결됩니다. 1.2초 안에 연결되지 않으면 ZenFile이 아래 대체 주소로 자동 전환합니다',
        'dual_host_fallback_host': '대체 원격 주소(예: Tailscale IP)',
        'dual_host_fallback_port': '대체 포트',
        'dual_host_use_proxy': '대체 주소에 SOCKS5 프록시 사용',
        'dual_host_route_indicator': '라우트 상태 표시기 표시',
        'dual_host_route_indicator_desc': '초록 집 = LAN 직접, 파란 터널 = SOCKS5, 노란 동기화 = 탐색 중',
        'dual_host_vpn_indicator': '시스템 VPN 활성 시 VPN 배지 표시',
        'dual_host_vpn_indicator_desc': '연결 아이콘 왼쪽 위의 컴팩트한 VPN 배지',
        'dual_host_ping_interval': 'NAS 탐색 간격',
        'dual_host_seconds': '초',
        'remote_shortcut_pin_title': '홈 화면에 추가',
        'remote_shortcut_pin_sent': '"{name}" 바로가기 생성 요청을 홈 화면에 보냈습니다',
        'remote_intent_dialog_title': '자동화 Intent(MacroDroid)',
        'remote_intent_dialog_body_intent': '1. "Intent 보내기" 동작 사용:\n• 대상: Activity\n• 패키지/클래스: 비워 둠\n• Extras — 유형 "문자열":',
        'remote_intent_dialog_body_url': '2. 또는 "URL 열기" 사용:',
        'remote_intent_label_action': 'Action(동작)',
        'remote_intent_label_conn_id': 'Extra 1: connection_id(이름 또는 ID)',
        'remote_intent_label_remote_path': 'Extra 2: remote_path(대상 폴더 경로)',
        'remote_intent_label_uri': 'URI 링크',
        'remote_shortcut_open_failed': '{name}을(를) 열지 못했습니다: {error}',
    },
    'de': {
        'dual_host_title': 'Dual-Route (Remote-Zugriff)',
        'dual_host_desc': 'Die primäre Adresse verbindet sich direkt über das lokale Netzwerk (LAN). Ist sie innerhalb von 1,2 s nicht erreichbar, wechselt ZenFile automatisch zur unten angegebenen Ausweichadresse',
        'dual_host_fallback_host': 'Ausweich-Remote-Adresse (z. B. Tailscale-IP)',
        'dual_host_fallback_port': 'Ausweich-Port',
        'dual_host_use_proxy': 'SOCKS5-Proxy für die Ausweichadresse verwenden',
        'dual_host_route_indicator': 'Routenstatus-Indikator anzeigen',
        'dual_host_route_indicator_desc': 'Grünes Haus = LAN direkt, blauer Tunnel = SOCKS5, gelbe Synchronisation = wird geprüft',
        'dual_host_vpn_indicator': 'VPN-Abzeichen anzeigen, wenn ein System-VPN aktiv ist',
        'dual_host_vpn_indicator_desc': 'Kompaktes VPN-Abzeichen oben links am Verbindungssymbol',
        'dual_host_ping_interval': 'NAS-Prüfintervall',
        'dual_host_seconds': 's',
        'remote_shortcut_pin_title': 'Zum Startbildschirm hinzufügen',
        'remote_shortcut_pin_sent': 'Shortcut-Anfrage für „{name}“ wurde an den Startbildschirm gesendet',
        'remote_intent_dialog_title': 'Automation-Intent (MacroDroid)',
        'remote_intent_dialog_body_intent': '1. Aktion „Intent senden“ verwenden:\n• Ziel: Activity\n• Paket und Klasse: leer lassen\n• Extras — Typ „String“:',
        'remote_intent_dialog_body_url': '2. Oder über „URL öffnen“:',
        'remote_intent_label_action': 'Action (Aktion)',
        'remote_intent_label_conn_id': 'Extra 1: connection_id (Name oder ID)',
        'remote_intent_label_remote_path': 'Extra 2: remote_path (Zielordner-Pfad)',
        'remote_intent_label_uri': 'URI-Link',
        'remote_shortcut_open_failed': '{name} konnte nicht geöffnet werden: {error}',
    },
    'es': {
        'dual_host_title': 'Ruta dual (acceso remoto)',
        'dual_host_desc': 'La dirección principal se conecta directamente por la red local (LAN). Si no es alcanzable en 1,2 s, ZenFile cambia automáticamente a la dirección alternativa de abajo',
        'dual_host_fallback_host': 'Dirección remota alternativa (p. ej., IP de Tailscale)',
        'dual_host_fallback_port': 'Puerto alternativo',
        'dual_host_use_proxy': 'Usar proxy SOCKS5 para la dirección alternativa',
        'dual_host_route_indicator': 'Mostrar indicador de estado de ruta',
        'dual_host_route_indicator_desc': 'Casa verde = LAN directa, túnel azul = SOCKS5, sincronización amarilla = sondeando',
        'dual_host_vpn_indicator': 'Mostrar insignia VPN cuando haya una VPN del sistema activa',
        'dual_host_vpn_indicator_desc': 'Insignia VPN compacta en la parte superior izquierda del icono de conexión',
        'dual_host_ping_interval': 'Intervalo de sondeo del NAS',
        'dual_host_seconds': 's',
        'remote_shortcut_pin_title': 'Añadir a la pantalla de inicio',
        'remote_shortcut_pin_sent': 'Solicitud de acceso directo para «{name}» enviada a la pantalla de inicio',
        'remote_intent_dialog_title': 'Intent de automatización (MacroDroid)',
        'remote_intent_dialog_body_intent': '1. Usa la acción «Enviar Intent»:\n• Destino: Activity\n• Paquete y clase: dejar vacíos\n• Extras — tipo «Cadena»:',
        'remote_intent_dialog_body_url': '2. O mediante «Abrir URL»:',
        'remote_intent_label_action': 'Action (acción)',
        'remote_intent_label_conn_id': 'Extra 1: connection_id (nombre o ID)',
        'remote_intent_label_remote_path': 'Extra 2: remote_path (ruta de la carpeta de destino)',
        'remote_intent_label_uri': 'Enlace URI',
        'remote_shortcut_open_failed': 'No se pudo abrir {name}: {error}',
    },
    'fr': {
        'dual_host_title': 'Double route (accès distant)',
        'dual_host_desc': "L'adresse primaire se connecte directement via le réseau local (LAN). Si elle est injoignable dans les 1,2 s, ZenFile bascule automatiquement vers l'adresse de secours ci-dessous",
        'dual_host_fallback_host': 'Adresse distante de secours (ex. IP Tailscale)',
        'dual_host_fallback_port': 'Port de secours',
        'dual_host_use_proxy': "Utiliser un proxy SOCKS5 pour l'adresse de secours",
        'dual_host_route_indicator': "Afficher l'indicateur d'état de la route",
        'dual_host_route_indicator_desc': 'Maison verte = LAN direct, tunnel bleu = SOCKS5, synchronisation jaune = sondage',
        'dual_host_vpn_indicator': 'Afficher le badge VPN quand un VPN système est actif',
        'dual_host_vpn_indicator_desc': "Badge VPN compact en haut à gauche de l'icône de connexion",
        'dual_host_ping_interval': 'Intervalle de sondage du NAS',
        'dual_host_seconds': 's',
        'remote_shortcut_pin_title': "Ajouter à l'écran d'accueil",
        'remote_shortcut_pin_sent': 'Demande de raccourci pour « {name} » envoyée à l\'écran d\'accueil',
        'remote_intent_dialog_title': "Intent d'automatisation (MacroDroid)",
        'remote_intent_dialog_body_intent': '1. Utilisez l\'action « Envoyer un Intent » :\n• Cible : Activity\n• Paquet et classe : laisser vide\n• Extras — type « Chaîne » :',
        'remote_intent_dialog_body_url': '2. Ou via « Ouvrir une URL » :',
        'remote_intent_label_action': 'Action (action)',
        'remote_intent_label_conn_id': 'Extra 1 : connection_id (nom ou ID)',
        'remote_intent_label_remote_path': 'Extra 2 : remote_path (chemin du dossier cible)',
        'remote_intent_label_uri': 'Lien URI',
        'remote_shortcut_open_failed': 'Impossible d\'ouvrir {name} : {error}',
    },
    'ru': {
        'dual_host_title': 'Двойной маршрут (Удаленный доступ)',
        'dual_host_desc': 'Основной адрес подключается напрямую по локальной сети (LAN). Если он недоступен в течение 1.2 сек, ZenFile переключится на резервный адрес ниже.',
        'dual_host_fallback_host': 'Резервный удалённый адрес (например, IP Tailscale)',
        'dual_host_fallback_port': 'Резервный порт',
        'dual_host_use_proxy': 'Использовать SOCKS5-прокси для резервного адреса',
        'dual_host_route_indicator': 'Показывать индикатор состояния маршрута',
        'dual_host_route_indicator_desc': 'Зелёный домик (LAN), синий туннель (SOCKS5), жёлтый поиск (нет связи)',
        'dual_host_vpn_indicator': 'Показывать значок VPN при активном системном VPN',
        'dual_host_vpn_indicator_desc': 'Компактная плашка VPN слева вверху от иконки подключения',
        'dual_host_ping_interval': 'Интервал проверки NAS',
        'dual_host_seconds': 'сек',
        'remote_shortcut_pin_title': 'Ярлык на рабочий стол',
        'remote_shortcut_pin_sent': 'Запрос на создание ярлыка «{name}» отправлен на рабочий стол',
        'remote_intent_dialog_title': 'Интент для автоматизации (MacroDroid)',
        'remote_intent_dialog_body_intent': '1. Действие «Отправить интент» (Send Intent):\n• Цель: Действие (Activity)\n• Пакет и Класс: оставить пустыми\n• Дополнения (Extras) — тип «Строковая»:',
        'remote_intent_dialog_body_url': '2. Или через «Открыть веб-сайт / URL»:',
        'remote_intent_label_action': 'Action (Действие)',
        'remote_intent_label_conn_id': 'Extra 1: connection_id (имя или ID)',
        'remote_intent_label_remote_path': 'Extra 2: remote_path (путь к папке)',
        'remote_intent_label_uri': 'URI-ссылка',
        'remote_shortcut_open_failed': 'Не удалось открыть {name}: {error}',
    },
    'ar': {
        'dual_host_title': 'مسار مزدوج (وصول عن بُعد)',
        'dual_host_desc': 'يتصل العنوان الأساسي مباشرة عبر الشبكة المحلية (LAN). إذا لم يكن متاحا خلال 1.2 ثانية، ينتقل ZenFile تلقائيا إلى العنوان الاحتياطي أدناه',
        'dual_host_fallback_host': 'العنوان البعيد الاحتياطي (مثل IP Tailscale)',
        'dual_host_fallback_port': 'المنفذ الاحتياطي',
        'dual_host_use_proxy': 'استخدام بروكسي SOCKS5 للعنوان الاحتياطي',
        'dual_host_route_indicator': 'إظهار مؤشر حالة المسار',
        'dual_host_route_indicator_desc': 'منزل أخضر = LAN مباشر، نفق أزرق = SOCKS5، مزامنة صفراء = جارٍ الفحص',
        'dual_host_vpn_indicator': 'إظهار شارة VPN عند نشاط VPN نظامي',
        'dual_host_vpn_indicator_desc': 'شارة VPN مدمجة أعلى يسار أيقونة الاتصال',
        'dual_host_ping_interval': 'فاصل فحص NAS',
        'dual_host_seconds': 'ث',
        'remote_shortcut_pin_title': 'إضافة إلى الشاشة الرئيسية',
        'remote_shortcut_pin_sent': 'تم إرسال طلب إنشاء اختصار لـ "{name}" إلى الشاشة الرئيسية',
        'remote_intent_dialog_title': 'Intent للأتمتة (MacroDroid)',
        'remote_intent_dialog_body_intent': '1. استخدم إجراء "إرسال Intent":\n• الهدف: Activity\n• الحزمة والفئة: اتركهما فارغين\n• البيانات الإضافية (Extras) — النوع "سلسلة":',
        'remote_intent_dialog_body_url': '2. أو عبر "فتح URL":',
        'remote_intent_label_action': 'الإجراء (Action)',
        'remote_intent_label_conn_id': 'Extra 1: connection_id (الاسم أو المعرّف)',
        'remote_intent_label_remote_path': 'Extra 2: remote_path (مسار المجلد الهدف)',
        'remote_intent_label_uri': 'رابط URI',
        'remote_shortcut_open_failed': 'تعذر فتح {name}: {error}',
    },
}


def parse_spec(spec):
    if spec == 'get':
        return 'get', []
    # 形如 'method:String:name,String:error' → [(String, name), (String, error)]
    rest = spec[len('method:'):]
    params = []
    for pair in rest.split(','):
        ptype, pname = pair.split(':')
        params.append((ptype, pname))
    return 'method', params


def dart_value(text, params):
    value = text
    for _, name in params:
        value = value.replace('{%s}' % name, '${%s}' % name)
    return value


def esc(s):
    # Dart 单引号字符串源码转义：反斜杠 / 引号 / 换行（换行必须是 \n 序列，
    # 裸换行会直接产生非法源码——首版只转义了引号，阿拉伯语词条全炸）。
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
        _, params = parse_spec(spec)
        lines.append('  "%s": "%s",' % (key, json_escape(TABLES[lang][key])))
        lines.append('  "@%s": {' % key)
        # strict JSON：仅当后面还有 placeholders 时 description 才带尾逗号。
        if params:
            lines.append('    "description": "issue 83 dual route: %s",' % key)
            lines.append('    "placeholders": {')
            for j, (ptype, pname) in enumerate(params):
                tail = ',' if j < len(params) - 1 else ''
                lines.append('      "%s": {"type": "%s"}%s' % (pname, ptype, tail))
            lines.append('    }')
        else:
            lines.append('    "description": "issue 83 dual route: %s"' % key)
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
        kind, params = parse_spec(spec)
        # 幂等：getter 查 'get key;'，方法查 'key('。
        if kind == 'get' and ('get %s;' % key) in text:
            continue
        if kind == 'method' and (' %s(' % key) in text:
            continue
        lines.append('')
        lines.append('  /// No description provided for @%s.' % key)
        if kind == 'get':
            lines.append('  String get %s;' % key)
        else:
            sig = ', '.join('%s %s' % (t, n) for t, n in params)
            lines.append('  String %s(%s);' % (key, sig))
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

    # 每个类段的范围：本类锚点起点 → 下一类锚点起点（末类到文件尾）。
    seg_ends = [occurrences[i + 1] if i + 1 < len(occurrences) else len(text)
                for i in range(len(occurrences))]

    for i in range(len(occurrences) - 1, -1, -1):
        start = occurrences[i]
        end = text.find("';", start)
        if end < 0:
            raise SystemExit('end not found in %s' % path)
        end += len("';")
        table = tables[i]
        # 幂等检查限定在本类段内（全文件检查会把另一类已插入误判为本类）。
        segment = text[start:seg_ends[i]]
        lines = []
        for key, spec in KEYS:
            kind, params = parse_spec(spec)
            if kind == 'get' and ('get %s =>' % key) in segment:
                continue
            if kind == 'method' and (' %s(' % key) in segment:
                continue
            lines.append('')
            lines.append('  @override')
            if kind == 'get':
                lines.append("  String get %s => '%s';" % (key, esc(table[key])))
            else:
                sig = ', '.join('%s %s' % (t, n) for t, n in params)
                lines.append('  String %s(%s) {' % (key, sig))
                lines.append("    return '%s';"
                             % esc(dart_value(table[key], params)))
                lines.append('  }')
        if not lines:
            continue
        block = '\n'.join(lines).replace('\n', nl)
        text = text[:end] + block + text[end:]

    write_bytes(path, text.encode('utf-8'))
    print('DART %-8s +%d keys (x%d)' % (lang, len(KEYS), len(occurrences)))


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
