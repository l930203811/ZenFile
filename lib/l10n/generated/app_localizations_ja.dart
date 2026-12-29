// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class L10nJa extends L10n {
  L10nJa([String locale = 'ja']) : super(locale);

  @override
  String get msg6f3e533a => '共有ドキュメントを開いています...';

  @override
  String get msgbca59325 => 'セキュアコンテンツストリームを解析中';

  @override
  String get zenfile =>
      'ZenFileは、メディアファイルをシームレスに管理・整理・表示するためにストレージのアクセス許可が必要です。';

  @override
  String e(Object e) {
    return 'キャッシュディレクトリのクリアに失敗しました: $e';
  }

  @override
  String get msg21cefa9b => '内部ストレージ';

  @override
  String get smb => 'LAN/SMB';

  @override
  String get msg05d3c93c => 'アイテムの移動に成功しました';

  @override
  String get msgb7e3a1c2 => 'アイテムのコピーに成功しました';

  @override
  String e1(Object e) {
    return '転送に失敗しました: $e';
  }

  @override
  String get msga45bac47 => '操作がキャンセルされました';

  @override
  String e2(Object e) {
    return 'リモートサーバーへの接続に失敗しました: $e';
  }

  @override
  String e3(Object e) {
    return 'フォルダの作成エラー: $e';
  }

  @override
  String get msg3df5ef6c => '圧縮制限を超えました';

  @override
  String get msg5e32276d => '不明なアーティスト';

  @override
  String get msg497ec49d => 'ローカルフォルダ';

  @override
  String e4(Object e) {
    return 'リモートファイルのダウンロードに失敗しました: $e';
  }

  @override
  String get msg6b9ca1dd => 'フォルダを自身または同じ場所に移動することはできません';

  @override
  String e5(Object e) {
    return 'アイテムの移動に失敗しました: $e';
  }

  @override
  String get msg5238524c => 'フォルダを自身または同じ場所にコピーすることはできません';

  @override
  String e6(Object e) {
    return 'アイテムのコピーに失敗しました: $e';
  }

  @override
  String get msgc806d0fa => 'アーカイブ';

  @override
  String get msg03070d08 => 'APK';

  @override
  String get ftp => 'FTP共有';

  @override
  String get web => 'Web共有';

  @override
  String get msge86bd662 => 'デバイスギャラリー（自動）';

  @override
  String get msg16166a01 => 'デバイスオーディオライブラリ（自動）';

  @override
  String get msgbb34b7ec => '内部ストレージ（全フォルダをスキャン）';

  @override
  String get msg26a1f2d9 => 'デバイスギャラリー（スクリーンショット）';

  @override
  String get msg39e11368 => 'APKパッケージを展開中...';

  @override
  String get apk => 'パッケージ内にインストール可能なAPKが見つかりません';

  @override
  String get apk1 => '分割APKインストーラーを起動できません';

  @override
  String get msg2f0138ad => 'ファイルを圧縮中';

  @override
  String get msga2292820 => 'アーカイブの作成に成功しました';

  @override
  String get msg0683ca6b => 'アーカイブを展開中';

  @override
  String get msg1f216eda => 'アーカイブの展開に成功しました';

  @override
  String get msg5fa802be => '操作に失敗しました';

  @override
  String get msg8fccf382 => 'はい/いいえ';

  @override
  String get msgc18fb099 => '展開に成功しました。保存先を開きますか？';

  @override
  String get msg_compress_open_location => '圧縮に成功しました。保存先を開きますか？';

  @override
  String get msg4367e85a => '圧縮可能なファイルが見つかりません';

  @override
  String get msg60a4545d => '未対応の形式';

  @override
  String get msg226519e7 => 'アーカイブファイルが見つかりません';

  @override
  String get msg88d150c7 => '共有するアイテムがありません。';

  @override
  String e7(Object e) {
    return '共有ファイルの読み取りエラー: $e';
  }

  @override
  String get zenfilesmbvirtualstoragebridgen => 'ZenFile LAN/SMB仮想ストレージブリッジ\n';

  @override
  String get msgf3a485df => '新規フォルダ';

  @override
  String get msge48a7157 => '新規ファイル';

  @override
  String get zenfilebackupssettings =>
      '設定がZenFile/Backups/Settings/にバックアップされました';

  @override
  String get json => '有効な.json設定バックアップファイルを選択してください';

  @override
  String e8(Object e) {
    return '設定の復元に失敗しました: $e';
  }

  @override
  String url(Object url) {
    return 'リンクを開けません $url';
  }

  @override
  String get zenfile1 => 'ZenFileについて';

  @override
  String get v1041 => 'v1.0.43 (表示)';

  @override
  String get ui_view_update => 'バージョン更新';

  @override
  String get update_github_check => 'GitHub バージョンチェック';

  @override
  String update_current_version(String version) {
    return '現在のバージョン：$version';
  }

  @override
  String get update_checking => 'アップデートを確認中…';

  @override
  String get update_latest => '最新バージョンです';

  @override
  String update_new_version(String version) {
    return '新しいバージョンがあります：$version';
  }

  @override
  String get update_check_failed => '更新の確認に失敗しました。ネットワークを確認して再試行してください';

  @override
  String get update_retry => '再試行';

  @override
  String get update_dialog_ignore => '無視';

  @override
  String get update_dialog_update => '更新';

  @override
  String get update_startup_prompt => '起動時に通知';

  @override
  String get update_dialog_no_remind => '今後表示しない';

  @override
  String get update_prompt_off_hint => '起動時の更新通知をオフにしました。バージョン更新ページで再度オンにできます。';

  @override
  String get update_changelog_empty => 'このバージョンの更新履歴はありません';

  @override
  String get update_ignored_hint => 'このバージョンの起動時通知は無視されています';

  @override
  String get update_download_install => 'ダウンロードしてインストール';

  @override
  String get update_downloading => 'アップデートをダウンロード中…';

  @override
  String get update_download_failed => 'ダウンロードに失敗しました。再試行してください';

  @override
  String get update_view_github => 'GitHub で確認';

  @override
  String get zenfileflutter =>
      'ZenFileはFlutterで構築された美しく、スムーズで、オープンソースのファイルマネージャーとオフラインメディアセンターです。究極のパフォーマンス、クリーンなすりガラスの美学、シームレスなユーザー体験のために設計されています。';

  @override
  String get msga12ebf50 => '超高速体験';

  @override
  String get msgfccb5a01 => 'ステートレスキャッシュと非同期スキャン';

  @override
  String get msg6d8fbdac => '暗号化セキュアワークスペース';

  @override
  String get ftpsftpwebdav => 'FTP、LAN、SFTP、WebDAVに対応';

  @override
  String get msge8f352b9 => '美しいインターフェース';

  @override
  String get amoled => 'AMOLEDピュアブラック & 鮮やかなテーマ';

  @override
  String get msge8069659 => 'リポジトリにスターをつける';

  @override
  String get telegram => 'Telegramチャンネルに参加';

  @override
  String get msg5f84adea => 'アプリを友達にシェア';

  @override
  String get zenfilehttpsgithubcoml930203811zenfilereleases =>
      'ZenFileをおすすめ：美しいオフラインファイルマネージャーとメディアセンター https://github.com/l930203811/ZenFile/releases';

  @override
  String get github => 'GitHubソースコードを見る';

  @override
  String get officialWebsite => '公式ウェブサイト';

  @override
  String get sequeldpdnsorg => '連絡先メール：930203811@qq.com';

  @override
  String get msged8518d7 => 'メールアドレスをクリップボードにコピーしました';

  @override
  String get qq => 'QQグループ番号をクリップボードにコピーしました';

  @override
  String get bysequel => '心を込めて作成 ❤️ by Sequel';

  @override
  String get zenfile2 => '修正版 © 2026 ZenFile. 全著作権所有。';

  @override
  String get based_on_nfile => 'Senzme の NFile をベースに開発。オリジナル著作権 © 2026 NFile.';

  @override
  String get msg138d3725 => 'あなたのサポートが更新の原動力です ❤️';

  @override
  String get msgccd097a7 => 'Alipay';

  @override
  String get msgbffe28c8 => 'WeChat Pay';

  @override
  String get msg0537b04e => '画像を長押ししてギャラリーに保存できます。ご支援ありがとうございます！';

  @override
  String get zenfilev1041 => 'ZenFile をダウンロード';

  @override
  String get msg9d287020 => '123クラウド';

  @override
  String get msgb2b41b6a => '115クラウド';

  @override
  String get msg77ee718b => 'Baiduクラウド';

  @override
  String get msgbff1432a => 'Quarkクラウド';

  @override
  String get msge03395d0 => 'PikPakクラウド';

  @override
  String get svg => 'SVGファイルの完全サポートを追加（サムネイルプレビューと表示）';

  @override
  String get ziprar7ztargz => 'アーカイブ形式の色分けを追加（zip/rar/7z/tar/gzそれぞれに固有の色）';

  @override
  String get msg09a6e11b => 'リモートファイルのダウンロード後に再生する機能を追加';

  @override
  String get msg1c3206b8 => 'カテゴリページで展開後にブラウズページに遷移できない問題を修正';

  @override
  String get msgb1e4da91 => '「キャッシュディレクトリを表示」と「展開後に保存先を開く」によるページフリーズの問題を修正';

  @override
  String get yyyymmdd => 'ファイル日付フォーマットをyyyy-MM-ddに最適化';

  @override
  String get msg4c425252 => 'デフォルトで24時間制の時刻表示を有効化';

  @override
  String get msg1eaf4abb => 'パスバーの全面最適化（よりコンパクトなパンくずボタンと矢印スタイル）';

  @override
  String get msgd3381817 => 'タブバーとパスバーを全体に上に移動し、ファイルリストにより多くのスペースを確保';

  @override
  String get msg342688b2 => 'デュアルウィンドウのヘッダー領域を簡素化（高さを30%削減）';

  @override
  String get msg8954452f => 'デュアルウィンドウモードでリモートサーバーが非アクティブなタブを置き換えるように変更';

  @override
  String get msgac5a0315 => '戻るジェスチャーの最適化：選択状態で戻ると選択を解除し、ページを終了しない';

  @override
  String get msg1904388e => '二本指で右にスワイプしてドロワーを開き、左にスワイプしてカテゴリ/ブラウズページを切り替え';

  @override
  String get msg2762c070 => '二本指スワイプの切り替えを追加（一般設定と動作設定でオフにできます）';

  @override
  String get msg48dca69a => 'プログレスバーを円形ラインスタイルに変更し、中央にパーセンテージを表示';

  @override
  String get windows => 'リモートパスの互換性修正（Windowsプラットフォームのパス区切り文字の問題）';

  @override
  String get msg65eefc98 => 'アドレスバーの切り替えを装飾済みのパンくずリストの制御に変更';

  @override
  String get msg96a6856a => 'デフォルトホーム設定（カテゴリページまたはブラウズページをスタートページに選択可能）';

  @override
  String get msg250213fd => '新しいAPKアイコン（自然な禅のスタイル）';

  @override
  String get msg7f53e8b1 => '円形パーセンテージプログレスバー（ファイルのコピー/移動時に表示）';

  @override
  String get msg051469b5 => '操作成功後にプログレスバーを自動的に閉じ、手動確認が不要に';

  @override
  String get msge4c4d5e2 => 'ファイル操作メニューをボトムポップアップに変更（タブバーを隠さない）';

  @override
  String get msga33dbb51 => '選択モードのアクションバーを画面下部に移動（選択済み数インジケーター付き）';

  @override
  String get msge6c84f11 => '修正：アイコン切り替え後にアプリ詳細をタップして開く';

  @override
  String get msg46b8ca8f => '修正：リモートコピー後にローカルページに切り替えた際の異常';

  @override
  String get msgb3dea5f5 => 'テキストビューアの長押しメニューでコピーと全選択をサポート（日本語化済み）';

  @override
  String get msga4c92214 => 'ドラッグ＆ドロップダイアログのレイアウト最適化（よりコンパクト）';

  @override
  String get msg32854144 => 'カテゴリページのアイコンで円形/角形の背景切り替えをサポート';

  @override
  String get msg3a93e257 => 'カテゴリアイコンの形状設定（外観とテーマで切り替え）';

  @override
  String get zenfile3 => 'ZenFile初回リリース';

  @override
  String get msg47b760ed => 'マルチタブサポート';

  @override
  String get ftpsftpwebdavsmb => 'リモートサーバー接続（FTP/SFTP/WebDAV/SMB）';

  @override
  String get msg4b736dfb => 'ファイル暗号化金庫';

  @override
  String get ftpwebdav => 'FTP/WebDAVサーバー機能';

  @override
  String get msg03257c2d => 'カスタムテーマと外観設定';

  @override
  String get msg5cce42e6 => 'リモートサーバーのファイルドラッグ＆ドロップ操作の最適化';

  @override
  String get msg074f1ce7 => 'カスタムアプリランチャーアイコン機能の改善';

  @override
  String get msg5c66ffab =>
      'リモートサーバーのファイルリストで長押しするとドラッグ＆ドロップダイアログが表示されることがある（次回バージョンで修正）';

  @override
  String get bug1sequeldpdnsorgqq792408214 =>
      '最適化の提案やバグを発見した場合は、メール930203811@qq.comまたはQQグループ792408214までご連絡ください。';

  @override
  String get msgd054a84c => '長押しで画像を保存';

  @override
  String get msgb3b83e12 => '画像の読み込みに失敗しました';

  @override
  String get msgc2790d54 => '画像を保存するにはストレージのアクセス許可が必要です';

  @override
  String get msg1292d351 => '画像をギャラリーに保存しました';

  @override
  String e9(Object e) {
    return '保存に失敗しました: $e';
  }

  @override
  String get msg7a4ee0c7 => '共有可能なファイルがありません';

  @override
  String get msg45326802 => 'アイテムの削除に成功しました';

  @override
  String e10(Object e) {
    return '共有エラー: $e';
  }

  @override
  String get msg4fb42e6e => 'クリップボードにコピーしました';

  @override
  String get msge5212c58 => 'クリップボードに切り取りました';

  @override
  String get msgc8ce4b36 => '名前の変更';

  @override
  String get msgf139c5cf => '新しい名前を入力';

  @override
  String get msg_rename_extension_warning_title => '拡張子の変更';

  @override
  String get msg_rename_extension_warning_content =>
      'ファイルの拡張子を変更しようとしています。これによりファイルが正しく開けなくなる可能性があります。続行しますか？';

  @override
  String get msg_rename_extension_confirm => '変更を確認';

  @override
  String get msg53518c22 => 'ファイルを削除';

  @override
  String get msg47809e5d => '最近のファイルはありません';

  @override
  String get msg7a7e6c25 => '新しく作成またはダウンロードしたファイルがここに表示されます。';

  @override
  String get msg765d1698 => '選択したアイテムを削除';

  @override
  String get msg365f2f0a => 'アイテムの削除に成功しました ✓';

  @override
  String successcount(Object successCount) {
    return '$successCount個のアイテムをアーカイブに追加しました ✓';
  }

  @override
  String count(Object count) {
    return '$count個のアイテムをアーカイブに貼り付けました ✓';
  }

  @override
  String get msg39cb3352 => 'アーカイブを読み取れません';

  @override
  String get msg99abedc6 => '現在のフォルダに展開';

  @override
  String get msg8d0cfb58 => 'ファイルを追加';

  @override
  String get msg5bf1fb72 => 'ロスレスオーディオ';

  @override
  String get msg47cab5ae => 'スリープタイマー';

  @override
  String get msg50c1b248 => 'バックグラウンド再生を停止しました';

  @override
  String get msg6d16d396 => 'バックグラウンド再生が有効です';

  @override
  String get msg3038d9b8 => 'シャッフル: オフ';

  @override
  String get msg29eed1da => 'バックグラウンド再生';

  @override
  String get msg4aa059f7 => 'タップしてバックグラウンド再生を停止';

  @override
  String get msg8f7f4490 => 'コントロールボタン付きの通知を表示';

  @override
  String get msgb7c87215 => 'サウンドエフェクトとイコライザー';

  @override
  String get msgfc449780 => 'プロパティ';

  @override
  String get msgb4fbc92c => 'バックアップと復元';

  @override
  String get zenfilebackupssettings1 => '現在の設定を選択したパスにバックアップ';

  @override
  String get json1 => '以下のリストからバックアップファイルを選択して復元';

  @override
  String get msg534c621a => 'バックアップディレクトリ';

  @override
  String get msg396b7d3f => 'ファイルサイズ';

  @override
  String get msgc047ee32 => '最終バックアップ時刻';

  @override
  String get msg917fd6ef => 'エクスポートするデータがありません。';

  @override
  String get sqlite => 'SQLiteデータベースリーダー';

  @override
  String get msg03a0d224 => 'テーブル構造';

  @override
  String get sql => 'SQLコンソール';

  @override
  String get msge2f0fe67 => 'データベースを開けませんでした';

  @override
  String get msg8bb11da4 => 'このデータベースにテーブルが見つかりません。';

  @override
  String get msg7796aa3e => '行を検索...';

  @override
  String get msg15f26697 => '行が見つかりません';

  @override
  String get msg0eaa935b => '構造の詳細が読み込まれていません。';

  @override
  String get sql1 => 'SQLエディター';

  @override
  String get select => 'SELECTテンプレート';

  @override
  String get csv => '結果をCSVとしてエクスポート';

  @override
  String get select1 => 'SELECTクエリを実行して結果を表示します。';

  @override
  String get msgd1ad9002 => 'クエリの実行エラー。';

  @override
  String targetpath(Object targetPath) {
    return 'パスをコピーしました: $targetPath';
  }

  @override
  String get msg6ed14da7 => '次のレベル';

  @override
  String get msgcd0b9aca => '選択を削除';

  @override
  String get msgee14ee27 => 'このアイテムを削除しますか？';

  @override
  String filenamecreatedname(Object createdName, Object fileName) {
    return '\"$fileName\"は既に存在します。\"$createdName\"を作成しました。';
  }

  @override
  String foldernamecreatedname(Object createdName, Object folderName) {
    return '\"$folderName\"は既に存在します。\"$createdName\"を作成しました。';
  }

  @override
  String get msgbd165c40 => '新しい空のテキストドキュメントを作成';

  @override
  String get msg68ac91eb => '新規アーカイブ';

  @override
  String get msg881f6a80 => '現在のフォルダの内容を圧縮';

  @override
  String get msg97301f64 => '表示と並べ替えオプション';

  @override
  String get msg829cb1dd => 'リスト表示';

  @override
  String get msg0a4ebb8d => 'サイズと間隔オプション';

  @override
  String get msg88062f93 => 'アイコンとフォルダサイズ';

  @override
  String get msga7c781f5 => 'サイズと間隔';

  @override
  String get msga2946a1a => '並べ替え方法';

  @override
  String get za => '名前 (Z-A)';

  @override
  String get msg2e2a26bb => 'サイズ（大）';

  @override
  String get msgf437ace4 => 'このフォルダのみ';

  @override
  String get msg551f98ba => 'このディレクトリにはファイルやサブフォルダが含まれていません。';

  @override
  String get ui_favorites => 'お気に入り';

  @override
  String get ui_favorites_swipe_hint => '画面の下から上にスワイプして「お気に入り」を開けます';

  @override
  String get ui_pin_browse_bar => '操作バーを固定';

  @override
  String get ui_pin_browse_bar_hint => 'スクロール時に下部の操作バーを自動的に折りたたまず、表示したままにします';

  @override
  String get ui_favorites_reorder_hint => '項目を長押しするとドラッグで並べ替えできます';

  @override
  String get ui_connection_reorder_hint => 'カードを長押しするとドラッグで並べ替えできます';

  @override
  String get ui_new_favorite => 'お気に入りに追加';

  @override
  String get ui_bookmark_this_page => 'このページをブックマーク';

  @override
  String get ui_favorite => 'お気に入り';

  @override
  String msg_favorited(Object name) {
    return '$name をお気に入りに追加しました';
  }

  @override
  String get ui_add_to_favorites => 'お気に入りに追加';

  @override
  String get ui_group => 'グループ';

  @override
  String get ui_new_group => '新規グループ';

  @override
  String get ui_group_name => 'グループ名';

  @override
  String get ui_default_group => 'デフォルト';

  @override
  String get ui_add => '追加';

  @override
  String get ui_edit_favorite => 'お気に入りを編集';

  @override
  String get ui_add_favorite => 'お気に入りに追加';

  @override
  String get ui_select_group => 'グループを選択';

  @override
  String get ui_save => '保存';

  @override
  String get ui_rename_group => 'グループ名を変更';

  @override
  String get ui_delete_group => 'グループを削除';

  @override
  String msg_delete_group_confirm(Object name) {
    return 'グループ「$name」を削除すると、含まれるすべてのお気に入りも削除されます。この操作は元に戻せません。';
  }

  @override
  String get msg_please_enter_path => 'パスを入力してください';

  @override
  String get msg_please_enter_name => '名前を入力してください';

  @override
  String get msg_please_enter_group_name => 'グループ名を入力してください';

  @override
  String get msg_favorite_exists => 'このパスは既にお気に入りです';

  @override
  String get msg4dfc167a => 'このフォルダのカスタム並べ替えを有効にする';

  @override
  String get msge4c84f81 => 'ショートカットを追加';

  @override
  String get msgd730e478 => 'システムルート';

  @override
  String get msg35546526 => 'ネットワーク接続';

  @override
  String get msg67a6ea5e => 'ネットワーク接続を追加';

  @override
  String get msgcc51d6c2 => '接続を削除';

  @override
  String get msg6e0f9cef => 'ホームカテゴリ';

  @override
  String get msge9691076 => '空のフォルダ';

  @override
  String get msg17093362 => '操作をキャンセル';

  @override
  String get msg681c0f39 => 'グローバル検索';

  @override
  String get msg0c36f64f => 'ドキュメントのみ';

  @override
  String get msg26b041dd => 'オーディオのみ';

  @override
  String get msge632ba85 => 'アーカイブのみ';

  @override
  String label(Object label) {
    return '$label フィルターが有効です';
  }

  @override
  String get msg0e77af8a => '隠しフォルダ';

  @override
  String e11(Object e) {
    return '読み込みエラー: $e';
  }

  @override
  String get msg5937f822 => '（空白のスライド）';

  @override
  String get msg360d0b37 => '保存に成功しました ✓';

  @override
  String get pdf => 'PDF表示設定';

  @override
  String get msg09c933bf => '大型、デザインが複雑、またはスキャンされたドキュメントのレンダリングパフォーマンスを最適化します。';

  @override
  String get msg701a85d4 => '標準モード';

  @override
  String get msg2722d1a7 => 'テキストドキュメントに最適';

  @override
  String get msgb2b08d54 => 'パンフレットや写真に最適';

  @override
  String get msg8b519c02 => 'ページレイアウト';

  @override
  String get msg7f2cd152 => '連続（垂直スクロールリスト）';

  @override
  String get msg151ea324 => 'スクロール方向';

  @override
  String get msg7d45ded6 => '垂直（上から下へスクロール）';

  @override
  String get msg176ef589 => 'テキスト選択を有効にする';

  @override
  String get msg864f8706 => 'オフにするとページのレンダリング速度が大幅に向上し、スクロールのカクつきが解消されます。';

  @override
  String get msgd28847a2 => '新規ドキュメント';

  @override
  String get msg3007c452 => 'その他のオプション';

  @override
  String get msg452dba7c => '自動折り返し';

  @override
  String get msgc31f9440 => '行番号を表示';

  @override
  String get msg1d93c30b => '別のアプリで開く';

  @override
  String get msgace80573 => '（空のファイル）';

  @override
  String get msg030f48bd => 'アプリで開く';

  @override
  String get msgfd96af00 => '共有機能は近日公開';

  @override
  String get ui_share => '共有';

  @override
  String get ftp1 => 'FTPサーバーが正常に停止しました';

  @override
  String ftpe(Object e) {
    return 'FTPサーバーの起動エラー: $e';
  }

  @override
  String get msg5c202e56 => '設定を変更する前にサーバーを停止してください';

  @override
  String get msgfca29cb3 => 'ポートを変更';

  @override
  String get msg8a0b5bf5 => '無効なポート番号';

  @override
  String get msg3bce2199 => 'ユーザー名を設定';

  @override
  String get msg0b62b5ce => 'ユーザー名は空にできません';

  @override
  String get ftp2 => 'FTPサーバー';

  @override
  String get msg5ab96a6d => '設定を編集する前にサーバーを停止してください';

  @override
  String get msgc400f106 => 'ディレクトリを変更';

  @override
  String get msgb5eb59fc => 'ユーザーを設定';

  @override
  String get msg70c53afb => '匿名アクセス';

  @override
  String get msg8e2021aa => 'ショートカットを作成';

  @override
  String get msgd70e9bdf => '非アクティブ';

  @override
  String get msg7ae644e4 => 'ネットワーク状態';

  @override
  String get msg5d57821d => 'サーバーアドレス';

  @override
  String get msgfefea1b3 => 'ホームディレクトリ';

  @override
  String get msg124d9054 => '隠しファイルを表示';

  @override
  String get tlsftp => '明示的TLSベースのセキュアFTP接続';

  @override
  String get msg1f4c1042 => 'フォルダ';

  @override
  String get msgf2ef53c0 => 'このフォルダ内を検索...';

  @override
  String get msgfff96ede => 'その他の操作';

  @override
  String get msg88e45bb8 => 'ストレージを検索';

  @override
  String query(Object _query) {
    return '\"$_query\"に一致するものが見つかりませんでした';
  }

  @override
  String get msge109d1ea => 'ダッシュボードの更新に成功しました';

  @override
  String get msg05cea075 => 'もう一度押してアプリを終了';

  @override
  String get msg7498c202 => 'アプリを終了';

  @override
  String get msg03247b17 => '終了しますか？戻るボタンをもう一度押すか、終了をタップしてアプリを閉じてください。';

  @override
  String get msg354c1c9a => 'ダッシュボードを更新';

  @override
  String get msg19021d08 => 'カスタムショートカットカテゴリ';

  @override
  String get html => 'HTMLプレビュー';

  @override
  String get msgfba1f416 => 'フォルダ名を入力';

  @override
  String get msg33b0b21c => 'フォルダを選択';

  @override
  String get msgff3200cc => '選択をクリア';

  @override
  String get msg4614630a => 'フォルダが空です';

  @override
  String get msg5dc1fa7b => 'このフォルダを使用';

  @override
  String get selectStorageDrive => 'ストレージドライブを選択';

  @override
  String get markdown => 'Markdownプレビュー';

  @override
  String get items => '項目';

  @override
  String count1(Object count) {
    return '選択した$count個のアイテムを削除しますか？';
  }

  @override
  String count2(Object count) {
    return '$count個のアイテムを正常に削除しました';
  }

  @override
  String pastedcountdestdir(Object destDir, Object pastedCount) {
    return '$pastedCount個のアイテムを$destDirに貼り付けました';
  }

  @override
  String get msgfadbb0bc => '共有可能なファイルがありません。';

  @override
  String get msg3ad97542 => '名前変更可能な物理ファイルが見つかりません';

  @override
  String get msg1303e638 => '更新日時';

  @override
  String get prop_created => '作成日時';

  @override
  String get msg5bab3781 => 'メディア情報';

  @override
  String get msg880a18f3 => 'アイテムを選択しました';

  @override
  String get msgea9ecb93 => '合計サイズ';

  @override
  String get msg5556baa3 => '長押しで開く方法';

  @override
  String get msg631cd220 => '削除の確認';

  @override
  String name(Object name) {
    return '$nameを削除しました';
  }

  @override
  String get msgcd8264f1 => '場所を表示';

  @override
  String get msg2a4cfb07 => '開く方法';

  @override
  String get msg8bf52387 => 'ファイルが見つからないか、共有できません。';

  @override
  String get msg419be096 => 'ここに貼り付け';

  @override
  String get msg5093bc80 => '新しいもの順';

  @override
  String get msgbc74b5a8 => '日付順';

  @override
  String get msgef7ae768 => '新しいもの順（月別グループ）';

  @override
  String get msgb8140039 => '古いもの順（月別グループ）';

  @override
  String ui_month_group_header(int year, int month) {
    return '$year年$month月';
  }

  @override
  String get msg424a0110 => '不明な日付';

  @override
  String get msgb19671d6 => 'すべてのアイテム';

  @override
  String get msg11fea612 => '日付と時刻';

  @override
  String get msg12e86877 => 'ファイルサイズ / アイテム数';

  @override
  String get msg7908038f => 'なし / 情報を隠す';

  @override
  String get msg9136d4dc => '右側に追加情報を表示しない';

  @override
  String get msg84986f91 => '最終更新日時を表示';

  @override
  String get msgfc000737 => 'ファイルはサイズを表示、フォルダはアイテム数を表示';

  @override
  String get msg83de16cc => '末尾情報スタイルを選択';

  @override
  String get msgaa2a18a1 => '三点メニューボタンが非表示のとき、ファイルとフォルダの右側に表示される内容を選択します。';

  @override
  String get msg26e4c5d6 => 'アドレスバーを表示';

  @override
  String get windows1 => 'ファイルリストの上部に現在のパスのパンくずナビゲーションを表示し、任意の階層をタップして移動できます';

  @override
  String get msg74e86197 => 'フォルダ（ギャラリー）優先ビューで画像/動画のショートカットカテゴリを直接開く';

  @override
  String get msga1fbf3c6 => 'Androidナビゲーションバーを隠す';

  @override
  String get msg02dddc02 => '下部ナビゲーションバーを隠して画面スペースを最大化（上にスワイプで表示）';

  @override
  String get msg50923c95 => 'すべての記憶済み「開く方法」の関連付けをクリア';

  @override
  String get msg6fdc09ac => '「開く方法」ダイアログをスキップ';

  @override
  String get msg0a4b0442 => 'アプリ選択ダイアログをバイパスし、デフォルトビューアで直接ファイルを開く';

  @override
  String get msge1157984 => '起動時にカテゴリページまたはブラウズページに入るかを選択';

  @override
  String get msgae1854a2 => '二本指で左右にスワイプしてカテゴリーページ／ブラウズページの切り替えまたはドロワーを開く';

  @override
  String get msg11b1ec65 => 'ブラウズページに操作バー（戻る、進む、新規、タブ複製、上へ）を表示';

  @override
  String get msg7e7765b6 => 'ドット(.)で始まるシステムファイルとフォルダを表示（カテゴリページにも適用）';

  @override
  String get msg86f3d70f => 'フォルダとファイルのカウントタイトルを表示';

  @override
  String get msg40e9c325 => 'ストレージタイトルバーの下にフォルダとファイルの総数を表示';

  @override
  String get ampm24 => 'リストで12時間（AM/PM）と24時間の時刻形式を切り替え';

  @override
  String get msg25ee6612 => 'リストで時刻と日付を隠す';

  @override
  String get msg337359a6 => 'ファイルとフォルダの更新日時を完全に隠す';

  @override
  String get msga517863e => 'ディレクトリ内のファイルとフォルダの総数を計算して表示';

  @override
  String get msg59a24fcb =>
      'ディレクトリ内のすべてのファイルの合計サイズを計算して表示（リストのパフォーマンスに影響する場合があります）';

  @override
  String get msg309e2a28 => 'ナビゲーションバーを上部または下部に表示';

  @override
  String get msge34c23ff => '上部';

  @override
  String get msg3341e3ed => 'ナビゲーションバーはページの上部に表示されます';

  @override
  String get msg8c414b06 => '下部';

  @override
  String get msg5d2c8e7f => 'ナビゲーションバーはページの下部に表示されます';

  @override
  String get msg9b7639ac => 'ブラウズとメディアページの選択アクションバーにアイコンのみを表示';

  @override
  String get msgdd69671b => '戻る時に短く点滅し、終了したフォルダにスクロール';

  @override
  String get msg57736228 => '実際の画像と動画のサムネイルを表示（汎用ファイルアイコンの代わり）';

  @override
  String get msg1eda8a50 => 'ファイル名を3行まで折り返して表示（切り捨ての代わり）';

  @override
  String get msgc7196afd => 'フォルダとファイルの横の三点メニューボタンを隠す';

  @override
  String get msgad54815d => 'ファイルを長押ししてドラッグ：同じストレージ内では移動、異なるストレージ間ではコピー';

  @override
  String get msg5dff8f2d => 'ファイルをドロップ時にコピー／移動のオプションダイアログを表示';

  @override
  String get msg4b0a7063 => '複数のフォルダを別のタブで開いて素早くナビゲーション';

  @override
  String get msgf04ac00d => '2つのディレクトリを並べて表示し、簡単にファイルを転送';

  @override
  String get msgd1591ba4 => 'アプリ起動時に前回ブラウズしたフォルダを開く';

  @override
  String get msg25792550 => '削除したファイルとフォルダをごみ箱に移動（完全削除の代わり）';

  @override
  String get msg1b9633fe => 'テーマカラー / ダイナミックテーマ';

  @override
  String get msg64db4c2d => 'フォルダアイコンスタイル';

  @override
  String get msgece44aa5 => 'アプリドロワーボタンスタイル';

  @override
  String get amoled1 => 'AMOLEDピュアブラックモード';

  @override
  String get amoled2 => 'ダークモードでAMOLED画面にピュアブラック背景を使用';

  @override
  String get msg5228b59f => 'アプリタイポグラフィ / フォント';

  @override
  String get msge7d18d73 => 'カスタムショートカット';

  @override
  String get msg036fe6a4 => 'ショートカットカテゴリアイテムの並べ替えと表示/非表示を切り替え';

  @override
  String get msgead3e5c5 => '設定を検索...';

  @override
  String get msg2590095f => '設定カテゴリ';

  @override
  String get msgfdae44c3 => '一般と動作';

  @override
  String get msgeae34685 => 'デフォルト画面、ナビゲーションコントロール、ショートカット';

  @override
  String get msg91b228b8 => 'テーマ、アプリアイコン、フォルダスタイル、タイポグラフィ';

  @override
  String get msgad6e8bb8 => 'ファイルブラウザオプション';

  @override
  String get msg8ddc4963 => 'アドレスバー、隠しファイル、タブ、ドラッグ＆ドロップ';

  @override
  String get msg45db4e2a => 'フォルダサイズ、カウント、日時フォーマット';

  @override
  String get msg09ca4d86 => 'デフォルトギャラリービューとサムネイルプレビュー';

  @override
  String get msgeb3693fb => '開く操作とデフォルトビューアの設定';

  @override
  String get msg3a6a39ae => 'ごみ箱の切り替えと自動削除期間';

  @override
  String get msg9edfaff3 => 'すべてのアプリ設定をバックアップまたは復元';

  @override
  String get msg99c9cc56 => '他のキーワードで検索してみてください';

  @override
  String get msga432d127 => 'デフォルトホーム';

  @override
  String get msg226fc6ae => 'カテゴリページ';

  @override
  String get msgd48a082d => '二本指スワイプでページ切替';

  @override
  String get msgaac01f32 => '一本指スワイプ';

  @override
  String get msg59c7debc => '前回開いたフォルダを記憶';

  @override
  String get msgce732d8a => '下部バー（ホーム/ブラウズ）のテキストラベルを隠し、よりシンプルに';

  @override
  String get msg1cfeaace => 'ファイルブラウザとナビゲーション';

  @override
  String get msgd33e3082 => 'フォルダ終了時のハイライト';

  @override
  String get msga4333788 => 'メディアとデフォルト操作';

  @override
  String get msg20c87c8e => 'デフォルトのギャラリー優先ビュー';

  @override
  String get msg72b1f919 => 'すべてのデフォルトビューアの選択をリセットしました';

  @override
  String get msge99f4762 => 'ごみ箱を有効にする';

  @override
  String get msg2c8a394a => 'ブラウズページ';

  @override
  String get msg2c3c5a35 => 'アイコン形状';

  @override
  String get msg267fcd86 => '3日ごと';

  @override
  String get msg9104c0c5 => '2週間ごと';

  @override
  String days(Object days) {
    return '$days日ごと';
  }

  @override
  String get msg673ad9d4 => 'リモートサーバーのキャッシュをクリアしました';

  @override
  String get msgd9f142c4 => 'キャッシュの自動クリーンアップ';

  @override
  String get msg5472ef41 => 'ネットワークサーバーからダウンロードしたキャッシュファイルを今すぐクリア';

  @override
  String get msgac7687d9 => 'リモートサーバーのキャッシュファイルがあるディレクトリを表示';

  @override
  String get msg_remote_thumb_cache => 'リモートメディアのサムネイル';

  @override
  String get msg_zip_thumb_cache => 'アーカイブ内のサムネイル';

  @override
  String get msg_temp_download_cache => '一時ダウンロードファイル';

  @override
  String get msg_public_cache_dir => '共有ストレージ診断ディレクトリ';

  @override
  String get msg_cache_dir_private_hint =>
      'App-private cache is automatically reclaimed by the system when storage is low. Tap \"Clear now\" to wipe all caches and regenerate them.';

  @override
  String get msg225f6249 => 'ネットワークサーバー上の画像と動画のサムネイルプレビューを表示';

  @override
  String get materialyou => 'Material You（ダイナミック壁紙カラー抽出）';

  @override
  String get msg05cff3ad => 'ビタントオレンジ';

  @override
  String get msg5ed35657 => 'ロイヤルパープル';

  @override
  String get msge74a7283 => 'アンバーゴールド';

  @override
  String get msg3904ba87 => 'サイバーピンク';

  @override
  String get msgd58d230a => 'サファイアブルー';

  @override
  String get msg508b005e => 'ライムグリーン';

  @override
  String get msgefdde083 => 'サンセットピーチ';

  @override
  String get msg628e73a9 => 'デフォルトブルー（象徴的なブルー）';

  @override
  String get msg8244d240 => 'クラシックソリッド';

  @override
  String get msgf08d9b15 => 'モダンラウンド';

  @override
  String get msge5fba3dd => 'スタースペシャル';

  @override
  String get msgfe4254dc => 'ドキュメントスニペット';

  @override
  String get msg84719fd5 => 'ミニマルストローク';

  @override
  String get zenfile4 => 'ブレイクストローク';

  @override
  String get vuesax => 'カテゴリグリッド / Vuesaxグリッド';

  @override
  String get msg5dc988f4 => 'ハンバーガーメニュー / クラシックメニュー';

  @override
  String get msgd06ba04f => 'M3 エクスプレッシブ 1';

  @override
  String get msg5090469e => 'M3 エクスプレッシブ 2';

  @override
  String get d => 'M3 エクスプレッシブ 3';

  @override
  String get msg67836b24 => 'ミニマル';

  @override
  String get msgf08c8dc4 => 'グラスモーフィズム';

  @override
  String get msgdesign6 => 'サイバーパンク';

  @override
  String get msgdesign7 => 'ニューモーフィズム';

  @override
  String get msgdesign8 => 'クラシック 2';

  @override
  String get msgdesign9 => 'クラシック 3';

  @override
  String get msgdesign10 => 'ユーザーデザイン 1';

  @override
  String get msgdesign11 => 'ユーザーデザイン 2';

  @override
  String get msg7372dc9f => 'カスタムアイコン';

  @override
  String get msg3004e40a => 'デフォルトロゴ（ナチュラル禅）';

  @override
  String get msgc540e940 => 'ドットマトリックスとサンセリフ';

  @override
  String get msg00ea5776 => 'オプティモダンサンセリフ';

  @override
  String get msg7bdbfaa5 => 'ジェットブレインズモノスペース';

  @override
  String get msgdcb4082d => 'モンテッサリサンセリフ';

  @override
  String get msg9d7001d9 => 'カスタムインポートフォント';

  @override
  String get msgc2f5e9e4 => '象徴的デフォルト';

  @override
  String get msg6a7c758f => 'なし（自動削除を無効）';

  @override
  String days1(Object days) {
    return '$days日後';
  }

  @override
  String get msgfe76ae54 => 'アプリ起動時にデフォルトで表示されるページを選択';

  @override
  String get msg8af2412a => '起動時にショートカットカテゴリページを表示';

  @override
  String get msg245c3258 => '起動時にファイルブラウズページを表示';

  @override
  String get msg4439669d => '二本指で左右にスワイプしてカテゴリーページ／ブラウズページの切り替えまたはドロワーを開く';

  @override
  String get msg46978666 => '一本指の左右スワイプでカテゴリページ、ブラウズページを切り替え、またはドロワーを開く';

  @override
  String get msgbc9bf336 => '二本指スワイプ';

  @override
  String get msg563871d3 => '二本指の左右スワイプでカテゴリページ、ブラウズページを切り替え、またはドロワーを開く';

  @override
  String get msgca71ac0c => 'テーマカラーを選択';

  @override
  String get msg732630c1 => 'フォルダアイコンスタイルを選択';

  @override
  String get msgf9224d98 => 'ドロワーボタンスタイルを選択';

  @override
  String get msgc337ecfa => 'カテゴリアイコンの形状を選択';

  @override
  String get msgf18bc3d9 => 'アプリランチャーアイコン';

  @override
  String get logo => 'アプリランチャーアイコンにカスタムロゴを選択してください。一部のランチャーでは更新に数秒かかる場合があります。';

  @override
  String get msg64a6476a => 'デフォルト';

  @override
  String get app_icon_classic2 => 'クラシック 2';

  @override
  String get app_icon_classic3 => 'クラシック ゴールド';

  @override
  String get app_icon_cyberpunk => 'サイバーパンク';

  @override
  String get app_icon_glassmorphism => 'グラスモーフィズム';

  @override
  String get app_icon_m3_expressive => 'M3 エクスプレッシブ';

  @override
  String get app_icon_minimal_flat => 'ミニマル フラット';

  @override
  String get app_icon_neumorphism => 'ニューモーフィズム';

  @override
  String get app_icon_classic4 => 'クラシック4';

  @override
  String get app_icon_3d_gradient => '3Dグラデーション';

  @override
  String get app_icon_glossy_blue => 'グロッシーブルー';

  @override
  String get app_icon_paper_gray => 'ペーパーグレー';

  @override
  String get app_icon_metal_frost => 'つや消しメタル';

  @override
  String get app_icon_blue_folder => '青いフォルダ';

  @override
  String get app_icon_blue_gold => 'ダークブルーゴールド';

  @override
  String get app_icon_blue_folder_white => 'ブルーホワイトフォルダ';

  @override
  String get app_icon_blue_folder_gradient => 'グラデーションブルーフォルダ';

  @override
  String get app_icon_deep_blue_gold => 'ディープブルーゴールドフォルダ';

  @override
  String get app_icon_sunset_zf => 'サンセットパープル';

  @override
  String title(Object title) {
    return 'アプリアイコンを$titleに切り替えました';
  }

  @override
  String get msgad76161f => 'カスタムアイコンを選択';

  @override
  String get pngjpgwebp => '画像ファイルを選択してください（PNG/JPG/WEBP）';

  @override
  String get msgb06c5c34 => 'カスタムアイコンを適用しました';

  @override
  String e12(Object e) {
    return 'カスタムアイコンの適用に失敗しました: $e';
  }

  @override
  String get msg375c9eb8 => 'オリジナルのシンプルなジオメトリスタイル';

  @override
  String get msg817e321b => 'ハイテックレトロドットマトリックスタイトル + シンプルな本文';

  @override
  String get msg3c2a24cc => '超スムーズ、ミニマルで上品なジオメトリ美学';

  @override
  String get msg978f8d11 => 'クリーンで未来的な開発者モノスペーススタイル';

  @override
  String get msg93b657aa => '大胆でモダン、目を引くタイポグラフィ';

  @override
  String get msg9db40ad6 => '読み込んだカスタムフォントファイル';

  @override
  String get zenfile5 => '美しいフォントを選択してZenFileの全体的なビジュアルテーマをカスタマイズ';

  @override
  String get msg7372efa5 => 'カスタムフォントファイルを置き換え';

  @override
  String get msg3186839b => '選択したフォントファイルの読み込みに失敗しました。';

  @override
  String get opentypeotftruetypettf =>
      '有効なOpenType (.otf) またはTrueType (.ttf) フォントファイルを選択してください。';

  @override
  String get msgcf42dedc => 'カスタムフォントを削除';

  @override
  String get msg2b9abfaa => 'カスタムフォントを削除しました。';

  @override
  String get msgfdef8c23 => '7日';

  @override
  String get msg25436ba3 => '15日';

  @override
  String get msg85e7f60c => '30日（推奨）';

  @override
  String get msgd61e706f => 'なし（手動クリーンアップ）';

  @override
  String get msgf0ef894a => 'ごみ箱の自動削除期間';

  @override
  String get msg1200d6b7 => 'ごみ箱内のアイテムはこの期間後に完全に削除されます。';

  @override
  String get msg432fbb31 => '接続を削除';

  @override
  String msgdeleteconn(Object name) {
    return '\"$name\"を削除しますか？';
  }

  @override
  String get msg3358aa10 => '接続を追加';

  @override
  String get msgc9c900d0 => 'リモート接続はありません';

  @override
  String get ftpsftpwebdavsmb1 => 'FTP、SFTP、WebDAV、またはSMB接続を追加';

  @override
  String e13(Object e) {
    return '接続に失敗しました: $e';
  }

  @override
  String get msgb5bc0bf1 => 'ホストアドレスを解決中...';

  @override
  String get msgc3d4e5f6 => 'ポートステータスを確認中...';

  @override
  String get msg3005ba4d => '資格情報を検証中...';

  @override
  String get msgab36a8c6 => 'ストレージボリュームをマウント中...';

  @override
  String name1(Object name) {
    return '\"$name\"を追加しました！';
  }

  @override
  String connectedtype(Object name) {
    return '\"$name\"に接続しました！';
  }

  @override
  String get msgdf434415 => 'システムアプリが無効です';

  @override
  String get documentsui =>
      'デバイスでデフォルトのシステムファイル/ドキュメントアプリ（DocumentsUI）が有効になっていません。';

  @override
  String get androidnn => 'これはAndroidがディレクトリを選択してマウントするために必要です。\n\n';

  @override
  String get saf_enable_docs => 'または有効にして SAF ディレクトリ機能を使用してください。';

  @override
  String get msgb2af4e30 =>
      'デバイスの設定で「ファイル」または「ドキュメント」システムアプリが無効になっていないか確認してください。';

  @override
  String safe(Object e) {
    return 'SAFフォルダのリクエストに失敗しました: $e';
  }

  @override
  String get msg65c7ecb6 => '接続名を入力してください';

  @override
  String get msg69e3963c => 'サーバーアドレス/ホスト名を入力してください';

  @override
  String get msgce1ec2ce => 'リモート接続';

  @override
  String get msg25557d1f => '標準ファイル転送プロトコル';

  @override
  String get ssh => 'SSHセキュアファイル転送サーバー';

  @override
  String get http => 'HTTP Web分散オーサリング';

  @override
  String get androidsd => 'Androidストレージアクセスフレームワーク（SDカード / 外部ストレージ）';

  @override
  String get msg8486035b => 'ネットワークサービスを選択';

  @override
  String get naszenfile =>
      'リモートサーバーまたはNAS共有をZenFileストレージリストのダイナミックドライブとしてマウントします。';

  @override
  String selectedtype(Object _selectedType) {
    return '$_selectedType設定';
  }

  @override
  String get msg5c808d9a => 'このネットワークストレージボリュームにリンクするための接続詳細を入力してください。';

  @override
  String get nas => '例：オフィスNAS、ホーム共有';

  @override
  String get dav => '例：192.168.1.100 または 192.168.1.100/dav';

  @override
  String get naslocal => '例：192.168.1.100 または nas.local';

  @override
  String get dav1 => '例：/dav または /';

  @override
  String get anonymousadmin => '例：anonymous または admin';

  @override
  String get msgeec70cd2 => 'パスワード（オプション）';

  @override
  String get msgf1fa9d44 => 'マウントポイントを作成中...';

  @override
  String selectedtype1(Object _selectedType) {
    return 'しばらくお待ちください。$_selectedTypeサーバーとの信頼できる接続を確立しています。';
  }

  @override
  String e14(Object e) {
    return 'アイテムの復元エラー: $e';
  }

  @override
  String e15(Object e) {
    return 'アイテムの削除エラー: $e';
  }

  @override
  String get msg62187f1b => 'ごみ箱のすべてのアイテムを完全に削除しますか？この操作は元に戻せません。';

  @override
  String get msg8cd6bc18 => 'ごみ箱を空にする';

  @override
  String get msga4dfc0c6 => 'ごみ箱が正常に空になりました';

  @override
  String get msg07d80ac5 => '削除されたファイルを検索...';

  @override
  String get msg96d2b75f => '完全に削除';

  @override
  String get msg0d824a24 => 'ごみ箱は空です';

  @override
  String get msg4c478216 => '元の場所';

  @override
  String get msgc44a57b6 => 'テキストをダウンロード中...';

  @override
  String get msgd6d8292d => 'メディアをバッファリング中...';

  @override
  String e16(Object e) {
    return 'ダウンロードに失敗しました: $e';
  }

  @override
  String get msg66d723c5 => 'バッファリングがタイムアウトしました。ネットワーク接続を確認してください';

  @override
  String get msg53082c55 => '同じ場所に貼り付けることはできません';

  @override
  String get msg108feeed => 'コピー中...';

  @override
  String get msg2d4b44ec => 'アイテムの貼り付けに成功しました';

  @override
  String filenamee(Object e, Object fileName) {
    return '\"$fileName\"のアップロードに失敗しました: $e';
  }

  @override
  String newname(Object newName) {
    return '\"$newName\"に名前を変更しました';
  }

  @override
  String get msg4b342999 => 'アイテムを削除';

  @override
  String e17(Object e) {
    return '削除に失敗しました: $e';
  }

  @override
  String get msg79d7fef7 => '新規リモートフォルダ';

  @override
  String get msga98473f2 => 'フォルダ名';

  @override
  String e18(Object e) {
    return 'フォルダの作成に失敗しました: $e';
  }

  @override
  String get msg5ca05a9b => 'リモートディレクトリ';

  @override
  String get msga636c09d => 'ローカルデバイスにコピー';

  @override
  String get msga4c461a4 => 'ファイルをローカルクリップボードにダウンロード';

  @override
  String get msg425502fa => 'ダウンロードしてサーバーから削除';

  @override
  String get msgc2b9f4b9 => 'ルートディレクトリ';

  @override
  String get msg2f7cd487 => 'ローカルクリップボードをサーバーにアップロード';

  @override
  String get msg905c34fa => 'リモートクリップボードを貼り付け';

  @override
  String get msg8439c155 => '接続が切断されました';

  @override
  String get msgda43df27 => '再接続';

  @override
  String get msga21f6ab1 => '空のディレクトリ';

  @override
  String get msge1c538b8 => 'ここにクリップボードの内容をアップロード';

  @override
  String e19(Object e) {
    return 'ダウンロードに失敗しました: $e';
  }

  @override
  String get msg50eaf94d => '削除の確認';

  @override
  String get msgcb0da17b => '削除中...';

  @override
  String get msg4805c385 => 'アプリ管理';

  @override
  String get msg93bc1f09 => 'リストを更新';

  @override
  String get msg32e490fe => 'インストール済みのユーザーアプリ';

  @override
  String get apk2 => 'バックアップ済みAPK';

  @override
  String get msg8936ded6 => 'パッケージ名または名前を検索...';

  @override
  String get msgd8b3fc58 => 'サイズ順';

  @override
  String get msgbe1399f0 => '名前順';

  @override
  String get msg9ad67f11 => 'バックアップ日順';

  @override
  String get msgb0681bd4 => '正確なストレージ計算';

  @override
  String get msg34cd846c => '使用状況へのアクセスを許可';

  @override
  String get msga22ddaae => 'ストレージ分析';

  @override
  String get msgaae779d4 => 'ストレージを再スキャン';

  @override
  String get msg7ae97495 => 'デバイスストレージをスキャン中';

  @override
  String get msga5e5bf71 => '合計ストレージ';

  @override
  String get msg652be256 => 'カテゴリ別内訳';

  @override
  String get msgb1a2c3d4 => 'Initializing...';

  @override
  String get msgc2d3e4f5 => 'Reading system memory...';

  @override
  String get msgd3e4f5a6 => 'Calculating app storage...';

  @override
  String get msge4f5a6b7 =>
      'Analyzing files, categorizing assets, and reading installed apps space...';

  @override
  String msgf5a6b7c8(Object size) {
    return '$size free';
  }

  @override
  String msga6b7c8d9(Object size, Object percent) {
    return '$size used ($percent%)';
  }

  @override
  String msgb7c8d9e0(Object percent) {
    return '$percent% of total storage';
  }

  @override
  String get msgc8d9e0f1 => 'System / Other';

  @override
  String ui_drag_archive_created(Object name) {
    return 'Archive \"$name\" created successfully';
  }

  @override
  String ui_drag_archive_failed(Object error) {
    return 'Failed to create archive: $error';
  }

  @override
  String get ui_backup_success => '設定は ZenFile/Backups/Settings/ にバックアップされました';

  @override
  String ui_backup_failed(Object error) {
    return 'バックアップに失敗しました: $error';
  }

  @override
  String get ui_restore_invalid_file => '有効な .json 設定バックアップファイルを選択してください';

  @override
  String get ui_restore_success => '設定の復元に成功しました！';

  @override
  String ui_restore_failed(Object error) {
    return '復元に失敗しました: $error';
  }

  @override
  String get msgeb3d7d70 => 'アプリをアンインストール';

  @override
  String get msg6eb319a1 => '選択したアプリをバックアップ中...';

  @override
  String get msg7fbfdce6 => 'アプリが見つかりません';

  @override
  String get msg753cdb55 => 'アプリを起動';

  @override
  String get apk3 => 'APKを抽出';

  @override
  String get apk4 => 'APKを抽出中…';

  @override
  String get apk5 => 'APKの抽出に失敗';

  @override
  String get apk6 => 'APKファイルを共有';

  @override
  String get copy_package_name => 'パッケージ名をコピー';

  @override
  String get msga0b18169 => 'バックアップファイルを共有';

  @override
  String get msgb443cd06 => 'バックアップファイルを削除';

  @override
  String e20(Object e) {
    return 'ファイルの読み込みエラー: $e';
  }

  @override
  String get ui_text_editor_unopenable =>
      'ファイルが大きすぎる、またはバイナリ内容のためテキストエディタで開けません。別の方法で開いてください。';

  @override
  String get msg24c6ab0f => 'ファイルの保存に成功しました';

  @override
  String count3(Object count) {
    return '$count箇所を置換しました';
  }

  @override
  String get msgffb01e5b => 'プレーンテキスト';

  @override
  String get msg7902d9c0 => '構文を選択';

  @override
  String get msgc856a077 => '検索 / 置換';

  @override
  String get msg7f2c95cd => 'ファイルを保存';

  @override
  String get msg084e9388 => 'ズームのロックを解除';

  @override
  String get msgf387265a => '自動折り返し: オン';

  @override
  String get msg1045ba75 => '自動折り返し: オフ';

  @override
  String get msg96f0ad7d => '編集ロック: オン';

  @override
  String get msg349ab61d => '編集ロック: オフ';

  @override
  String get msg0cee3cd1 => '行番号を隠す';

  @override
  String selectedlanguage(Object _selectedLanguage) {
    return '構文 ($_selectedLanguage)';
  }

  @override
  String get msg0dac421f => '置換後の文字列...';

  @override
  String get msg52709ae1 => 'すべて置換';

  @override
  String get msg4ecba8f6 => 'タブ';

  @override
  String e21(Object e) {
    return '金庫の読み込みエラー: $e';
  }

  @override
  String get msg4828116a => 'ファイルを隠す';

  @override
  String get msg3bf31dfe => 'パスワードを入力してロック解除';

  @override
  String get pin => 'PINコードを入力してウォレットのロック解除';

  @override
  String get pin1 => '4桁のウォレットPINコードを設定';

  @override
  String get pin2 => '4桁のPINコードを確認';

  @override
  String get msgbb590f19 => 'プライベート金庫';

  @override
  String get msgaa43fa46 => 'すべてクリア';

  @override
  String get msgc16eed0e => '再生速度';

  @override
  String get msg8f106217 => 'コントロールをロック';

  @override
  String get msg1f41f25d => 'リピートモード';

  @override
  String get msg4d2abc8c => 'メディアパスをクリップボードにコピーしました。';

  @override
  String get http1 => 'ローカルHTTP共有サーバーが停止しました。';

  @override
  String get msg2904d894 => 'セキュアプロキシリレーを確立中...';

  @override
  String get msga1b2c3d4 => '前のレベルに戻る';

  @override
  String get msga1b2c3d5 => 'Shizukuの設定方法は？';

  @override
  String get msga1b2c3d6 => 'ストレージのアクセス許可が必要です';

  @override
  String get msga1b2c3d7 => 'アクセス許可を付与';

  @override
  String get msg_media_only_permission_title => 'メディアファイルのみのアクセス';

  @override
  String get msg_media_only_permission_desc =>
      '現在、メディアファイルへのアクセスのみ許可されています。ファイルマネージャーの名前変更、切り取り、削除などの機能が正常に使用できません。完全な機能を使用するには「すべてのファイルアクセス」を許可してください。';

  @override
  String get msg_grant_full_storage_permission => '完全なストレージアクセスを許可';

  @override
  String get msg_permission_request_title => '授权请求';

  @override
  String get msg_permission_request_desc =>
      '为了访问您设备上的文件，您需要手动为 ZenFile 授予[所有文件访问]权限，点击确定后进入设置界面，选择[ZenFile]并开启授权。';

  @override
  String get ui_open_settings => '設定を開く';

  @override
  String get ui_open_settings_desc =>
      'ストレージ権限が永久に拒否されました。システム設定でファイル管理権限を手動で付与してください。';

  @override
  String get msg2c146598 => 'インターネットクラウドトンネルがオンラインです！一時リンクが有効です。';

  @override
  String get msg4a5d26f4 => 'リンクをクリップボードにコピーしました！';

  @override
  String type(Object type) {
    return '他のデバイスでスキャンしてすぐに$typeを開いてください。';
  }

  @override
  String get msgc8390d74 => 'Web共有センター';

  @override
  String get msg5345cdce => 'インターネット共有リンク';

  @override
  String get http2 => 'HTTPローカル共有サーバー';

  @override
  String get wifi => '同じWi-Fi上の他のデバイスがWebブラウザ経由でファイルにアクセス、表示、ストリーミングできるようにします。';

  @override
  String get msg73c512df => 'サーバーがオンラインでストリーミング中';

  @override
  String get url1 => 'URLをコピー';

  @override
  String get msg22b03c02 => 'QRコード';

  @override
  String sharedir(Object shareDir) {
    return '共有ディレクトリ：$shareDir';
  }

  @override
  String get msge6a29aa4 => 'サーバーがアイドル状態';

  @override
  String get wifi1 =>
      '他のデバイスがこのデバイスと同じWi-Fiネットワークに接続されていることを確認してから、サーバーを起動してください。';

  @override
  String get msg974465c1 => 'Webサーバーを起動';

  @override
  String get msg27d5bd3c =>
      '安全な一時的なパブリックトンネルリンクを生成します。このリンクをインターネット上のどこにいる人と共有して、ファイルサイズに関係なく高速でダウンロードさせることができます。';

  @override
  String get msg66a09a42 => '一時共有リンク（有効期限24時間）：';

  @override
  String get msg879058ce => 'リンクをコピー';

  @override
  String get msg7ed199f8 => '接続済みのブラウザクライアント';

  @override
  String get msgb77e4adf => 'インターネットからのダウンロードを待機中...';

  @override
  String get msga61778bc => 'インターネット共有は非アクティブ';

  @override
  String get msga3c80551 => 'クラウド共有を無効化';

  @override
  String get msg6466e61e => 'インターネット共有リンクを有効化';

  @override
  String web_share_internet_failed(String error) {
    return 'インターネット共有リンクの有効化に失敗しました: $error';
  }

  @override
  String ui_remote_load_failed(String error) {
    return 'リモートディレクトリの読み込みに失敗しました: $error';
  }

  @override
  String get msg67bd9375 => '処理中...';

  @override
  String get msg3fa72416 => 'ファイルの名前を変更中...';

  @override
  String get msg7dbbef0e => 'お待ちください、フォルダの内容を更新中です';

  @override
  String get msg1a2d9a44 => '元の名前 (%)';

  @override
  String get msgcb029197 => '連番 (#)';

  @override
  String get msgb6d8a14f => '3桁連番 (###)';

  @override
  String n(Object n) {
    return '拡張子なしのファイル名 ($n)';
  }

  @override
  String de(Object de) {
    return 'ドット付き拡張子 ($de)';
  }

  @override
  String e22(Object e) {
    return 'ドットなし拡張子 ($e)';
  }

  @override
  String n1(Object N) {
    return '拡張子付きの完全なファイル名 ($N)';
  }

  @override
  String get msg0e9dc63a => '名前パターン';

  @override
  String get msg4a63edba => '拡張子';

  @override
  String get msga420ad79 => '開始番号';

  @override
  String get msg9857973d => '検索テキスト';

  @override
  String get msg1605701e => '置換後';

  @override
  String get msgd35f80c8 => '内容を置換';

  @override
  String get msg32c61dab => '名前変更プレビュー';

  @override
  String get msg92642e0e => '編集に戻る';

  @override
  String get msgde88d67a => 'ファイルが既に存在します';

  @override
  String get msge59e35b5 => '残りのすべての競合に適用';

  @override
  String get msg27dfaae5 => '両方を保持';

  @override
  String get msg6cfbf05d => 'ファイルの名前を変更';

  @override
  String get msg25f747ce => 'アーカイブを作成';

  @override
  String get msged5f808e => '圧縮形式';

  @override
  String get mb => '分割サイズ（MB、オプション）';

  @override
  String get msgac52af6a => '空欄の場合は単一のアーカイブを作成';

  @override
  String get msgdf2ef7f5 => '各ファイルに個別のアーカイブを作成';

  @override
  String get msgb52d4a73 => '新しいタブ';

  @override
  String get msg4e9c344a => 'タブをコピー';

  @override
  String get msg7716532d => '他のタブを閉じる';

  @override
  String get msgd78603eb => 'ダブルクリックでタブを閉じる';

  @override
  String selectedcount(Object selectedCount) {
    return '$selectedCount個のアイテム';
  }

  @override
  String e23(Object e) {
    return 'アーカイブの作成に失敗しました: $e';
  }

  @override
  String get msgc4d7eece => 'アーカイブを展開';

  @override
  String get msgf15821d0 => 'フォルダに展開';

  @override
  String get msg_extract_to => '展開先…';

  @override
  String get ui_current_directory => '現在のフォルダ';

  @override
  String get ui_custom_directory => 'カスタムフォルダ';

  @override
  String get msgff69affd => 'パスワード（暗号化されている場合）';

  @override
  String get msg67eda5e6 => 'すべてのファイル';

  @override
  String get msg8b2fcb31 => 'このディレクトリ内のすべてのファイルとフォルダを表示';

  @override
  String get pdfword => 'PDF、Word文書、スプレッドシート、テキスト、電子書籍';

  @override
  String get jpegpngwebp => 'JPEG、PNG、WebPおよびRAW写真フォーマット';

  @override
  String get mp3wavaac => 'MP3、WAV、AACおよびハイファイオーディオ';

  @override
  String get mp4mkvwebm => 'MP4、MKV、WebMおよび高解像度ビデオ';

  @override
  String get zip7zrar => 'ZIP、7Z、RARおよびその他の圧縮ファイル';

  @override
  String get msg6d3e48cc => 'カテゴリを選択して一致するファイルのみを表示';

  @override
  String e24(Object e) {
    return 'リモートサムネイルの読み込みに失敗しました: $e';
  }

  @override
  String get msg32a1bd25 => '1項目';

  @override
  String count4(Object count) {
    return '$count項目';
  }

  @override
  String get msg9d69d7a0 => 'ファイルを移動中...';

  @override
  String get ui_transferring_files => 'ファイル転送中';

  @override
  String get ui_time_remaining => '残り';

  @override
  String get zenfile6 => 'ZenFileカスタムネイティブ体験';

  @override
  String get built_in_zenfile_viewer => 'ZenFile 内蔵ビューア';

  @override
  String get msg42be43e6 => 'システム外部アプリ';

  @override
  String get msgd1fca831 => 'デバイス上のサードパーティアプリで開く';

  @override
  String get msgdb75b769 => '今回のみ';

  @override
  String get msg959429a5 => 'デバイスファイルをブラウズ';

  @override
  String get msgc31116e3 => '新しい接続を追加';

  @override
  String get msgf1d4ff50 => 'カスタム';

  @override
  String get msg490ac572 => 'ピン留めされたショートカットはありません。カスタムをタップして追加してください。';

  @override
  String get msg445a43cb => 'ドラッグハンドル (=) でホームアイコンを並べ替えます。';

  @override
  String get msg944d5ecd => 'フォルダ/ファイルのショートカットを追加';

  @override
  String get msg4f356348 => 'カスタムパス';

  @override
  String get msg94733bec => 'ショートカットを削除';

  @override
  String get msg5c29ad2f => '保存先を復元';

  @override
  String get msg21de5dd7 => 'カスタムスキャン場所：';

  @override
  String get msg4bb81f99 => 'カスタムパスは追加されていません。';

  @override
  String get msgf544c399 => '10月';

  @override
  String get msgc0615eb3 => '12月';

  @override
  String get msg54355dd8 => '最近のファイル';

  @override
  String get msgd5eac3a3 => '制限付きシステムフォルダ';

  @override
  String get android11androiddataandroidobbzenfile =>
      'Android 11+ではアプリデータを保護するため、Android/dataおよびAndroid/obbフォルダへの標準アクセスが制限されています。これらのファイルを表示・変更するには、ZenFileが高度な権限が必要です。';

  @override
  String get root => 'Rootアクセスを使用（スーパーユーザー）';

  @override
  String get shizukuroot => 'Shizukuアクセスを許可（Root不要）';

  @override
  String get fusebypass => '一键兼容访问';

  @override
  String selectedcount1(Object selectedCount) {
    return '$selectedCount項目を選択しました';
  }

  @override
  String selectedcount2(Object selectedCount) {
    return '選択した$selectedCount個のアイテムを削除しますか？この操作は元に戻せません。';
  }

  @override
  String get msga9b87614 => '選択したアイテムのピン留めを解除しました';

  @override
  String get msg84e4fac9 => 'ピン留めを解除';

  @override
  String get msg3be9abab => 'サイズを計算中...';

  @override
  String get msg7704aa2c => '選択したパス：';

  @override
  String label1(Object label) {
    return '$labelをクリップボードにコピーしました';
  }

  @override
  String selectedcount3(Object selectedCount) {
    return '$selectedCount個のアイテムを選択しました';
  }

  @override
  String get msg8b73264b => 'ファイル（長押しで開く方法を選択）';

  @override
  String get msgc5c0646c => '選択したものをコピー';

  @override
  String get msg8e6d4604 => '選択したものを切り取り';

  @override
  String get msg1058354c => 'プロパティと情報';

  @override
  String usedstoragestr(Object usedStorageStr) {
    return '$usedStorageStr使用済み';
  }

  @override
  String freestoragestr(Object freeStorageStr) {
    return '$freeStorageStr利用可能';
  }

  @override
  String get msgc823e21b => 'タブのピン留めを解除';

  @override
  String get msg7d6c1284 => '一致するディレクトリまたはファイルが見つかりません';

  @override
  String path(Object path) {
    return 'パスが存在しません: $path';
  }

  @override
  String get msg6cbbf7d9 => '絶対パスを入力...';

  @override
  String get msgf13fc21c => 'リモート';

  @override
  String get msg41e625d1 => 'リモート接続を追加';

  @override
  String get msg8755e992 => 'ライトモード';

  @override
  String get msg1cf6fcd3 => 'その他の設定';

  @override
  String get msgeef7e30c => 'プレミアムメディアスイート';

  @override
  String msg2ad64aa7(Object urlString) {
    return 'リンクを開けません: $urlString';
  }

  @override
  String get msg30d17f96 => '主な特徴';

  @override
  String get msgaba638c4 => '金庫のセキュリティ';

  @override
  String get msgd309e9ea => 'サーバーセンター';

  @override
  String get msg4a5f936c => '連絡先と共有';

  @override
  String get msg4d48a010 => 'ZenFile - 美しいファイルマネージャー';

  @override
  String get msg1f4c0192 => '作者にコーヒーを奢る ☕';

  @override
  String get msg2eceaa85 => '作者に寄付';

  @override
  String get msg305734ce => '更新履歴';

  @override
  String get msg1c80891a => 'ブラウズページにリモートファイルのサムネイルプレビューを追加';

  @override
  String get msg212f8f9e => 'リモートファイルが再生できない問題を修正';

  @override
  String get msgd0cf310e => 'リモートファイルのキャッシュディレクトリの一元管理を最適化';

  @override
  String get msg072f2022 => '一本指スワイプによるページ切替を二本指スワイプに変更（誤って戻るジェスチャーを防止）';

  @override
  String get msg66517dc4 => 'フォントオプションのタイトルを全面的に日本語化';

  @override
  String get msgacad92c8 => '「左からの戻るジェスチャーによるドロワーを開く」機能を削除';

  @override
  String get msg09d0e1b6 => '修正：代替アイコンの切り替えが反映されない';

  @override
  String get msg2d1872c8 => 'テキストエディターメニューを全面的に日本語化';

  @override
  String get msg2e35eef7 => 'デュアルパネルファイルブラウザ';

  @override
  String get msge96aa2cd => '内蔵メディアプレイヤー';

  @override
  String get msg49a6c41e => 'アプリアイコン切り替え（複数のスタイルから選択可能）';

  @override
  String get msg4d82be7c => '次回バージョンの更新予定';

  @override
  String get msg2c8957dd => '既知の問題';

  @override
  String get msg11cb01fc => 'リモートサーバーでキャッシュしながら動画を再生';

  @override
  String get msg60a4d643 => 'カスタムアイコンのアップロード後にランチャーアイコンが変わらない（次回バージョンで改善）';

  @override
  String get msg9e68ea42 => '保存に失敗しました。もう一度お試しください';

  @override
  String get cat_images => '画像';

  @override
  String get cat_videos => '動画';

  @override
  String get cat_audios => 'オーディオ';

  @override
  String get cat_documents => 'ドキュメント';

  @override
  String get cat_downloads => 'ダウンロード';

  @override
  String get cat_screenshots => 'スクリーンショット';

  @override
  String get cat_recent => '最近';

  @override
  String get cat_network => 'リモート';

  @override
  String get cat_apps => 'アプリ';

  @override
  String get cat_settings => '設定';

  @override
  String get cat_storage => '空間';

  @override
  String get cat_service => 'サービス';

  @override
  String get cat_manage => '管理';

  @override
  String get cat_config => '設定';

  @override
  String get cat_analyze => '分析';

  @override
  String get cat_clean => 'クリーニング';

  @override
  String get junk_clean_title => '不要ファイルのクリーニング';

  @override
  String get junk_clean_scanning => '不要ファイルをスキャン中…';

  @override
  String junk_clean_scannable(Object size) {
    return '$size 削除可能';
  }

  @override
  String get junk_clean_button => 'クリーニング';

  @override
  String get junk_clean_confirm_title => '不要ファイルをクリーニング';

  @override
  String junk_clean_confirm_body(Object size) {
    return 'アプリのキャッシュと一時ファイルをクリーニングし、約 $size を解放します。バックアップ・クラッシュレポート・受信ファイルは削除されません。';
  }

  @override
  String get junk_clean_cache_item => 'アプリキャッシュ（サムネイル・リモートキャッシュ）';

  @override
  String get junk_clean_temp_item => '一時ファイル（ダウンロード残りなど）';

  @override
  String junk_clean_done(Object size) {
    return '$size を解放しました';
  }

  @override
  String get junk_clean_none => 'クリーニングする不要ファイルはありません';

  @override
  String get junk_clean_failed => 'クリーニングに失敗しました。後でもう一度お試しください';

  @override
  String get cat_vault => '金庫';

  @override
  String get cat_vault_desc => '安全な保存';

  @override
  String get cat_quick_categories => 'カテゴリ';

  @override
  String get ui_nav => 'ローカル';

  @override
  String e25(Object e) {
    return '名前の変更に失敗しました：$e';
  }

  @override
  String e26(Object e) {
    return '開けませんでした：$e';
  }

  @override
  String get rename_failed => '名前の変更に失敗しました';

  @override
  String get delete_failed => '削除に失敗しました';

  @override
  String get reload_page => '再読み込み';

  @override
  String get display_settings => '表示設定';

  @override
  String get empty_table => '空の表';

  @override
  String get find_hint => '検索...';

  @override
  String get volume => '音量';

  @override
  String get mute => 'ミュート';

  @override
  String get unmute => 'ミュート解除';

  @override
  String get fullscreen => '全画面';

  @override
  String get exit_fullscreen => '全画面を終了';

  @override
  String get pin_tab => 'タブを固定';

  @override
  String paste_here_count(Object count) {
    return 'ここに貼り付け ($count)';
  }

  @override
  String items_copied_to_clipboard(Object count) {
    return '$count 個の項目をクリップボードにコピーしました ✓';
  }

  @override
  String preview_image_failed(Object e) {
    return '画像をプレビューできません: $e';
  }

  @override
  String get delete_items_failed => '項目の削除に失敗しました';

  @override
  String get restricted_dir_unauthorized =>
      '選択した制限付きディレクトリのファイルにアクセスできません。Android/data へのアクセスが許可されているか確認してください。';

  @override
  String get tar_zstd_size_warning =>
      'TAR.ZSTD と TAR.LZ4 はメモリ消費が非常に大きく、600MB 以下のファイル向けに最適化されています。それより大きいファイルには ZIP または TAR 形式をご利用ください。';

  @override
  String get port_label => 'ポート';

  @override
  String get port_range_hint => '範囲: 1024 - 65535';

  @override
  String get image_fallback_title => '画像';

  @override
  String get video_fallback_title => '動画';

  @override
  String get external_subtitle_track => '外部';

  @override
  String desktop_lyric_overlay_failed(Object e) {
    return 'オーバーレイを表示できません：$e';
  }

  @override
  String get install_status_installed => 'インストール済み';

  @override
  String get install_status_not_installed => '未インストール';

  @override
  String get ui_backup_passphrase_title => 'バックアップパスワード';

  @override
  String get ui_backup_passphrase_hint =>
      'バックアップ内の機密情報（リモート接続のパスワード、保管庫のパスワードなど）を暗号化するパスワードを入力してください。空欄の場合、機密情報はバックアップされず、復元後に手動で再設定が必要です。';

  @override
  String get ui_backup_passphrase_optional_hint => '任意（空欄の場合は暗号化されません）';

  @override
  String get ui_backup_encrypt_option => 'このバックアップを暗号化する（パスフレーズを設定、復元時に必須）';

  @override
  String get ui_backup_passphrase_empty =>
      'パスフレーズを入力してください。入力するか暗号化のチェックを外してください。';

  @override
  String get ui_restore_passphrase_title => 'バックアップパスワードを入力';

  @override
  String get ui_restore_passphrase_hint =>
      'このバックアップには暗号化された機密情報が含まれています。復元するにはバックアップパスワードを入力してください。スキップした場合は復元後に手動で再設定が必要です。';

  @override
  String get ui_backup_passphrase_wrong => 'パスワードが正しくありません、再入力してください';

  @override
  String get ui_restore_secrets_skipped =>
      '機密情報の復元をスキップしました。パスワードは手動で再設定してください';

  @override
  String get ui_restore_passphrase_required =>
      '復元をキャンセルしました：このバックアップは暗号化されているため、正しいパスワードが必要です。';

  @override
  String get update_err_network => 'サーバーに接続できません。ネットワークを確認して再試行してください';

  @override
  String get update_err_timeout => '接続がタイムアウトしました。ネットワークまたはプロキシを確認して再試行してください';

  @override
  String get update_err_rate_limit => 'GitHub のリクエスト上限に達しました。しばらくしてから再試行してください';

  @override
  String update_err_http(String code) {
    return 'サーバーエラーが返されました（HTTP $code）';
  }

  @override
  String get update_err_malformed => 'サーバーの応答データが異常です。しばらくしてから再試行してください';

  @override
  String get update_err_version_unknown =>
      '現在のバージョン番号を取得できません。アプリを再起動して再試行してください';

  @override
  String update_remote_version(String version) {
    return '最新：$version';
  }

  @override
  String update_checked_at(String time) {
    return '確認時刻：$time';
  }

  @override
  String get update_degraded_hint => 'ウェブ検出に切り替えました（アプリ内ダウンロードは不可）';

  @override
  String get update_source_label => '更新ソース';

  @override
  String get update_source_default => 'GitHub 公式';

  @override
  String get update_source_custom => 'カスタムソース';

  @override
  String get update_source_dialog_title => 'カスタム更新ソース';

  @override
  String get update_source_dialog_desc =>
      '空欄の場合は GitHub 公式 API を使用します。ミラーまたは自作のエンドポイント（GitHub と同じ構造の JSON を返すもの）を入力できます。URL 内の REPO はリポジトリパスを表します。';

  @override
  String get update_source_hint => 'https://example.com/…/releases/latest';

  @override
  String get update_source_invalid => 'URL が無効です。http:// または https:// で始めてください';

  @override
  String get ui_paste_and_clear => '貼り付けて消去';

  @override
  String get ui_cut_paste_hint => '切り取りは移動です。貼り付け後に自動で消去';

  @override
  String get ui_search_in_settings => '設定内を検索';

  @override
  String get ui_search_group_nav => 'ナビゲーション';

  @override
  String get ui_home => 'ホーム';

  @override
  String get ui_recycle_bin => 'ごみ箱';

  @override
  String get ui_dark_mode => 'ダークモード';

  @override
  String get ui_personalize_settings => '設定';

  @override
  String get ui_compress => '圧縮';

  @override
  String get ui_copy => 'コピー';

  @override
  String get ui_cut => '切り取り';

  @override
  String get ui_move => 'Move';

  @override
  String get ui_apply => 'Apply';

  @override
  String get ui_delete => '削除';

  @override
  String get ui_select_all => '全て選択';

  @override
  String get ui_invert_selection => '選択を反転';

  @override
  String get ui_cancel => 'キャンセル';

  @override
  String get ui_confirm => '確認';

  @override
  String get ui_move_here => 'ここに移動';

  @override
  String get ui_properties => 'プロパティ';

  @override
  String get ui_info => '情報';

  @override
  String get ui_open => '開く';

  @override
  String get ui_close => '閉じる';

  @override
  String get ui_more => 'その他';

  @override
  String get ui_appearance_theme => '外観とテーマ';

  @override
  String get ui_list_layout_style => 'リストとレイアウトスタイル';

  @override
  String get ui_media_preferences => 'メディア設定';

  @override
  String get ui_file_actions_viewers => 'ファイル操作とビューア';

  @override
  String get ui_no_settings_found => '設定が見つかりません';

  @override
  String get ui_show_action_bar => '操作バーを表示';

  @override
  String get ui_show_remote_cloud_badge => 'リモートファイルの雲バッジを表示';

  @override
  String get msg_remote_cloud_badge =>
      'ブラウザでリモートファイルとフォルダの左上に雲アイコンを表示し、ローカルと見分けやすくします';

  @override
  String get ui_use_24h_format => '24時間制を使用';

  @override
  String get ui_show_folder_contents_count => 'フォルダの内容数を表示';

  @override
  String get ui_set_as_home => 'ホームに設定';

  @override
  String get ui_show_folder_size => 'フォルダサイズを表示';

  @override
  String get ui_show_bottom_action_bar => 'ナビゲーションバーの位置';

  @override
  String get ui_hide_action_text => 'アクションバーのテキストラベルを隠す';

  @override
  String get ui_show_media_previews => 'ローカルメディアサムネイル';

  @override
  String get ui_adaptive_multiline_names => 'アダプティブマルチラインファイル名';

  @override
  String get ui_hide_action_menu_buttons => '三点メニューボタンを隠す';

  @override
  String get ui_show_action_menu_buttons => '三点メニューボタンを表示';

  @override
  String get ui_action_menu_subtitle =>
      '3点メニューボタンの表示モードを選択。オフ時はファイルとフォルダの右側に3点ボタンを表示しません。';

  @override
  String get ui_action_menu_mode_all => 'すべて表示';

  @override
  String get ui_action_menu_mode_single => 'シングルウィンドウモードのみ';

  @override
  String get ui_action_menu_mode_dual => 'デュアルウィンドウモードのみ';

  @override
  String get ui_time_date_format => '日付と時刻の表示';

  @override
  String get ui_select_time_date_format => '日付と時刻の形式を選択';

  @override
  String get ui_date_format => '日付形式';

  @override
  String get ui_time_format => '時刻形式';

  @override
  String get ui_date_fmt_dmy => '日/月/年';

  @override
  String get ui_date_fmt_mdy => '月/日/年';

  @override
  String get ui_date_fmt_ymd => '年/月/日';

  @override
  String get ui_time_fmt_12h => '12時間制（午前/午後）';

  @override
  String get ui_time_fmt_24h => '24時間制';

  @override
  String get ui_select_action_menu_mode => '表示モードを選択';

  @override
  String get ui_enable_drag_drop => 'ドラッグ＆ドロップを有効にする';

  @override
  String get ui_confirm_drag_drop => 'ドラッグ＆ドロップ操作を確認';

  @override
  String get ui_enable_multi_tabs => 'マルチタブを有効にする';

  @override
  String get ui_multi_tab_scope_title => '複数タブの適用範囲';

  @override
  String get ui_multi_tab_scope_single_only => '単一ウィンドウのみ';

  @override
  String get ui_multi_tab_scope_split_only => '分割ウィンドウのみ';

  @override
  String get ui_multi_tab_scope_all => '全ウィンドウ';

  @override
  String get ui_multi_tab_scope_split_only_desc => '二画面分割モードでのみ複数タブを有効化';

  @override
  String get ui_multi_tab_scope_all_desc => '単一画面と二画面の両方で複数タブを有効化';

  @override
  String get ui_multi_tab_scope_subtitle => '複数タブが有効になる範囲を選択';

  @override
  String get ui_enable_split_screen => '分割画面を有効にする';

  @override
  String get ui_password_auth => 'パスワード認証';

  @override
  String get ui_ssh_key_auth => 'SSH キー認証';

  @override
  String get ui_private_key_file => '秘密鍵ファイル';

  @override
  String get ui_passphrase => 'パスフレーズ';

  @override
  String get ui_optional => 'オプション';

  @override
  String get ui_ssh_key_password_hint => '秘密鍵がパスフレーズで保護されている場合のみ必要';

  @override
  String get ui_single_window => '単一ウィンドウ';

  @override
  String get ui_dual_window => '二画面';

  @override
  String get ui_swap_panes => '左右のウィンドウを入れ替え';

  @override
  String get ui_filter_by_category => 'カテゴリで絞り込み';

  @override
  String get ui_all_files => 'すべて';

  @override
  String get ui_filter_others => 'その他';

  @override
  String get ui_remember_filter => 'フィルターを記憶';

  @override
  String get msg_remember_filter_desc => 'オフの場合は今回のみ有効';

  @override
  String get ui_app_icon => 'アプリアイコン';

  @override
  String get ui_emerald_green => 'ネオンシアン';

  @override
  String get ui_deep_red => 'ディープレッド';

  @override
  String get ui_square => '角形';

  @override
  String get ui_circle => '円形';

  @override
  String get ui_1_day_after => '1日後';

  @override
  String get ui_no_auto_clean => '自動クリーンアップなし';

  @override
  String get ui_daily => '毎日';

  @override
  String get ui_weekly => '毎週';

  @override
  String get ui_monthly => '毎月';

  @override
  String ui_every_n_days(Object days) {
    return '$days日ごと';
  }

  @override
  String ui_clear_cache_failed(Object e) {
    return 'キャッシュのクリアに失敗しました: $e';
  }

  @override
  String get ui_clear_remote_cache => 'リモートキャッシュをクリア';

  @override
  String get ui_view_cache_dir => 'キャッシュディレクトリを表示';

  @override
  String get ui_remote_media_thumbnail => 'リモートメディアサムネイル';

  @override
  String ui_auto_clean_remote_cache(Object label) {
    return 'リモートサーバーのキャッシュファイルを定期的に自動クリーンアップ: $label';
  }

  @override
  String ui_custom_font_with_name(Object name) {
    return 'カスタムフォント（$name）';
  }

  @override
  String get ui_import_custom_font => 'カスタムフォントファイルをインポート (.ttf/.otf)';

  @override
  String ui_custom_font_applied(Object name) {
    return 'カスタムフォント\"$name\"が正常に適用されました！';
  }

  @override
  String get ui_invalid_file_type => '無効なファイルタイプ';

  @override
  String get ui_language => '言語';

  @override
  String get ui_follow_system => '自動（システムに従う）';

  @override
  String get ui_follow_system_font => 'システムフォントに従う';

  @override
  String get ui_follow_system_font_desc =>
      'システムが現在表示しているフォントを使用します。システム設定やテーマで選択したフォントも含まれます。';

  @override
  String get ui_hide_nav_labels => 'ナビゲーションバーのラベルを隠す';

  @override
  String get ui_reset_default_viewers => 'デフォルトファイルビューアをリセット';

  @override
  String get ui_trailing_info_when_hidden => '三点メニュー無効時の末尾情報';

  @override
  String get ui_go_up => '上のレベルへ';

  @override
  String ui_cut_copy_items(String prefix, int count) {
    return '$prefix ・ $count項目';
  }

  @override
  String get ui_clipboard => 'クリップボード';

  @override
  String get ui_clear => 'クリア';

  @override
  String get ui_paste => '貼り付け';

  @override
  String get ui_file_name => 'ファイル名';

  @override
  String get ui_create => '作成';

  @override
  String get ui_create_new_directory => '新規ディレクトリを作成';

  @override
  String get ui_layout_mode => 'レイアウトモード';

  @override
  String get ui_grid_view => 'グリッド表示';

  @override
  String get ui_name_asc => '名前 (A-Z)';

  @override
  String get ui_newest => '新しい順';

  @override
  String get ui_oldest => '古い順';

  @override
  String get ui_size_small => 'サイズ（小）';

  @override
  String get ui_type => 'タイプ';

  @override
  String get ui_storage_volume => 'ストレージボリューム';

  @override
  String get ui_browse => 'ブラウズ';

  @override
  String get ui_new => '新規';

  @override
  String ui_folders_count(int count) {
    return 'フォルダ：$count';
  }

  @override
  String ui_files_count(int count) {
    return 'ファイル：$count';
  }

  @override
  String get ui_selection_mode => '選択モード';

  @override
  String get ui_storage_and_sd => 'ストレージボリュームとSDカード';

  @override
  String get ui_images_only => '画像のみ';

  @override
  String get ui_videos_only => '動画のみ';

  @override
  String get ui_show_folders => 'フォルダを表示';

  @override
  String get ui_files => 'ファイル';

  @override
  String get ui_delete_file_confirm => 'このファイルを削除しますか？この操作は元に戻せません。';

  @override
  String get ui_done => '完了';

  @override
  String get ui_name => '名前';

  @override
  String get ui_path => 'パス';

  @override
  String get ui_size => 'サイズ';

  @override
  String get ui_permissions => '権限';

  @override
  String get ui_contains => '含む';

  @override
  String get ui_extract => '展開';

  @override
  String get ui_pin_to_top => 'トップに固定';

  @override
  String get msg_select_all => '全て選択';

  @override
  String get ui_pinned_selected => '選択したアイテムをトップに固定しました';

  @override
  String get ui_filter_by_type => 'タイプ別にファイルをフィルター';

  @override
  String get ui_default_scan_locations => 'デフォルトスキャン場所：';

  @override
  String get ui_exclude_location => '除外場所';

  @override
  String get ui_add_custom_path => 'カスタムパスを追加';

  @override
  String ui_added_custom_paths(int count) {
    return '$count個のカスタムパスを追加しました';
  }

  @override
  String get ui_close_tab => 'タブを閉じる';

  @override
  String get ui_close_tab_hint => 'ダブルタップでこのタブを閉じます';

  @override
  String get ui_close_all_tabs => 'すべてのタブを閉じる';

  @override
  String get ui_close_current_tab => '現在のタブを閉じる';

  @override
  String get ui_close_all_tabs_message => '開いているすべてのタブを閉じますか？この操作は元に戻せません。';

  @override
  String ui_not_found_title(String title) {
    return '$titleが見つかりません';
  }

  @override
  String get ui_oldest_first => '古いもの順';

  @override
  String get ui_sort_options => '並べ替えオプション';

  @override
  String get ui_show_player_controller => 'プレーヤーコントローラーを表示';

  @override
  String get ui_hide_player_controller => 'プレーヤーコントローラーを非表示';

  @override
  String get ui_scanning_category => 'デフォルトフォルダをスキャン中…読み込み済みの項目は操作できます';

  @override
  String get ui_refresh => '更新';

  @override
  String get ui_refresh_done => '更新完了';

  @override
  String ui_selected_count(int count) {
    return '$count選択済み';
  }

  @override
  String ui_permanently_delete_name(String name) {
    return '\"$name\"を完全に削除しますか？';
  }

  @override
  String ui_copied_count(int count) {
    return '$count個のアイテムをクリップボードにコピーしました';
  }

  @override
  String ui_cut_count(int count) {
    return '$count個のアイテムをクリップボードに切り取りました';
  }

  @override
  String get ui_read => '読み取り';

  @override
  String get ui_write => '書き込み';

  @override
  String get ui_file => 'ファイル';

  @override
  String get ui_backup_settings => 'バックアップを開始';

  @override
  String get ui_restore_settings => '復元を開始';

  @override
  String get ui_backup_info => 'バックアップ情報';

  @override
  String get ui_backup_file => 'バックアップファイル';

  @override
  String get ui_no_backup_file => 'バックアップファイルはありません';

  @override
  String get ui_remote_connection => 'リモート接続';

  @override
  String ui_step_n_of_3(Object step) {
    return 'ステップ $step / 3';
  }

  @override
  String get ui_choose_network_service => 'ネットワークサービスを選択';

  @override
  String get ui_connection_name => '接続名';

  @override
  String get ui_protocol => 'プロトコル';

  @override
  String get ui_port => 'ポート';

  @override
  String get ui_path_label => 'パス';

  @override
  String get ui_username_optional => 'ユーザー名（オプション）';

  @override
  String get ui_share_name_optional => '共有名（任意）';

  @override
  String get ui_share_name_hint => '例: /Public または空欄で自動検出';

  @override
  String get ui_smb_desc => 'ローカルエリアネットワーク & SMB NAS共有';

  @override
  String get ui_connection_suffix => '接続';

  @override
  String get ui_back => '戻る';

  @override
  String get ui_connect => '接続';

  @override
  String get ui_web_share => 'Web共有';

  @override
  String get ui_network => 'リモート';

  @override
  String get log_i18n_full => '中国語/英語UIの完全な国際化';

  @override
  String get log_fix_selection_count => 'ファイル選択数が表示されない問題を修正';

  @override
  String get log_fix_remote_title => 'リモート接続ページのタイトル表示の異常を修正';

  @override
  String get log_svg_thumbnail_category => 'SVGサムネイルがカテゴリページに正常表示';

  @override
  String get log_language_btn_top => '言語切替ボタンを設定ページの上部に移動';

  @override
  String get log_fix_category_missing => '英語モードで一部のカテゴリが表示されない問題を修正';

  @override
  String get log_text_editor => 'テキストエディタ新機能：新規作成、名前を付けて保存、元に戻す/やり直す';

  @override
  String get log_text_editor_settings => 'テキストエディタ設定の永続化（ワードラップ、行番号、読み取り専用モード）';

  @override
  String get log_10_languages =>
      '10言語サポート（中国語、英語、日本語、韓国語、ドイツ語、フランス語、スペイン語、ロシア語、アラビア語）';

  @override
  String get log_fix_l10n_hardcode => '複数のl10nハードコード問題を修正';

  @override
  String get log_language_scroll => '言語選択ダイアログのスクロールサポートを最適化';

  @override
  String get log_remote_media_cache =>
      'リモートメディアファイルをクリック後すぐにプレーヤーを開き、バックグラウンドでキャッシュ';

  @override
  String get log_remote_to_remote => 'リモートサーバー間のコピー/カット機能を追加';

  @override
  String get log_remote_cut_progress => 'リモートカット操作のプログレスバー表示を修正';

  @override
  String get log_audio_scan_stable => 'オーディオカテゴリのスキャン安定性を改善';

  @override
  String get log_extract_dialog_redesign =>
      '解凍ダイアログを再設計し、現在のディレクトリ/カスタムディレクトリ選択をサポート';

  @override
  String get log_vault_quick_category => 'クイックカテゴリに金庫ショートカットを追加（デフォルトオフ）';

  @override
  String get log_vault_l10n_fix => '金庫画面の英語ハードコードと複数ファイル追加時のフリーズを修正';

  @override
  String get log_compression_path_fix =>
      '3点ボタンと長押しメニューの圧縮パスを統一し、圧縮ファイル名のエラーを修正';

  @override
  String get log_compression_progress => '圧縮進度ダイアログを改善し、多段階進度表示と確実な自動終了をサポート';

  @override
  String get log_web_share_category =>
      'Web共有ポータルがファイルを分類表示（フォルダ、動画、オーディオ、画像、ドキュメント、その他）';

  @override
  String get log_web_share_l10n => 'Web共有ポータルがアプリのロケールに基づいて多言語表示をサポート';

  @override
  String get log_music_lyrics_fullscreen_removed =>
      'ミュージックプレーヤーから歌詞フルスクリーンパネルを削除';

  @override
  String get log_music_lyrics_centered => 'ミュージックプレーヤーの現在の歌詞表示を中央揃えに変更';

  @override
  String get log_music_player_button => '音楽カテゴリページ上部にミュージックプレーヤーボタンを追加';

  @override
  String get log_music_remember_progress => 'ミュージックプレーヤーが再生位置を記憶し、次回自動再開';

  @override
  String get log_image_icon_redesign => '画像ファイルアイコンを再デザイン、形式ラベル（jpg、png等）を表示';

  @override
  String get log_doc_icon_redesign => 'ドキュメントファイルアイコンを再デザイン、形式ラベルを表示';

  @override
  String get log_archive_icon_redesign =>
      '圧縮ファイルアイコンを再デザイン、形式ラベル（zip、7z、rar等）を表示';

  @override
  String get log_music_lrc_lyrics => 'LRC歌詞の自動読み込みと手動歌詞ファイル選択をサポート';

  @override
  String get log_remote_copy_paste_fix =>
      'リモートサーバーからローカルへのコピー時にプログレスバーが0%のままファイルが表示されない問題を修正';

  @override
  String get log_navbar_position_setting =>
      'Added navigation bar position setting, support top or bottom display';

  @override
  String get log_browse_top_area_optimize =>
      'Optimized browse page top area layout when bottom navigation bar is enabled, increasing file list display space';

  @override
  String get log_thanks_feedback =>
      '以下のユーザーのフィードバックと提案に感謝します：越界、猕猴桃、Sir Jagadeesh Chandra Bose、Silence';

  @override
  String get log_smb_native_rewrite =>
      'SMBクライアントを完全に書き直し、Androidネイティブsmbjライブラリを使用して実際のSMBプロトコルを実現、共有名の自動検出をサポート';

  @override
  String get log_ftp_sftp_streaming =>
      'FTP/SFTPストリーミング再生を修正、生Socketと独立したデータ接続を使用、プログレッシブキャッシュをサポート';

  @override
  String get log_remote_l10n_fix =>
      'リモート接続ページのハードコードされた文字列を修正、SMBプロトコルの説明と接続名サフィックスのl10nキーを追加';

  @override
  String get log_image_viewer_menu =>
      '画像ビューアの右上メニューをボトムシートに変更、9つのアクション項目、視認性向上のための黒い半透明背景';

  @override
  String get log_breadcrumb_border =>
      'パンくずボタンにV字型の完全な枠線を追加、CustomPaintで描画、シームレスな接続と明確な境界を保証';

  @override
  String get log_three_dot_button_position =>
      'ファイル/フォルダの三点アクションボタンをカードの右上隅に移動、ドラッグ時の誤タッチを回避';

  @override
  String get log_three_dot_button_setting =>
      '三点ボタン設定を「三点アクションボタンを表示」に改名、全て/シングルウィンドウのみ/デュアルウィンドウのみの3モードをサポート';

  @override
  String get log_category_back_select =>
      'カテゴリ複数選択モードで戻るボタンを押すとカテゴリを終了する代わりに選択をキャンセル';

  @override
  String get log_desktop_lyric =>
      'デスクトップ歌詞フローティングウィンドウを追加、権限チェック、位置ドラッグ、タップで再生/一時停止の切り替えをサポート';

  @override
  String get log_notification_panel =>
      '通知パネルが再生コントロールを表示しない問題を修正、一時停止時に通知を保持、権限拒否時にプロンプトを表示';

  @override
  String get log_lyric_word_highlight =>
      'フローティング歌詞がSpannableStringBuilderを使用した一文字ずつのハイライトをサポート、カラオケ効果を実現';

  @override
  String get log_floating_window_resize =>
      'フローティング歌詞ウィンドウが長押しでリサイズハンドルの表示をサポート、ドラッグしてウィンドウとテキストサイズを調整';

  @override
  String get log_background_play_fix =>
      'バックグラウンド再生を有効化した時に音楽が一時停止する問題を修正、attachがプレーヤーインスタンスを再利用し再生を継続';

  @override
  String get log_category_button_sync =>
      'バックグラウンド再生がオフの場合にカテゴリページの再生ボタンが古い音声情報を表示する問題を修正、戻る時に更新';

  @override
  String get log_build_stability =>
      'R8コンパイルOOM、x86_64/armv7起動時の白画面を修正、Gradle JVMメモリとABIダウンロードを調整';

  @override
  String get log_lyric_scale_animation =>
      '一文字ずつの歌詞遷移アニメーションに拡大効果を追加、同期問題を修正、300msの遷移時間を固定';

  @override
  String get log_quick_action_panel => '重新调整了顶部导航栏按钮，新增快捷操作页面，在浏览页可左滑弹出快捷操作面板';

  @override
  String get log_favorites => '新增了收藏夹，用户可以收藏本地或远程文件/文件夹收藏到快捷操作面板的收藏夹中';

  @override
  String get log_drawer_redesign => '重构了抽屉页，抽屉页更加简洁美观，持久化记住抽屉页所有展开/折叠状态，操作更加便捷';

  @override
  String get log_video_player_rotation => '视频播放器新增了顺时针旋转画面，新增缩放比例';

  @override
  String get log_category_reorder =>
      '优化了分类页可长按类别图标拖动调整位置顺序，新增每行 3 列/4 列可选，现在支持重命名类别名称';

  @override
  String get log_compression_fix => '修复了压缩一些问题';

  @override
  String get log_progress_bar_redesign => '重新设计了进度条窗口样式';

  @override
  String get log_dual_pane_status_bar => '双窗口模式顶部新增状态栏，显示激活窗口指示器和剪贴板内容摘要';

  @override
  String get log_transfer_fixes => '修复传输进度条不更新、无法取消、远程列表空白、传输速度不显示等问题';

  @override
  String get log_drawer_font_consistency => '修复了抽屉页「设置」按钮字体与其他栏目不一致的问题';

  @override
  String get log_landscape_layout => '优化平板/车机横屏模式下的文件网格布局';

  @override
  String get log_progress_i18n => '进度条窗口新增完整的多语言翻译支持';

  @override
  String get msg_remember_choice => '今後の操作でもこの選択を記憶する';

  @override
  String get ui_caching => 'キャッシュ中、しばらくお待ちください...';

  @override
  String get ui_username => 'ユーザー名';

  @override
  String get ui_anonymous => '匿名';

  @override
  String get ui_start => '開始';

  @override
  String get ui_stop => '停止';

  @override
  String get ui_connected => '接続済み';

  @override
  String get ui_activated => '有効';

  @override
  String get ui_web_sharing_center => 'Web共有センター';

  @override
  String get ui_local_web_share => 'ローカルWeb共有';

  @override
  String get ui_http_local_share_server => 'HTTPローカル共有サーバー';

  @override
  String get ui_server_idle => 'サーバーアイドル';

  @override
  String get ui_pick_files_folders => 'ファイルとフォルダを選択';

  @override
  String get ui_secure_storage => 'セキュアストレージ';

  @override
  String get ui_protected_total_space => '保護済み合計スペース';

  @override
  String get ui_hidden_files_count => '隠しファイル';

  @override
  String get ui_search_obfuscated => '難読化ファイルを検索...';

  @override
  String get ui_vault_empty => 'セキュア金庫は空です';

  @override
  String get ui_hide_files => 'ファイルを隠す';

  @override
  String get ui_global_search => 'グローバル検索';

  @override
  String get ui_all => 'すべて';

  @override
  String get ui_folders => 'フォルダ';

  @override
  String get ui_images => '画像';

  @override
  String get ui_videos => '動画';

  @override
  String get ui_audio => 'オーディオ';

  @override
  String get ui_documents => 'ドキュメント';

  @override
  String get ui_no_matching_files => '一致するファイルが見つかりません';

  @override
  String get ui_try_modify_search => '検索テキストを変更して隠しアイテムを探してみてください。';

  @override
  String get ui_vault_empty_desc =>
      'AES-256-GCM 暗号化により、ファイルはシステムや他のアプリから完全に開けなくなり、メディアスキャナーからも隠されます。下のボタンをタップして保護してください。';

  @override
  String ui_copied_n_items(Object count) {
    return '$count個のアイテムをクリップボードにコピーしました';
  }

  @override
  String ui_cut_n_items(Object count) {
    return '$count個のアイテムをクリップボードに切り取りました';
  }

  @override
  String get ui_copy_tooltip => 'コピー';

  @override
  String get ui_cut_tooltip => '切り取り';

  @override
  String get ui_delete_tooltip => '削除';

  @override
  String get ui_search_this_folder => 'このフォルダを検索';

  @override
  String ui_search_files_subfolders_in(Object path) {
    return 'ファイルとサブフォルダを検索：$path';
  }

  @override
  String get ui_no_results => '結果が見つかりません';

  @override
  String ui_no_match_for(Object query) {
    return '\"$query\"に一致するものが見つかりませんでした';
  }

  @override
  String ui_n_selected(Object count, Object size) {
    return '$count選択済み ($size)';
  }

  @override
  String get ui_select_language_title => '言語を選択';

  @override
  String get ui_select_language_desc => 'お好みの言語を選択してください';

  @override
  String get ui_language_chinese => '中国語';

  @override
  String get ui_language_english => 'English';

  @override
  String msgDefaultZoom(Object fontSize) {
    return 'デフォルトズーム (${fontSize}pt)';
  }

  @override
  String get msgLockZoom => 'ズームをロック';

  @override
  String get ui_background => 'バックグラウンド';

  @override
  String get ui_overall_progress => '全体の進捗';

  @override
  String get ui_archive_name => 'アーカイブ名';

  @override
  String get ui_compression_level => '圧縮レベル';

  @override
  String get ui_delete_source_after => '完了後にソースファイルを削除';

  @override
  String get ui_no_compression => 'なし（保存のみ）';

  @override
  String get ui_fast => '高速';

  @override
  String get ui_standard => '標準';

  @override
  String get ui_maximum => '最大';

  @override
  String get ui_new_txt => '新規テキストファイル';

  @override
  String get ui_save_as => '名前を付けて保存';

  @override
  String get ui_undo => '元に戻す';

  @override
  String get ui_redo => 'やり直す';

  @override
  String ui_add_selected(Object count) {
    return '選択を追加 ($count)';
  }

  @override
  String ui_pin_selected(Object count) {
    return '選択を使用 ($count)';
  }

  @override
  String get msg_file_exists => 'ファイルが存在します';

  @override
  String msg_file_exists_desc(String fileName) {
    return '対象フォルダに同名ファイル\"$fileName\"が既に存在します。どう処理しますか？';
  }

  @override
  String get msg_existing_file => '既存ファイル';

  @override
  String get msg_cancel_paste => '貼り付けをキャンセル';

  @override
  String get msg_skip_file => 'スキップ';

  @override
  String get msg_overwrite_file => '上書き';

  @override
  String get msg_newer => ' newer';

  @override
  String get msg_new_file_name => '新しいファイル名';

  @override
  String get msg_vault_choose_mode => '保護モードを選択';

  @override
  String get msg_vault_mode_desc =>
      '選択したファイルの保護方法を選択します。保護されたファイルは AES-256-GCM で暗号化されます。';

  @override
  String get ui_secure_import => 'セキュアインポート（サンドボックス）';

  @override
  String get ui_in_place_scramble => 'インプレーススクランブル（高速）';

  @override
  String get msg_scrambling => 'スクランブルと保護中...';

  @override
  String msg_protected_count(Object successCount) {
    return '$successCount 個の項目を正常に保護しました。';
  }

  @override
  String msg_protect_failed_count(Object failCount) {
    return '$failCount 個の項目のロックに失敗しました。';
  }

  @override
  String msg_restored(Object name) {
    return '「$name」を元の位置に復元しました。';
  }

  @override
  String msg_restore_failed(Object error) {
    return 'ファイルの復元に失敗しました：$error';
  }

  @override
  String get msg_decrypting => '安全に復号中...';

  @override
  String get msg_security_details => 'セキュリティ詳細';

  @override
  String get ui_restore_unhide => '復元（非表示解除）';

  @override
  String get msg_permanent_delete => '永久に削除しますか？';

  @override
  String msg_permanent_delete_content(Object name) {
    return '「$name」を永久に削除してもよろしいですか？この操作は元に戻せません。';
  }

  @override
  String get msg_file_deleted => 'ファイルは永久に削除されました。';

  @override
  String msg_delete_failed(Object error) {
    return 'ファイルの削除に失敗しました：$error';
  }

  @override
  String get msg_original_name => '元の名前';

  @override
  String get msg_original_path => '元のパス';

  @override
  String get msg_scrambled_path => 'スクランブルパス';

  @override
  String get msg_size_label => 'サイズ';

  @override
  String get msg_locked_at => 'ロック日時';

  @override
  String get msg_protection_mode => '保護モード';

  @override
  String get msg_in_place_scrambling => 'インプレーススクランブル';

  @override
  String get msg_isolated_move => '分離移動（サンドボックス）';

  @override
  String get web_share_search => 'ファイルとフォルダを検索...';

  @override
  String get web_share_upload => 'アップロード';

  @override
  String get web_share_drop_title => 'ファイルをここにドラッグしてアップロード';

  @override
  String get web_share_drop_desc => 'ファイルはこの共有フォルダに即座にアップロードされます';

  @override
  String get web_share_empty_search => '一致する項目がありません';

  @override
  String get web_share_empty_desc => 'スペルを確認するか、別の検索語を試してください';

  @override
  String get web_share_copy_link => 'リンクをコピー';

  @override
  String get web_share_download => 'ダウンロード';

  @override
  String web_share_uploading(String name) {
    return '$name をアップロード中...';
  }

  @override
  String get web_share_upload_success => 'アップロードが完了しました';

  @override
  String web_share_upload_failed(String name) {
    return '$name のアップロードに失敗しました';
  }

  @override
  String get web_share_preview_unsupported => 'このファイルタイプのプレビューはサポートされていません';

  @override
  String get web_share_preview_download => '下のダウンロードボタンをクリックしてデバイスに保存';

  @override
  String get web_share_footer => 'ZenFile を介してファイルを安全に共有およびストリーミング';

  @override
  String get web_share_parent_dir => '親ディレクトリ';

  @override
  String get web_share_go_up => '1つ上の階層に戻る';

  @override
  String web_share_items_count(int count) {
    return '$count 項目';
  }

  @override
  String get web_share_link_copied => 'リンクをクリップボードにコピーしました';

  @override
  String get web_share_copy_failed => 'リンクのコピーに失敗しました';

  @override
  String get web_share_local => 'ローカル Wi-Fi 共有';

  @override
  String get web_share_internet => 'インターネット共有';

  @override
  String get web_share_category_folders => 'フォルダ';

  @override
  String get web_share_category_videos => '動画';

  @override
  String get web_share_category_audio => 'オーディオ';

  @override
  String get web_share_category_images => '画像';

  @override
  String get web_share_category_documents => 'ドキュメント';

  @override
  String get web_share_category_others => 'その他';

  @override
  String get web_share_loading_preview => 'プレビューを読み込み中...';

  @override
  String get web_share_preview_error => 'ドキュメントをストリーミングできません。直接ダウンロードできます。';

  @override
  String get msg_custom_shortcut => 'カスタムアイコン';

  @override
  String get msg_add_custom_shortcut => 'ホーム画面に追加';

  @override
  String get msg_shortcut_added => 'ホーム画面に追加しました';

  @override
  String get msg_shortcut_failed => '追加に失敗しました';

  @override
  String get ui_lyrics_loaded => '歌詞を読み込みました';

  @override
  String get ui_lyrics_load_failed => 'この歌詞ファイルを解析できません';

  @override
  String get ui_select_lyrics_file => 'ローカル歌詞をインポート';

  @override
  String get ui_lyrics_menu => '歌詞メニュー';

  @override
  String get lyric_animation_style => '歌詞アニメーションスタイル';

  @override
  String get lyric_style_classic => 'クラシックスイープ';

  @override
  String get lyric_style_classic_desc => '文字ごとのスイープ、距離に応じて隣の行がフェード';

  @override
  String get lyric_style_typewriter => 'タイプライター';

  @override
  String get lyric_style_typewriter_desc => '一文字ずつ打ち出し、現在の文字に点滅カーソル、グローなし・拡大なし';

  @override
  String get lyric_style_meteor => '流星落下';

  @override
  String get lyric_style_meteor_desc =>
      'まず一行全体が点灯し、歌い終えた字がゆっくり回転しながら画面下へ舞い落ち、ランダムに積み重なる';

  @override
  String get ui_no_lyrics_found => '歌詞が見つかりません';

  @override
  String get ui_lyrics_auto_load_hint =>
      '.lrc 歌詞ファイルを音楽と同じフォルダに\n（ファイル名も同じにして）置くと自動読み込みされます';

  @override
  String get ui_lyrics_panel => '歌詞パネル';

  @override
  String get ui_show_lyrics => '歌詞を表示';

  @override
  String get ui_hide_lyrics => '歌詞を隠す';

  @override
  String get ui_sound_effects_speed => 'サウンドエフェクトと再生速度';

  @override
  String get ui_pitch_adjustment => '音調調整';

  @override
  String get ui_restore_default => 'デフォルトに戻す';

  @override
  String get ui_sound_effects => 'サウンドエフェクト';

  @override
  String get eq_presets => 'EQプリセット';

  @override
  String get eq_custom => 'カスタム';

  @override
  String get eq_system => 'システムイコライザー';

  @override
  String get eq_unavailable => 'このデバイスではイコライザーは利用できません';

  @override
  String get eq_open_system => 'システムEQを開く';

  @override
  String get eq_system_hint =>
      '内蔵プレーヤーはlibmpvを使用してオーディオを出力します。EQ効果を適用するには、システムイコライザーを使用してください。';

  @override
  String get eq_apply_hint => '下からプリセットを選択し、システムEQを開くをタップして適用してください。';

  @override
  String get eq_preset_flat => 'フラット';

  @override
  String get eq_preset_vocal => 'HDボーカル';

  @override
  String get eq_preset_bass => 'ベース';

  @override
  String get eq_preset_live => 'ライブ';

  @override
  String get eq_preset_jazz => 'ジャズ';

  @override
  String get ui_playback_queue => '再生キュー';

  @override
  String get ui_repeat_off => 'リピート：オフ';

  @override
  String get ui_repeat_one => 'リピート：1曲';

  @override
  String get ui_repeat_all => 'リピート：全曲';

  @override
  String get ui_shuffle_on => 'シャッフル：オン';

  @override
  String get ui_play_mode_sequential => '順番再生';

  @override
  String get ui_play_mode_list_loop => 'リストループ';

  @override
  String get ui_play_mode_single_loop => '1曲ループ';

  @override
  String get ui_play_mode_shuffle => 'シャッフル';

  @override
  String get ui_lyrics_mode_off => '歌詞オフ';

  @override
  String get ui_lyrics_mode_single_line => '1行歌詞';

  @override
  String get ui_lyrics_mode_multi_line => '複数行歌詞';

  @override
  String get ui_lyrics_mode_full_panel => '全画面歌詞';

  @override
  String ui_minutes_format(int minutes) {
    return '$minutes分';
  }

  @override
  String ui_sleep_timer_set(int minutes) {
    return 'スリープタイマーを $minutes 分に設定しました。';
  }

  @override
  String get ui_enter_minutes => '分を入力';

  @override
  String get ui_sleep_timer_end => 'タイマーが終了し、再生を一時停止しました';

  @override
  String get ui_close_player => 'プレーヤーを閉じる';

  @override
  String get ui_open_player => 'プレーヤーを開く';

  @override
  String get ui_now_playing => '再生中';

  @override
  String get ui_resume_playback => '再生を再開';

  @override
  String get ui_single => 'シングル';

  @override
  String get ui_add_remote_path => 'リモートパスを追加';

  @override
  String get ui_select_remote_server => 'リモートサーバーを選択';

  @override
  String get ui_no_remote_connections => '保存済みのリモート接続がありません';

  @override
  String get ui_retry => '再試行';

  @override
  String get ui_media_load_failed => 'メディアの読み込みに失敗しました。ストレージ権限を確認して再試行してください';

  @override
  String get ui_no_subfolders => 'サブフォルダがありません';

  @override
  String get ui_select_this_folder => 'このフォルダを選択';

  @override
  String ui_downloading_file(String file) {
    return 'ダウンロード中: $file';
  }

  @override
  String ui_sent(String amount) {
    return '送信済み: $amount';
  }

  @override
  String ui_recycle_restore_success(int count) {
    return '$count個の項目を正常に復元しました';
  }

  @override
  String ui_recycle_restore_failed(String error) {
    return '項目の復元エラー: $error';
  }

  @override
  String get ui_recycle_perm_delete_title => '完全に削除しますか？';

  @override
  String ui_recycle_perm_delete_message(int count) {
    return 'これらの$count個の項目を完全に削除してもよろしいですか？この操作は元に戻せません。';
  }

  @override
  String ui_recycle_perm_delete_success(int count) {
    return '$count個の項目を完全に削除しました';
  }

  @override
  String ui_recycle_perm_delete_failed(String error) {
    return '項目の削除エラー: $error';
  }

  @override
  String get ui_recycle_empty_title => 'ごみ箱を空にしますか？';

  @override
  String ui_recycle_empty_failed(String error) {
    return 'ごみ箱を空にするエラー: $error';
  }

  @override
  String ui_recycle_selected_count(int count) {
    return '$count個選択中';
  }

  @override
  String ui_recycle_deleted_at(String date, String size) {
    return '削除日時: $date • $size';
  }

  @override
  String get ui_recycle_restore => '復元';

  @override
  String get ui_recycle_empty_hint =>
      'ごみ箱が有効なときに削除した項目がここに表示されます。復元するか完全に削除することができます。';

  @override
  String get ui_recycle_disabled_hint =>
      '回收站已关闭。开启后，删除的文件和文件夹将暂存到这里，可随时恢复或永久删除。';

  @override
  String get ui_recycle_deleted_date => '削除日';

  @override
  String get ui_recycle_type => '種類';

  @override
  String get ui_recycle_file => 'ファイル';

  @override
  String get ui_db_browse_data => 'データ閲覧';

  @override
  String get ui_db_table_schema => 'テーブル構造';

  @override
  String get ui_db_sql_console => 'SQLコンソール';

  @override
  String ui_db_export_success(String fileName) {
    return '$fileNameにエクスポートしました';
  }

  @override
  String ui_db_export_failed(String error) {
    return 'エクスポートに失敗しました: $error';
  }

  @override
  String get ui_db_export_csv => 'テーブルをCSVにエクスポート';

  @override
  String get ui_db_primary_key => '主キー';

  @override
  String get ui_db_not_null => 'NOT NULL';

  @override
  String ui_db_type(String type) {
    return 'タイプ: $type';
  }

  @override
  String ui_db_default(String value) {
    return 'デフォルト: $value';
  }

  @override
  String get ui_db_execute_query => 'クエリ実行';

  @override
  String get ui_db_enter_query => 'ここにSELECTクエリを入力...';

  @override
  String ui_db_showing_range(int start, int end) {
    return '$start - $end を表示中';
  }

  @override
  String ui_db_query_returned(int count) {
    return 'クエリは $count 行を返しました';
  }

  @override
  String get ui_app_installed_user_apps => 'インストールされたユーザーアプリ';

  @override
  String get ui_app_system_packages => 'システムパッケージ';

  @override
  String get ui_app_backup_apk => 'バックアップ済みAPK';

  @override
  String get ui_app_precise_storage => '正確なストレージ計算';

  @override
  String get ui_app_grant_usage_access => '使用状況アクセス権限を付与';

  @override
  String get ui_app_usage_access_description =>
      'APK + データ + キャッシュを含む正確なアプリストレージサイズを表示するには、システム設定で ZenFile の使用状況アクセス権限を有効にしてください。';

  @override
  String get ui_backup_apk_open_folder => 'バックアップフォルダを開く';

  @override
  String ui_backup_apk_success_with_path(String path) {
    return '$path にバックアップしました。フォルダを開きますか？';
  }

  @override
  String get ui_backup_apk_open => '開く';

  @override
  String get ui_clear_remote_cache_success => 'リモートキャッシュをクリアしました。';

  @override
  String get ui_clear_remote_cache_failed => 'リモートキャッシュのクリアに失敗しました。';

  @override
  String get ui_app_system_settings => 'システム設定 / 詳細';

  @override
  String get ui_app_restore_install => '復元 / アプリをインストール';

  @override
  String get ui_app_size_label => 'サイズ：';

  @override
  String get ui_app_installed_label => 'インストール日：';

  @override
  String get ui_app_backup_date_label => 'バックアップ日：';

  @override
  String get ui_batch_backup_progress => '選択したアプリをバックアップしています...';

  @override
  String ui_batch_backup_success(int count) {
    return '$count 個のアプリを ZenFile/Backups/Apps/ にバックアップしました';
  }

  @override
  String ui_batch_backup_failed(String error) {
    return '一部のアプリのバックアップに失敗しました：$error';
  }

  @override
  String get ui_app_search_backup => 'バックアップを検索...';

  @override
  String get ui_app_sort_by_install_date => 'インストール日付で並べ替え';

  @override
  String get ui_app_no_backup_found => 'バックアップが見つかりません';

  @override
  String get ui_app_backup_empty_subtitle =>
      'バックアップされたAPKおよびAPKSファイルの一覧がここに表示されます。';

  @override
  String ui_app_backup_search_not_found(String query) {
    return '「$query」に一致するバックアップが見つかりませんでした';
  }

  @override
  String ui_app_backup_size_date(String size, String date) {
    return 'サイズ：$size • バックアップ日：$date';
  }

  @override
  String get ui_app_split_apk => '分割APK (APKS)';

  @override
  String get ui_app_single_apk => 'シングルAPK';

  @override
  String get ui_desktop_lyric => 'デスクトップ歌詞';

  @override
  String get ui_auto_download_lyrics => '歌詞を自動ダウンロード';

  @override
  String get ui_auto_download_lyrics_desc =>
      'ローカルに歌詞がない場合は自動でオンライン検索し、逐字表示に対応した歌詞を優先します';

  @override
  String get ui_lyric_priority => '歌詞の表示優先順位';

  @override
  String get ui_lyric_priority_desc => '埋め込み歌詞とローカル .lrc が両方ある場合の読み込み順';

  @override
  String get ui_lyric_priority_embedded => '埋め込み歌詞を優先';

  @override
  String get ui_lyric_priority_local => 'ローカル .lrc を優先';

  @override
  String get ui_search_history => '検索履歴';

  @override
  String get ui_clear_search_history => 'クリア';

  @override
  String get ui_lyrics_auto_downloaded => '歌詞を自動でダウンロードしました';

  @override
  String get msg_overlay_permission_required =>
      'デスクトップ歌詞を表示するにはオーバーレイ権限が必要です。設定で許可してから再試行してください。';

  @override
  String get msg_notification_permission_denied =>
      '再生コントロールパネルを表示するには通知権限が必要です。設定を開いて許可しますか？';

  @override
  String get msg_open_settings => '設定へ';

  @override
  String get msg_notification_not_granted =>
      '通知権限が許可されていないため、再生コントロール通知を表示できません。設定で通知権限を有効にしてください。';

  @override
  String get msg_notification_blocked_hint =>
      '通知が表示されません。通知チャネルが無効になっているか、バッテリー最適化がバックグラウンド実行を制限している可能性があります。通知権限とバッテリー最適化設定を確認してください。';

  @override
  String get msg_audio_service_init_failed =>
      'バックグラウンド再生サービスの初期化に失敗したため、通知のコントロールボタンを表示できません。アプリを再起動してみてください。問題が続く場合は、システム設定でアプリデータを消去して再度開いてください。';

  @override
  String get msg_notification_channel_disabled =>
      '通知チャネルが無効になっています。設定 → アプリ管理 → ZenFile → 通知に移動し、「ZenFile Audio Player」チャネルを見つけて有効にしてください。';

  @override
  String get ui_search_lyrics_online => 'オンライン歌詞検索';

  @override
  String get ui_lyrics_searching => '正在搜索歌词...';

  @override
  String get ui_lyrics_download_success_enhanced => '增强歌词下载成功！逐字显示已就绪';

  @override
  String get ui_lyrics_download_success => '歌词下载成功';

  @override
  String get ui_lyrics_not_found_online => '未找到匹配的歌词，试试调整歌曲信息后重试';

  @override
  String get ui_lyric_search_source => '歌詞検索ソース';

  @override
  String get ui_lyric_source_auto => '自動';

  @override
  String get ui_lyric_source_qq => 'QQ音楽';

  @override
  String get ui_lyric_source_kugou => 'Kugou';

  @override
  String get ui_lyric_source_lrclib => 'LRCLIB';

  @override
  String get ui_lyric_enhanced_tag => '文字単位';

  @override
  String get ui_lyric_plain_tag => '行単位';

  @override
  String get ui_lyric_no_result_all_sources => 'すべての歌詞ソースで見つかりませんでした';

  @override
  String get ui_lyric_search_song_title => '曲名';

  @override
  String get ui_lyric_search_artist => 'アーティスト';

  @override
  String get msg_rotate_video => '動画を回転';

  @override
  String get msg_aspect_fit => '元のアスペクト比';

  @override
  String get msg_aspect_fill => '引き伸ばし';

  @override
  String get msg_aspect_center => '中央';

  @override
  String get msg_aspect_16_9 => '16:9';

  @override
  String get msg_aspect_4_3 => '4:3';

  @override
  String get msg_aspect_custom => 'カスタム';

  @override
  String get msg_aspect_fill_screen => '画面いっぱい';

  @override
  String get msg_custom_aspect_ratio => 'カスタムアスペクト比';

  @override
  String get drawer_tools => 'ツール';

  @override
  String get open_with_native => 'このアプリで開く';

  @override
  String get open_with_external => '外部アプリで開く';

  @override
  String get open_once => '今回のみ';

  @override
  String get open_always => '常に';

  @override
  String get video_reset_zoom => '画面をリセット';

  @override
  String get gesture_settings => 'ジェスチャー設定';

  @override
  String get long_press_speed => '長押し倍速';

  @override
  String get vertical_sides => '上下スワイプ';

  @override
  String get brightness_on_left => '左：明るさ、右：音量';

  @override
  String get volume_on_left => '左：音量、右：明るさ';

  @override
  String get pick_file_type => 'ファイルの種類を選択';

  @override
  String get file_type_text => 'テキスト';

  @override
  String get file_type_audio => 'オーディオ';

  @override
  String get file_type_video => 'ビデオ';

  @override
  String get file_type_image => '画像';

  @override
  String get file_type_text_desc => 'テキストとして開く';

  @override
  String get file_type_audio_desc => 'オーディオとして再生';

  @override
  String get file_type_video_desc => 'ビデオとして再生';

  @override
  String get file_type_image_desc => '画像として表示';

  @override
  String get drawer_edit_connection => '編集';

  @override
  String get cat_system => 'システム';

  @override
  String get cat_backup_restore => 'バックアップ/復元';

  @override
  String get cat_backup_restore_desc => 'バックアップ';

  @override
  String get cat_storage_volume => 'ストレージ';

  @override
  String get ui_columns_per_row => '1行あたりの列数';

  @override
  String get ui_category_card_style => 'カードの表示スタイル';

  @override
  String get ui_category_card_style_filled => '枠線';

  @override
  String get ui_category_card_style_minimal => 'シンプル';

  @override
  String get ui_category_card_style_list => 'リスト';

  @override
  String get ui_2columns => '2列';

  @override
  String get ui_3columns => '3列';

  @override
  String get ui_4columns => '4列';

  @override
  String get ui_show_custom_entry => 'カスタム';

  @override
  String get msge8b8e9b3 => 'クイック操作';

  @override
  String get msg04b7de53 => '常用機能へのクイックアクセス';

  @override
  String get prop_read => 'Read';

  @override
  String get prop_write => 'Write';

  @override
  String get prop_folder_directory => 'Folder / Directory';

  @override
  String get prop_file => 'File';

  @override
  String prop_contains_format(int folderCount, int fileCount) {
    return '$folderCount subfolder(s), $fileCount file(s)';
  }

  @override
  String get prop_bytes => 'bytes';

  @override
  String prop_items_selected(int count) {
    return '$count items selected';
  }

  @override
  String prop_items_summary(int count, int folderCount, int fileCount) {
    return '$count items ($folderCount folder(s), $fileCount file(s))';
  }

  @override
  String get prop_calc_hash => 'ハッシュを計算';

  @override
  String get prop_md5 => 'MD5';

  @override
  String get prop_sha256 => 'SHA-256';

  @override
  String get prop_hashing => 'ハッシュ計算中…';

  @override
  String get prop_hash_failed => 'ハッシュ計算に失敗';

  @override
  String get prop_tab_checksum => 'チェックサム';

  @override
  String get prop_sha1 => 'SHA-1';

  @override
  String get prop_checksum_note => 'ハッシュは端末上でオフライン計算され、何も送信されません。';

  @override
  String get prop_verify_hint => '公式のハッシュ値を貼り付けて照合';

  @override
  String get prop_verify_match => '一致 —— ファイルは完全です';

  @override
  String get prop_verify_mismatch => '不一致 —— ファイルが破損または改ざんされた可能性があります';

  @override
  String get prop_verify_unknown => '認識できないハッシュ形式（32 / 40 / 64 桁の16進数を想定）';

  @override
  String get msg_add_subtitle => '字幕を追加';

  @override
  String get msg_subtitle_menu => '字幕';

  @override
  String get msg_subtitle_size => '字幕サイズ';

  @override
  String get msg_subtitle_position => '字幕の位置';

  @override
  String get msg_subtitle_pos_top => '上';

  @override
  String get msg_subtitle_pos_bottom => '下';

  @override
  String get msg_subtitle_no_background => '字幕の背景を削除';

  @override
  String get msg_auto_clean_cache => 'キャッシュを自動的にクリーン';

  @override
  String get msg_auto_clean_cache_hint => 'タップして自動クリーニング間隔を設定';

  @override
  String get msg_auto_clean_cache_picker_hint => 'スライドして自動クリーニング間隔を選択';

  @override
  String get msg_cache_clean_unit_day => '日';

  @override
  String get msg_cache_clean_unit_hour => '時間';

  @override
  String get msg_cache_clean_unit_minute => '分';

  @override
  String get msg_cache_clean_confirm => '確認';

  @override
  String get msg_quick_actions => 'クイック操作';

  @override
  String get msg_hwdec => 'HW';

  @override
  String get msg_swdec => 'SW';

  @override
  String get msg_toggle_decode => 'ハード/ソフ트デコード切替';

  @override
  String get msg_subtitle_on => '字幕をオン';

  @override
  String get msg_subtitle_off => '字幕をオフ';

  @override
  String get msg_no_subtitle => '字幕なし';

  @override
  String get msg_audio_track => '音声トラック';

  @override
  String get msg_subtitle_track => '字幕トラック';

  @override
  String get msg_no_audio_track => '音声トラックなし';

  @override
  String get msg_no_subtitle_track => '字幕トラックなし';

  @override
  String get msg_playlist => 'プレイリスト';

  @override
  String get msg_no_playlist => 'プレイリストなし';

  @override
  String get msg_slide_to_unlock => 'スライド/タップしてロック解除';

  @override
  String get msg_seconds_short => '秒';

  @override
  String msg_long_press_speed(String speed) {
    return '$speed倍速';
  }

  @override
  String get log_v1_1_1_line1 => '📹 视频播放器';

  @override
  String get log_v1_1_1_line2 =>
      '支持外挂字幕：自动识别与视频同目录、同文件名的字幕文件（如 .srt、.ass），同时保留手动加载字幕文件的入口。';

  @override
  String get log_v1_1_1_line3 => '新增自定义画面缩放比例，可灵活适配各类异形屏及非标准比例屏幕。';

  @override
  String get log_v1_1_1_line4 => '🎵 音频播放器';

  @override
  String get log_v1_1_1_line5 => '修复了在平板、车机等横屏设备上的界面显示异常问题，提升大屏体验。';

  @override
  String get log_v1_1_1_line6 => '📂 文件浏览与操作';

  @override
  String get log_v1_1_1_line7 => '优化侧滑菜单与快捷操作弹窗的宽度一致性，视觉更统一。';

  @override
  String get log_v1_1_1_line8 => '快捷操作面板中的常用功能现支持折叠/展开，且状态会持久记忆，下次打开保留您的偏好。';

  @override
  String get log_v1_1_1_line9 =>
      '调整文件打开逻辑：点击文件默认使用本应用直接打开；如需切换其他应用，可在选中文件后，通过顶部三点菜单或底部操作栏的\"更多\"选项选择\"打开方式\"。';

  @override
  String get log_v1_1_1_line10 => '🗂️ 分类页界面';

  @override
  String get log_v1_1_1_line11 => '默认布局改为每行4列，显示更紧凑高效。';

  @override
  String get log_v1_1_1_line12 => '您可在\"自定义快捷方式\"设置中自由切换每行3列或4列。';

  @override
  String get log_v1_1_1_line13 => '支持长按分类图标并拖拽，随意调整类别排列顺序。';

  @override
  String get ui_close_category => 'カテゴリを無効化';

  @override
  String get ui_open_category => 'カテゴリを有効化';

  @override
  String get msg_custom_scan_paths => 'カスタムスキャンパス';

  @override
  String get notification_web_share_local_title => 'ZenFile ローカル Web 共有';

  @override
  String get notification_web_share_internet_title => 'ZenFile インターネット Web 共有';

  @override
  String notification_web_share_running(Object url) {
    return '$url で実行中';
  }

  @override
  String get notification_ftp_title => 'ZenFile FTP サーバー';

  @override
  String notification_ftp_running(Object ip, Object port) {
    return 'ftp://$ip:$port で実行中';
  }

  @override
  String get ui_download_links => 'ダウンロードリンク';

  @override
  String get msg_editor_lines => '行';

  @override
  String get msg_editor_modified => '変更済み';

  @override
  String get go_to_path => 'パスに移動';

  @override
  String get copy_path => 'パスをコピー';

  @override
  String get enter_path_hint => '絶対パスを入力...';

  @override
  String get breadcrumb_context_title => 'パンくずリストオプション';

  @override
  String get ui_instrumental_track_hint => 'この曲には歌詞がありません、音楽をお楽しみください。';

  @override
  String get changelog_section_new => '✨ New Features';

  @override
  String get changelog_section_optimizations => '🔧 Optimizations';

  @override
  String get changelog_section_fixes => '🐛 Bug Fixes';

  @override
  String get changelog_section_known_issues => '⚠️ Known Issues';

  @override
  String get changelog_v1127_new_1 =>
      'お気に入り：「+」ボタンを追加し、カスタムパス/名前を手動でお気に入りに追加できるようになり、カテゴリ別にグループ化して表示されます。';

  @override
  String get changelog_v1127_new_2 =>
      'お気に入り：お気に入り項目の編集（名前/パス/グループ）が可能に；グループの折りたたみ/展開と永続化に対応。';

  @override
  String get changelog_v1127_new_3 =>
      'お気に入り：すべてのお気に入り追加エントリ（3点メニュー/長押し/上部「+」ボタン）でグループを選択可能に；グループを長押しで名前変更/削除、項目を長押しで編集/削除。';

  @override
  String get changelog_v1127_opt_1 =>
      'Android 15/16 の UI 遅延を体系的に修正（描画層の Impeller フォールバック回避 + IO 層 + デコード層の三次元最適化）。';

  @override
  String get changelog_v1127_fix_1 => '選択モードの「お気に入り」でグループ選択が表示されない問題を修正。';

  @override
  String get changelog_v1127_known_1 =>
      'SMB / FTP / SFTP のリモート動画再生は、一部の場面でまだカクつくことがあります。継続的に最適化中です。';

  @override
  String get batch_rename_title => 'Batch Rename';

  @override
  String batch_rename_subtitle(Object count) {
    return 'Configuring $count items';
  }

  @override
  String get batch_rename_empty_preview => '(Empty)';

  @override
  String batch_rename_tooltip_basename(Object n) {
    return 'Filename without extension ($n)';
  }

  @override
  String batch_rename_tooltip_ext_with_dot(Object de) {
    return 'Extension with dot ($de)';
  }

  @override
  String batch_rename_tooltip_ext_no_dot(Object e) {
    return 'Extension without dot ($e)';
  }

  @override
  String batch_rename_tooltip_full_name(Object N) {
    return 'Full filename with extension ($N)';
  }

  @override
  String get batch_rename_hint_pattern => 'e.g.: Image_#';

  @override
  String get batch_rename_hint_extension => 'txt';

  @override
  String get batch_rename_label_padding => 'Padding';

  @override
  String get batch_rename_hint_padding => 'e.g.: 3';

  @override
  String get batch_rename_hint_start => 'e.g.: 1';

  @override
  String get batch_rename_hint_find => 'Search term';

  @override
  String get batch_rename_label_fewer_options => 'Fewer options';

  @override
  String get batch_rename_btn_preview => 'Preview';

  @override
  String get batch_rename_btn_cancel => 'Cancel';

  @override
  String get batch_rename_btn_confirm => 'Confirm';

  @override
  String batch_rename_preview_subtitle(Object count) {
    return 'Viewing $count items';
  }

  @override
  String get batch_rename_btn_apply => 'Apply Changes';

  @override
  String get msg_pdf_quick_presets => 'クイックパフォーマンスプリセット';

  @override
  String get msg_pdf_smooth_mode => 'スムーズモード';

  @override
  String get msg_pdf_detail_tuning => '詳細調整オプション';

  @override
  String get msg_pdf_large_title => 'この PDF はサイズが大きいです';

  @override
  String msg_pdf_large_body(String size) {
    return 'ファイルサイズは約 $size です。内蔵ビューアーは文書全体を解析するため、「応答なし」と判定される可能性があります。他のアプリでの表示を推奨します。';
  }

  @override
  String get msg_pdf_large_try_inline => 'それでも内蔵ビューアーで開く';

  @override
  String get msg_pdf_large_render_failed => '内蔵ビューアーで表示できません。他のアプリで開いてください';

  @override
  String get msg_pdf_large_empty => 'この PDF には読み取れるページがありません';

  @override
  String get msg_pdf_single_page_scroll => '単一ページ（ページごとにスワイプ）';

  @override
  String get msg_pdf_horizontal_scroll => '水平（左から右へスワイプ）';

  @override
  String get msg_pdf_continuous => '連続';

  @override
  String get msg_pdf_single_page => '単一';

  @override
  String get msg_pdf_vertical => '垂直';

  @override
  String get msg_pdf_horizontal => '水平';

  @override
  String get changelog_v1125_new_1 =>
      'オーディオプレーヤーの歌詞ボタンが4つの状態を循環切替できるようになり、シャッフル再生は再生モードボタンに統合されました。';

  @override
  String get changelog_v1125_opt_1 =>
      '起動時のメディアスキャンのスケジューリング（並行数・スロットリング）を最適化し、一部端末で起動数秒後にフリーズする問題を緩和しました。';

  @override
  String get changelog_v1125_opt_2 =>
      'カテゴリページの「ネットワーク」に保存済みサーバー数がリアルタイムで表示されるようになりました。';

  @override
  String get changelog_v1125_opt_3 =>
      'カテゴリページの件数表示と「ストレージドライブを選択」タイトルを多言語化しました。';

  @override
  String get changelog_v1125_fix_1 =>
      'アプリデータ消去後に「すべてのファイルへのアクセス」許可ダイアログが再表示されず、音声ファイルを開くとクラッシュする問題を修正しました。';

  @override
  String get changelog_v1125_fix_2 =>
      'Android 13+ と Android 11 で通知のメディアコントロールカードが表示されない問題を修正しました（通知チャンネルの事前作成とシステムバージョン別の再生状態ロジック分岐）。';

  @override
  String get changelog_v1125_fix_3 =>
      'カテゴリページのグリッド表示で選択済み項目を再タップしても選択解除できない問題を修正しました。';

  @override
  String get changelog_v1125_fix_4 =>
      'SMB / FTP / SFTP リモート動画ストリーミングの安定性を改善し、再生数秒後に映像が固まり最終的にアプリがクラッシュする問題を修正しました。';

  @override
  String get changelog_v1125_known_1 =>
      'SMB / FTP / SFTP リモート動画再生は一部の環境でまだカクつく場合があります。継続的に最適化中です。';

  @override
  String get changelog_v1126_opt_1 =>
      'SMB ダウンロード高速化：ダブルバッファの先読みを削除し、シングルスレッドの順次読み書きに変更することで、大容量ファイルの転送速度を大幅に向上しました。';

  @override
  String get changelog_v1126_opt_2 =>
      '予備アイコンセットを削除し、アプリ（APK）のインストールサイズを大幅に削減しました。';

  @override
  String get changelog_v1126_opt_3 =>
      '細部の改善：ドロワーの「ネットワーク」一覧の三点ボタンを右寄せにし、クイックアクションのページタイトルが自動で折り返されるようにしました。';

  @override
  String get changelog_v1126_fix_1 =>
      'FTP ダウンロード速度が誤って 30〜40MB/s に制限されていた問題を修正しました（書き込みフラッシュ間隔が短すぎたため）。';

  @override
  String get changelog_v1126_fix_2 =>
      'リモートクライアント（SMB/FTP/SFTP）の 3 つの不具合を修正：転送のキャンセル、一覧の停滞、ページの更新。';

  @override
  String get changelog_v1126_fix_3 => 'openlist の残骸による異常を修正しました。';

  @override
  String get changelog_v1126_known_1 =>
      'SMB / FTP / SFTP のリモート動画再生は、一部の場面でまだカクつくことがあります。継続的に最適化中です。';

  @override
  String get ui_select_backup_path => 'バックアップ先をカスタマイズ';

  @override
  String get ui_backup_path_local => 'ローカル';

  @override
  String get ui_backup_path_remote => 'リモート';

  @override
  String get ui_select_remote_connection => 'リモート接続を選択';

  @override
  String get ui_no_backup_files => 'バックアップファイルがありません';

  @override
  String get ui_please_select_backup_file => '復元するバックアップファイルを選択してください';

  @override
  String get ui_restore_restart_title => '再起動が必要';

  @override
  String get ui_restore_restart_message => '一部の設定はアプリの再起動後に反映されます。今すぐ再起動しますか？';

  @override
  String get ui_restart => '再起動';

  @override
  String get ui_later => '後で';

  @override
  String get ui_parent_directory => '親ディレクトリ';

  @override
  String get ui_compress_progress => '正在压缩';

  @override
  String get ui_extract_progress => '正在解压';

  @override
  String get ui_speed => '速度';

  @override
  String get ui_file_size => 'ファイルサイズ';

  @override
  String get changelog_v1128_new_1 =>
      'クイックアクションに単一/分割ウィンドウ切替ボタンを追加（設定→ファイルブラウザ→分割画面と同期）';

  @override
  String get changelog_v1128_new_2 =>
      '並べ替えとフィルターでカテゴリ複数選択フィルタに対応（画像/動画/音声/ドキュメント/アーカイブ/パッケージ/その他を組み合わせ可）、フィルタ記憶も可能に';

  @override
  String get changelog_v1128_new_3 => 'カテゴリ画面に「バックアップ/復元」ショートカットを追加（既定で有効）';

  @override
  String get changelog_v1128_new_4 =>
      'リモートファイルとフォルダにクラウドバッジを表示；「リモートクラウドバッジを表示」スイッチを追加';

  @override
  String get changelog_v1128_opt_1 =>
      '大きい/大量のファイル圧縮時のクラッシュやフリーズを解消：ストリーミング圧縮/展開（常駐メモリ約1MB）に変更し、メモリ閾値保護と分割/統合に対応';

  @override
  String get changelog_v1128_opt_2 =>
      'リモート動画（SMB/FTP/SFTP）再生のカクつきを改善し、間欠的な停滞を解消';

  @override
  String get changelog_v1128_opt_3 =>
      '分割ウィンドウで並べ替え・サイズ/間隔・カテゴリフィルタが両方のペインに同期適用されるように';

  @override
  String get changelog_v1128_opt_4 => 'カテゴリアイコンをテーマカラーに統一；各カテゴリの使用容量を表示';

  @override
  String get changelog_v1128_opt_5 => '全体検索は現在のフォルダから開始（ストレージルートでは全体検索に戻る）';

  @override
  String get changelog_v1128_fix_1 => '「フィルタを記憶」をオフにしても前回のフィルタが残る不具合を修正';

  @override
  String get changelog_v1128_known_1 =>
      '分割ウィンドウではサイズ/間隔の調整はまだ無効（将来のバージョンで改善予定）';

  @override
  String get changelog_v1129_opt_1 =>
      'Merged the separate \"Categories\" and \"Browse\" buttons in the category/browse page navigation into a single centered toggle (shows \"Browse\" on the categories page, \"Categories\" on the browse page).';

  @override
  String get changelog_v1129_opt_2 =>
      'When renaming a file, the filename body (without extension) is now auto-selected with the cursor placed before the extension, preventing accidental extension changes. Covers all entry points: 3-dot menu, long-press menu, image viewer, global search, selection mode, remote, and conflict dialog.';

  @override
  String get changelog_v1129_opt_3 =>
      'Fixed preview of large archive images (>4MB) and added swipe-to-switch between images; a single failed preview no longer breaks the whole group.';

  @override
  String get changelog_v1129_opt_4 =>
      'Remote media thumbnails now use concurrency throttling and unique temp filenames for more stable loading without cross-mixing.';

  @override
  String get changelog_v1129_opt_5 =>
      'Hide the remote cloud badge in split-screen (dual-pane) mode for a cleaner UI.';

  @override
  String get changelog_v1129_opt_6 =>
      'Swapped the icons of the \"Images\" and \"Screenshots\" categories (Images now shows a camera icon, Screenshots shows an image icon).';

  @override
  String get changelog_v1129_fix_1 =>
      'Fixed thumbnails not refreshing for same-named files, and cross-mixing of thumbnails between remote and local same-named files.';

  @override
  String get changelog_v1129_fix_2 =>
      'Fixed the issue where tapping \"OK\" after extracting an archive did not navigate to the extracted folder.';

  @override
  String get changelog_v1129_fix_3 =>
      'Fixed the remote folder \"item count\" always showing 0.';

  @override
  String get changelog_v1129_fix_4 =>
      'Fixed single-pane mode overwriting an already-open remote connection when opening a new one, and the remote tab title not being fixed to the connection name.';

  @override
  String get changelog_v1129_fix_5 =>
      'Fixed breadcrumb horizontal swipe accidentally triggering page switching in the browse page.';

  @override
  String get changelog_v1129_fix_6 =>
      'Fixed long-press dragging of category tiles accidentally triggering left/right page switching.';

  @override
  String get changelog_v1129_fix_7 =>
      'Fixed screenshots disappearing after drilling into a folder under the Images category\'s folder view.';

  @override
  String get changelog_v1129_fix_8 =>
      'Fixed archive image preview failing entirely due to name normalization mismatch, and missing feedback on extraction failure.';

  @override
  String get changelog_v1129_fix_9 =>
      'Global search empty state and delete confirmation texts now support multiple languages (removed hardcoded English).';

  @override
  String get changelog_v1129_known_1 =>
      'SMB / FTP / SFTP remote video playback may still stutter in some scenarios; optimization is ongoing.';

  @override
  String get ui_global_search_hint => 'ファイル、アプリ、設定を検索';

  @override
  String get ui_delete_item_confirm => 'この項目を削除してもよろしいですか？この操作は元に戻せません。';

  @override
  String ui_delete_items_confirm(int count) {
    return '選択した $count 個の項目を削除してもよろしいですか？この操作は元に戻せません。';
  }

  @override
  String get changelog_v1130_new_1 =>
      'リモート保護PIN：4桁のPINを設定すると、保存済みリモートサーバーへのアクセス・編集ページへの移動・カテゴリページのリモート範囲切替時にロック解除が必要になり、リモートデータのプライバシーを保護します';

  @override
  String get changelog_v1130_new_2 =>
      'カテゴリページの「ローカル/リモート」切替：リモートディレクトリ対応カテゴリはローカル/リモート内容を個別に切替可能';

  @override
  String get changelog_v1130_new_3 =>
      'バックアップ機能（ローカル→リモート）：「自動バックアップ」と「今すぐバックアップ」に対応、新規ファイル検出で自動トリガー、対象カテゴリ形式のファイルのみバックアップ';

  @override
  String get changelog_v1130_new_4 => 'リモート接続ウィザードに「テスト」ボタンを追加：設定保存前に接続を検証できます';

  @override
  String get changelog_v1130_new_5 => '動画/オーディオカテゴリメニューに「プレーヤーコントロール表示」スイッチを追加';

  @override
  String get changelog_v1130_new_6 =>
      '「開き方」ダイアログを統一：ブラウザ/最近/カテゴリページの3点メニューと長押しメニューからアプリ内選択ダイアログを表示';

  @override
  String get changelog_v1130_new_7 =>
      '不明な形式のファイルで「このアプリで開く」を選ぶとタイプセレクター（テキスト/オーディオ/動画/画像）を表示し内蔵ビューアで開く';

  @override
  String get changelog_v1130_opt_1 =>
      'カテゴリ/ブラウザページの「カテゴリ」「ブラウズ」ボタンを一つに統合、中央タップで切替';

  @override
  String get changelog_v1130_opt_2 => '名前変更時にファイル名本体（拡張子除く）を自動選択、カーソルは拡張子の前に';

  @override
  String get changelog_v1130_opt_3 => 'グリッド/リスト表示切替を並べ替えメニューに統合';

  @override
  String get changelog_v1130_opt_4 =>
      'カテゴリごとに「フォルダ/すべての項目」表示モードを記憶、動画/オーディオはフォルダ表示が既定';

  @override
  String get changelog_v1130_opt_5 => 'ダウンロードカテゴリのリモートバックアップ対応';

  @override
  String get changelog_v1130_opt_6 => 'リモート画像/動画サムネイルをオンデマンドでダウンロード表示';

  @override
  String get changelog_v1130_opt_7 =>
      'ローカルスキャンでアプリキャッシュディレクトリを除外、リモートサムネイル表示後のローカル画像重複を修正';

  @override
  String get changelog_v1130_opt_8 =>
      'リモートファイルの3点メニューと長押しの一括削除/名前変更/コピー/切り取り/場所特定が動作';

  @override
  String get changelog_v1130_opt_9 =>
      'リモートフォルダの階層移動でディレクトリ構造を維持（DCIM/Pictures等のトップディレクトリ）';

  @override
  String get changelog_v1130_fix_1 => 'MIUIのストレージ権限誤判定で起動ダイアログがループする問題を修正';

  @override
  String get changelog_v1130_fix_2 => 'カテゴリページでの長押しドラッグ中にアイコンが左右ページを誤切替する問題を修正';

  @override
  String get changelog_v1130_fix_3 => '画像カテゴリで「フォルダ別」階層移動後にスクリーンショットが消える問題を修正';

  @override
  String get ui_remote_guard => 'リモートガード';

  @override
  String get ui_remote_guard_desc =>
      'Set a password to protect remote server access. Enter it after app launch or manual lock.';

  @override
  String get ui_remote_guard_enabled => '有効';

  @override
  String get ui_remote_guard_disabled => '無効';

  @override
  String get ui_remote_guard_set_pin => 'PINを設定';

  @override
  String get ui_remote_guard_enter_pin => 'PINを入力';

  @override
  String get ui_remote_guard_confirm_pin => 'PINを確認';

  @override
  String get ui_remote_guard_pin_mismatch => 'PINが一致しません。もう一度お試しください。';

  @override
  String get ui_remote_guard_wrong_pin => 'PINが正しくありません。もう一度お試しください。';

  @override
  String get ui_remote_guard_change_pin => 'パスワードを変更';

  @override
  String get ui_remote_guard_pin_hint => 'パスワード（英数字または記号）';

  @override
  String get ui_remote_guard_lock_now => '今すぐロック';

  @override
  String get ui_remote_guard_lock_now_desc =>
      'ロック後はリモートサーバーにアクセスするためにPINの入力が必要です。';

  @override
  String get ui_security_settings => 'セキュリティ設定';

  @override
  String get ui_remote_guard_switch_desc =>
      '保存済みリモートサーバーは保護されています; アクセス前にPINが必要です';

  @override
  String get ui_app_lock => 'アプリ起動保護';

  @override
  String get ui_app_lock_desc =>
      'Require your password to unlock the app each time it launches';

  @override
  String get ui_app_lock_set_pin_first => 'Set a password before enabling';

  @override
  String get ui_remote_guard_enter_current_pin => '現在のPINを入力';

  @override
  String get ui_remote_guard_reencrypting => '隠しファイルを再暗号化中…';

  @override
  String get ui_remote_guard_pin_changed => 'PINを変更しました';

  @override
  String get ui_remote_guard_change_pin_failed =>
      '再暗号化に失敗したファイルがあります。PINは変更されていません。';

  @override
  String get ui_change_vault_pin_desc =>
      '安全設定と金庫のロック解除パスワードを変更します。暗号化ファイルには影響しません';

  @override
  String get ui_auto_backup => '自動バックアップ';

  @override
  String get ui_backup => 'バックアップ';

  @override
  String get ui_backup_now => '今すぐバックアップ';

  @override
  String get ui_local => 'ローカル';

  @override
  String get ui_no_remote_path => 'カスタムリモートパスが未追加です';

  @override
  String get ui_remote => 'リモート';

  @override
  String get ui_sync_done => 'バックアップ完了';

  @override
  String get ui_syncing => 'バックアップ中...';

  @override
  String get ui_test => 'テスト';

  @override
  String get ui_test_failed => 'テスト失敗';

  @override
  String get ui_test_failed_reason => '失敗の原因';

  @override
  String get ui_test_success => 'テスト成功';

  @override
  String get ui_test_success_desc => '接続に成功しました。サーバー設定は正しいです';

  @override
  String get ui_show_remote_files => 'リモートファイルを表示';

  @override
  String get ui_hide_remote_files => 'リモートファイルを非表示';

  @override
  String get changelog_v1130_new_8 =>
      '動画プレーヤーに「ソフト/ハードデコード」切替スイッチを追加。デバイスのデコード能力に応じて画質とパフォーマンスを選択できます。';

  @override
  String get changelog_v1130_new_9 =>
      'カテゴリページの更新完了後に「更新が完了しました」通知を表示し、多言語に対応しました。';

  @override
  String get changelog_v1130_opt_10 =>
      '画像/動画/スクリーンショットにディスクキャッシュを追加：起動時にカテゴリ一覧が即座に表示され、毎回メディアライブラリを再スキャンする必要がなくなりました（大容量・多数ファイル端末での約1分の待機を解決）。';

  @override
  String get changelog_v1130_opt_11 =>
      'カテゴリの数値が即時に正確に：キャッシュ復元後に数と一覧をすぐに更新し、前回起動時の古い数値を表示しなくなりました。';

  @override
  String get changelog_v1130_opt_12 =>
      '音声の読み込みを「排他優先」に変更：先に音声を読み込み、その後に動画/画像を読み込むことで、大容量端末でのメディアライブラリの競合による音声の消失（ゼロ化）を防止します。';

  @override
  String get changelog_v1130_opt_13 =>
      '音声インデックスキャッシュをアトミック書き込み＋別スレッドデコードに変更：書き込み途中で中断されても破損ファイルが残らず、メインスレッドも巨大キャッシュでフリーズやOOMを起こさなくなりました。';

  @override
  String get changelog_v1130_opt_14 =>
      '音声読み込みの再試行で最大の結果セットを保持し、メディアライブラリがビジー時に返された一部の結果が表示済みの内容を上書きするのを防ぎます。';

  @override
  String get changelog_v1130_fix_4 =>
      '大容量・多数ファイル端末（512GBストレージ、数万のメディアファイルなど）で、起動後に音声カテゴリが空になり、動画/画像の読み込み完了後に音声が消える問題を修正。';

  @override
  String get changelog_v1130_fix_5 =>
      'リリースビルドのコンパイルエラーを修正（SongModel.getMapの呼び出し方法、VideoControllerにdispose()がない問題）。';

  @override
  String get changelog_v1131_fix_1 =>
      'Fixed residual blank icons on category page after deleting files from browse page or other apps (new pruneDeletedMediaPaths + pruneDeletedMedia instant pruning mechanism)';

  @override
  String get changelog_v1131_fix_2 =>
      'Fixed residual blank icons for non-media categories (Documents/Archives/Downloads/APKs) after delete or move in browse page';

  @override
  String get changelog_v1131_fix_3 =>
      'Fixed category total size \"shows ~1 second → zeros out → reload restores\" flicker on startup';

  @override
  String get changelog_v1131_fix_4 =>
      'Fixed category \"Select All\" mixing remote/local files (local page selects local only, remote page selects remote only)';

  @override
  String get changelog_v1131_fix_5 =>
      'Fixed remote file deletion not refreshing the list';

  @override
  String get changelog_v1131_fix_6 =>
      'Fixed image viewer residual siblingItems preview after delete, list not refreshing after 3-dot menu delete, and local delete thumbnail cache invalidation';

  @override
  String get changelog_v1131_fix_7 =>
      'Fixed remote image residual thumbnail after delete, \"Show in Location\" navigating to local cache path instead of remote, and delete only removing local cache not remote original';

  @override
  String get changelog_v1131_fix_8 =>
      'Fixed image viewer 3-dot menu \"Show in Location\" not navigating';

  @override
  String get changelog_v1131_fix_9 =>
      'Fixed long-press batch backup APK SnackBar not showing, progress dialog stuck (multiple iterations, final solution uses rootNavigator + backupDialogOpen flag), and unable to cancel via back key';

  @override
  String get changelog_v1131_fix_10 =>
      'Added \"Open Location\" button to backed-up APK popup; fixed issue requiring manual back press to see navigation (now popUntil(isFirst) then switch Tab)';

  @override
  String get changelog_v1131_fix_11 =>
      'Changed batch action bar \"Clear\" button to \"Cancel\"; backup/share/uninstall buttons now use multilingual translations instead of hardcoded Chinese';

  @override
  String get changelog_v1131_fix_12 =>
      'Fixed refresh button not scanning non-media files (APK not loading), corrected category branch logic and added onlyApk parameter for supplementary scan';

  @override
  String get changelog_v1131_fix_13 =>
      'Simplified \"Change PIN\" entry: tap on vault home goes directly to number pad, removed redundant \"Remote Guard\" toggle and \"Lock Now\" from remote guard page';

  @override
  String get changelog_v1131_fix_14 =>
      'Fixed auto-backup toggle not taking effect (new _autoSyncTriggered guard); fixed remote delete-then-backup falsely reporting success';

  @override
  String get changelog_v1131_fix_15 =>
      'Fixed browse page Tab bar horizontal swipe accidentally triggering page switch (new tabBarInteracting flag + Listener protection)';

  @override
  String get changelog_v1131_fix_16 =>
      'Added ui_app_open_location, ui_batch_backup, ui_batch_share, ui_batch_uninstall, ui_batch_uninstall_confirm translation keys, all 10 languages covered';

  @override
  String get changelog_v1132_new_1 =>
      'Wake on LAN (WOL): New entry in Drawer → Tools. Add/Edit/Delete devices (name, MAC address, broadcast address, port), send magic packets to wake devices on LAN. Device list persisted locally. Full 10-language localization.';

  @override
  String get changelog_v1132_new_2 =>
      'Image Editor: New \'Edit\' button on image viewer page (top toolbar + 3-dot menu). 5 editing tabs: Adjust (brightness/contrast/saturation), Filters (original/B&W/sepia/vintage/cool/warm), Resize (exact dimensions + lock aspect ratio + 6 ID-photo presets: Passport 413×531, 1-inch 295×413, 2-inch 413×579, Small 1-inch 260×378, Large 1-inch 390×567, US Visa 600×600), Rotate & Flip (90°/180°/270° + horizontal/vertical), Crop (handle gestures + aspect ratio constraints).';

  @override
  String get changelog_v1132_new_3 =>
      'One-tap Metadata Removal: New \'Remove Metadata\' option in image viewer 3-dot menu. Re-encodes image stripping EXIF/GPS/ICC metadata, saves as new file.';

  @override
  String get changelog_v1132_new_4 =>
      'Immersive Info Bar: Image viewer shows filename·dimensions·size·format on touch; Properties dialog adds Dimensions row.';

  @override
  String get changelog_v1132_fix_1 =>
      'Fixed Select All button in category page cross-selecting files from other folders when browsing by folder: Images/Videos/Audios/Screenshots/Documents/Archives/Downloads/APKs — 8 categories now only select files within the current folder when in folder view; Select All selects all files only in \'All Items\' view.';

  @override
  String get changelog_v1132_fix_2 =>
      'Fixed Select All button failing to select files in the Screenshots folder (DCIM/Screenshots) when browsing by folder in the Images category.';

  @override
  String get changelog_v1132_fix_3 =>
      'Fixed \'Show in Location\' not navigating to the browse page for images/screenshots (works for both local and remote paths).';

  @override
  String get changelog_v1132_fix_4 =>
      'Fixed batch operation backup button title showing \'Backing up...\' (changed to \'Backup\', updated across all 10 languages).';

  @override
  String get changelog_v1132_fix_5 =>
      'Fixed image viewer Dismissible widget missing closing bracket causing compile errors.';

  @override
  String get changelog_v1132_fix_6 =>
      'Fixed Select All in category page mixing remote/local files (now filters by current scope).';

  @override
  String get changelog_v1132_fix_7 =>
      'Fixed residual blank icons on category page after deleting or moving files in non-media categories (Documents/Archives/Downloads/APKs).';

  @override
  String get changelog_v1132_fix_8 =>
      'Fixed residual thumbnails and unsynchronized siblingItems after deleting remote images.';

  @override
  String get changelog_v1132_fix_9 =>
      'Fixed category total size flickering \'shows ~1s → zeros out → reload restores\' on startup.';

  @override
  String get changelog_v1132_fix_10 =>
      'Fixed tab bar horizontal swipe accidentally triggering page switch (new tabBarInteracting flag).';

  @override
  String get changelog_v1132_fix_11 =>
      'Fixed auto-backup toggle not taking effect (new _autoSyncTriggered guard + isLoaded check).';

  @override
  String get changelog_v1132_fix_12 =>
      'Fixed backup logic errors (re-uploads missing remote files instead of discarding records).';

  @override
  String get changelog_v1132_fix_13 =>
      'Fixed \'Open Location\' requiring manual back press to see navigation (now uses popUntil(isFirst) to navigate home directly).';

  @override
  String get changelog_v1132_fix_14 =>
      'Fixed refresh button not scanning non-media files (APKs not loading), corrected category branch logic and added onlyApk parameter.';

  @override
  String get changelog_v1132_fix_15 =>
      'Fixed batch backup progress dialog stuck and not dismissing (switched to rootNavigator mode + backupDialogOpen flag).';

  @override
  String get ui_batch_backup => 'バックアップ';

  @override
  String get ui_batch_share => '共有';

  @override
  String get ui_batch_uninstall => 'アンインストール';

  @override
  String ui_batch_uninstall_confirm(Object count) {
    return '選択した $count 個のアプリをアンインストールしますか？';
  }

  @override
  String get ui_app_open_location => '場所を表示';

  @override
  String get img_dimensions => 'サイズ';

  @override
  String get edit_image => 'Edit Image';

  @override
  String get editor_adjust => 'Adjust';

  @override
  String get editor_filters => 'Filters';

  @override
  String get editor_resize => 'Resize';

  @override
  String get editor_crop => 'Crop';

  @override
  String get ui_draw => '描画';

  @override
  String get ui_edit => '編集';

  @override
  String get ui_color => '色';

  @override
  String get ui_width => '太さ';

  @override
  String get ui_text => 'テキスト';

  @override
  String get ui_rect => '長方形';

  @override
  String get ui_ellipse => '楕円';

  @override
  String get ui_line => '直線';

  @override
  String get ui_mosaic => 'モザイク';

  @override
  String get ui_pen => 'ペン';

  @override
  String get ui_arrow => '矢印';

  @override
  String get ui_brush_size => 'ブラシサイズ';

  @override
  String get editor_rotate_flip => 'Rotate & Flip';

  @override
  String get editor_flip => '反転';

  @override
  String get editor_brightness => 'Brightness';

  @override
  String get editor_contrast => 'Contrast';

  @override
  String get editor_saturation => 'Saturation';

  @override
  String get editor_exact_dimensions => 'Exact Dimensions';

  @override
  String get editor_width => 'Width';

  @override
  String get editor_height => 'Height';

  @override
  String get editor_lock_ratio => 'Lock aspect ratio';

  @override
  String get editor_passport_413_531 => 'パスポート';

  @override
  String get editor_preset_1inch => '1寸';

  @override
  String get editor_preset_2inch => '2寸';

  @override
  String get editor_preset_small_1inch => '小1寸';

  @override
  String get editor_preset_large_1inch => '大1寸';

  @override
  String get editor_preset_us_visa => '米国ビザ';

  @override
  String get editor_id_presets => '証明写真プリセット';

  @override
  String get editor_quality => '画質（ファイルサイズ）';

  @override
  String get editor_mode_pixel => 'ピクセル';

  @override
  String get editor_mode_physical => '物理サイズ';

  @override
  String get editor_physical_title => '物理サイズ → ピクセル（DPI変換）';

  @override
  String get editor_width_mm => '幅 (mm)';

  @override
  String get editor_height_mm => '高さ (mm)';

  @override
  String get editor_dpi => 'DPI';

  @override
  String get editor_preset_id_photo => '証明写真 35×25mm';

  @override
  String get editor_preset_passport => 'パスポート 35×45mm';

  @override
  String get editor_preset_us_visa_mm => '米国ビザ 51×51mm';

  @override
  String editor_pixel_auto(int w, int h) {
    return '→ $w × $h px';
  }

  @override
  String get editor_pixel_result => 'ピクセル（自動計算）';

  @override
  String get editor_width_px => '幅 (px)';

  @override
  String get editor_height_px => '高さ (px)';

  @override
  String get editor_file_size_limit_title => 'ファイルサイズ制限（JPEG）';

  @override
  String get editor_file_size_limit_label => '目標サイズ (KB)、空白=無制限';

  @override
  String get editor_strip_metadata => 'Remove all metadata (EXIF / GPS / ICC)';

  @override
  String get editor_save_as_copy => 'Save as copy';

  @override
  String get editor_overwrite_original => 'Overwrite original';

  @override
  String get editor_reset => 'リセット';

  @override
  String get editor_exit_confirm_title => '編集を終了しますか？';

  @override
  String get editor_exit_confirm_message => '保存していない変更は破棄されます';

  @override
  String get editor_exit_discard => '終了';

  @override
  String get editor_filter_original => 'Original';

  @override
  String get editor_filter_bw => 'B&W';

  @override
  String get editor_filter_sepia => 'Sepia';

  @override
  String get editor_filter_vintage => 'Vintage';

  @override
  String get editor_filter_cool => 'Cool';

  @override
  String get editor_filter_warm => 'Warm';

  @override
  String get editor_strip_only => 'Strip metadata only';

  @override
  String get editor_saved => 'Image saved';

  @override
  String editor_save_failed(Object e) {
    return 'Save failed: $e';
  }

  @override
  String get editor_processing => 'Processing...';

  @override
  String get editor_aspect_free => 'Free';

  @override
  String get editor_aspect_square => 'Square';

  @override
  String get editor_aspect_4_3 => '4:3';

  @override
  String get editor_aspect_3_4 => '3:4';

  @override
  String get editor_scale => 'Scale';

  @override
  String get menu_edit_image => 'Edit';

  @override
  String get img_rotate => '回転';

  @override
  String get img_info_format => 'フォーマット';

  @override
  String get img_info_file_time => '時間';

  @override
  String get img_info_file_info => 'ファイル情報';

  @override
  String get img_info_save_path => '保存パス';

  @override
  String get img_info_shoot_location => '撮影場所';

  @override
  String get img_info_camera_params => '撮影パラメータ';

  @override
  String get img_info_device => 'デバイス';

  @override
  String get img_info_shutter => 'シャッター';

  @override
  String get img_info_iso => 'ISO';

  @override
  String get img_info_ev => 'EV';

  @override
  String get img_info_aperture => '絞り';

  @override
  String get img_info_focal_length => '焦点距離';

  @override
  String get img_info_flash => 'フラッシュ';

  @override
  String get img_info_histogram => 'ヒストグラム';

  @override
  String get img_info_no_exif => 'EXIF 情報なし';

  @override
  String get img_info_no_location => '位置情報なし';

  @override
  String get menu_remove_metadata => 'Remove Metadata';

  @override
  String get editor_downloading => 'Downloading image...';

  @override
  String get editor_unsupported => 'This image format cannot be edited';

  @override
  String editor_output_size(Object size) {
    return 'Output: $size';
  }

  @override
  String get quick_transfer => 'クイック転送';

  @override
  String get quick_transfer_send => '送信';

  @override
  String get quick_transfer_receive => '受信';

  @override
  String get quick_transfer_send_hint =>
      '共有するフォルダを選択。同じ Wi-Fi の端末がアドレスをブラウザで開くとダウンロードできます。';

  @override
  String get quick_transfer_receive_hint =>
      '保存先フォルダを選択。同じ Wi-Fi の端末がアドレスをブラウザで開くと、この端末にアップロードできます。';

  @override
  String get quick_transfer_share_dir => '共有フォルダ';

  @override
  String get quick_transfer_save_dir => '保存先';

  @override
  String get quick_transfer_default_share => '既定：内部ストレージのルート';

  @override
  String get quick_transfer_default_save => '既定：内部ストレージのルート';

  @override
  String get quick_transfer_online => '有効';

  @override
  String get quick_transfer_address => '本機アドレス';

  @override
  String get quick_transfer_copy => 'コピー';

  @override
  String get quick_transfer_copied => 'アドレスをコピーしました';

  @override
  String get quick_transfer_send_tip =>
      '上のアドレスを相手に送り、ブラウザで開くと選択フォルダのファイルをダウンロードできます。';

  @override
  String get quick_transfer_receive_tip =>
      '上のアドレスを相手に送り、ブラウザで開くと選択フォルダにファイルをアップロードできます。';

  @override
  String get quick_transfer_connected => '接続デバイス';

  @override
  String quick_transfer_started(Object url) {
    return 'クイック転送を開始しました：$url';
  }

  @override
  String get quick_transfer_stopped => 'クイック転送を停止しました';

  @override
  String get quick_transfer_running => 'クイック転送は実行中です。まず停止してください';

  @override
  String quick_transfer_running_at(Object url) {
    return '実行中：$url';
  }

  @override
  String quick_transfer_failed(Object error) {
    return 'クイック転送の開始に失敗しました：$error';
  }

  @override
  String get wol_title => 'LAN ウェイクアップ';

  @override
  String get wol_add_device => 'デバイスを追加';

  @override
  String get wol_edit_device => 'デバイスを編集';

  @override
  String get wol_name => 'デバイス名';

  @override
  String get wol_name_hint => '例：マイPC';

  @override
  String get wol_mac => 'MACアドレス';

  @override
  String get wol_broadcast => 'ブロードキャストアドレス';

  @override
  String get wol_port => 'ポート';

  @override
  String get wol_wake => '起動';

  @override
  String get wol_sent => 'ウェイクパケットを送信しました';

  @override
  String get wol_send_failed => '送信に失敗しました。ネットワーク接続を確認してください';

  @override
  String get wol_invalid_mac => 'MACアドレスの形式が無効です';

  @override
  String get wol_empty => 'デバイスがありません。右下のボタンで追加できます';

  @override
  String wol_delete_confirm(Object name) {
    return 'デバイス「$name」を削除しますか？';
  }

  @override
  String get editor_undo => '元に戻す';

  @override
  String get editor_text_hint => 'テキストを入力';

  @override
  String get editor_font_bold => '太字';

  @override
  String get editor_font_italic => '斜体';

  @override
  String get editor_font_underline => '下線';

  @override
  String get wol_port_hint => '任意';

  @override
  String get quick_transfer_nearby_devices => '近くのデバイス';

  @override
  String get quick_transfer_pair_show => 'ペアリングコードを表示';

  @override
  String get quick_transfer_pair_scan => 'ペアリングコードを読み取る';

  @override
  String get quick_transfer_pair_hint => 'もう一方の端末でスキャンすると自動的にペアリングします';

  @override
  String get quick_transfer_pair_invalid => 'ペアリングコードが無効または期限切れです。再生成してください。';

  @override
  String get quick_transfer_scanning => '近くのデバイスをスキャン中…';

  @override
  String get quick_transfer_scan_hint => '両方のデバイスでクイック転送を開き、この画面を前面に保つ必要があります';

  @override
  String get quick_transfer_tap_to_connect => 'デバイス名をタップして接続';

  @override
  String quick_transfer_connecting(Object name) {
    return '$name に接続中…';
  }

  @override
  String quick_transfer_connected_as(Object role) {
    return '接続しました（このデバイスは $role）';
  }

  @override
  String get quick_transfer_role_owner => '送信側';

  @override
  String get quick_transfer_role_client => '受信側';

  @override
  String get quick_transfer_select_files => '送信するファイル / フォルダを選択';

  @override
  String quick_transfer_selected_summary(Object count, Object size) {
    return '$count 件、合計 $size';
  }

  @override
  String get quick_transfer_begin_send => '送信を開始';

  @override
  String quick_transfer_incoming(Object name) {
    return '$name からの送信リクエストを受信';
  }

  @override
  String quick_transfer_incoming_files(Object count, Object size) {
    return '$count ファイル、$size';
  }

  @override
  String get quick_transfer_accept => '承認';

  @override
  String get quick_transfer_reject => '拒否';

  @override
  String get quick_transfer_sending => '送信中…';

  @override
  String get quick_transfer_receiving => '受信中…';

  @override
  String get quick_transfer_complete => '転送完了';

  @override
  String get quick_transfer_waiting_peer => '相手の接続を待機中…';

  @override
  String get quick_transfer_connected_waiting_files => '接続済み。相手のファイル送信を待っています…';

  @override
  String get quick_transfer_permission_why =>
      'WiFi Direct スキャンには位置情報/周辺デバイス権限が必要です。位置情報は収集されません。';

  @override
  String get quick_transfer_permission_required =>
      'クイック転送はデバイスを発見するために位置情報 / 近くのデバイスの権限が必要です';

  @override
  String get quick_transfer_not_supported =>
      'このデバイスは WiFi Direct のクイック転送に対応していません';

  @override
  String get quick_transfer_disconnect => '切断';

  @override
  String get quick_transfer_cancel => 'キャンセル';

  @override
  String get quick_transfer_save_to => '保存先';

  @override
  String get quick_transfer_send_mode => '送信';

  @override
  String get quick_transfer_receive_mode => '受信';

  @override
  String get quick_transfer_device_name => 'このデバイス';

  @override
  String get quick_transfer_retry => '再試行';

  @override
  String get quick_transfer_permission_grant => '許可して続行';

  @override
  String get quick_transfer_open_settings => '設定を開く';

  @override
  String get quick_transfer_wifi_required =>
      'WLAN（WiFi）をオンにしてください。WiFi Directが必要です。';

  @override
  String get quick_transfer_create_group_failed =>
      '接続の確立に失敗しました。WLANをオンにし、位置情報/周辺デバイス権限を許可してください。';

  @override
  String get quick_transfer_receive_path => '保存先';

  @override
  String get quick_transfer_change_path => '変更';

  @override
  String get quick_transfer_back => '戻る';

  @override
  String get quick_transfer_send_button => '送信';

  @override
  String get quick_transfer_receive_button => '受信';

  @override
  String get quick_transfer_open_location => 'ファイルの場所を開く';

  @override
  String get quick_transfer_receive_complete => '受信完了';

  @override
  String quick_transfer_files_saved_to(Object path) {
    return 'ファイルは $path に保存されました';
  }

  @override
  String get quick_transfer_connect_btn => '接続';

  @override
  String get quick_transfer_connected_btn => '接続済み';

  @override
  String get quick_transfer_forget_device => 'デバイスを削除';

  @override
  String get quick_transfer_peer_unreachable =>
      'このデバイスに接続できません。相手がクイック転送を開いていて、近くにいることを確認してください。';

  @override
  String get quick_transfer_available_peers => '接続可能なデバイス';

  @override
  String quick_transfer_selected_count(Object count) {
    return '$count 件選択済み';
  }

  @override
  String get changelog_v1133_new_1 =>
      'クイック転送（LAN）：独立した送信/受信モード、近くのデバイスのレーダー検出、接続状態、転送前の確認、受信後にアプリ内ブラウザでワンタップで開く、権限の説明付き。10言語に完全対応。';

  @override
  String get changelog_v1133_new_2 => 'カテゴリアイコンのラベル表示の切り替え。';

  @override
  String get changelog_v1133_new_3 => 'AMOLED 全面純黒テーマ。';

  @override
  String get changelog_v1133_new_4 =>
      'バックグラウンド再生のスリープ防止（バッテリー最適化ホワイトリスト + ウェイクロック）。';

  @override
  String get changelog_v1133_new_5 =>
      '画像エディタ：物理サイズ（mm + DPI）、プリセットテンプレート（証明写真 / パスポート / 米国ビザ）、ファイルサイズ制限。';

  @override
  String get changelog_v1133_new_6 =>
      'オーディオイコライザー 5 プリセット（原音 / HDボーカル / 重低音 / ライブ / ジャズ）。';

  @override
  String get changelog_v1133_new_7 =>
      '動画プレーヤー：複数の音声/字幕トラックの内蔵選択、ジェスチャー最適化（ダブルタップで一時停止/再生、長押しで速度、左右スワイプでシーク）。';

  @override
  String get changelog_v1133_new_8 => 'ドロワー / カスタムショートカット：クイック転送の項目を追加。';

  @override
  String get changelog_v1133_opt_1 =>
      '画像ビューア：上部情報バーを再構築（サイズ/時間/形式/容量/EXIF）、回転を保存しないプレビューのみに変更、EXIF をリアルタイム表示、ファイル名タイトルを復元。';

  @override
  String get changelog_v1133_opt_2 =>
      '動画プレーヤー：下部ボタンのレイアウト/順序、縦向きのはみ出し修正、システム回転時の自動横向き全画面、スケール（画面フィット / cover）、横向き全画面のカメラ黒帯修正。';

  @override
  String get changelog_v1133_opt_3 =>
      'オーディオプレーヤー：イコライザープリセットの切り替えが有効に、低音/ボーカルの歪みを修正。';

  @override
  String get changelog_v1133_opt_4 =>
      '動画の音量：プレーヤーのスライダーがシステムメディア音量とリアルタイムで同期するようになりました。';

  @override
  String get changelog_v1133_opt_5 => 'オーディオ再生モード：アプリ再起動後も保持されるようになりました。';

  @override
  String get changelog_v1133_opt_6 =>
      '画像編集：トリミング比率の修正（正方形 / 4:3 / 3:4 / 証明写真）。';

  @override
  String get changelog_v1133_fix_1 =>
      'テキストエディタ：不明なファイルを「テキストで開く」で開いた際のハードコードされたエラーメッセージを多言語化。';

  @override
  String get changelog_v1133_fix_2 => 'デスクトップ歌詞：権限の中国語ハードコード Toast を多言語化。';

  @override
  String get changelog_v1133_fix_3 => 'ディレクトリ選択：中国語ハードコードの「選択を固定」ボタンを多言語化。';

  @override
  String get changelog_v1133_fix_4 =>
      '制限付きディレクトリ（Android/data | obb）：ローカル/リモートへのコピーエラーを再修正（2回目）。';

  @override
  String get changelog_v1133_fix_5 =>
      '長押しメニュー：v1.1.32 の表示構造を復元（高コントラスト背景 + 枠線）。';

  @override
  String get changelog_v1134_fix_1 =>
      'Fixed the app UI freezing when Web Sharing was accessed by another device — the whole-storage scan is now asynchronous and no longer blocks the UI thread.';

  @override
  String get changelog_v1134_fix_2 =>
      'Fixed FTP failing to connect or picking the wrong network interface — local IP selection now prefers wlan/eth and skips Docker/VPN/virtual adapters.';

  @override
  String get changelog_v1134_fix_3 =>
      'FTP sharing now supports a custom port — configurable and persisted in settings, with live apply and auto-restart of the listener while running.';

  @override
  String get changelog_v1134_fix_4 =>
      'Fixed FTP control-port binding & PASV: the control port is now bound to the concrete LAN IP and PASV resolution is simplified, fixing connection failures behind VPN/proxy.';

  @override
  String get changelog_v1134_fix_5 =>
      'Added an \'FTP server stopped\' notification that replaces the previous incorrect \'port changed / not active\' message when the server stops.';

  @override
  String get changelog_v1134_fix_6 =>
      'Text editor save/save-as merged into a single Save button that opens a menu to choose Save or Save As.';

  @override
  String get changelog_v1134_new_1 =>
      'Added a Toolbox entry on the Categories page.';

  @override
  String get changelog_v1134_new_2 =>
      'Consolidated the Encrypted Vault, Wake-on-LAN, and Quick Transfer into the Toolbox for centralized access.';

  @override
  String get changelog_v1134_new_3 =>
      'Quick Transfer now remembers connected devices — reconnect with one tap next time, and remove a remembered device individually from the list.';

  @override
  String get changelog_v1134_opt_1 =>
      'Quick Transfer is now symmetric — after connecting, either side can initiate sending; the send/receive mode toggle and top switch button were removed.';

  @override
  String get changelog_v1134_opt_2 =>
      'Quick Transfer UI fully refreshed — section cards, device-row cards, icon badges, filled selection boxes, and a circular progress badge for a more unified look.';

  @override
  String get changelog_v1134_opt_3 =>
      'Quick Transfer main screen tightened — reduced card padding and spacing to minimize first-screen scrolling so the radar/device list is visible immediately.';

  @override
  String get ftp_server_stopped => 'FTPサーバーを停止しました';

  @override
  String get cat_toolbox => 'ツールボックス';

  @override
  String get cat_toolbox_desc => 'ツール';

  @override
  String quick_transfer_waiting_for_x(Object name) {
    return '$name が接続をタップするのを待っています…';
  }

  @override
  String get quick_transfer_ask_peer_connect =>
      '相手のデバイスにも、クイック転送でこのデバイスの「接続」ボタンをタップしてもらってください';

  @override
  String get ui_scan_shares => '共有をスキャン';

  @override
  String get ui_scanning_shares => '共有をスキャン中…';

  @override
  String get ui_select_share_to_fill => '共有名をタップして入力';

  @override
  String get ui_no_shares_found => '共有が見つかりません';

  @override
  String get ui_anonymous_login => '匿名ログイン';

  @override
  String ui_share_scan_failed(Object error) {
    return '共有のスキャンに失敗しました: $error';
  }

  @override
  String get ui_scan_lan_devices => 'LANデバイスをスキャン';

  @override
  String get ui_scanning_lan => 'LANデバイスをスキャン中…';

  @override
  String get ui_lan_no_devices => 'LAN 上に SMB デバイスが見つかりません';

  @override
  String get ui_lan_scan_hint => 'デバイスをタップしてアドレスと共有名を入力';

  @override
  String get ui_lan_no_server_devices => 'LAN内にファイルサーバーが見つかりません';

  @override
  String ui_lan_scan_failed(Object error) {
    return 'LANデバイスのスキャンに失敗しました：$error';
  }

  @override
  String get ui_lan_tap_to_fill => 'デバイスをタップしてアドレスとポートを入力';

  @override
  String get ui_enter_host_first => 'まずホストアドレスとポートを入力';

  @override
  String get vault_enter_password => 'ロック解除するにはパスワードを入力';

  @override
  String get vault_set_password => 'パスワードを設定';

  @override
  String get vault_confirm_password => '確認のためもう一度入力';

  @override
  String get vault_pins_mismatch => 'パスワードが一致しません';

  @override
  String get vault_incorrect_password => 'パスワードが正しくありません';

  @override
  String get vault_password_set => 'パスワードを設定しました';

  @override
  String get vault_next => '次へ';

  @override
  String get vault_unlock => 'ロック解除';

  @override
  String get vault_use_keypad => 'テンキーを使用';

  @override
  String get vault_use_text_input => '英数字を使用';

  @override
  String get vault_fingerprint => '指紋でロック解除';

  @override
  String get vault_fingerprint_failed => '指紋認証に失敗しました';

  @override
  String get vault_min_length => 'パスワードは最低4文字必要です';

  @override
  String get vault_pwd_alphanumeric => 'パスワード（英数字または記号）';

  @override
  String get vault_enable_fingerprint => '指紋ロック解除を有効にする';

  @override
  String get vault_biometric_desc => '指紋を使って金庫を素早くロック解除できます';

  @override
  String get vault_export_backup => 'バックアップを書き出し';

  @override
  String get vault_export_backup_desc => '暗号化された金庫のバックアップを書き出し (.zip)';

  @override
  String get vault_import_backup => 'バックアップを読み込み';

  @override
  String get vault_backup_restore => 'バックアップ/復元';

  @override
  String get vault_import_backup_desc => 'バックアップから金庫を復元 (.zip)';

  @override
  String get vault_uninstall_warning_title => 'アンインストールの警告';

  @override
  String get vault_uninstall_warning =>
      'アプリをアンインストールするとサンドボックス暗号化が消去されます。先にバックアップを書き出してください。';

  @override
  String get vault_backup_exported => 'バックアップを書き出し先：';

  @override
  String get vault_backup_imported => '読み込んだ項目';

  @override
  String get vault_export_failed => 'バックアップの書き出しに失敗';

  @override
  String get vault_import_failed => 'バックアップの読み込みに失敗';

  @override
  String get ui_font_size => 'フォント';

  @override
  String get ui_line_width => '線の太さ';

  @override
  String archive_open_failed_with_reason(String e) {
    return '開けませんでした: $e';
  }

  @override
  String archive_extract_failed_with_reason(String e) {
    return '解凍に失敗しました: $e';
  }

  @override
  String get archive_unsupported_format =>
      'ファイルが空であるか解凍できません（ファイルが大きすぎる、破損している、対応していない圧縮形式を使用している可能性があります）';

  @override
  String get vault_export_backup_confirm => 'バックアップファイルは次の場所に保存されます：';

  @override
  String get vault_import_only_zip => '.zip バックアップファイルのみ対応しています';

  @override
  String get vault_import_password_hint =>
      'このバックアップは別のパスワードを使用しています。バックアップ作成時のパスワードで保管庫のロックを再度解除してください';

  @override
  String get vault_open_backup_location => 'バックアップの保存先フォルダを開きますか？';

  @override
  String get open_file => 'Open';

  @override
  String get open_in_location => 'Open file location';

  @override
  String get open_with_title => 'Open with';

  @override
  String get open_with_no_apps => 'このファイルを開けるアプリが見つかりません';

  @override
  String get share_permission_title => 'Permission required';

  @override
  String get share_permission_message =>
      'ZenFile does not have permission to access this file. Please share it again or grant permission and retry.';

  @override
  String get qqGroup => 'QQグループ: 792408214';

  @override
  String get emailCopied => 'メールアドレスをクリップボードにコピーしました';

  @override
  String get vt_scanning => 'VirusTotal でスキャン中（ハッシュ照合）...';

  @override
  String get vt_uploading => 'VirusTotal にアップロードして解析を待っています（約 1〜2 分）...';

  @override
  String get vt_safe_title => 'スキャン結果：安全';

  @override
  String get vt_risk_title => 'スキャン結果：リスクを検出';

  @override
  String get vt_unknown_title => 'スキャン結果：未登録';

  @override
  String vt_malicious_count(Object n) {
    return 'マルウェア検出エンジン：$n';
  }

  @override
  String vt_suspicious_count(Object n) {
    return '疑わしいエンジン：$n';
  }

  @override
  String vt_harmless_count(Object n) {
    return '無害エンジン：$n';
  }

  @override
  String vt_undetected_count(Object n) {
    return '未検出エンジン：$n';
  }

  @override
  String get vt_not_found_msg =>
      'このファイルはまだ VirusTotal に登録されていません。完全スキャンのためにアップロードするか、スキップしてインストールを続行できます。';

  @override
  String vt_scan_failed(Object error) {
    return 'スキャン失敗：$error';
  }

  @override
  String get vt_no_key_msg =>
      'VirusTotal API キーが設定されていません。スキャンをスキップして直接インストールしました。設定でキーを設定すると、インストール前スキャンが有効になります。';

  @override
  String get vt_continue_install => 'それでもインストール';

  @override
  String get vt_upload_scan => 'アップロードして完全スキャン';

  @override
  String get vt_open_report => '詳細レポートを表示';

  @override
  String get vt_apikey_title => 'VirusTotal API キー';

  @override
  String get vt_apikey_subtitle => 'APK インストール前に自動スキャン（virustotal.com で無料取得）';

  @override
  String get vt_apikey_dialog_title => 'VirusTotal API キーの設定';

  @override
  String get vt_apikey_hint => 'API キーを貼り付け（無料版：毎分 4 回まで）';

  @override
  String get vt_save => '保存';

  @override
  String get vt_key_saved => 'VirusTotal API キーを保存しました';

  @override
  String get vt_key_invalid => 'API キーが無効です。確認して再試行してください';

  @override
  String vt_key_masked(Object mask) {
    return '設定済み（$mask）';
  }

  @override
  String get vt_scan_before_install => 'VirusTotal で APK をスキャン中...';

  @override
  String get vt_skip => 'スキップ';

  @override
  String get vt_retry => '再試行';

  @override
  String get vt_cancel => 'キャンセル';

  @override
  String get vt_analyzing => 'VirusTotal の解析結果を待っています...';

  @override
  String get vt_settings_title => 'APK インストール時のセキュリティスキャン';

  @override
  String get vt_settings_subtitle => 'APK インストール前にマルウェアを自動検出（VirusTotal 搭載）';

  @override
  String get vt_what_is_title => 'これは何？';

  @override
  String get vt_what_is_desc =>
      '有効にすると、APK をインストールする前に VirusTotal でマルウェアを自動スキャンします。API Key 未設定時は従来通りの動作で、通常の使用に影響はありません。';

  @override
  String get vt_api_key_label => 'API キー';

  @override
  String get vt_current_key_configured => '設定済み';

  @override
  String get vt_not_configured => '未設定';

  @override
  String get vt_api_key_hint => 'VirusTotal API キーを貼り付け';

  @override
  String get vt_save_key => '保存して検証';

  @override
  String get vt_how_to_get_title => 'API キーの取得方法';

  @override
  String get vt_step_1 => '1. virustotal.com を開いてログイン（Google アカウントで無料登録可能）';

  @override
  String get vt_step_2 => '2. 右上のアバターをタップし、「API key」を選択';

  @override
  String get vt_step_3 => '3. コピーアイコンをタップして API キーをコピー';

  @override
  String get vt_step_4 => '4. このページに戻り、上の入力欄に貼り付け';

  @override
  String get vt_step_5 => '5. 「保存して検証」をタップ。無効なキーはエラー表示されます';

  @override
  String get vt_open_vt => '公式サイトを開く';

  @override
  String get vt_limit_note => '無料アカウントの制限：4 リクエスト/分。日常のインストール時スキャンには十分です。';

  @override
  String get vt_privacy_note =>
      'プライバシー：デフォルトではファイルのハッシュのみを照会に送信し、ファイル自体は送信しません。ファイルが送信されるのは、あなたが「完全スキャンのためにアップロード」を選択した場合のみです。';

  @override
  String get vt_silent_install => 'サイレントインストール';

  @override
  String get vt_silent_install_ready => 'RootまたはShizuku権限を検出 — 確認なしでインストールされます';

  @override
  String get vt_silent_install_requires => '有効にするにはRootまたはShizuku権限が必要です';

  @override
  String get vt_install_success => 'インストール成功';

  @override
  String get vt_keep_apk => 'インストール後にAPKを保持';

  @override
  String get vt_keep_apk_desc =>
      'インストール前に一時コピーを作成し、システムインストーラーが元のAPKを自動削除するのを防ぎます';

  @override
  String get apk_open_mode_title => 'APK の開き方';

  @override
  String get apk_open_mode_desc =>
      'APK を開く際にシステムの選択画面を使用し、InstallerX などのサードパーティ製インストーラーに処理を任せます。オフの場合は内蔵インストーラーを使用します。';

  @override
  String get vt_install => 'インストール';

  @override
  String get vt_direct_install => '直接インストール';

  @override
  String get biometric_verify_hint => '続行するには指紋認証を行ってください';

  @override
  String get biometric_reason_vault => '指紋認証で金庫のロックを解除します';

  @override
  String get biometric_reason_remote_guard => '指紋認証でリモートガードを通過します';

  @override
  String get biometric_reason_app_lock => '指紋認証でアプリを開きます';

  @override
  String get vt_install_settings_title => 'APK インストール設定';

  @override
  String get vt_install_settings_subtitle => 'サイレントインストール、インストーラー保持、セキュリティスキャン';

  @override
  String get ui_noise_filter_images_subtitle => 'アイコンと極小画像を非表示 (<30KB)';

  @override
  String get ui_noise_filter_videos_subtitle => '短いクリップと断片を非表示 (<1MB)';

  @override
  String get ui_noise_filter_screenshots_subtitle =>
      '通知/ショートカットアイコンを非表示 (<5KB)';

  @override
  String get ui_noise_filter_audios_subtitle => '効果音/アラート/録音を非表示 (<60秒)';

  @override
  String get ui_noise_filter_documents_subtitle => '破損/空のドキュメントを非表示 (0KB)';

  @override
  String get ui_noise_filter_archives_subtitle => '破損/空のアーカイブを非表示 (<100B)';

  @override
  String get ui_noise_filter_downloads_subtitle => '破損/空のダウンロードを非表示 (0KB)';

  @override
  String get ui_noise_filter_apks_subtitle => '破損/極小のAPKを非表示 (<100KB)';

  @override
  String get ui_media_filter_title => 'フィルター設定';

  @override
  String get ui_media_filter_description => 'このカテゴリのファイルフィルター条件をカスタマイズ';

  @override
  String get ui_media_filter_master_switch => 'スマートフィルターを有効化';

  @override
  String get ui_media_filter_master_hint =>
      '有効にすると、以下のルールに従って小さなファイル、短い動画/音楽などのノイズをフィルタリングします';

  @override
  String get ui_media_filter_rules => 'フィルタールール';

  @override
  String get ui_media_filter_restore_default => 'デフォルトに戻す';

  @override
  String get ui_category_settings_title => 'カテゴリ設定';

  @override
  String get ui_category_settings_description => 'このカテゴリのフィルタルールとスキャン場所を管理します';

  @override
  String get ui_excluded_folders_title => 'Blocked folders';

  @override
  String get ui_excluded_folders_empty =>
      'No blocked folders yet. After adding, this category will no longer scan files in that folder';

  @override
  String get ui_add_excluded_folder => 'Add blocked folder';

  @override
  String get ui_remove_excluded_folder => 'Remove block';

  @override
  String get vt_extracting => '解凍中…';

  @override
  String get vt_no_apk_in_bundle => 'バンドル内にインストール可能なAPKが見つかりません';

  @override
  String get vt_split_installer_launch_failed => '分割APKインストーラーを起動できません';

  @override
  String get vt_extract_failed => 'パッケージの解凍に失敗：';

  @override
  String get vt_open_report_failed => 'レポートリンクを開けません';

  @override
  String get vt_silent_fallback =>
      'サイレントインストールを試みましたが権限が不足していました。システムインストーラーを使用します';

  @override
  String get ui_nav_back => '戻る';

  @override
  String get ui_nav_forward => '進む';

  @override
  String get ui_custom_theme => 'カスタム';

  @override
  String get ui_preset_colors => 'プリセットカラー';

  @override
  String get crypt_settings_title => 'パスワード設定';

  @override
  String get vault_config_password => 'パスワード設定';

  @override
  String get ui_playback_resume_group => '再生と再開';

  @override
  String get ui_show_player_controller_desc => 'リスト上部に「続きから再生」バーを表示';

  @override
  String get ui_remember_playback_position => '再生位置を記憶';

  @override
  String get ui_remember_playback_position_desc =>
      'オフにすると再生位置は記憶されませんが、最後に再生したファイルは記録されます（最初から再生）';

  @override
  String get dual_host_test_direct => '直接接続';

  @override
  String get dual_host_test_fallback => '代替回線';

  @override
  String get transfer_mode_title => '並行ファイル転送';

  @override
  String get transfer_mode_desc =>
      '有効にすると複数のファイルを並行転送し最大速度を発揮します。無効時は1つずつ順番に転送し、完了したものから即座にサーバーへ保存するため、回線が途切れても完了済みファイルは失われません（モバイル回線 / VPN トンネルに最適）';

  @override
  String get more_transfer_short => '並行転送';

  @override
  String get more_summary_none => 'なし';

  @override
  String get multi_thread_title => 'マルチスレッド転送';

  @override
  String get multi_thread_desc =>
      '大きな1ファイルを複数のセグメントに分割し、複数の接続で並列ダウンロードします。高遅延や接続単位の速度制限があるサーバーで高速化。WebDAV/FTPは分割非対応の場合は自動的に単一接続へ戻ります。';

  @override
  String get multi_thread_short => 'マルチスレッド';

  @override
  String get remote_download_progress => 'ローカルキャッシュへダウンロード中';

  @override
  String get dual_host_title => 'デュアルルート（リモートアクセス）';

  @override
  String get dual_host_desc =>
      'プライマリアドレスはローカルネットワーク（LAN）で直接接続します。1.2 秒以内に到達できない場合、ZenFile は下記のフォールバックアドレスへ自動的に切り替えます';

  @override
  String get dual_host_fallback_host => 'フォールバックリモートアドレス（例：Tailscale IP）';

  @override
  String get dual_host_fallback_port => 'フォールバックポート';

  @override
  String get dual_host_use_proxy => 'フォールバックアドレスに SOCKS5 プロキシを使用';

  @override
  String get dual_host_route_indicator => 'ルート状態インジケーターを表示';

  @override
  String get dual_host_route_indicator_desc =>
      '接続状態インジケーターはナビゲーションバーの作成済みデュアル接続アイコンに表示されます - 緑の家（LAN）、青いトンネル（SOCKS5）、黄色の検索（未接続）。';

  @override
  String get dual_host_vpn_indicator => 'システム VPN 有効時に VPN バッジを表示';

  @override
  String get dual_host_vpn_indicator_desc => '接続アイコン左上のコンパクトな VPN バッジ';

  @override
  String get dual_host_ping_interval => 'NAS 探索間隔';

  @override
  String get dual_host_seconds => '秒';

  @override
  String get remote_shortcut_pin_title => 'ホーム画面に追加';

  @override
  String remote_shortcut_pin_sent(String name) {
    return '「$name」のショートカット作成リクエストをホーム画面に送信しました';
  }

  @override
  String get remote_intent_dialog_title => '自動化 Intent（MacroDroid）';

  @override
  String get remote_intent_dialog_body_intent =>
      '1.「Intent を送信」アクションを使用：\n• ターゲット：Activity\n• パッケージとクラス：空のまま\n• Extras — タイプ「文字列」：';

  @override
  String get remote_intent_dialog_body_url => '2. または「URL を開く」から：';

  @override
  String get remote_intent_label_action => 'Action（アクション）';

  @override
  String get remote_intent_label_conn_id => 'Extra 1：connection_id（名前または ID）';

  @override
  String get remote_intent_label_remote_path =>
      'Extra 2：remote_path（対象フォルダーのパス）';

  @override
  String get remote_intent_label_uri => 'URI リンク';

  @override
  String remote_shortcut_open_failed(String name, String error) {
    return '$name を開けませんでした：$error';
  }

  @override
  String get cl211_features => '新機能';

  @override
  String get cl211_feat_1 =>
      '独自の画像によるカスタムアプリアイコン：設定 → 外観とテーマ → アプリアイコン。画像を選ぶと、ホーム画面にショートカットまたは 1×1 ウィジェットとして追加できます。また、以前「追加しました」と表示されたのに実際には追加されていなかった問題を修正しました。ランチャーがショートカットをブロックする場合は、ウィジェットをお使いください。';

  @override
  String get cl211_feat_2 =>
      '削除の確認を無効にできるようになりました：削除ダイアログに「次回から確認しない」チェックボックスが追加され、設定 → ファイル操作とビューアに「削除前に確認」スイッチが追加されました。';

  @override
  String get cl211_ui => 'UIと操作性';

  @override
  String get cl211_ui_1 =>
      'すべての進捗ダイアログが二重リングになりました：外側のリングが全体の進捗、内側の緑のリングが現在のファイルの進捗を示します。コピー/切り取り、圧縮/展開、暗号化/復号、保護区のインポートと復元、カテゴリバックアップに対応しています。';

  @override
  String get cl211_ui_2 =>
      '動画再生のコントロールが小さくなり、プログレスバーのすぐ上に下へ移動したため、画面の中心を隠さなくなりました。';

  @override
  String get cl211_ui_3 =>
      '保護区のその場暗号化リストに「削除」アクションが追加されました — リストからのみ削除され、ディスク上の暗号化ファイルには影響しません。';

  @override
  String get cl211_fixes => '修正';

  @override
  String get cl211_fix_1 =>
      '一部の端末で動画再生時に黒屏（音声のみで映像なし）になっていた問題を修正しました。これは 1.1.42 で導入されたレンダラーの互換性問題が原因です。描画は現在すべての端末で互換性のある方式を使用し、ハードウェアデコードで異常が発生した場合は自動的にソフトウェアデコードに切り替えて再生を続けます。';

  @override
  String get cl211_fix_2 =>
      'SMB / FTP / SFTP 経由のリモート動画再生が数秒ごとに止まり、シーク後にプログレスバーが最初に戻る問題を修正しました。';

  @override
  String get cl211_fix_3 => 'FTPでディレクトリを開く、または上位へ戻る際に時々非常に時間がかかっていた問題を修正しました。';

  @override
  String get cl211_fix_4 =>
      '大きなファイルや多数のファイルを圧縮する際に進捗が 100% で長時間止まっていた問題を修正しました。ZIP 圧縮は現在ファイルごとにストリーミングされ、メモリ使用量が大幅に削減されながら進捗が進み続けます。';

  @override
  String get cl211_fix_5 =>
      '音楽プレーヤーがすべての曲を「FLAC • 24-bit」と表示していた問題を修正しました。現在は実際の形式が表示され、ロスレス形式では実際のビット深度も表示されます。';

  @override
  String get cl211_fix_6 =>
      '保護区のパスワード設定やその場暗号化後に、暗号化されていないファイルを開くと誤って保護区のパスワードを求められていた問題を修正しました。';

  @override
  String get cl211_fix_7 =>
      '保護区のメッセージの2つの誤りを修正しました：パスワードを間違えた際に「先にマスターパスワードを設定してください」と誤表示されていたこと、および暗号化/復号の結果トーストが非中国語環境でも中国語のままだったことです。';

  @override
  String get cl212_features => '新機能';

  @override
  String get cl212_feat_1 =>
      'APK の開き方を切り替え可能に：設定 → APK インストール設定に「APK の開き方」が追加され、内蔵インストーラーとシステムの選択画面を切り替えられます。システムの選択画面を選ぶと、ZenFile は APK の開き方を強制しなくなるため、InstallerX や InstallWithOptions などのサードパーティ製インストーラーが正常に処理でき、一括インストール時に毎回「開き方」を長押しして選ぶ必要がなくなります。';

  @override
  String get cl212_ui => 'UI と操作';

  @override
  String get cl212_ui_1 =>
      '「サイズと間隔」の調整範囲を拡大：カード間隔スライダーの下限を 40% から -50% に緩和しました。0% でカードの境界線が詰まり、負の値で隣接するカードの境界線が 1 本の線に重なります。また既定値を 0% に変更しました（新規インストールは最初から詰まり、既に設定した方は従来の値を保持）。';

  @override
  String get cl212_ui_2 =>
      'カスタムショートカットのダイアログ：「アイコンの形」と「1 行あたりの列数」が並べられたボタンからドロップダウンに変わり、レイアウトがよりコンパクトになりました。';

  @override
  String get cl212_fixes => '不具合修正';

  @override
  String get cl212_fix_1 =>
      '指紋ロックを既定でオフに：インストール後、設定 → セキュリティの指紋ロックは既定でオフになり、自分でオンにするまで生物認証ロックが自動で有効にならなくなりました。';

  @override
  String get cl212_fix_2 =>
      'APK セキュリティスキャンの API キーを再設定できない問題を修正：以前はキーを保存すると、スイッチをオフにしてからオンにしても設定画面が再表示されませんでした。現在はスイッチとカードのタップの両方から設定画面が開きます。';

  @override
  String get cl212_fix_3 =>
      'Shizuku を許可しても「権限がありません」と表示されてサイレントインストールできない問題を修正：Shizuku 経路はシステムの PackageInstaller セッションを使ってインストールするようになり、一部のシステムで禁止されている shell のインストールコマンドに依存しなくなりました。';

  @override
  String get cl213_fixes => '不具合の修正';

  @override
  String get cl213_feat_2 =>
      'リモートファイルの「開き方」が記憶されます：「常にこのアプリ / 外部アプリで開く」を選ぶと、同じ種類のファイルは確認なしで直接開きます。';

  @override
  String get cl213_fix_1 =>
      '修正：リモート画像ビューアーで左右にスワイプしても、以前ダウンロードした画像しか切り替わらなかった問題を修正しました。現在はリモートフォルダー内の他の画像をスワイプで閲覧し、必要に応じてダウンロードします。';

  @override
  String get cl213_fix_2 =>
      '修正：接続テストのダイアログなどが韓国語・日本語・ドイツ語などの画面で中国語を表示していた問題（未翻訳のプレースホルダー値）を修正し、各言語の訳文を追加しました。';

  @override
  String get cl213_fix_3 => '修正：繁体字中国語（台湾）で一部のテキストが簡体字で表示されていた問題を修正しました。';

  @override
  String get cl213_features => 'リモート閲覧とエラー表示';

  @override
  String get cl213_feat_1 =>
      'FTP / WebDAV / SFTP / SMB などのリモートクライアントのエラーが、生の英語例外ではなく分かりやすい多言語メッセージ（接続失敗、ログイン失敗、タイムアウト、権限不足、ファイルが見つからないなど）に置き換わり、原因を理解しやすくなりました。';

  @override
  String get remote_err_cancelled => '操作がキャンセルされました';

  @override
  String get remote_err_auth =>
      'ログイン失敗：ユーザー名またはパスワードが違います。鍵認証の場合は秘密鍵とそのパスフレーズを確認してください。';

  @override
  String get remote_err_not_connected => 'サーバーに接続されていません。先に接続してから再試行してください。';

  @override
  String get remote_err_not_found => 'ファイルまたはフォルダが存在しません（移動または削除された可能性があります）。';

  @override
  String get remote_err_timeout =>
      '接続がタイムアウトしました：サーバーの応答が遅いかネットワークが不安定です。後ほど再試行してください。';

  @override
  String get remote_err_connection =>
      'サーバーに接続できません：アドレス、ポート、ネットワーク、およびサーバーが起動しているかを確認してください。';

  @override
  String get remote_err_reconnect => 'サーバーへの接続が切れました。再接続を試みています。';

  @override
  String get remote_err_download => 'ダウンロードに失敗しました。ネットワークを確認して再試行してください。';

  @override
  String get remote_err_upload => 'アップロードに失敗しました。ネットワークを確認して再試行してください。';

  @override
  String get remote_err_delete => '削除に失敗しました。再試行してください。';

  @override
  String get remote_err_rename => '名前の変更に失敗しました。再試行してください。';

  @override
  String get remote_err_create_dir => 'フォルダの作成に失敗しました。再試行してください。';

  @override
  String get remote_err_dir_open => 'このフォルダを開けません。アクセス権があるか確認してください。';

  @override
  String remote_err_server(Object code) {
    return 'サーバーがエラーを返しました（ステータスコード $code）。サーバー管理者に連絡してください。';
  }

  @override
  String get remote_err_generic => '操作に失敗しました。再試行してください。';

  @override
  String get app_icon_add_title => 'ホーム画面に追加';

  @override
  String get app_icon_add_body =>
      'Android では外部画像でアプリのメインアイコンを直接置き換えることはできません。以下の方法でカスタム画像をホーム画面に配置できます：';

  @override
  String get app_icon_add_shortcut => 'ショートカット';

  @override
  String get app_icon_add_shortcut_desc => 'カスタム画像を使った起動アイコンをホーム画面に追加します';

  @override
  String get app_icon_add_widget => 'ホーム画面ウィジェット';

  @override
  String get app_icon_add_widget_desc => '1×1 ウィジェット、すべてのランチャーに対応';

  @override
  String get app_icon_add_change_image => '画像を変更';

  @override
  String get app_icon_add_change_image_desc => 'アイコンに使う画像を選び直す';

  @override
  String get app_icon_add_cancelled => '追加されませんでした：キャンセルされました';

  @override
  String get app_icon_add_unsupported =>
      '現在のランチャーは自動追加に対応していません。ホーム画面を長押しして手動で追加してください';

  @override
  String get vault_encrypt_done => '暗号化が成功しました';

  @override
  String get vault_decrypt_done => '復号に成功しました';

  @override
  String vault_encrypt_partial(Object failed, Object success) {
    return '暗号化が完了しました：成功 $success 件、失敗 $failed 件';
  }

  @override
  String vault_decrypt_partial(Object failed, Object success) {
    return '復号が完了しました：成功 $success 件、失敗 $failed 件';
  }

  @override
  String get vault_no_encrypted_selected => '選択された暗号化項目はありません';

  @override
  String vault_decrypt_confirm_multi_desc(Object count) {
    return '選択した $count 個のファイルを復号しますか？復号後は通常のファイルに戻ります。';
  }

  @override
  String get vault_removed_from_list => 'リストから削除しました';

  @override
  String get cl210_feat_6 =>
      '騒音計を追加：ツールボックスまたはサイドメニューから開けます。周囲の騒音をリアルタイムで測定し、騒音曲線、環境判定、聴覚への影響の目安を表示します。';

  @override
  String get cl210_features => '新機能';

  @override
  String get cl210_feat_1 =>
      '動画のバックグラウンド再生：メニューに「バックグラウンド再生」を追加しました。再生画面を閉じても通知から再生・一時停止・進行状況を操作できます。';

  @override
  String get cl210_feat_2 =>
      '動画のタイマー停止：15 / 30 / 45 / 60 分後に再生を停止できます。設定済みの場合はいつでもキャンセルできます。';

  @override
  String get cl210_feat_3 =>
      'フォルダーの「別のアプリで開く」：これまでファイルのみの項目でしたが、グリッド・リスト・デュアルペインのすべてに対応しました。';

  @override
  String get cl210_feat_4 =>
      'プロパティの入口を補完：ブラウズ画面・最近使用・カテゴリー画面の三点メニューからファイルやフォルダーのプロパティを表示できます。';

  @override
  String get cl210_feat_5 =>
      'ホーム設定の解除：ホームに設定済みのフォルダーでは、メニューに「ホーム設定を解除」が表示されます。';

  @override
  String get cl210_ui => '画面と操作';

  @override
  String get cl210_ui_1 =>
      '三点メニューをアイコンのグリッド表示に変更しました。アイコンが上、ラベルが下になり、長いラベルは 2 行表示、項目数に応じて 3 列または 4 列に並びます。';

  @override
  String get cl210_ui_2 =>
      'ブラウズ画面とカテゴリー画面のメニュー順序を統一しました。「ホームに設定」は「場所を表示」と同じ位置になります。';

  @override
  String get cl210_ui_3 =>
      'アイコングリッドの整列を改善しました。翻訳で長いラベルが折り返しても、同じ行のアイコンは同じ高さに揃います。';

  @override
  String get cl210_ui_4 =>
      'ファイルとフォルダーの三点ボタンを縦向きに変更しました。グリッド・リスト・コンパクトのすべての表示に対応します。';

  @override
  String get cl210_ui_5 =>
      '動画再生の改善：スワイプでのシークが再生を中断しなくなりました。ロックボタンは左側中央に移動し、常に表示されます。';

  @override
  String get cl210_fixes => '修正';

  @override
  String get cl210_fix_1 =>
      '制限された Android/data、Android/obb フォルダー内でファイル・フォルダー・圧縮ファイルを作成できない問題を修正しました。書き込みパスの方針を見直し、権限はアプリフォルダーごとに付与する方式に変更しました。';

  @override
  String get cl210_fix_2 =>
      '作成の失敗が無言で終わらなくなりました。失敗時は理由を表示し、Android/data 直下で作成しようとした場合はアプリフォルダーを開くよう案内します。';

  @override
  String get cl210_fix_3 =>
      'カテゴリー画面の複数選択メニューで「最前面に固定」が効かない問題を修正しました（固定は保存されていましたが並べ替えが行われていませんでした）。併せてメニュー表記を「固定を解除」に修正しました。';

  @override
  String get cl210_fix_4 => '「ホーム設定を解除」が効かない問題を修正しました。ホーム設定が実際には消去されていませんでした。';

  @override
  String get cl210_fix_5 => '一部の画面で「プロパティ」が反応しない問題を修正しました。';

  @override
  String get cl200_notice => 'バージョンとパッケージ名の変更（必ずお読みください）';

  @override
  String get cl200_notice_1 =>
      'バージョンが 2.0.0 になり、パッケージ名（アプリケーション ID）が com.sequl.zenfile から com.sequl.zenfile2 に変わります。2.0 は独立したアプリとしてインストールされ、1.x を上書きしません。';

  @override
  String get cl200_notice_2 =>
      '変更の理由：金庫の暗号化アーキテクチャを大幅に刷新したため、旧版の金庫データとは互換性がありません。パッケージ名を変えることで両バージョンを共存させ、上書きインストールによる旧データの消失を防ぎます。';

  @override
  String get cl200_notice_3 =>
      '必ずご自身でバックアップしてください：旧版で「金庫 → バックアップ/復元 → 書き出し」を実行し、新版で「金庫 → バックアップ/復元 → 読み込み」を実行してください。';

  @override
  String get cl200_notice_4 =>
      '新版でデータがそろっていることを確認してから旧版をアンインストールしてください。サンドボックス暗号化のファイルはアプリ専用ディレクトリにあり、アンインストールすると消去されます。先にアンインストールしないでください。';

  @override
  String get cl200_notice_5 =>
      'パッケージ名が変わったため、Shizuku などパッケージ単位で付与される権限は新版で再許可が必要です。';

  @override
  String get cl200_vault => '金庫';

  @override
  String get cl200_vault_1 =>
      '複数のパスワード設定：フォルダごとに異なるパスワード設定を割り当てできます。暗号化と復号はすべて端末内で行われ、マスターパスワードとソルトは端末外に出ません。';

  @override
  String get cl200_vault_2 =>
      'リモート暗号化フォルダ：クラウド上の rclone crypt フォルダを直接関連付け、端末で復号して平文の名前で一覧表示します。音声と動画はストリーミング再生に対応し、全体をダウンロードする必要はありません。';

  @override
  String get cl200_vault_3 =>
      'その場で暗号化：ファイルを元の場所で暗号化するため、位置とフォルダ構成は変わりません。ブラウザでは🔐マークが付き、他のアプリには暗号文の名前しか見えません。';

  @override
  String get cl200_vault_4 =>
      'ヘルプ：金庫ホーム右上の「有効」バッジを「ヘルプ」ボタンに変更しました。主な特長、基本操作、互換性を説明しています。';

  @override
  String get cl200_settings => '設定の変更';

  @override
  String get cl200_settings_1 => '金庫ホームにあった「セキュリティ設定」は「設定」ページに移動しました。';

  @override
  String get cl200_fixes => '修正と改善';

  @override
  String get cl200_fix_1 =>
      'ブラウザのリモート暗号化フォルダで、すべてのファイルアイコンが不明な形式として表示される問題を修正しました。';

  @override
  String get cl200_fix_2 =>
      'リモート暗号化の音声・動画をストリーミング再生できない、画像が表示されない問題を修正しました（クラウドがファイルサイズを返さないと復号サイズが 0 になるのが原因でした）。';

  @override
  String get cl200_fix_3 => 'リモート暗号化フォルダでサムネイルが読み込まれない問題を修正しました。';

  @override
  String get cl200_fix_4 =>
      'チャンクごとの不要なネットワーク要求をなくし、ストリーミング性能を改善しました。リモート暗号化メディアの再生とシークが大幅に快適になります。';

  @override
  String get vault_help => 'ヘルプ';

  @override
  String get vault_help_title => '金庫ヘルプ';

  @override
  String get vault_help_intro =>
      '金庫は rclone と同じ crypt 形式を採用しています。暗号化と復号はすべて端末内で行われ、鍵が外に出ることはありません。';

  @override
  String get vault_help_highlights => '主な特長';

  @override
  String get vault_help_hl1_title => 'ゼロ知識暗号';

  @override
  String get vault_help_hl1_desc =>
      'マスターパスワードとソルトは端末内のみに保存され、クラウド事業者を含む第三者は復号できません。';

  @override
  String get vault_help_hl2_title => 'rclone / OpenList 互換';

  @override
  String get vault_help_hl2_desc =>
      '同じ crypt 形式のため、PC の rclone でも同じファイルを復号できます。';

  @override
  String get vault_help_hl3_title => '複数パスワードとリモート直読';

  @override
  String get vault_help_hl3_desc =>
      'フォルダごとに異なるパスワード設定を割り当て可能。リモートの暗号化フォルダも丸ごとダウンロードせずに閲覧・再生できます。';

  @override
  String get vault_help_basics => '基本操作';

  @override
  String get vault_help_b1_title => '① まずマスターパスワードを設定';

  @override
  String get vault_help_b1_desc =>
      '「パスワード設定」でマスターパスワードとソルトを設定し、必ず控えてください。金庫のロック解除パスワードとは別物です。';

  @override
  String get vault_help_b2_title => '② ファイルを暗号化';

  @override
  String get vault_help_b2_desc =>
      'ブラウザでファイルを選んで暗号化をタップし、「その場で暗号化」か「サンドボックス暗号化」を選びます。';

  @override
  String get vault_help_b3_title => '③ 表示とオープン';

  @override
  String get vault_help_b3_desc => '暗号化した項目は金庫に一覧表示され、タップすると一時的に復号してプレビューします。';

  @override
  String get vault_help_b4_title => '④ 復号して元に戻す';

  @override
  String get vault_help_b4_desc => '項目を選んで復号すると、通常のファイルとして元の場所へ戻ります。';

  @override
  String get vault_help_b5_title => '⑤ バックアップと復元';

  @override
  String get vault_help_b5_desc =>
      '「バックアップ/復元」から暗号化設定を含むバックアップを書き出してください。アンインストール前に必ず実行してください。';

  @override
  String get vault_help_compat => '互換性';

  @override
  String get vault_help_c1_title => '暗号化形式';

  @override
  String get vault_help_c1_desc =>
      '本文は XSalsa20-Poly1305、ファイル名は EME 暗号化後に base32/base64 で符号化され、.bin を付けることもできます。';

  @override
  String get vault_help_c2_title => 'クラウドと同期';

  @override
  String get vault_help_c2_desc =>
      '暗号文はどのクラウドや同期ツールでもそのまま同期できます。サーバーには暗号文しか見えず、実ファイル名は漏れません。';

  @override
  String get vault_help_c3_title => '既知の制限';

  @override
  String get vault_help_c3_desc =>
      '暗号化するとファイル名が大幅に長くなります。長すぎる名前は失敗する場合があります。名前の変更は本アプリ内で行い、暗号文の名前を直接書き換えると復号できなくなります。';

  @override
  String get vault_help_inplace => 'その場で暗号化';

  @override
  String get vault_help_inplace_intro =>
      'その場で暗号化はファイルを元の場所で暗号化します。中身とファイル名が暗号文に置き換わり、ファイルは元のフォルダに残ったまま金庫の専用ディレクトリには移動しません。';

  @override
  String get vault_help_ip1_title => '元フォルダとの関係';

  @override
  String get vault_help_ip1_desc =>
      '場所とフォルダ構成は変わらず、ブラウザでは暗号化済みファイルに🔐マークが付きます。';

  @override
  String get vault_help_ip2_title => '他のアプリからはどう見えるか';

  @override
  String get vault_help_ip2_desc =>
      '他のファイル管理アプリやプレイヤーには意味のない暗号名が見えるだけで開けません。これが保護の仕組みです。';

  @override
  String get vault_help_ip3_title => '向いている場面';

  @override
  String get vault_help_ip3_desc =>
      'フォルダ構成を保ちながら、サードパーティのクラウドアプリに同期させ続けたい場合に最適です。';

  @override
  String get vault_help_ip4_title => 'リスクと注意点';

  @override
  String get vault_help_ip4_desc =>
      '暗号化は元ファイルを直接置き換えるため、中断すると中途半端なファイルが残ることがあります。重要なファイルは事前バックアップを、復号時は書き込み権限を確認してください。';

  @override
  String get vault_help_notice => 'ご注意';

  @override
  String get vault_help_n1 =>
      '暗号化に使用したパスワードとソルトは変更できません。変更したい場合は新しい設定を作成してください。';

  @override
  String get vault_help_n2 =>
      'サンドボックス暗号化のファイルはアプリ専用ディレクトリにあり、アンインストールすると消去されます。';

  @override
  String get vault_help_n3 =>
      'マスターパスワードを忘れると暗号化ファイルは復元できません。必ずバックアップを書き出して保管してください。';

  @override
  String get vault_remote_encrypt => 'リモート暗号化';

  @override
  String get vault_import_source_title => '暗号化元を選択';

  @override
  String get vault_import_source_remote => 'リモート';

  @override
  String get vault_import_source_remote_desc =>
      'リモート暗号化フォルダを紐付ける、またはローカルファイルを暗号化してアップロード';

  @override
  String get vault_link_remote_crypt_desc =>
      'サーバー上の既存 rclone crypt フォルダを紐付け（端末側で復号）';

  @override
  String get vault_encrypt_upload => '暗号化してリモートへアップロード';

  @override
  String get vault_encrypt_upload_desc => 'ローカルファイルを選択し、暗号化してリモートサーバーへアップロード';

  @override
  String get vault_encrypt_uploading => '暗号化してアップロード中…';

  @override
  String get vault_encrypt_upload_done => '暗号化アップロードが完了しました';

  @override
  String get vault_encrypt_upload_failed => '暗号化アップロードに失敗しました';

  @override
  String get crypt_remote_upload => '暗号化してアップロード';

  @override
  String get crypt_remote_download => '復号してダウンロード';

  @override
  String get crypt_remote_downloading => '復号してダウンロード中…';

  @override
  String get crypt_remote_download_done => '復号ダウンロードが完了しました';

  @override
  String get crypt_remote_download_failed => '復号ダウンロードに失敗しました';

  @override
  String get vault_remote_crypt_open_failed => 'リモート暗号化ファイルを開けませんでした';

  @override
  String get vault_remote_crypt_unsupported =>
      'この形式はリモート暗号化のストリーミング再生に対応していません';

  @override
  String get vault_link_remote_crypt => 'リモート暗号化フォルダを紐付け';

  @override
  String get vault_link_remote_crypt_success => 'リモート暗号化フォルダを紐付けました';

  @override
  String get vault_unlink_remote_crypt => '紐付けを解除';

  @override
  String get vault_exporting => 'エクスポート中...';

  @override
  String get vault_importing => 'インポート中...';

  @override
  String get vault_importing_backup => 'バックアップをインポート中...';

  @override
  String get vault_restoring => '復元中...';

  @override
  String get vault_decrypting => '復号中...';

  @override
  String get vault_decrypt_open_progress => '復号して開いています...';

  @override
  String get crash_report_saved =>
      '前回の異常終了を検出しました。診断レポートを ZenFile/crash に保存しました';

  @override
  String get vault_import_backup_confirm =>
      'インポートすると、バックアップの内容でサンドボックスと暗号化設定が上書きされます（ロック解除パスワードは影響しません）。続けますか？';

  @override
  String vault_load_error(Object error) {
    return '保管庫の読み込みエラー：$error';
  }

  @override
  String get vault_restore_folder_hint => 'フォルダは長押しで「復元」を選ぶと元の場所で表示できます';

  @override
  String vault_decrypt_open_failed(Object error) {
    return '復号して開くのに失敗しました：$error';
  }

  @override
  String get vault_badge_inplace => 'その場';

  @override
  String get vault_badge_sandbox => 'サンドボックス';

  @override
  String get vault_item_folder => 'フォルダ';

  @override
  String get crypt_need_master_title => '暗号化マスターパスワードが未設定です';

  @override
  String get crypt_need_master_body =>
      'その場暗号化とサンドボックス暗号化の両方で「暗号化設定」のマスターパスワードを使用します。先に設定してください。';

  @override
  String get crypt_master_banner =>
      'ここで設定するマスターパスワードとソルトは、その場暗号化とサンドボックス暗号化に使用されます。必ず覚えてください。保管庫のロック解除パスワードとは独立しています。';

  @override
  String get crypt_profile_name => '暗号化名';

  @override
  String get crypt_profile_name_hint => '例：仕事 / プライベート';

  @override
  String get crypt_profile_name_required => '暗号化名を入力してください';

  @override
  String get crypt_profile_name_duplicate => 'この名前は既に存在します';

  @override
  String get crypt_profile_title_new => '暗号化設定を新規作成';

  @override
  String get crypt_profile_title_edit => '暗号化設定を編集';

  @override
  String get crypt_profile_section => 'パスワード設定';

  @override
  String get crypt_profile_add => '新規設定';

  @override
  String get crypt_profile_default => 'デフォルト';

  @override
  String get crypt_profile_set_default => 'デフォルトに設定';

  @override
  String get crypt_profile_set_default_desc => '設定が未指定のファイルはこれを使用します';

  @override
  String get crypt_profile_default_done => 'デフォルト設定を更新しました';

  @override
  String get crypt_profile_delete_message =>
      'この設定を削除すると、それで暗号化したファイルは復号できなくなります。';

  @override
  String get crypt_profile_empty => '暗号化設定がありません';

  @override
  String get crypt_profile_action_config => '設定';

  @override
  String get crypt_profile_select_title => '暗号化設定を選択';

  @override
  String get crypt_profile_bound_done => '暗号化設定を紐付けました';

  @override
  String get crypt_profile_credential_locked => '変更不可';

  @override
  String get crypt_profile_credential_locked_desc =>
      'パスワードとソルトが鍵を決定します。変更すると既存の暗号化ファイルは復号できなくなります。変更する場合は新しい設定を作成してください。';

  @override
  String get crypt_profile_suffix_none => '拡張子なし';

  @override
  String get crypt_profile_sandbox_title => 'サンドボックスの設定を切り替え';

  @override
  String get crypt_profile_sandbox_message =>
      'サンドボックスは全体で1つの設定を使用します。切り替えると他のファイルが暗号名で表示される場合があります。続けますか？';

  @override
  String get crypt_mount_section => '暗号化された場所';

  @override
  String get crypt_settings_subtitle => '暗号化フォルダとマウントポイントを管理';

  @override
  String get crypt_add_mount => '暗号化フォルダを追加';

  @override
  String get crypt_edit_mount => '暗号化フォルダを編集';

  @override
  String get crypt_no_mounts_title => '暗号化フォルダがありません';

  @override
  String get crypt_no_mounts_subtitle => '下のボタンをタップして最初の暗号化フォルダを追加しましょう';

  @override
  String get crypt_field_name => '名前';

  @override
  String get crypt_field_name_hint => '空の場合はフォルダ名を使用';

  @override
  String get crypt_field_path => 'フォルダパス';

  @override
  String get crypt_field_path_hint => '暗号化するフォルダを選択';

  @override
  String get crypt_field_password => 'パスワード';

  @override
  String get crypt_field_confirm_password => 'パスワード（確認）';

  @override
  String get crypt_error_path_required => 'フォルダパスを選択してください';

  @override
  String get crypt_error_password_required => 'パスワードを入力してください';

  @override
  String get crypt_error_password_short => 'パスワードは4文字以上である必要があります';

  @override
  String get crypt_error_password_mismatch => 'パスワードが一致しません';

  @override
  String get crypt_section_mode => '暗号化モード';

  @override
  String get crypt_mode_inplace => 'その場暗号化';

  @override
  String get crypt_mode_inplace_desc => 'ファイルはそのまま残り、名前と内容が暗号化されます';

  @override
  String get crypt_mode_sandbox => 'サンドボックス暗号化';

  @override
  String get crypt_mode_sandbox_desc => 'ファイルをサンドボックスへ移動。より安全ですがやや遅くなります';

  @override
  String get crypt_section_advanced => '詳細オプション';

  @override
  String get crypt_advanced_toggle => '高度な暗号化オプションを表示';

  @override
  String get crypt_field_filename_enc => 'ファイル名暗号化';

  @override
  String get crypt_field_dirname_enc => 'ディレクトリ名を暗号化';

  @override
  String get crypt_field_filename_encoding => 'ファイル名エンコーディング';

  @override
  String get crypt_field_suffix => '暗号化拡張子';

  @override
  String get crypt_field_salt => 'ソルト（任意）';

  @override
  String get crypt_field_salt_hint => '空の場合は自動生成';

  @override
  String get crypt_action_browse => '表示';

  @override
  String get crypt_delete_title => '暗号化フォルダを削除';

  @override
  String crypt_delete_message(Object name) {
    return '「$name」の暗号化設定を削除しますか？ファイルは削除されません。';
  }

  @override
  String get crypt_filename_enc => 'ファイル名暗号化';

  @override
  String get crypt_share_title => '暗号化フォルダを共有';

  @override
  String get crypt_share_hint =>
      'QRコードをスキャンして暗号化設定を取り込みます。ファイルの復号にはパスワードが必要です。';

  @override
  String get crypt_action_share => '共有';

  @override
  String get crypt_share_password_note =>
      'QRコードにパスワードは含まれません。安全な手段で別途共有してください。';

  @override
  String get crypt_action_encrypt => '今すぐ暗号化';

  @override
  String get crypt_action_decrypt => '復号';

  @override
  String get crypt_encrypt_title => '暗号化の確認';

  @override
  String get crypt_encrypt_message =>
      'すべてのファイルとサブフォルダを暗号化します。暗号化後、他のファイルマネージャーでは内容と名前を表示できません。続けますか？';

  @override
  String get crypt_encrypting => '暗号化中...';

  @override
  String get crypt_encrypt_success => '暗号化が完了しました';

  @override
  String crypt_encrypt_failed(Object error) {
    return '暗号化に失敗しました: $error';
  }

  @override
  String get crypt_decrypt_title => '復号の確認';

  @override
  String get crypt_decrypt_message =>
      'すべてのファイルとサブフォルダを復号します。復号後、ファイルは通常の状態に戻ります。続けますか？';

  @override
  String get crypt_decrypting => '復号中...';

  @override
  String get crypt_decrypt_success => '復号が完了しました';

  @override
  String crypt_decrypt_failed(Object error) {
    return '復号に失敗しました: $error';
  }

  @override
  String get crypt_filename_enc_off => 'オフ';

  @override
  String get crypt_filename_enc_standard => '標準';

  @override
  String get crypt_filename_enc_obfuscate => '難読化';

  @override
  String get crypt_filename_enc_base64 => 'Base64';

  @override
  String get crypt_filename_enc_base32 => 'Base32';

  @override
  String get crypt_filename_enc_base32768 => 'Base32768';

  @override
  String get crypt_dirname_enc_yes => 'はい';

  @override
  String get crypt_dirname_enc_no => 'いいえ';

  @override
  String get crypt_params_locked_hint =>
      '暗号化パラメータは作成後に変更できません。変更すると既存の暗号化ファイルを元の名前で認識できなくなります（ディスク上の暗号名は作成時の設定で生成されています）。別の設定が必要な場合は、新しいプロファイルを作成してください。';

  @override
  String get vault_encrypt_new_files => '新しいファイルを暗号化';

  @override
  String get vault_encrypt_new_files_none => '暗号化が必要な新しいファイルはありません';

  @override
  String get vault_encrypt_new_files_done => '新しいファイルを暗号化してこのフォルダーに統合しました';

  @override
  String get vault_encrypt_files => '+ ファイルを暗号化';

  @override
  String get vault_select_encryption_method => '暗号化方式を選択';

  @override
  String get vault_inplace_encrypt => 'その場暗号化';

  @override
  String get vault_inplace_encrypt_desc =>
      'ファイルは元のディレクトリに残り、暗号化後にファイル名が暗号化されます。ブラウザには 🔐 バッジが表示されます';

  @override
  String get vault_sandbox_encrypt => 'サンドボックス暗号化';

  @override
  String get vault_sandbox_encrypt_desc =>
      'ファイルは保管庫専用ディレクトリに移動され、ファイル名は隠され、保管庫ページでのみ表示されます';

  @override
  String get vault_need_set_password => '先にマスターパスワードを設定する必要があります';

  @override
  String get vault_need_set_password_desc =>
      '先に暗号化設定でマスターパスワードとソルトを設定してください。設定後、その場暗号化が利用できます。';

  @override
  String get vault_go_set_password => 'パスワードを設定';

  @override
  String get vault_encrypting => '暗号化中...';

  @override
  String get vault_encrypting_desc => '選択したファイル/フォルダを暗号化しています。お待ちください...';

  @override
  String vault_inplace_encrypt_done(Object count) {
    return 'その場暗号化が完了しました。$count 個のファイル/フォルダを暗号化しました';
  }

  @override
  String vault_encrypt_failed(Object error) {
    return '暗号化に失敗しました: $error';
  }

  @override
  String get vault_inplace_section => 'その場暗号化';

  @override
  String get vault_open_location => '場所を開く';

  @override
  String get vault_decrypt_action => '復号';

  @override
  String get vault_decrypt_confirm_title => 'ファイルを復号';

  @override
  String vault_decrypt_confirm_desc(Object name) {
    return '「$name」を復号しますか？復号後、ファイルは通常の状態に戻ります。';
  }

  @override
  String get vault_decrypt_success => '復号に成功しました';

  @override
  String vault_decrypt_failed(Object error) {
    return '復号に失敗しました: $error';
  }

  @override
  String get crypt_set_master_password => '暗号化マスターパスワードを設定';

  @override
  String get vault_section_unencrypted => '未暗号化ファイル';

  @override
  String get vault_section_inplace_files => 'インプレース暗号化ファイル';

  @override
  String get vault_section_sandbox_files => 'サンドボックス暗号化ファイル';

  @override
  String get vault_import_files => 'ファイル/フォルダをインポート';

  @override
  String get vault_action_encrypt => '暗号化';

  @override
  String vault_import_done(Object enc, Object plain) {
    return 'インポート完了：未暗号化 $plain 件、暗号化済み $enc 件';
  }

  @override
  String vault_import_partial(Object enc, Object failed, Object plain) {
    return 'インポート完了：未暗号化 $plain 件、暗号化 $enc 件、失敗 $failed 件';
  }

  @override
  String vault_import_failed_detail(Object error) {
    return 'インポートに失敗しました：$error';
  }

  @override
  String get vault_no_files => 'ファイルがありません';

  @override
  String get vault_decrypt_password_mismatch =>
      '設定されたパスワードまたはソルトではこのファイルを復号できません。正しいマスターパスワードとソルトを入力してください。';

  @override
  String get vault_remove_from_list => '削除';

  @override
  String get security_vault_switch_desc => 'プライベート金庫機能を有効にします';

  @override
  String get security_verify_password_desc => '安全設定を開くにはパスワードを入力してください';

  @override
  String get vault_verify_password_title => 'パスワードの確認';

  @override
  String get vault_verify_password_hint => '安全設定のパスワードを入力してください';

  @override
  String get vault_go_security_settings => '安全設定へ';

  @override
  String get security_settings_subtitle => '金庫、リモートガード、アプリ起動保護、指紋ロック解除';

  @override
  String get vault_disabled_hint => '金庫は無効になっています。「設定 → 安全設定」で有効にしてください';

  @override
  String get security_set_password_desc =>
      'セキュリティ設定へのアクセスと金庫のロック解除に使用するパスワードを設定してください';

  @override
  String get security_confirm_password => '確認のため、もう一度パスワードを入力してください';

  @override
  String get biometric_reason_security_settings =>
      'セキュリティ設定にアクセスするには指紋を認証してください';

  @override
  String get toolbox_scan => 'スキャン';

  @override
  String get scan_result_title => 'スキャン結果';

  @override
  String get scan_copy => 'コピー';

  @override
  String get scan_copied => 'クリップボードにコピーしました';

  @override
  String get scan_open_link => 'リンクを開く';

  @override
  String get scan_continue => '続ける';

  @override
  String get scan_torch => 'ライト';

  @override
  String get scan_switch_camera => 'カメラを切り替え';

  @override
  String get scan_camera_error => 'カメラにアクセスできません。カメラ権限を確認してください。';

  @override
  String get scan_hint => 'QRコード/バーコードをフレーム内に配置すると自動的にスキャンされます';

  @override
  String get scan_from_gallery => 'アルバムから選択';

  @override
  String get scan_no_barcode => '画像からQRコードまたはバーコードが検出されませんでした';

  @override
  String get ui_backup_confirm_title => 'バックアップの確認';

  @override
  String ui_backup_confirm_message(String path) {
    return '以下のパスにバックアップします：\n$path\n\n続行しますか？';
  }

  @override
  String get ui_cancel_set_as_home => 'ホーム解除';

  @override
  String get ui_unpin => 'ピン留め解除';

  @override
  String get decibel_meter_title => '騒音計';

  @override
  String get decibel_meter_current => '現在の音量';

  @override
  String get decibel_meter_verdict => '環境判定';

  @override
  String get decibel_meter_curve => '騒音曲線';

  @override
  String get decibel_meter_start => '測定開始';

  @override
  String get decibel_meter_stop => '測定停止';

  @override
  String get decibel_meter_level_quiet => '静か';

  @override
  String get decibel_meter_level_normal => '普通';

  @override
  String get decibel_meter_level_noisy => '騒がしい';

  @override
  String get decibel_meter_level_very_noisy => '非常に騒がしい';

  @override
  String get decibel_meter_level_dangerous => '危険';

  @override
  String get decibel_meter_health_impact => '人体への影響';

  @override
  String get decibel_meter_health_safe => '通常の環境で、健康に害はありません。';

  @override
  String get decibel_meter_health_moderate => '騒がしく、長時間の曝露は聴力に影響する可能性があります。';

  @override
  String get decibel_meter_health_harmful => '非常に騒がしく、長時間の曝露は聴力を損なう可能性があります。';

  @override
  String get decibel_meter_health_dangerous => '危険レベルです。すぐに離れて聴力を保護してください！';

  @override
  String get decibel_meter_examples => '一般的な例';

  @override
  String get decibel_meter_examples_safe => '普通の会話（約50-60 dB）、静かなオフィス、冷蔵庫の音。';

  @override
  String get decibel_meter_examples_moderate => '掃除機（約70 dB）、にぎやかな街路、騒がしい飲食店。';

  @override
  String get decibel_meter_examples_harmful => 'バイク（約90 dB）、工場、芝刈り機、交通量の多い交差点。';

  @override
  String get decibel_meter_examples_dangerous =>
      'チェーンソー（約110 dB）、ロックコンサート最前列、爆竹、ジェット機の離陸。';

  @override
  String get decibel_meter_perm_denied => '環境音を測定するにはマイク権限が必要です。設定で有効にしてください。';

  @override
  String get decibel_meter_perm_title => 'マイク権限が必要です';

  @override
  String get decibel_meter_perm_settings =>
      'マイク権限が永続的に拒否されています。システム設定で ZenFile のマイク権限を有効にしてから再試行してください。';

  @override
  String get decibel_meter_perm_open_settings => '設定を開く';

  @override
  String get msg_background_play => 'バックグラウンド再生';

  @override
  String get msg_sleep_timer => 'スリープタイマー';

  @override
  String get msg_background_play_active => 'バックグラウンド再生中です。通知から操作できます';

  @override
  String get ui_delete_confirm_enabled => '削除確認';

  @override
  String get ui_delete_confirm_subtitle =>
      'ファイル削除前に確認ダイアログを表示します。オフにすると直接削除します。';

  @override
  String ui_delete_more_items(int count) {
    return '他に $count 件';
  }

  @override
  String get ui_open_with_text_editor => 'テキストエディタで開く';

  @override
  String get ui_delete_confirm_dont_ask => '今後確認しない';

  @override
  String get ui_delete_confirm_dont_ask_title => '削除確認を無効にしますか？';

  @override
  String get ui_delete_confirm_dont_ask_hint =>
      '今後は確認なしでファイルが削除されます。再度有効にする場合は「一般設定 → メディアとデフォルト操作 → 削除確認」から設定できます。';

  @override
  String get ui_move_to_recycle_bin => 'ごみ箱へ移動';

  @override
  String get video_auto_fallback_soft =>
      'ハードウェアデコードの異常を検出し、ソフトウェアデコードに自動切り替えしました。';

  @override
  String get video_vo_compat => '動画レンダリングの異常を検出し、互換レンダリングモードに切り替えました。';

  @override
  String get audio_opensles_title => '音声出力（AO）モード';

  @override
  String get audio_opensles_desc =>
      '音響エフェクトアプリ（RootlessJamesDSP など）に対応するのは AudioTrack のみです。OpenSL ES はセッションIDをシステムが割り当てるため対応できません。切り替えは即時反映されます。';

  @override
  String get ui_transfers => '接続';

  @override
  String get ui_profile => 'プロフィール';

  @override
  String get msg_coming_soon => '近日公開';

  @override
  String get toolbox_text_editor => 'テキストエディタ';

  @override
  String get ui_video_progress_always_show => 'プログレスバー常時表示';

  @override
  String get video_playback_info => '再生情報';

  @override
  String get video_screenshot => 'スクリーンショット';

  @override
  String get video_screenshot_saved => 'スクリーンショットをギャラリーに保存しました';

  @override
  String get video_screenshot_failed => 'スクリーンショットに失敗しました';

  @override
  String get ui_image_fit_width => '幅に合わせる';

  @override
  String get ui_image_fit_height => '高さに合わせる';

  @override
  String get ui_image_fit_original => '原寸大';

  @override
  String get ui_image_fit_mode => '表示モード';

  @override
  String get ui_image_seamless => 'シームレス表示';

  @override
  String get ui_text_editor_new_file => 'テキストファイルを新規作成';

  @override
  String get ui_text_editor_import => 'テキストファイルを読み込む';

  @override
  String get ui_bottom_tab_bar => 'ナビゲーションバー';

  @override
  String get ui_nav_bar_settings => 'ナビゲーションバー設定';

  @override
  String get ui_show_nav_bar => 'ナビゲーションバーを表示';

  @override
  String get ui_nav_bar_opacity => 'ナビゲーションバーの不透明度';

  @override
  String get ui_nav_bar_opacity_hint => '低いほど透明、最大で完全不透明';

  @override
  String get ui_nav_bar_opacity_reset => '既定値に戻す';

  @override
  String get ui_category_settings => 'カテゴリページ設定';

  @override
  String get ui_persistent_tab_bar => '他のページでもナビゲーションバーを表示';

  @override
  String get ui_pick_bottom_tab => 'エントリをカスタマイズ';

  @override
  String get ui_long_press_switch => '長押しで変更できます';

  @override
  String ui_bottom_tab_slot(Object index) {
    return 'スロット $index';
  }

  @override
  String get ui_bottom_tab_custom_hint => '下部エントリは任意のショートカットに置き換えられます';

  @override
  String get app_icon_original => 'クラシックアイコン';

  @override
  String get cut_to_clipboard => 'クリップボードへ切り取り';

  @override
  String get cut_to_other_window => '別のウィンドウへ切り取り';

  @override
  String get copy_to_clipboard => 'クリップボードへコピー';

  @override
  String get copy_to_other_window => '別のウィンドウへコピー';

  @override
  String get auto_open_created_folder => '作成したフォルダーを自動で開く';

  @override
  String get auto_open_created_folder_desc => 'フォルダー作成後に自動的にそのフォルダーへ移動';

  @override
  String get paste_keep_clipboard => '貼り付け後にクリップボードを保持';

  @override
  String get paste_keep_clipboard_desc => 'チェックなしの場合、貼り付け後にクリップボードを自動クリア';

  @override
  String get netdisk => 'ネットドライブ';

  @override
  String get netdisk_add => 'ネットドライブを追加';

  @override
  String get netdisk_quark => '夸克ネットドライブ';

  @override
  String get netdisk_alipan => '阿里云ドライブ';

  @override
  String get netdisk_logged_in => 'ログイン済み';

  @override
  String get netdisk_empty => 'ネットドライブがありません';

  @override
  String get netdisk_empty_hint => 'ネットドライブを追加すると、クラウドのファイルを閲覧・ダウンロード・再生できます';

  @override
  String get netdisk_login_hint => '開いた公式ページでログインしてください。ログイン後は自動的に戻ります';

  @override
  String get netdisk_login_loading => 'ログインページを読み込んでいます…';

  @override
  String get netdisk_auth_expired => 'ログインの有効期限が切れました。再ログインしてください';

  @override
  String get netdisk_unsupported => 'この操作はこのネットドライブではサポートされていません';

  @override
  String get share_quick_transfer => 'クイック共有QR';

  @override
  String get share_quick_transfer_hint =>
      '元ファイルをそのまま送信。QRコードを表示して相手にスキャンしてもらいます。大容量ファイル/フォルダに最適';

  @override
  String get share_normal_share => '通常共有';

  @override
  String get share_normal_share_hint => '元のファイルを変更せずに共有します';

  @override
  String get share_safe_share => '安全に共有';

  @override
  String get share_safe_share_hint =>
      '位置情報・カメラ情報・文書の作成者などのプライバシーデータを削除。元のファイルは変更されません';

  @override
  String get share_nothing_found => '共有できる項目が見つかりません。';

  @override
  String share_prepare_error(Object error) {
    return 'ファイルの準備中にエラーが発生しました：$error';
  }

  @override
  String get share_preparing_title => '共有の準備中…';

  @override
  String get share_preparing_body => 'ファイルを処理しています。しばらくお待ちください';

  @override
  String share_safe_unsupported(Object count) {
    return '$count 件のファイルはメタデータを削除できず（暗号化の可能性）、そのまま共有しました';
  }

  @override
  String get ui_ftp_password => 'FTP パスワード';

  @override
  String get ui_ftp_password_required =>
      'パスワードを設定してください。設定しない場合、FTP サーバーはすべてのクライアントを拒否します';

  @override
  String get ui_web_share_password => 'アクセスパスワード';

  @override
  String get ui_web_share_password_hint => '空欄の場合は認証を無効化します（信頼できる LAN のみ推奨）';

  @override
  String ui_web_share_password_generated(Object password) {
    return 'インターネットアクセス用パスワードを自動生成しました：$password';
  }

  @override
  String get ui_web_share_password_required_for_tunnel =>
      'インターネット共有にはアクセスパスワードが必要です';

  @override
  String get crypt_auto_encrypt_section => '自動関連付け';

  @override
  String get crypt_auto_encrypt_title => 'ローカルの暗号化ファイルを自動関連付け';

  @override
  String get crypt_auto_encrypt_desc =>
      'オンにすると、ローカルフォルダーの閲覧時に暗号化された内容を検出して金庫の「インプレース暗号化」一覧に登録し、閲覧ページも平文名で表示します。オフの場合はディスク上の実体どおりに表示します（暗号化ファイルは密文名で表示されますが、開いての復号は通常どおり行えます）。既定はオフ';

  @override
  String crypt_auto_encrypt_watching(Object count) {
    return 'ローカルの暗号化フォルダー $count 件を関連付け済み';
  }

  @override
  String get crypt_auto_remote_title => 'リモートの暗号化ファイルを自動関連付け';

  @override
  String get crypt_auto_remote_desc =>
      'オンにすると、リモートフォルダーの閲覧時に暗号化ファイルを検出して登録し、現在のフォルダーを即座に平文名表示に切り替えます。その後は金庫から開いて復号することもできます。オフの場合は手動で関連付けた遠端暗号化フォルダーのみが対象になります。既定はオフ';

  @override
  String get crypt_auto_assoc_note =>
      '説明: どちらのスイッチも読み込み済みのディレクトリ一覧から判定するだけで（リモート側で追加の通信は行いません）、性能への影響はごくわずかです。識別できるのは「標準」ファイル名暗号化のみで、obfuscate モードは名前からは判定できません。';

  @override
  String get msg_name_invalid_title => '無効な名前';

  @override
  String get msg_name_invalid_separator => '名前に / や \\ などのパス区切り文字を含めることはできません';

  @override
  String get msg_name_invalid_dot => '名前に . や .. は使用できません';

  @override
  String get msg_name_invalid_chars => '名前に無効な文字が含まれています（制御文字、または末尾が . ）';

  @override
  String get msg_transfer_target_conflict => '同じ名前のファイル/フォルダーが既に存在するためスキップしました';

  @override
  String get msg_archive_password_required =>
      'この圧縮ファイルは暗号化されています。パスワードを入力してください';

  @override
  String get msg_archive_password_invalid => 'パスワードが正しくありません。もう一度入力してください';

  @override
  String get msg_archive_content_unavailable =>
      '圧縮ファイルの内容を読み取れません。ファイルが破損しているか、パスワードが正しくない可能性があります';

  @override
  String get msg_archive_compress_failed => '圧縮に失敗しました';

  @override
  String get msg_archive_extract_failed => '解凍に失敗しました';

  @override
  String get msg_extract_target_folder => '展開先フォルダ';

  @override
  String get lyric_display => '歌詞の表示';

  @override
  String get lyric_mode_off => 'オフ';

  @override
  String get lyric_mode_single => '1 行表示';

  @override
  String get lyric_mode_half => '半画面表示';

  @override
  String get lyric_mode_full => '全画面表示';

  @override
  String get lyric_settings => '歌詞の設定';

  @override
  String get audioSpectrumToggle => 'スペクトラム表示';

  @override
  String get lyric_style_pv => '文字 PV';

  @override
  String get lyric_style_pv_desc => '巨大な一行、文字の飛来・拡散、光の軌跡と閃光';

  @override
  String get lyric_style_echo => '残響の欠片';

  @override
  String get lyric_style_echo_desc => '塗りつぶしと同時に、歌った文字が空心の欠片になって漂う';

  @override
  String get lyric_style_drop => '重力落下';

  @override
  String get lyric_style_drop_desc =>
      '歌い進む字は上から落ちてきて着地し、光の輪と破片が飛び散ります。未唱の字は上で待機します';

  @override
  String get lyric_style_burst => '左右バースト';

  @override
  String get lyric_style_burst_desc =>
      '字が左右交互に高速で飛び込み、残像と行き過ぎの戻りを伴い、歌い始めた字は光線を放ちます';

  @override
  String get lyric_style_cube => '立体スピン';

  @override
  String get lyric_style_cube_desc => '字は厚みと影を伴って縦軸で回転しながら入り、歌っている字は回り続けます';

  @override
  String get lyric_style_punch => 'インパクトバースト';

  @override
  String get lyric_style_punch_desc =>
      '歌い始めた字は二倍の大きさから一気に縮んで定位置に収まり、衝撃波の輪と速度線が炸裂します';

  @override
  String get lyric_style_wave => '波ゆらぎ';

  @override
  String get lyric_style_wave_desc => '一字ずつ上下に波打ち、行の下には鏡像の残像が揺れて消える';

  @override
  String get lyric_style_mixed => 'ミックス';

  @override
  String get lyric_style_mixed_desc => '歌っている行だけを表示し、行ごとに10種のスタイルから1つを抽選して適用';

  @override
  String get lyric_color_settings => '歌詞の色';

  @override
  String get lyric_color_unplayed => '未再生';

  @override
  String get lyric_color_unplayed_desc => 'まだ歌われていない歌詞';

  @override
  String get lyric_color_current => '再生中';

  @override
  String get lyric_color_current_desc => 'いま歌われている字';

  @override
  String get lyric_color_played => '再生済み';

  @override
  String get lyric_color_played_desc => 'すでに歌われた歌詞';

  @override
  String get lyric_color_default => 'デフォルト';

  @override
  String get lyric_color_reset => 'デフォルトに戻す';

  @override
  String get lyric_offset => '歌詞のオフセット';

  @override
  String get lyric_offset_desc => '歌詞全体のタイミングを調整（負値＝早く、正値＝遅く）';

  @override
  String get lyric_offset_swipe_hint =>
      'プレイヤーの歌詞エリアで左右にスワイプしても調整できます：右スワイプで早く、左スワイプで遅く、調整後は「リセット」で元に戻せます';

  @override
  String get lyric_offset_earlier => '早める';

  @override
  String get lyric_offset_later => '遅める';

  @override
  String get lyric_offset_scope_current => '現在の曲';

  @override
  String get lyric_offset_scope_global => '全体';

  @override
  String get lyric_offset_effective => '適用値';

  @override
  String get lyric_offset_reset => 'リセット';

  @override
  String get lyric_offset_clear_current => 'この曲のオフセットを削除';

  @override
  String get lyric_offset_input_title => 'オフセット値を入力';

  @override
  String get lyric_offset_input_hint => 'オフセット（秒）';

  @override
  String get ui_bottom_tab_slot_disabled => 'オフ';

  @override
  String get ui_settings_general => '一般設定';

  @override
  String get ui_settings_general_desc => '言語、外観、日付と時刻、メディアの既定動作';

  @override
  String get ui_settings_category_page => 'カテゴリページ設定';

  @override
  String get ui_settings_category_page_desc => 'ホーム画面のレイアウトとショートカット';

  @override
  String get ui_settings_browse_page => 'ブラウズページ設定';

  @override
  String get ui_settings_browse_page_desc => 'アドレスバー、タブ、ドラッグ＆ドロップ、リストレイアウト';

  @override
  String get ui_settings_nav_and_bar => 'ナビゲーションバー設定';

  @override
  String get ui_settings_nav_and_bar_desc => '表示/非表示、位置、不透明度、ラベル';

  @override
  String get ui_settings_appearance_desc => 'アクセントカラー、アイコン、フォントと純黒モード';

  @override
  String get ui_settings_behavior_desc => 'デフォルトのホーム、スワイプモードと時刻形式';

  @override
  String get ui_settings_media_ops_desc => 'サムネイル、開き方とビューアーのキャッシュ';

  @override
  String get ui_settings_apk_install_desc => 'サイレントインストール、APKの保持とセキュリティスキャン';

  @override
  String get ui_settings_browser_nav_desc => 'アドレスバー、タブ、分割画面とドラッグ＆ドロップ';

  @override
  String get ui_settings_list_layout_desc => '件数、サイズとメニューボタン';

  @override
  String get ui_clone_feature_title => 'アプリのクローン';

  @override
  String get ui_clone_feature_desc =>
      'APK を異なるパッケージ名で再パッケージ化し、元のアプリと共存させて複数同時実行できます。クローンパッケージは Backups/Apps に保存され、手動でインストールします。';

  @override
  String get ui_clone_menu => 'アプリをクローン';

  @override
  String get ui_clone_limit_note =>
      'クローンパッケージは内蔵の独立した署名で署名され、元のアプリとは異なります。銀行・決済など署名を厳格に検証するアプリはクローン後に動作しない場合があります。';

  @override
  String get ui_clone_count_title => 'クローン数';

  @override
  String ui_clone_count_desc(int n) {
    return 'パッケージ名の異なる $n 個のインストーラーを生成し、Backups/Apps に保存します。いずれも元のアプリと共存してインストールできます。';
  }

  @override
  String get ui_clone_working => 'クローンパッケージを生成中…';

  @override
  String ui_clone_count_progress(int done, int total) {
    return 'クローンパッケージを生成中（$done/$total）…';
  }

  @override
  String get ui_clone_done_one => 'クローンパッケージを生成しました';

  @override
  String ui_clone_done_many(int n) {
    return '$n 個のクローンパッケージを生成しました';
  }

  @override
  String get ui_clone_view => '表示';

  @override
  String get ui_clone_split_unsupported =>
      'このアプリは分割 APK（App Bundle）のため、クローンには対応していません。';

  @override
  String get ui_clone_read_failed => 'この APK を読み取れません。ファイルが破損している可能性があります。';

  @override
  String ui_clone_failed(String e) {
    return 'クローンに失敗しました：$e';
  }

  @override
  String get ui_clone_list_title => '生成済みのクローンパッケージ';

  @override
  String get ui_clone_list_empty_title => 'クローンパッケージはまだありません';

  @override
  String get ui_clone_list_empty_desc =>
      'APK ファイルまたはインストール済みアプリの「アプリをクローン」メニューから生成できます';

  @override
  String get ui_clone_install => 'インストール';

  @override
  String get ui_clone_share => '共有';

  @override
  String get ui_clone_delete => '削除';

  @override
  String ui_clone_delete_confirm(String name) {
    return '「$name」を削除しますか？';
  }

  @override
  String get ui_clone_deleted => '削除しました';

  @override
  String get ui_clone_install_failed => 'インストールに失敗しました。手動でインストールしてください';

  @override
  String ui_clone_count_item(int n) {
    return '$n 個生成';
  }

  @override
  String ui_clone_saved_ask(String path) {
    return '$path に保存しました。場所を開きますか？';
  }

  @override
  String get ui_clone_open_ask => 'このアプリを開きますか？';

  @override
  String get ui_clone_hardened_title => 'アプリの難読化・パッキングを検出';

  @override
  String get ui_clone_hardened_warn =>
      'このアプリはコード難読化（実行時に復号されるシェル）で保護されています。パッケージ名とプロバイダ権限は保護されたコードやネイティブライブラリに埋め込まれています。クローン作成はマニフェストとリソースのみを書き換えるため、クローンは共存インストールできますが、実行時にクラッシュしたり正常に動作しない可能性があります。';

  @override
  String get ui_clone_hardened_continue => 'それでもクローン作成';

  @override
  String get ui_proxy_settings => 'プロキシ設定';

  @override
  String get ui_proxy_direct => '直接接続';

  @override
  String get ui_proxy_host => 'プロキシホスト';

  @override
  String get ui_proxy_port => 'プロキシポート';

  @override
  String get ui_proxy_username => 'プロキシユーザー名';

  @override
  String get ui_proxy_password => 'プロキシパスワード';

  @override
  String get ui_proxy_hint => 'SOCKS5 プロキシ経由で接続を転送し、仮想内部ネットワークのサーバーへアクセスできます。';

  @override
  String get ui_feedback_title => 'フィードバック';

  @override
  String get ui_crash_dialog_title => '異常終了を検出';

  @override
  String get ui_crash_dialog_body =>
      '前回アプリが異常終了し、診断レポートを生成しました。問題の説明を添えて開発者に送信すると、原因の特定に役立ちます。';

  @override
  String get ui_feedback_dialog_body =>
      '問題やご提案をご記入ください。端末情報と診断ログとともに開発者へ送信されます。';

  @override
  String get ui_feedback_hint => '問題やご提案を記入（任意）';

  @override
  String get ui_feedback_email_label => '連絡先メール（任意）';

  @override
  String get ui_feedback_email_hint => '必要な場合に開発者から連絡できます';

  @override
  String ui_crash_attach_logs(int count) {
    return '診断ログを添付（$count 件）';
  }

  @override
  String get ui_feedback_send => '送信';

  @override
  String get ui_feedback_later => '後で';

  @override
  String get ui_feedback_sent => 'フィードバックを送信しました。ありがとうございます！';

  @override
  String get ui_feedback_failed => '送信に失敗しました。ネットワークを確認して再試行してください';

  @override
  String get ui_feedback_no_logs => '添付できる診断ログはありません';

  @override
  String get ui_privacy_policy_title => 'プライバシーポリシー';

  @override
  String get privacy_intro =>
      '最終更新日：2026-10-30\n\nZenFile（以下「本アプリ」）は開発者 l930203811 により提供されます。当社は最小限原則で情報を取り扱います：本アプリには広告・トラッキング SDK は含まれず、ファイル操作はすべて端末内で完結し、ファイルの内容をアップロード・販売・第三者と共有することはありません。ご利用前に本ポリシーをよくお読みください：';

  @override
  String get privacy_perm_storage =>
      'ストレージ権限（全ファイル管理／メディアファイル）：端末内のファイルや音声・動画ライブラリの閲覧・整理・転送・分類に使用します。ファイルデータは端末内にのみ保存されます。';

  @override
  String get privacy_perm_mic =>
      'マイク権限：「騒音計」の環境音レベル測定と「音楽プレーヤー」のスペクトラム表示にのみ使用します。録音・音声の保存は行わず、マイクのデータをサーバーへ送信することもありません。';

  @override
  String get privacy_perm_location =>
      '位置情報権限（Android 12 以下は正確な位置情報、Android 13 以上は「付近のデバイス」）：「高速転送」で LAN 内の近くのデバイスを発見し転送するためにのみ使用します。GPS による移動履歴の取得は行いません。';

  @override
  String get privacy_perm_others =>
      '通知権限：バックグラウンド再生の操作と転送状況の表示；他のアプリの上に表示：デスクトップ歌詞；アプリのインストール/アンインストール：アプリ管理機能；全アプリの検索と使用状況：アプリ管理とストレージ分析；写真の位置情報：撮影地点によるメディア整理にのみ使用します。';

  @override
  String get privacy_logs =>
      'クラッシュと診断ログ：アプリが異常終了（クラッシュ／無応答）した際、端末内にクラッシュレポート（スタックトレース、機種、OS とアプリのバージョン）を生成します。レポートはあなたが明示的に確認した場合にのみアップロードされ（起動時ダイアログまたは「フィードバック」）、不具合の特定と修正のためだけに使用されます。アップロードを拒否でき、端末内レポートはいつでも削除できます。';

  @override
  String get privacy_local_third =>
      'データ保存：上記のデータはすべて端末内（アプリ専用ディレクトリ）に保存され、あなたが確認してアップロードしたクラッシュレポート以外はサーバーへ送信されません。サードパーティ：本アプリはクラッシュ統計のため Tencent Bugly を統合しており、あなたがアップロードに同意した場合にのみ動作します。';

  @override
  String get privacy_rights =>
      'あなたの権利：システム設定からいつでも権限を取り消せます。アプリデータを消去するとすべてのローカル記録が削除されます。本ポリシーについてのご質問は、GitHub Issues（github.com/l930203811/ZenFile/issues）またはアプリ内「連絡と共有」の各窓口まで。\n\n本ポリシーは機能更新に合わせて改訂されます。実質的な変更がある場合、次回起動時に再度同意を求めます。';

  @override
  String get ui_privacy_agree => '同意して続行';

  @override
  String get ui_privacy_disagree => '同意しない';

  @override
  String get ui_privacy_read => '閉じる';

  @override
  String get ui_privacy_exit_title => 'プライバシーポリシー未同意';

  @override
  String get ui_privacy_exit_body => '本アプリのご利用にはプライバシーポリシーへの同意が必要です。';

  @override
  String get ui_privacy_exit_yes => 'アプリを終了';

  @override
  String get ui_privacy_exit_no => 'ポリシーを再度確認';

  @override
  String get ui_special_thanks_title => 'スペシャルサンクス';

  @override
  String get thanks_donors_section => '支援者の皆様';

  @override
  String get thanks_donors_note =>
      '以下の皆様のご支援とご信頼に感謝します。皆様の応援が ZenFile を続ける最大の原動力です：';

  @override
  String get thanks_author_section => '原作者';

  @override
  String get thanks_author_note =>
      '本プロジェクトは Senzme 氏のオープンソースプロジェクト NFile をベースに開発されています。素晴らしい基盤をありがとうございます：';

  @override
  String get thanks_icon_section => 'アイコンデザイン';

  @override
  String get thanks_icon_note =>
      'アプリアイコンをデザインしてくださったユーザーに感謝します。ZenFile の第一印象はここから生まれます：';

  @override
  String get thanks_opensource_section => 'オープンソース';

  @override
  String get thanks_opensource_note =>
      'ZenFile は以下の優れたオープンソースコンポーネントの上に成り立っています（順不同）：';

  @override
  String get thanks_feedback_section => 'ご提案とフィードバック';

  @override
  String get thanks_feedback_note =>
      '貴重なご提案と不具合報告で ZenFile をより良くしてくださった皆様に感謝します：';

  @override
  String get thanks_github_note => 'また、GitHub Issues でフィードバックをくださった皆様：';

  @override
  String get dup_files_title => '重複ファイル';

  @override
  String get dup_files_desc => '内容が完全に同じファイルを検出し、古いコピーを既定で選択します';

  @override
  String get dup_scan_button => '重複をスキャン';

  @override
  String get dup_scanning => '重複ファイルをスキャン中…';

  @override
  String get dup_none => '重複ファイルは見つかりませんでした';

  @override
  String dup_found(int count, String size) {
    return '$count 組の重複ファイルを検出、$size を解放できます';
  }

  @override
  String get dup_auto_hint =>
      '古いコピーがあらかじめ選択され、各組で最新の 1 件を残します。必要に応じて調整してから削除してください';

  @override
  String dup_group_count(int count) {
    return '$count 個の同一ファイル';
  }

  @override
  String dup_reclaimable(String size) {
    return '$size を解放できます';
  }

  @override
  String get dup_keep_label => '保持';

  @override
  String dup_selected(int count) {
    return '$count 個のファイルを選択中';
  }

  @override
  String get dup_clean_button => 'クリーン';

  @override
  String get dup_clean_confirm_title => '重複ファイルを削除しますか？';

  @override
  String dup_clean_confirm_body(int count, String size) {
    return '$count 個のファイルを削除し、$size を解放します。ごみ箱が有効なら元に戻せますが、無効の場合は復元できません。';
  }

  @override
  String dup_clean_done(int count, String size) {
    return '$count 個のファイルを削除し、$size を解放しました';
  }

  @override
  String get dup_failed => '削除に失敗しました。権限を確認して再試行してください';

  @override
  String get smb_share_enum_failed_title => '共有リストを取得できません';

  @override
  String get smb_share_enum_failed_body =>
      'サーバーが共有リストの取得を拒否しました（Windows の通常アカウントでよくあります）。共有名を手動で入力すると直接接続できます。';

  @override
  String get smb_share_manual_btn => '共有名を手動入力';

  @override
  String get smb_share_input_title => '共有名を入力';

  @override
  String get smb_share_input_body =>
      '共有自体の名前を入力してください（例: Share、D、Documents）。IP アドレスやスラッシュは不要です。';

  @override
  String get smb_share_input_hint => '例: Share または D';

  @override
  String get smb_share_input_ok => '接続';

  @override
  String get smb_share_input_cancel => 'キャンセル';

  @override
  String docSheetPreviewTruncated(int shown) {
    return 'このシートは大きいため、先頭の $shown 行のみ表示しています。完全な内容を表示するには右上のボタンから外部アプリで開いてください';
  }

  @override
  String ui_storage_total_free(Object free, Object total) {
    return '合計 $total、空き $free';
  }

  @override
  String get path_alias_mapped => '標準パスにマッピングして開きました';

  @override
  String get path_alias_internal_mapped =>
      'このパスは他のアプリの内部プライベートディレクトリ内にあるため、対応する外部ディレクトリのビューを開きました（存在しない場合は読み取れません）';

  @override
  String get ui_category_page_enable => 'カテゴリページを有効化';

  @override
  String get ui_category_page_enable_desc =>
      'オフにすると起動時にブラウズページを表示し、下部ナビゲーションにもカテゴリページを表示しません';

  @override
  String get ui_time_date_off => 'オフ（日付と時刻を非表示）';

  @override
  String get cancelling_operation => '操作をキャンセルしています…';

  @override
  String socks5_imported(String tag) {
    return 'SOCKS5 をインポートしました: $tag';
  }

  @override
  String get import_sagernet_link_title => 'SagerNet / SOCKS5 リンクをインポート';

  @override
  String get sagernet_link_invalid =>
      'リンク形式が無効です。socks5://user:pass@host:port 形式で指定してください';

  @override
  String get paste_sagernet_link => 'SagerNet リンクを貼り付け (socks5://...)';

  @override
  String get socks5_auth_failed => 'SOCKS5：ユーザー名またはパスワードが正しくありません';

  @override
  String get socks5_proxy_invalid => 'SOCKS5：プロキシのアドレスまたはポートが無効です';

  @override
  String get remote_err_access_denied =>
      'アクセスが拒否されました：サーバーがこのディレクトリへのアクセスを拒否しました（共有権限が不足しています）。';

  @override
  String get editor_toc => '章一覧';

  @override
  String get editor_toc_empty => '章が見つかりません';

  @override
  String get editor_prev_match => '前の一致';

  @override
  String get editor_next_match => '次の一致';

  @override
  String get qt_mode_p2p => 'Wi-Fi ダイレクト';

  @override
  String get qt_mode_lan => 'LAN';

  @override
  String get qt_lan_discovered_devices => '検出されたデバイス';

  @override
  String get qt_scan_p2p_hint =>
      'Wi-Fi ダイレクトのペアリングコードを検出：Wi-Fi ダイレクトページに切り替えました。もう一度スキャンしてください';

  @override
  String get qt_lan_manual_connect => '手動接続';

  @override
  String get qt_lan_manual_hint => '相手の IP を入力（ポート任意、既定 8989）';

  @override
  String get qt_lan_favorites => 'お気に入り';

  @override
  String get qt_lan_scanning_hint =>
      '同じ Wi-Fi のデバイスは自動的に表示されます。別セグメントは QR コードのスキャンまたは IP 入力で接続してください';

  @override
  String get qt_auto_save => '自動保存';

  @override
  String get qt_auto_save_desc => '有効にすると受信確認なしで自動受信します';

  @override
  String get qt_lan_favorite_hint => '長押しでお気に入りを削除できます';

  @override
  String get qt_lan_connect_failed => '接続に失敗しました。IP とネットワーク到達性を確認してください';

  @override
  String get qt_pair_code_title => 'マイペアリングコード';

  @override
  String get qt_pair_code_input_hint => '相手の 6 桁ペアリングコードを入力';

  @override
  String get qt_pair_code_connect => 'ペアリング接続';

  @override
  String get qt_pair_code_not_found =>
      '一致するデバイスが見つかりません。相手が LAN タブにいることと同じネットワークにいることを確認してください';

  @override
  String get qt_pair_code_expires_hint => '5 分間有効、期限切れで自動更新';

  @override
  String get audioSourceTitle => '音源プラグイン';

  @override
  String get audioSourceSubtitle => 'JS 音源スクリプトを読み込み、検索・再生・ダウンロード';

  @override
  String get audioSourceTabSources => '音源管理';

  @override
  String get audioSourceTabSearch => '楽曲をオンライン検索';

  @override
  String get audioSourceImportFile => '.js を読み込む';

  @override
  String get audioSourceImportPaste => 'スクリプトを貼り付け';

  @override
  String get audioSourceLoadExample => 'サンプルを読み込む';

  @override
  String get audioSourceGuide => 'スクリプト仕様';

  @override
  String get audioSourceGuideBody =>
      'LX Music のカスタムソース仕様に準拠した JS スクリプトを読み込めます：@name コメントで名前を宣言し、lx.send(EVENT_NAMES.inited, sources) でソースを登録、lx.on(EVENT_NAMES.request, ...) で search / musicUrl / lyric / pic を処理し、lx.request で HTTP 要求を行います。ZenFile はオンライン曲庫を内蔵せず、ソースの合法性・正確性は利用者自身の責任です。';

  @override
  String get audioSourceNoScripts => '音源スクリプトがありません。.js を読み込むかサンプルを読み込んでください';

  @override
  String get audioSourceSelectSource => '音源を選択';

  @override
  String get audioSourceSearchHint => 'キーワードを入力して検索';

  @override
  String get audioSourceSearchButton => '検索';

  @override
  String get audioSourceNoResults => '検索結果がありません';

  @override
  String get audioSourceDownload => 'ダウンロード';

  @override
  String get audioSourceDownloading => 'ダウンロード中';

  @override
  String get audioSourceDownloadDone => '保存しました';

  @override
  String get audioSourcePasteTitle => '音源スクリプトを貼り付け';

  @override
  String get audioSourcePasteHint => 'JS 音源スクリプト全体を貼り付け';

  @override
  String get audioSourceImportUrl => 'URL から読み込む';

  @override
  String get audioSourceImportUrlTitle => 'URL から音源を読み込む';

  @override
  String get audioSourceImportUrlHint => '音源スクリプトの http(s) URL を入力';

  @override
  String get audioSourceNeedSource => '少なくとも1つの音源を選択してください';

  @override
  String get audioSourceNoSearchSupport =>
      '選択した音源は検索非対応（再生URL取得のみ）です。検索対応の音源を選択してください';

  @override
  String get audioSourceChipSearchTip => '検索と再生URL取得に対応';

  @override
  String get audioSourceChipUrlOnlyTip => '再生URL取得のみ';

  @override
  String get audioSourcePreview => 'オンライン試聴';

  @override
  String get audioSourceDownloadDir => 'ダウンロード保存先';

  @override
  String get audioSourceDownloadDirPick => 'ダウンロード先ディレクトリを選択';

  @override
  String get audioSourceDownloadDirReset => 'デフォルトに戻す';

  @override
  String get audioSourceSearchEmpty => '音源プラグインが未追加です。先に音源プラグインページで追加してください';

  @override
  String get audioSourceGoAdd => '音源を追加';

  @override
  String get sevenz_size_warning =>
      '7Z 形式は圧縮データをメモリに保持するためメモリ使用量が多く、600MB 未満のファイル向けに最適化されています。大きなファイルは ZIP または TAR 形式をご利用ください。';

  @override
  String get ui_queue_local => 'ローカル音楽';

  @override
  String get ui_queue_online => 'オンライン試聴';

  @override
  String get ui_queue_new => '新しいキュー';

  @override
  String get ui_queue_delete => 'キューを削除';

  @override
  String get ui_queue_rename => 'キュー名を変更';

  @override
  String get ui_queue_empty => 'キューは空です';

  @override
  String get ui_queue_name_hint => 'キュー名を入力';

  @override
  String ui_queue_delete_confirm(Object name) {
    return '「$name」キューを削除しますか？';
  }

  @override
  String get ui_queue_import_songs => '既存のキューから曲をインポート';

  @override
  String get ui_queue_add_to => 'キューに追加';

  @override
  String get ui_queue_added => 'キューに追加しました';

  @override
  String ui_queue_selected_count(Object count) {
    return '$count 曲選択中';
  }

  @override
  String get ui_file_name_lines => 'ファイル名の表示行数';

  @override
  String get ui_file_name_lines_1 => '1 行（コンパクト）';

  @override
  String get ui_file_name_lines_3 => '3 行';

  @override
  String get ui_file_name_lines_auto => '自動全文（最大 8 行）';

  @override
  String get dup_settings_title => 'スキャン設定';

  @override
  String get dup_scope => 'スキャン範囲';

  @override
  String get dup_scope_all => '内部ストレージ全体';

  @override
  String dup_scope_custom(Object count) {
    return 'カスタムフォルダー（$count 件）';
  }

  @override
  String get dup_scope_pick => 'スキャンフォルダーを選択';

  @override
  String get dup_min_size => '最小ファイルサイズ';

  @override
  String get dup_ext_filter => 'ファイル種別フィルター';

  @override
  String get dup_ext_hint => '例: .mp4,.mkv,.jpg（空欄はすべて）';

  @override
  String get dup_exclude_keywords => '除外パスキーワード';

  @override
  String get dup_exclude_hint => '例: Android,DCIM/.thumb（カンマ区切り）';

  @override
  String get dup_match_mode => '判定方法';

  @override
  String get dup_match_strict => '内容が完全一致（SHA-256）';

  @override
  String get dup_match_quick => '同名・同サイズ（高速）';

  @override
  String get dup_keep_strategy => '既定で保持';

  @override
  String get dup_keep_newest => '新しい方';

  @override
  String get dup_keep_oldest => '古い方';

  @override
  String get dup_keep_manual => '手動選択のみ';

  @override
  String get dup_settings_saved => '設定を保存しました。再スキャン中…';

  @override
  String get analyzer_title => 'ファイルアナライザー';

  @override
  String get analyzer_desc => '大容量ファイル・重複・空ファイル・不要パッケージを観点別にスキャンして整理';

  @override
  String get analyzer_open_button => '解析を開始';

  @override
  String get analyzer_start_scan => 'スキャンを開始';

  @override
  String get analyzer_scope => 'スキャン対象';

  @override
  String get analyzer_scope_all => '内部ストレージ全体';

  @override
  String analyzer_scope_custom(Object count) {
    return 'カスタムフォルダー（$count 件）';
  }

  @override
  String get analyzer_scope_pick => 'フォルダーを選択';

  @override
  String get analyzer_scanning => 'ファイルを解析中…';

  @override
  String get analyzer_empty => 'この項目にファイルはありません';

  @override
  String analyzer_found(Object count, Object size) {
    return '$count 件、合計 $size';
  }

  @override
  String get analyzer_deselect_all => '全解除';

  @override
  String get analyzer_delete => '選択を削除';

  @override
  String analyzer_delete_confirm(Object count, Object size) {
    return '$count 個のファイルを削除して $size を解放しますか？ごみ箱が有効なら元に戻せます。';
  }

  @override
  String analyzer_done(Object count, Object size) {
    return '$count 件を削除し $size を解放しました';
  }

  @override
  String get analyzer_sort_size_desc => 'サイズ：大きい順';

  @override
  String get analyzer_sort_size_asc => 'サイズ：小さい順';

  @override
  String get analyzer_sort_name => '名前';

  @override
  String get analyzer_sort_date => '更新日時';

  @override
  String get analyzer_dim_large => '大容量ファイル';

  @override
  String get analyzer_dim_large_threshold => '大容量の閾値';

  @override
  String get analyzer_dim_duplicate => '重複ファイル';

  @override
  String get analyzer_dim_empty_file => '空ファイル';

  @override
  String get analyzer_dim_empty_folder => '空フォルダー';

  @override
  String get analyzer_dim_apk => 'インストーラー';

  @override
  String get analyzer_dim_archive => 'アーカイブ';

  @override
  String get analyzer_dim_temp => '一時ファイル';

  @override
  String get analyzer_dim_similar_image => '類似画像';

  @override
  String get analyzer_dim_similar_video => '類似動画';

  @override
  String analyzer_similar_group(Object count) {
    return '類似グループ（$count 件）';
  }

  @override
  String get analyzer_similar_hint => '類似は完全一致ではありません。確認してから削除してください';

  @override
  String get analyzer_rescan => '再解析';

  @override
  String analyzer_scanned_files(Object count) {
    return '$count 個のファイルをスキャン';
  }

  @override
  String analyzer_delete_folder_confirm(Object count) {
    return '$count 個の空フォルダーを削除しますか？';
  }
}
