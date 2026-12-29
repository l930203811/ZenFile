// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class L10nKo extends L10n {
  L10nKo([String locale = 'ko']) : super(locale);

  @override
  String get msg6f3e533a => '공유 문서를 여는 중...';

  @override
  String get msgbca59325 => '보안 콘텐츠 스트림 구문 분석 중';

  @override
  String get zenfile => 'ZenFile은 미디어 파일을 원활하게 관리, 정리 및 표시하기 위해 저장소 권한이 필요합니다.';

  @override
  String e(Object e) {
    return '캐시 디렉토리 삭제 실패: $e';
  }

  @override
  String get msg21cefa9b => '내부 저장소';

  @override
  String get smb => 'LAN/SMB';

  @override
  String get msg05d3c93c => '항목을 성공적으로 이동했습니다';

  @override
  String get msgb7e3a1c2 => '항목을 성공적으로 복사했습니다';

  @override
  String e1(Object e) {
    return '전송 실패: $e';
  }

  @override
  String get msga45bac47 => '작업이 취소되었습니다';

  @override
  String e2(Object e) {
    return '원격 서버 연결 실패: $e';
  }

  @override
  String e3(Object e) {
    return '폴더 생성 오류: $e';
  }

  @override
  String get msg3df5ef6c => '압축 한도 초과';

  @override
  String get msg5e32276d => '알 수 없는 아티스트';

  @override
  String get msg497ec49d => '로컬 폴더';

  @override
  String e4(Object e) {
    return '원격 파일 다운로드 실패: $e';
  }

  @override
  String get msg6b9ca1dd => '폴더를 자신이나 같은 위치로 이동할 수 없습니다';

  @override
  String e5(Object e) {
    return '항목 이동 실패: $e';
  }

  @override
  String get msg5238524c => '폴더를 자신이나 같은 위치로 복사할 수 없습니다';

  @override
  String e6(Object e) {
    return '항목 복사 실패: $e';
  }

  @override
  String get msgc806d0fa => '압축 파일';

  @override
  String get msg03070d08 => 'APK';

  @override
  String get ftp => 'FTP 공유';

  @override
  String get web => '웹 공유';

  @override
  String get msge86bd662 => '기기 갤러리 (자동)';

  @override
  String get msg16166a01 => '기기 오디오 라이브러리 (자동)';

  @override
  String get msgbb34b7ec => '내부 저장소 (모든 폴더 스캔)';

  @override
  String get msg26a1f2d9 => '기기 갤러리 (스크린샷)';

  @override
  String get msg39e11368 => 'APK 패키지 추출 중...';

  @override
  String get apk => '패키지에서 설치 가능한 APK를 찾을 수 없습니다';

  @override
  String get apk1 => '분할 APK 설치 프로그램을 실행할 수 없습니다';

  @override
  String get msg2f0138ad => '파일 압축 중';

  @override
  String get msga2292820 => '압축 파일이 성공적으로 생성되었습니다';

  @override
  String get msg0683ca6b => '압축 파일 압축 해제 중';

  @override
  String get msg1f216eda => '압축 파일이 성공적으로 압축 해제되었습니다';

  @override
  String get msg5fa802be => '작업 실패';

  @override
  String get msg8fccf382 => '예/아니오';

  @override
  String get msgc18fb099 => '압축 해제 성공. 위치를 여시겠습니까?';

  @override
  String get msg_compress_open_location => '압축 성공. 위치를 여시겠습니까?';

  @override
  String get msg4367e85a => '압축 가능한 파일을 찾을 수 없습니다';

  @override
  String get msg60a4545d => '지원되지 않는 형식';

  @override
  String get msg226519e7 => '압축 파일을 찾을 수 없습니다';

  @override
  String get msg88d150c7 => '공유할 항목이 없습니다.';

  @override
  String e7(Object e) {
    return '공유 파일 읽기 오류: $e';
  }

  @override
  String get zenfilesmbvirtualstoragebridgen => 'ZenFile LAN/SMB 가상 저장소 브릿지\n';

  @override
  String get msgf3a485df => '새 폴더';

  @override
  String get msge48a7157 => '새 파일';

  @override
  String get zenfilebackupssettings => '설정이 ZenFile/Backups/Settings/에 백업되었습니다';

  @override
  String get json => '유효한 .json 설정 백업 파일을 선택해 주세요';

  @override
  String e8(Object e) {
    return '설정 복원 실패: $e';
  }

  @override
  String url(Object url) {
    return '링크를 열 수 없습니다: $url';
  }

  @override
  String get zenfile1 => 'ZenFile 정보';

  @override
  String get v1041 => 'v1.0.43 (보기)';

  @override
  String get ui_view_update => '버전 업데이트';

  @override
  String get update_github_check => 'GitHub 버전 확인';

  @override
  String update_current_version(String version) {
    return '현재 버전: $version';
  }

  @override
  String get update_checking => '업데이트 확인 중…';

  @override
  String get update_latest => '최신 버전입니다';

  @override
  String update_new_version(String version) {
    return '새 버전이 있습니다: $version';
  }

  @override
  String get update_check_failed => '업데이트 확인에 실패했습니다. 네트워크를 확인하고 다시 시도하세요';

  @override
  String get update_retry => '다시 시도';

  @override
  String get update_dialog_ignore => '무시';

  @override
  String get update_dialog_update => '업데이트';

  @override
  String get update_startup_prompt => '시작 시 알림';

  @override
  String get update_dialog_no_remind => '다시 알리지 않음';

  @override
  String get update_prompt_off_hint =>
      '시작 시 업데이트 알림을 껐습니다. 버전 업데이트 페이지에서 다시 켤 수 있습니다.';

  @override
  String get update_changelog_empty => '이 버전의 변경 내역이 없습니다';

  @override
  String get update_ignored_hint => '이 버전의 시작 알림을 무시했습니다';

  @override
  String get update_download_install => '다운로드 및 설치';

  @override
  String get update_downloading => '업데이트 다운로드 중…';

  @override
  String get update_download_failed => '다운로드 실패. 다시 시도하세요';

  @override
  String get update_view_github => 'GitHub에서 보기';

  @override
  String get zenfileflutter =>
      'ZenFile은 Flutter로 구축된 아름답고 부드러운 오픈소스 파일 관리자 및 오프라인 미디어 센터입니다. 최고의 성능, 깔끔한 글라스모피즘 미학 및 원활한 사용자 경험을 위해 설계되었습니다.';

  @override
  String get msga12ebf50 => '초고속';

  @override
  String get msgfccb5a01 => '상태 비저장 캐싱 및 비동기 스캐닝';

  @override
  String get msg6d8fbdac => '암호화 보안 워크스페이스';

  @override
  String get ftpsftpwebdav => 'FTP, LAN, SFTP 및 WebDAV 지원';

  @override
  String get msge8f352b9 => '아름다운 인터페이스';

  @override
  String get amoled => 'AMOLED 순정 블랙 및 생생한 테마';

  @override
  String get msge8069659 => '저장소에 별표 달기';

  @override
  String get telegram => '텔레그램 채널 참여';

  @override
  String get msg5f84adea => '친구에게 앱 공유하기';

  @override
  String get zenfilehttpsgithubcoml930203811zenfilereleases =>
      '아름다운 오프라인 파일 관리자 및 미디어 센터인 ZenFile을 추천합니다: https://github.com/l930203811/ZenFile/releases';

  @override
  String get github => 'GitHub 소스 보기';

  @override
  String get officialWebsite => '공식 웹사이트';

  @override
  String get sequeldpdnsorg => '연락처: 930203811@qq.com';

  @override
  String get msged8518d7 => '이메일이 클립보드에 복사되었습니다';

  @override
  String get qq => 'QQ 그룹 번호가 클립보드에 복사되었습니다';

  @override
  String get bysequel => 'Sequel이 ❤️로 제작';

  @override
  String get zenfile2 => '수정본 © 2026 ZenFile. 모든 권리 보유.';

  @override
  String get based_on_nfile => 'Senzme의 NFile을 기반으로 함. 원본 저작권 © 2026 NFile.';

  @override
  String get msg138d3725 => '여러분의 지원이 제게 힘이 됩니다 ❤️';

  @override
  String get msgccd097a7 => '알리페이';

  @override
  String get msgbffe28c8 => '위챗 페이';

  @override
  String get msg0537b04e => '이미지를 길게 눌러 갤러리에 저장하세요. 지원해 주셔서 감사합니다!';

  @override
  String get zenfilev1041 => 'ZenFile 다운로드';

  @override
  String get msg9d287020 => '123 클라우드 드라이브';

  @override
  String get msgb2b41b6a => '115 클라우드 드라이브';

  @override
  String get msg77ee718b => '바이두 네트디스크';

  @override
  String get msgbff1432a => '쿼크 클라우드 드라이브';

  @override
  String get msge03395d0 => 'PikPak 클라우드 드라이브';

  @override
  String get svg => '전체 SVG 지원 추가 (썸네일 미리보기 및 보기)';

  @override
  String get ziprar7ztargz => '압축 형식 색상 코딩 추가 (zip/rar/7z/tar/gz 각각 고유 색상)';

  @override
  String get msg09a6e11b => '원격 파일 재생 전 다운로드 기능 추가';

  @override
  String get msg1c3206b8 => '카테고리 페이지에서 압축 해제 후 탐색 페이지로 이동하지 못하는 문제 수정';

  @override
  String get msgb1e4da91 => '\'캐시 디렉토리 보기\' 및 \'압축 해제 후 위치 열기\' 시 페이지 멈춤 문제 수정';

  @override
  String get yyyymmdd => '파일 날짜 형식을 yyyy-MM-dd로 최적화';

  @override
  String get msg4c425252 => '기본 24시간 시간 표시 최적화';

  @override
  String get msg1eaf4abb => '경로 표시줄 완전 최적화 (더욱 간결한 빵크럼bs 버튼 및 화살표 스타일)';

  @override
  String get msgd3381817 => '탭 바 및 경로 표시줄이 상단으로 이동하여 파일 목록에 더 많은 공간 확보';

  @override
  String get msg342688b2 => '듀얼 창 헤더 영역 간소화 (높이 30% 감소)';

  @override
  String get msg8954452f => '원격 서버가 듀얼 창 모드에서 비활성 탭을 대체';

  @override
  String get msgac5a0315 => '뒤로 가기 제스처 최적화: 항목 선택 시 페이지를 종료하는 대신 선택을 해제';

  @override
  String get msg1904388e =>
      '두 손가락 오른쪽 스와이프로 드로어 열기, 두 손가락 왼쪽 스와이프로 카테고리/탐색 페이지 전환';

  @override
  String get msg2762c070 => '두 손가락 스와이프 토글 추가 (일반 및 동작 설정에서 비활성화 가능)';

  @override
  String get msg48dca69a => '진행 표시줄이 중앙에 퍼센티지가 표시되는 원형 링 스타일로 변경';

  @override
  String get windows => '원격 경로 호환성 수정 (Windows 플랫폼 경로 구분자 문제)';

  @override
  String get msg65eefc98 => '주소 표시줄 토글이 스타일이 적용된 경로 빵크럼을 제어하도록 변경';

  @override
  String get msg96a6856a => '기본 홈 페이지 설정 (시작 시 카테고리 또는 탐색 페이지 선택)';

  @override
  String get msg250213fd => '새 앱 설치 아이콘 (자연스러운 Zen 스타일)';

  @override
  String get msg7f53e8b1 => '원형 퍼센티지 진행 표시줄 (복사/이동 시 표시)';

  @override
  String get msg051469b5 => '작업 성공 후 진행 표시줄이 자동으로 닫히며, 수동 확인이 필요 없습니다';

  @override
  String get msge4c4d5e2 => '파일 작업 메뉴가 하단 팝업으로 변경 (탭 바를 가리지 않음)';

  @override
  String get msga33dbb51 => '선택 모드 액션 바가 하단으로 이동 (선택된 항목 수 표시 포함)';

  @override
  String get msge6c84f11 => '수정: 아이콘 전환 후 앱 상세 정보 클릭 가능';

  @override
  String get msg46b8ca8f => '수정: 원격 복사 후 로컬 페이지 전환 비정상 문제 수정';

  @override
  String get msgb3dea5f5 => '텍스트 뷰어 길게 누르기 메뉴에서 복사 및 모두 선택 지원';

  @override
  String get msga4c92214 => '드래그 앤 드롭 팝업 레이아웃 최적화 (더욱 간결)';

  @override
  String get msg32854144 => '카테고리 페이지 아이콘에 원형/사각형 배경 토글 지원';

  @override
  String get msg3a93e257 => '카테고리 아이콘 모양 설정 (외관 및 테마에서 전환)';

  @override
  String get zenfile3 => 'ZenFile 첫 릴리즈';

  @override
  String get msg47b760ed => '멀티 탭 지원';

  @override
  String get ftpsftpwebdavsmb => '원격 서버 연결 (FTP/SFTP/WebDAV/SMB)';

  @override
  String get msg4b736dfb => '파일 암호화 금고';

  @override
  String get ftpwebdav => 'FTP/WebDAV 서버 기능';

  @override
  String get msg03257c2d => '사용자 정의 테마 및 외관 설정';

  @override
  String get msg5cce42e6 => '원격 서버 파일 드래그 앤 드롭 작업 최적화';

  @override
  String get msg074f1ce7 => '사용자 정의 앱 데스크톱 아이콘 기능 개선';

  @override
  String get msg5c66ffab =>
      '원격 서버 파일 목록에서 길게 누르면 드래그 앤 드롭 팝업이 트리거될 수 있습니다 (다음 버전에서 수정 예정)';

  @override
  String get bug1sequeldpdnsorgqq792408214 =>
      '제안이나 버그가 있으시면 이메일 930203811@qq.com 또는 QQ 그룹 792408214로 피드백해 주세요.';

  @override
  String get msgd054a84c => '길게 눌러 이미지 저장';

  @override
  String get msgb3b83e12 => '이미지 로드 실패';

  @override
  String get msgc2790d54 => '이미지를 저장하려면 저장소 권한이 필요합니다';

  @override
  String get msg1292d351 => '이미지가 갤러리에 저장되었습니다';

  @override
  String e9(Object e) {
    return '저장 실패: $e';
  }

  @override
  String get msg7a4ee0c7 => '공유할 파일이 없습니다';

  @override
  String get msg45326802 => '항목이 성공적으로 삭제되었습니다';

  @override
  String e10(Object e) {
    return '공유 오류: $e';
  }

  @override
  String get msg4fb42e6e => '클립보드에 복사됨';

  @override
  String get msge5212c58 => '클립보드에 잘라내기';

  @override
  String get msgc8ce4b36 => '이름 바꾸기';

  @override
  String get msgf139c5cf => '새 이름 입력';

  @override
  String get msg_rename_extension_warning_title => '확장자 변경';

  @override
  String get msg_rename_extension_warning_content =>
      '파일 확장자를 변경하고 있습니다. 이로 인해 파일이 제대로 열리지 않을 수 있습니다. 계속하시겠습니까?';

  @override
  String get msg_rename_extension_confirm => '변경 확인';

  @override
  String get msg53518c22 => '파일 삭제';

  @override
  String get msg47809e5d => '최근 파일 없음';

  @override
  String get msg7a7e6c25 => '새로 생성되거나 다운로드한 파일이 여기에 표시됩니다.';

  @override
  String get msg765d1698 => '선택한 항목 삭제';

  @override
  String get msg365f2f0a => '항목이 성공적으로 삭제되었습니다 ✓';

  @override
  String successcount(Object successCount) {
    return '$successCount개 항목이 압축 파일에 성공적으로 추가되었습니다 ✓';
  }

  @override
  String count(Object count) {
    return '$count개 항목이 압축 파일에 붙여넣기 되었습니다 ✓';
  }

  @override
  String get msg39cb3352 => '압축 파일을 읽을 수 없습니다';

  @override
  String get msg99abedc6 => '현재 폴더에 압축 해제';

  @override
  String get msg8d0cfb58 => '파일 추가';

  @override
  String get msg5bf1fb72 => '무손실 오디오';

  @override
  String get msg47cab5ae => '수면 타이머';

  @override
  String get msg50c1b248 => '백그라운드 재생이 중지되었습니다';

  @override
  String get msg6d16d396 => '백그라운드 재생 활성화됨';

  @override
  String get msg3038d9b8 => '셔플: 끔';

  @override
  String get msg29eed1da => '백그라운드 재생';

  @override
  String get msg4aa059f7 => '탭하여 백그라운드 재생 중지';

  @override
  String get msg8f7f4490 => '제어가 포함된 알림 표시';

  @override
  String get msgb7c87215 => '사운드 효과 및 이퀄라이저';

  @override
  String get msgfc449780 => '속성';

  @override
  String get msgb4fbc92c => '백업 및 복원';

  @override
  String get zenfilebackupssettings1 => '현재 설정을 선택한 경로로 백업';

  @override
  String get json1 => '아래 목록에서 백업 파일을 선택하여 복원';

  @override
  String get msg534c621a => '백업 디렉토리';

  @override
  String get msg396b7d3f => '파일 크기';

  @override
  String get msgc047ee32 => '마지막 백업 시간';

  @override
  String get msg917fd6ef => '내보낼 데이터가 없습니다.';

  @override
  String get sqlite => 'SQLite 데이터베이스 리더';

  @override
  String get msg03a0d224 => '테이블 구조';

  @override
  String get sql => 'SQL 콘솔';

  @override
  String get msge2f0fe67 => '데이터베이스를 열 수 없습니다';

  @override
  String get msg8bb11da4 => '이 데이터베이스에서 테이블을 찾을 수 없습니다.';

  @override
  String get msg7796aa3e => '행 검색...';

  @override
  String get msg15f26697 => '행을 찾을 수 없습니다';

  @override
  String get msg0eaa935b => '구조 세부 정보가 로드되지 않았습니다.';

  @override
  String get sql1 => 'SQL 편집기';

  @override
  String get select => 'SELECT 템플릿';

  @override
  String get csv => '결과를 CSV로 내보내기';

  @override
  String get select1 => 'SELECT 쿼리를 실행하여 결과를 확인하세요.';

  @override
  String get msgd1ad9002 => '쿼리 실행 오류.';

  @override
  String targetpath(Object targetPath) {
    return '경로 복사됨: $targetPath';
  }

  @override
  String get msg6ed14da7 => '하위 폴더';

  @override
  String get msgcd0b9aca => '선택 삭제';

  @override
  String get msgee14ee27 => '이 항목을 삭제하시겠습니까?';

  @override
  String filenamecreatedname(Object createdName, Object fileName) {
    return '\"$fileName\"이(가) 이미 존재하여 \"$createdName\"이(가) 생성되었습니다.';
  }

  @override
  String foldernamecreatedname(Object createdName, Object folderName) {
    return '\"$folderName\"이(가) 이미 존재하여 \"$createdName\"이(가) 생성되었습니다.';
  }

  @override
  String get msgbd165c40 => '새 빈 텍스트 문서 만들기';

  @override
  String get msg68ac91eb => '새 압축 파일';

  @override
  String get msg881f6a80 => '현재 폴더 내용 압축';

  @override
  String get msg97301f64 => '보기 및 정렬 옵션';

  @override
  String get msg829cb1dd => '목록 보기';

  @override
  String get msg0a4ebb8d => '크기 및 간격 옵션';

  @override
  String get msg88062f93 => '아이콘 및 폴더 크기';

  @override
  String get msga7c781f5 => '크기 및 간격';

  @override
  String get msga2946a1a => '정렬 기준';

  @override
  String get za => '이름 (Z-A)';

  @override
  String get msg2e2a26bb => '크기 (큰 순)';

  @override
  String get msgf437ace4 => '이 폴더만';

  @override
  String get msg551f98ba => '이 디렉토리에는 파일이나 하위 폴더가 없습니다.';

  @override
  String get ui_favorites => '즐겨찾기';

  @override
  String get ui_favorites_swipe_hint => '화면 하단에서 위로 스와이프하여 즐겨찾기를 엽니다';

  @override
  String get ui_pin_browse_bar => '작업 표시줄 고정';

  @override
  String get ui_pin_browse_bar_hint => '스크롤할 때 하단 작업 표시줄을 자동으로 접지 않고 계속 표시합니다';

  @override
  String get ui_favorites_reorder_hint => '항목을 길게 눌러 순서를 변경할 수 있습니다';

  @override
  String get ui_connection_reorder_hint => '카드를 길게 눌러 순서를 변경할 수 있습니다';

  @override
  String get ui_new_favorite => '즐겨찾기에 추가';

  @override
  String get ui_bookmark_this_page => '이 페이지 즐겨찾기';

  @override
  String get ui_favorite => '즐겨찾기';

  @override
  String msg_favorited(Object name) {
    return '$name 즐겨찾기 추가됨';
  }

  @override
  String get ui_add_to_favorites => '즐겨찾기에 추가';

  @override
  String get ui_group => '그룹';

  @override
  String get ui_new_group => '새 그룹';

  @override
  String get ui_group_name => '그룹 이름';

  @override
  String get ui_default_group => '기본값';

  @override
  String get ui_add => '추가';

  @override
  String get ui_edit_favorite => '즐겨찾기 편집';

  @override
  String get ui_add_favorite => '즐겨찾기 추가';

  @override
  String get ui_select_group => '그룹 선택';

  @override
  String get ui_save => '저장';

  @override
  String get ui_rename_group => '그룹 이름 바꾸기';

  @override
  String get ui_delete_group => '그룹 삭제';

  @override
  String msg_delete_group_confirm(Object name) {
    return '그룹 «$name»을(를) 삭제하면 포함된 모든 즐겨찾기도 삭제됩니다. 되돌릴 수 없습니다.';
  }

  @override
  String get msg_please_enter_path => '경로를 입력하세요';

  @override
  String get msg_please_enter_name => '이름을 입력하세요';

  @override
  String get msg_please_enter_group_name => '그룹 이름을 입력하세요';

  @override
  String get msg_favorite_exists => '이 경로는 이미 즐겨찾기에 있습니다';

  @override
  String get msg4dfc167a => '이 폴더에 사용자 정의 정렬 활성화';

  @override
  String get msge4c84f81 => '바로가기 추가';

  @override
  String get msgd730e478 => '시스템 루트';

  @override
  String get msg35546526 => '네트워크 연결';

  @override
  String get msg67a6ea5e => '네트워크 연결 추가';

  @override
  String get msgcc51d6c2 => '연결 제거';

  @override
  String get msg6e0f9cef => '홈 카테고리';

  @override
  String get msge9691076 => '빈 폴더';

  @override
  String get msg17093362 => '작업 취소';

  @override
  String get msg681c0f39 => '전체 검색';

  @override
  String get msg0c36f64f => '문서만';

  @override
  String get msg26b041dd => '오디오만';

  @override
  String get msge632ba85 => '압축 파일만';

  @override
  String label(Object label) {
    return '$label 필터가 활성화되었습니다';
  }

  @override
  String get msg0e77af8a => '숨겨진 폴더';

  @override
  String e11(Object e) {
    return '로드 오류: $e';
  }

  @override
  String get msg5937f822 => '(빈 슬라이드)';

  @override
  String get msg360d0b37 => '성공적으로 저장되었습니다 ✓';

  @override
  String get pdf => 'PDF 표시 설정';

  @override
  String get msg09c933bf => '크고 복잡하거나 스캔된 문서의 렌더링 성능을 최적화합니다.';

  @override
  String get msg701a85d4 => '표준 모드';

  @override
  String get msg2722d1a7 => '텍스트 문서에 적합';

  @override
  String get msgb2b08d54 => '브로셔 및 사진에 적합';

  @override
  String get msg8b519c02 => '페이지 레이아웃';

  @override
  String get msg7f2cd152 => '연속 (세로 스크롤 목록)';

  @override
  String get msg151ea324 => '스크롤 방향';

  @override
  String get msg7d45ded6 => '세로 (위에서 아래로 스크롤)';

  @override
  String get msg176ef589 => '텍스트 선택 활성화';

  @override
  String get msg864f8706 => '비활성화하면 페이지 렌더링 속도가 크게 향상되고 스크롤 지연이 제거됩니다.';

  @override
  String get msgd28847a2 => '새 문서';

  @override
  String get msg3007c452 => '더 많은 옵션';

  @override
  String get msg452dba7c => '자동 줄 바꿈';

  @override
  String get msgc31f9440 => '줄 번호 표시';

  @override
  String get msg1d93c30b => '다른 앱으로 열기';

  @override
  String get msgace80573 => '(빈 파일)';

  @override
  String get msg030f48bd => '앱으로 열기';

  @override
  String get msgfd96af00 => '공유 기능 coming soon';

  @override
  String get ui_share => '공유';

  @override
  String get ftp1 => 'FTP 서버가 성공적으로 중지되었습니다';

  @override
  String ftpe(Object e) {
    return 'FTP 서버 시작 오류: $e';
  }

  @override
  String get msg5c202e56 => '구성을 변경하기 전에 서버를 중지해 주세요';

  @override
  String get msgfca29cb3 => '포트 변경';

  @override
  String get msg8a0b5bf5 => '잘못된 포트 번호';

  @override
  String get msg3bce2199 => '사용자 이름 설정';

  @override
  String get msg0b62b5ce => '사용자 이름은 비워둘 수 없습니다';

  @override
  String get ftp2 => 'FTP 서버';

  @override
  String get msg5ab96a6d => '설정을 편집하기 전에 서버를 중지해 주세요';

  @override
  String get msgc400f106 => '디렉토리 변경';

  @override
  String get msgb5eb59fc => '사용자 설정';

  @override
  String get msg70c53afb => '익명 액세스';

  @override
  String get msg8e2021aa => '바로가기 만들기';

  @override
  String get msgd70e9bdf => '비활성';

  @override
  String get msg7ae644e4 => '네트워크 상태';

  @override
  String get msg5d57821d => '서버 주소';

  @override
  String get msgfefea1b3 => '홈 디렉토리';

  @override
  String get msg124d9054 => '숨겨진 파일 표시';

  @override
  String get tlsftp => '명시적 TLS 기반 보안 FTP 연결';

  @override
  String get msg1f4c1042 => '폴더';

  @override
  String get msgf2ef53c0 => '이 폴더에서 검색...';

  @override
  String get msgfff96ede => '더 많은 작업';

  @override
  String get msg88e45bb8 => '저장소 검색';

  @override
  String query(Object _query) {
    return '\"$_query\"에 대한 검색 결과가 없습니다';
  }

  @override
  String get msge109d1ea => '대시보드가 성공적으로 새로고침되었습니다';

  @override
  String get msg05cea075 => '앱을 종료하려면 다시 누르세요';

  @override
  String get msg7498c202 => '앱 종료';

  @override
  String get msg03247b17 => '정말 종료하시겠습니까? 뒤로를 다시 누르거나 종료를 탭하여 앱을 닫으세요.';

  @override
  String get msg354c1c9a => '대시보드 새로고침';

  @override
  String get msg19021d08 => '사용자 정의 빠른 카테고리';

  @override
  String get html => 'HTML 미리보기';

  @override
  String get msgfba1f416 => '폴더 이름 입력';

  @override
  String get msg33b0b21c => '폴더 선택';

  @override
  String get msgff3200cc => '선택 해제';

  @override
  String get msg4614630a => '폴더가 비어 있습니다';

  @override
  String get msg5dc1fa7b => '이 폴더 사용';

  @override
  String get selectStorageDrive => '저장 드라이브 선택';

  @override
  String get markdown => 'Markdown 미리보기';

  @override
  String get items => '항목';

  @override
  String count1(Object count) {
    return '선택한 $count개 항목을 삭제하시겠습니까?';
  }

  @override
  String count2(Object count) {
    return '$count개 항목이 성공적으로 삭제되었습니다';
  }

  @override
  String pastedcountdestdir(Object destDir, Object pastedCount) {
    return '$pastedCount개 항목이 $destDir에 붙여넣기 되었습니다';
  }

  @override
  String get msgfadbb0bc => '공유할 파일이 없습니다.';

  @override
  String get msg3ad97542 => '이름을 바꿀 물리적 파일을 찾을 수 없습니다';

  @override
  String get msg1303e638 => '수정 시간';

  @override
  String get prop_created => '생성 시간';

  @override
  String get msg5bab3781 => '미디어 정보';

  @override
  String get msg880a18f3 => '선택된 항목';

  @override
  String get msgea9ecb93 => '총 크기';

  @override
  String get msg5556baa3 => '길게 눌러 다른 앱으로 열기';

  @override
  String get msg631cd220 => '삭제 확인';

  @override
  String name(Object name) {
    return '$name 삭제됨';
  }

  @override
  String get msgcd8264f1 => '위치 표시';

  @override
  String get msg2a4cfb07 => '다른 앱으로 열기';

  @override
  String get msg8bf52387 => '파일을 찾을 수 없거나 공유할 수 없습니다.';

  @override
  String get msg419be096 => '여기에 붙여넣기';

  @override
  String get msg5093bc80 => '최신순';

  @override
  String get msgbc74b5a8 => '날짜별';

  @override
  String get msgef7ae768 => '최신순 (월별 그룹화)';

  @override
  String get msgb8140039 => '오래된 순 (월별 그룹화)';

  @override
  String ui_month_group_header(int year, int month) {
    return '$year년 $month월';
  }

  @override
  String get msg424a0110 => '알 수 없는 날짜';

  @override
  String get msgb19671d6 => '모든 항목';

  @override
  String get msg11fea612 => '날짜 및 시간';

  @override
  String get msg12e86877 => '파일 크기 / 항목 수';

  @override
  String get msg7908038f => '없음 / 숨김';

  @override
  String get msg9136d4dc => '오른쪽에 추가 정보를 표시하지 않음';

  @override
  String get msg84986f91 => '마지막 수정 날짜 및 시간 표시';

  @override
  String get msgfc000737 => '파일은 크기를, 폴더는 항목 수를 표시';

  @override
  String get msg83de16cc => '후행 정보 스타일 선택';

  @override
  String get msgaa2a18a1 => '세 개 점 액션 버튼이 숨겨졌을 때 파일 및 폴더 오른쪽에 표시할 항목을 선택합니다.';

  @override
  String get msg26e4c5d6 => '주소 표시줄 표시';

  @override
  String get windows1 =>
      '파일 목록 상단에 현재 경로의 빵크럼 탐색 표시줄을 표시하며, 원하는 상위 폴더를 눌러 이동할 수 있습니다';

  @override
  String get msg74e86197 => '이미지/비디오 바로가기를 폴더(갤러리)에서 바로 엽니다';

  @override
  String get msga1fbf3c6 => 'Android 내비게이션 바 숨기기';

  @override
  String get msg02dddc02 => '화면 공간을 최대화하기 위해 하단 내비게이션 바 숨기기 (위로 스와이프하여 표시)';

  @override
  String get msg50923c95 => '저장된 모든 \'다른 앱으로 열기\' 연결 초기화';

  @override
  String get msg6fdc09ac => '\'다른 앱으로 열기\' 대화 상자 건너뛰기';

  @override
  String get msg0a4b0442 => '앱 선택 대화 상자를 건너뛰고 기본 뷰어로 파일을 직접 엽니다';

  @override
  String get msge1157984 => '시작 시 카테고리 또는 탐색 페이지를 선택합니다';

  @override
  String get msgae1854a2 => '두 손가락으로 좌우 스와이프하여 분류/탐색 페이지를 전환하거나 서랍을 엽니다';

  @override
  String get msg11b1ec65 => '탐색 페이지에 작업 모음(뒤로, 앞으로, 새로 만들기, 탭 복제, 위로) 표시';

  @override
  String get msg7e7765b6 => '마침표(.)로 시작하는 시스템 파일 및 폴더 표시(카테고리 페이지에도 적용)';

  @override
  String get msg86f3d70f => '폴더 및 파일 수 헤더 표시';

  @override
  String get msg40e9c325 => '저장소 헤더 아래에 총 폴더 및 파일 수 표시';

  @override
  String get ampm24 => '12시간(오전/오후) 및 24시간 시간 형식 전환';

  @override
  String get msg25ee6612 => '목록에서 시간 및 날짜 숨기기';

  @override
  String get msg337359a6 => '파일 및 폴더의 수정 날짜 및 시간을 완전히 숨기기';

  @override
  String get msga517863e => '디렉토리의 총 파일 및 폴더 수를 계산하고 표시';

  @override
  String get msg59a24fcb => '디렉토리의 모든 파일 총 크기를 계산하고 표시 (목록 성능에 영향을 줄 수 있음)';

  @override
  String get msg309e2a28 => '상단 또는 하단에 탐색 막대 표시';

  @override
  String get msge34c23ff => '상단';

  @override
  String get msg3341e3ed => '탐색 모음이 페이지 상단에 표시됩니다';

  @override
  String get msg8c414b06 => '하단';

  @override
  String get msg5d2c8e7f => '탐색 모음이 페이지 하단에 표시됩니다';

  @override
  String get msg9b7639ac => '탐색 및 미디어 페이지의 선택 액션 바에 아이콘만 표시';

  @override
  String get msgdd69671b => '뒤로 갈 때 나간 폴더를 짧게 깜빡이고 스크롤';

  @override
  String get msg57736228 => '일반 파일 아이콘 대신 실제 이미지 및 비디오 썸네일 표시';

  @override
  String get msg1eda8a50 => '파일 이름이 3줄로 줄바꿈되도록 허용 (잘리지 않음)';

  @override
  String get msgc7196afd => '폴더 및 파일 옆의 세 개 점 메뉴 버튼 숨기기';

  @override
  String get msgad54815d => '파일을 길게 눌러 드래그: 같은 저장소에서는 이동, 다른 저장소에서는 복사';

  @override
  String get msg5dff8f2d => '파일을 놓을 때 복사/이동 옵션 팝업 표시';

  @override
  String get msg4b0a7063 => '여러 폴더를 별도의 탭에서 열어 빠르게 탐색할 수 있도록 허용';

  @override
  String get msgf04ac00d => '두 개의 디렉토리를 나란히 탐색하고 파일을 쉽게 전송';

  @override
  String get msgd1591ba4 => '앱 시작 시 마지막으로 탐색한 폴더 열기';

  @override
  String get msg25792550 => '삭제된 파일 및 폴더를 영구 삭제 대신 숨겨진 휴지통으로 이동';

  @override
  String get msg1b9633fe => '테마 색상 / 다이내믹 테마';

  @override
  String get msg64db4c2d => '폴더 아이콘 스타일';

  @override
  String get msgece44aa5 => '앱 드로어 버튼 스타일';

  @override
  String get amoled1 => 'AMOLED 순정 블랙 모드';

  @override
  String get amoled2 => '다크 모드에서 AMOLED 화면에 순정 블랙 배경 사용';

  @override
  String get msg5228b59f => '앱 타이포그래피 / 글꼴';

  @override
  String get msge7d18d73 => '사용자 정의 바로가기';

  @override
  String get msg036fe6a4 => '빠른 카테고리 항목 재배치 및 표시 전환';

  @override
  String get msgead3e5c5 => '설정 검색...';

  @override
  String get msg2590095f => '설정 카테고리';

  @override
  String get msgfdae44c3 => '일반 및 동작';

  @override
  String get msgeae34685 => '기본 화면, 내비게이션 컨트롤 및 바로가기';

  @override
  String get msg91b228b8 => '테마, 앱 아이콘, 폴더 스타일 및 타이포그래피';

  @override
  String get msgad6e8bb8 => '파일 탐색기 옵션';

  @override
  String get msg8ddc4963 => '주소 표시줄, 숨겨진 파일, 탭 및 드래그 앤 드롭';

  @override
  String get msg45db4e2a => '폴더 크기, 항목 수 및 시간/날짜 형식';

  @override
  String get msg09ca4d86 => '기본 갤러리 보기 및 썸네일 미리보기';

  @override
  String get msgeb3693fb => '열기 작업 및 기본 뷰어 구성';

  @override
  String get msg3a6a39ae => '휴지통 토글 및 자동 삭제 기간';

  @override
  String get msg9edfaff3 => '모든 앱 설정 백업 또는 복원';

  @override
  String get msg99c9cc56 => '다른 키워드로 검색해 보세요';

  @override
  String get msga432d127 => '기본 홈 페이지';

  @override
  String get msg226fc6ae => '카테고리 페이지';

  @override
  String get msgd48a082d => '두 손가락 스와이프로 페이지 전환';

  @override
  String get msgaac01f32 => '한 손가락 스와이프';

  @override
  String get msg59c7debc => '마지막으로 연 폴더 기억';

  @override
  String get msgce732d8a => '하단 바의 텍스트 레이블 숨기기 (홈/탐색) - 더 깔끔하고 간결한 모양';

  @override
  String get msg1cfeaace => '파일 탐색기 및 내비게이션';

  @override
  String get msgd33e3082 => '나간 폴더 강조 표시';

  @override
  String get msga4333788 => '미디어 및 기본 작업';

  @override
  String get msg20c87c8e => '기본 갤러리 선호 보기';

  @override
  String get msg72b1f919 => '모든 기본 뷰어 선택이 초기화되었습니다';

  @override
  String get msge99f4762 => '휴지통 활성화';

  @override
  String get msg2c8a394a => '탐색 페이지';

  @override
  String get msg2c3c5a35 => '아이콘 모양';

  @override
  String get msg267fcd86 => '3일마다';

  @override
  String get msg9104c0c5 => '2주마다';

  @override
  String days(Object days) {
    return '$days일마다';
  }

  @override
  String get msg673ad9d4 => '원격 서버 캐시가 삭제되었습니다';

  @override
  String get msgd9f142c4 => '캐시 자동 정리';

  @override
  String get msg5472ef41 => '네트워크 서버에서 다운로드한 캐시 파일을 즉시 삭제';

  @override
  String get msgac7687d9 => '원격 서버 캐시 파일 디렉토리 탐색';

  @override
  String get msg_remote_thumb_cache => '원격 미디어 썸네일';

  @override
  String get msg_zip_thumb_cache => '압축 파일 내 썸네일';

  @override
  String get msg_temp_download_cache => '임시 다운로드 파일';

  @override
  String get msg_public_cache_dir => '공용 저장소 진단 디렉터리';

  @override
  String get msg_cache_dir_private_hint =>
      'App-private cache is automatically reclaimed by the system when storage is low. Tap \"Clear now\" to wipe all caches and regenerate them.';

  @override
  String get msg225f6249 => '네트워크 서버의 이미지 및 비디오 썸네일 미리보기 표시';

  @override
  String get materialyou => 'Material You (다이내믹 배경화면 색상)';

  @override
  String get msg05cff3ad => '생생한 오렌지';

  @override
  String get msg5ed35657 => '로얄 퍼플';

  @override
  String get msge74a7283 => '앰버 골드';

  @override
  String get msg3904ba87 => '사이버 핑크';

  @override
  String get msgd58d230a => '사파이어 블루';

  @override
  String get msg508b005e => '라임 그린';

  @override
  String get msgefdde083 => '선셋 피치';

  @override
  String get msg628e73a9 => '기본 블루 (시그니처 블루)';

  @override
  String get msg8244d240 => '클래식 솔리드';

  @override
  String get msgf08d9b15 => '모던 라운드';

  @override
  String get msge5fba3dd => '스타 스페셜';

  @override
  String get msgfe4254dc => '문서 프래그먼트';

  @override
  String get msg84719fd5 => '미니멀 아웃라인';

  @override
  String get zenfile4 => '점선 아웃라인';

  @override
  String get vuesax => '카테고리 그리드 / Vuesax 그리드';

  @override
  String get msg5dc988f4 => '햄버거 메뉴 / 클래식 메뉴';

  @override
  String get msgd06ba04f => 'M3 익스프레시브 1';

  @override
  String get msg5090469e => 'M3 익스프레시브 2';

  @override
  String get d => 'M3 익스프레시브 3';

  @override
  String get msg67836b24 => '미니멀';

  @override
  String get msgf08c8dc4 => '글래스모피즘';

  @override
  String get msgdesign6 => '사이버펑크';

  @override
  String get msgdesign7 => '뉴모피즘';

  @override
  String get msgdesign8 => '클래식 2';

  @override
  String get msgdesign9 => '클래식 3';

  @override
  String get msgdesign10 => '사용자 디자인 1';

  @override
  String get msgdesign11 => '사용자 디자인 2';

  @override
  String get msg7372dc9f => '사용자 정의 아이콘';

  @override
  String get msg3004e40a => '기본 로고 (내추럴 젠)';

  @override
  String get msgc540e940 => '도트 매트릭스 & 산세리프';

  @override
  String get msg00ea5776 => 'Ofit 모던 산세리프';

  @override
  String get msg7bdbfaa5 => 'Jienao 테크 모노스페이스';

  @override
  String get msgdcb4082d => '몬트 어반 산세리프';

  @override
  String get msg9d7001d9 => '사용자 정의 가져온 글꼴';

  @override
  String get msgc2f5e9e4 => '시그니처 기본';

  @override
  String get msg6a7c758f => '안 함 (자동 삭제 비활성화)';

  @override
  String days1(Object days) {
    return '$days일 후';
  }

  @override
  String get msgfe76ae54 => '앱 실행 시 표시할 기본 페이지를 선택합니다';

  @override
  String get msg8af2412a => '시작 시 빠른 카테고리 페이지 표시';

  @override
  String get msg245c3258 => '시작 시 파일 탐색 페이지 표시';

  @override
  String get msg4439669d => '두 손가락으로 좌우 스와이프하여 분류/탐색 페이지를 전환하거나 서랍을 엽니다';

  @override
  String get msg46978666 => '한 손가락 스와이프로 카테고리/탐색 페이지 전환 또는 드로어 열기';

  @override
  String get msgbc9bf336 => '두 손가락 스와이프';

  @override
  String get msg563871d3 => '두 손가락 스와이프로 카테고리/탐색 페이지 전환 또는 드로어 열기';

  @override
  String get msgca71ac0c => '테마 색상 선택';

  @override
  String get msg732630c1 => '폴더 아이콘 스타일 선택';

  @override
  String get msgf9224d98 => '드로어 버튼 스타일 선택';

  @override
  String get msgc337ecfa => '카테고리 아이콘 모양 선택';

  @override
  String get msgf18bc3d9 => '앱 런처 아이콘';

  @override
  String get logo =>
      '앱 런처 아이콘에 사용할 사용자 정의 로고를 선택하세요. 일부 런처에서 업데이트에 몇 초가 걸릴 수 있습니다.';

  @override
  String get msg64a6476a => '기본';

  @override
  String get app_icon_classic2 => '클래식 2';

  @override
  String get app_icon_classic3 => '클래식 골드';

  @override
  String get app_icon_cyberpunk => '사이버펑크';

  @override
  String get app_icon_glassmorphism => '글래스모피즘';

  @override
  String get app_icon_m3_expressive => 'M3 익스프레시브';

  @override
  String get app_icon_minimal_flat => '미니멀 플랫';

  @override
  String get app_icon_neumorphism => '뉴모피즘';

  @override
  String get app_icon_classic4 => '클래식 4';

  @override
  String get app_icon_3d_gradient => '3D 그라데이션';

  @override
  String get app_icon_glossy_blue => '글로시 블루';

  @override
  String get app_icon_paper_gray => '페이퍼 그레이';

  @override
  String get app_icon_metal_frost => '무광 메탈';

  @override
  String get app_icon_blue_folder => '파란 폴더';

  @override
  String get app_icon_blue_gold => '딥 블루 골드';

  @override
  String get app_icon_blue_folder_white => '블루 화이트 폴더';

  @override
  String get app_icon_blue_folder_gradient => '그라데이션 블루 폴더';

  @override
  String get app_icon_deep_blue_gold => '딥 블루 골드 폴더';

  @override
  String get app_icon_sunset_zf => '선셋 퍼플';

  @override
  String title(Object title) {
    return '앱 아이콘이 $title(으)로 전환되었습니다';
  }

  @override
  String get msgad76161f => '사용자 정의 아이콘 선택';

  @override
  String get pngjpgwebp => '이미지 파일을 선택하세요 (PNG/JPG/WEBP)';

  @override
  String get msgb06c5c34 => '사용자 정의 아이콘이 적용되었습니다';

  @override
  String e12(Object e) {
    return '사용자 정의 아이콘 적용 실패: $e';
  }

  @override
  String get msg375c9eb8 => '원시 미니멀리스트 기하학 스타일';

  @override
  String get msg817e321b => '하이테크 레트로 도트 매트릭스 제목 + 깔끔한 본문';

  @override
  String get msg3c2a24cc => '초부드러운 미니멀리스트 프리미엄 기하학 미학';

  @override
  String get msg978f8d11 => '깔끔하고 미래지향적인 개발자 모노스페이스 스타일';

  @override
  String get msg93b657aa => '볼드하고 모던하며 눈에 띄는 타이포그래피';

  @override
  String get msg9db40ad6 => '불러온 사용자 정의 글꼴 파일';

  @override
  String get zenfile5 => '아름다운 글꼴을 선택하여 ZenFile의 전체적인 시각적 테마를 사용자 정의하세요';

  @override
  String get msg7372efa5 => '사용자 정의 글꼴 파일 교체';

  @override
  String get msg3186839b => '선택한 글꼴 파일을 로드하지 못했습니다.';

  @override
  String get opentypeotftruetypettf =>
      '유효한 OpenType(.otf) 또는 TrueType(.ttf) 글꼴 파일을 선택하세요.';

  @override
  String get msgcf42dedc => '사용자 정의 글꼴 제거';

  @override
  String get msg2b9abfaa => '사용자 정의 글꼴이 제거되었습니다.';

  @override
  String get msgfdef8c23 => '7일';

  @override
  String get msg25436ba3 => '15일';

  @override
  String get msg85e7f60c => '30일 (권장)';

  @override
  String get msgd61e706f => '안 함 (수동 정리)';

  @override
  String get msgf0ef894a => '휴지통 자동 삭제 기간';

  @override
  String get msg1200d6b7 => '휴지통의 항목은 이 기간 후 영구적으로 삭제됩니다.';

  @override
  String get msg432fbb31 => '연결 삭제';

  @override
  String msgdeleteconn(Object name) {
    return '\"$name\"을(를) 삭제하시겠습니까?';
  }

  @override
  String get msg3358aa10 => '연결 추가';

  @override
  String get msgc9c900d0 => '아직 원격 연결이 없습니다';

  @override
  String get ftpsftpwebdavsmb1 => 'FTP, SFTP, WebDav 또는 SMB 연결 추가';

  @override
  String e13(Object e) {
    return '연결 실패: $e';
  }

  @override
  String get msgb5bc0bf1 => '호스트 주소 확인 중...';

  @override
  String get msgc3d4e5f6 => '포트 상태 확인 중...';

  @override
  String get msg3005ba4d => '자격 증명 확인 중...';

  @override
  String get msgab36a8c6 => '저장소 볼륨 마운트 중...';

  @override
  String name1(Object name) {
    return '\"$name\"이(가) 성공적으로 추가되었습니다!';
  }

  @override
  String connectedtype(Object name) {
    return '\"$name\"이(가) 성공적으로 연결되었습니다!';
  }

  @override
  String get msgdf434415 => '시스템 앱 비활성화됨';

  @override
  String get documentsui => '기기에 기본 시스템 파일/문서 앱(DocumentsUI)이 활성화되어 있지 않습니다,';

  @override
  String get androidnn => 'Android에서 디렉토리를 선택하고 마운트하려면 이 기능이 필요합니다.\n\n';

  @override
  String get saf_enable_docs => '또는 활성화하여 SAF 디렉터리 기능을 사용하세요.';

  @override
  String get msgb2af4e30 => '기기 설정에서 \'파일\' 또는 \'문서\' 시스템 앱이 비활성화되어 있는지 확인하세요,';

  @override
  String safe(Object e) {
    return 'SAF 폴더 요청 실패: $e';
  }

  @override
  String get msg65c7ecb6 => '연결 이름을 입력하세요';

  @override
  String get msg69e3963c => '서버 주소/호스트 이름을 입력하세요';

  @override
  String get msgce1ec2ce => '원격 연결';

  @override
  String get msg25557d1f => '표준 파일 전송 프로토콜';

  @override
  String get ssh => 'SSH 보안 파일 전송 서버';

  @override
  String get http => 'HTTP 웹 분산 저작';

  @override
  String get androidsd => 'Android 저장소 액세스 프레임워크 (SD 카드 / 외부 저장소)';

  @override
  String get msg8486035b => '네트워크 서비스 선택';

  @override
  String get naszenfile => '원격 서버 또는 NAS 공유를 ZenFile 저장소 목록의 동적 드라이브로 마운트합니다.';

  @override
  String selectedtype(Object _selectedType) {
    return '$_selectedType 설정';
  }

  @override
  String get msg5c808d9a => '이 네트워크 저장소 볼륨을 연결하기 위해 연결 정보를 입력하세요.';

  @override
  String get nas => '예: 사무실 NAS, 홈 공유';

  @override
  String get dav => '예: 192.168.1.100 또는 192.168.1.100/dav';

  @override
  String get naslocal => '예: 192.168.1.100 또는 nas.local';

  @override
  String get dav1 => '예: /dav 또는 /';

  @override
  String get anonymousadmin => '예: anonymous 또는 admin';

  @override
  String get msgeec70cd2 => '비밀번호 (선택 사항)';

  @override
  String get msgf1fa9d44 => '마운트 포인트 생성 중...';

  @override
  String selectedtype1(Object _selectedType) {
    return '잠시만 기다려 주세요, $_selectedType 서버에 안정적인 연결을 설정하고 있습니다.';
  }

  @override
  String e14(Object e) {
    return '항목 복원 오류: $e';
  }

  @override
  String e15(Object e) {
    return '항목 삭제 오류: $e';
  }

  @override
  String get msg62187f1b => '휴지통의 모든 항목을 영구적으로 삭제하시겠습니까? 이 작업은 되돌릴 수 없습니다.';

  @override
  String get msg8cd6bc18 => '휴지통 비우기';

  @override
  String get msga4dfc0c6 => '휴지통이 성공적으로 비워졌습니다';

  @override
  String get msg07d80ac5 => '삭제된 파일 검색 중...';

  @override
  String get msg96d2b75f => '영구 삭제';

  @override
  String get msg0d824a24 => '휴지통이 비어 있습니다';

  @override
  String get msg4c478216 => '원래 위치';

  @override
  String get msgc44a57b6 => '텍스트 다운로드 중...';

  @override
  String get msgd6d8292d => '미디어 버퍼링 중...';

  @override
  String e16(Object e) {
    return '다운로드 실패: $e';
  }

  @override
  String get msg66d723c5 => '버퍼 시간 초과, 네트워크 연결을 확인하세요';

  @override
  String get msg53082c55 => '같은 위치에 붙여넣을 수 없습니다';

  @override
  String get msg108feeed => '복사 중...';

  @override
  String get msg2d4b44ec => '항목이 성공적으로 붙여넣기 되었습니다';

  @override
  String filenamee(Object e, Object fileName) {
    return '\"$fileName\" 업로드 실패: $e';
  }

  @override
  String newname(Object newName) {
    return '\"$newName\"(으)로 이름이 변경되었습니다';
  }

  @override
  String get msg4b342999 => '항목 삭제';

  @override
  String e17(Object e) {
    return '삭제 실패: $e';
  }

  @override
  String get msg79d7fef7 => '새 원격 폴더';

  @override
  String get msga98473f2 => '폴더 이름';

  @override
  String e18(Object e) {
    return '폴더 생성 실패: $e';
  }

  @override
  String get msg5ca05a9b => '원격 디렉토리';

  @override
  String get msga636c09d => '로컬 기기로 복사';

  @override
  String get msga4c461a4 => '파일을 로컬 클립보드에 다운로드';

  @override
  String get msg425502fa => '다운로드 후 서버에서 삭제';

  @override
  String get msgc2b9f4b9 => '루트 디렉토리';

  @override
  String get msg2f7cd487 => '로컬 클립보드를 서버에 업로드';

  @override
  String get msg905c34fa => '원격 클립보드 붙여넣기';

  @override
  String get msg8439c155 => '연결이 끊어졌습니다';

  @override
  String get msgda43df27 => '연결 재시도';

  @override
  String get msga21f6ab1 => '빈 디렉토리';

  @override
  String get msge1c538b8 => '클립보드 내용을 여기에 업로드';

  @override
  String e19(Object e) {
    return '다운로드 실패: $e';
  }

  @override
  String get msg50eaf94d => '삭제 확인';

  @override
  String get msgcb0da17b => '삭제 중...';

  @override
  String get msg4805c385 => '앱 관리';

  @override
  String get msg93bc1f09 => '목록 새로고침';

  @override
  String get msg32e490fe => '설치된 사용자 앱';

  @override
  String get apk2 => '백업된 APK';

  @override
  String get msg8936ded6 => '패키지 이름 또는 앱 이름 검색...';

  @override
  String get msgd8b3fc58 => '크기순 정렬';

  @override
  String get msgbe1399f0 => '알파벳순 정렬';

  @override
  String get msg9ad67f11 => '백업 날짜순 정렬';

  @override
  String get msgb0681bd4 => '정확한 저장소 계산';

  @override
  String get msg34cd846c => '사용량 접근 권한 부여';

  @override
  String get msga22ddaae => '저장소 분석';

  @override
  String get msgaae779d4 => '저장소 다시 스캔';

  @override
  String get msg7ae97495 => '기기 저장소 스캔 중';

  @override
  String get msga5e5bf71 => '총 저장소';

  @override
  String get msg652be256 => '카테고리별 분류';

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
  String get ui_backup_success => '설정이 ZenFile/Backups/Settings/에 백업되었습니다';

  @override
  String ui_backup_failed(Object error) {
    return '백업 실패: $error';
  }

  @override
  String get ui_restore_invalid_file => '유효한 .json 설정 백업 파일을 선택하세요';

  @override
  String get ui_restore_success => '설정이 성공적으로 복원되었습니다!';

  @override
  String ui_restore_failed(Object error) {
    return '복원 실패: $error';
  }

  @override
  String get msgeb3d7d70 => '앱 제거';

  @override
  String get msg6eb319a1 => '선택한 앱 백업 중...';

  @override
  String get msg7fbfdce6 => '앱을 찾을 수 없습니다';

  @override
  String get msg753cdb55 => '앱 실행';

  @override
  String get apk3 => 'APK 추출';

  @override
  String get apk4 => 'APK 추출 중…';

  @override
  String get apk5 => 'APK 추출 실패';

  @override
  String get apk6 => 'APK 파일 공유';

  @override
  String get copy_package_name => '패키지 이름 복사';

  @override
  String get msga0b18169 => '백업 파일 공유';

  @override
  String get msgb443cd06 => '백업 파일 삭제';

  @override
  String e20(Object e) {
    return '파일 로드 오류: $e';
  }

  @override
  String get ui_text_editor_unopenable =>
      '파일이 너무 크거나 바이너리 데이터여서 텍스트 편집기로 열 수 없습니다. 다른 방법으로 열어 주세요.';

  @override
  String get msg24c6ab0f => '파일이 성공적으로 저장되었습니다';

  @override
  String count3(Object count) {
    return '$count개 항목이 교체되었습니다';
  }

  @override
  String get msgffb01e5b => '일반 텍스트';

  @override
  String get msg7902d9c0 => '구문 선택';

  @override
  String get msgc856a077 => '찾기 / 바꾸기';

  @override
  String get msg7f2c95cd => '파일 저장';

  @override
  String get msg084e9388 => '줌 잠금 해제';

  @override
  String get msgf387265a => '자동 줄 바꿈: 켜기';

  @override
  String get msg1045ba75 => '자동 줄 바꿈: 끄기';

  @override
  String get msg96f0ad7d => '편집 잠금: 켜기';

  @override
  String get msg349ab61d => '편집 잠금: 끄기';

  @override
  String get msg0cee3cd1 => '줄 번호 숨기기';

  @override
  String selectedlanguage(Object _selectedLanguage) {
    return '구문 ($_selectedLanguage)';
  }

  @override
  String get msg0dac421f => '다음으로 바꾸기...';

  @override
  String get msg52709ae1 => '모두 바꾸기';

  @override
  String get msg4ecba8f6 => '탭';

  @override
  String e21(Object e) {
    return '금고 로드 오류: $e';
  }

  @override
  String get msg4828116a => '숨겨진 파일';

  @override
  String get msg3bf31dfe => '잠금을 해제하려면 비밀번호를 입력하세요';

  @override
  String get pin => '잠금을 해제하려면 PIN을 입력하세요';

  @override
  String get pin1 => '4자리 지갑 PIN을 설정하세요';

  @override
  String get pin2 => '4자리 PIN을 확인하세요';

  @override
  String get msgbb590f19 => '개인 금고';

  @override
  String get msgaa43fa46 => '모두 지우기';

  @override
  String get msgc16eed0e => '재생 속도';

  @override
  String get msg8f106217 => '컨트롤 잠금';

  @override
  String get msg1f41f25d => '반복 모드';

  @override
  String get msg4d2abc8c => '미디어 경로가 클립보드에 복사되었습니다.';

  @override
  String get http1 => '로컬 HTTP 공유 서버가 중지되었습니다.';

  @override
  String get msg2904d894 => '보안 프록시 릴레이 설정 중...';

  @override
  String get msga1b2c3d4 => '상위 폴더로 돌아가기';

  @override
  String get msga1b2c3d5 => 'Shizuku 설정 방법';

  @override
  String get msga1b2c3d6 => '저장소 권한 필요';

  @override
  String get msga1b2c3d7 => '권한 부여';

  @override
  String get msg_media_only_permission_title => '미디어 파일만 권한';

  @override
  String get msg_media_only_permission_desc =>
      '현재 미디어 파일 액세스 권한만 부여되었습니다. 파일 관리자의 이름 바꾸기, 잘라내기, 삭제 등의 기능을 정상적으로 사용할 수 없습니다. 전체 기능을 사용하려면 \"모든 파일 액세스\" 권한을 부여해 주세요.';

  @override
  String get msg_grant_full_storage_permission => '전체 저장소 권한 부여';

  @override
  String get msg_permission_request_title => '授权请求';

  @override
  String get msg_permission_request_desc =>
      '为了访问您设备上的文件，您需要手动为 ZenFile 授予[所有文件访问]权限，点击确定后进入设置界面，选择[ZenFile]并开启授权。';

  @override
  String get ui_open_settings => '설정 열기';

  @override
  String get ui_open_settings_desc =>
      '저장소 권한이 영구적으로 거부되었습니다. 시스템 설정에서 파일 관리 권한을 수동으로 부여하세요.';

  @override
  String get msg2c146598 => '인터넷 클라우드 터널 온라인! 임시 링크가 활성화되었습니다.';

  @override
  String get msg4a5d26f4 => '링크가 클립보드에 복사되었습니다!';

  @override
  String type(Object type) {
    return '다른 기기에서 스캔하여 $type을(를) 즉시 엽니다.';
  }

  @override
  String get msgc8390d74 => '웹 공유 센터';

  @override
  String get msg5345cdce => '인터넷 공유 링크';

  @override
  String get http2 => 'HTTP 로컬 공유 서버';

  @override
  String get wifi =>
      '같은 Wi-Fi의 다른 기기가 웹 브라우저를 통해 파일에 접근, 보기 및 스트리밍할 수 있도록 합니다.';

  @override
  String get msg73c512df => '서버 온라인 및 스트리밍 중';

  @override
  String get url1 => 'URL 복사';

  @override
  String get msg22b03c02 => 'QR 코드';

  @override
  String sharedir(Object shareDir) {
    return '공유 디렉토리: $shareDir';
  }

  @override
  String get msge6a29aa4 => '서버 유휴 중';

  @override
  String get wifi1 => '다른 기기가 같은 Wi-Fi 네트워크에 있는지 확인한 후 서버를 시작하세요.';

  @override
  String get msg974465c1 => '웹 서버 시작';

  @override
  String get msg27d5bd3c =>
      '보안 임시 공개 터널 링크를 생성합니다. 이 링크를 인터넷 어디에서나 누구와 공유하여 파일 크기에 상관없이 고속으로 다운로드할 수 있도록 하세요.';

  @override
  String get msg66a09a42 => '임시 공유 링크 (24시간 유효):';

  @override
  String get msg879058ce => '링크 복사';

  @override
  String get msg7ed199f8 => '연결된 브라우저 클라이언트';

  @override
  String get msgb77e4adf => '인터넷 다운로드 대기 중...';

  @override
  String get msga61778bc => '인터넷 공유가 활성화되지 않았습니다';

  @override
  String get msga3c80551 => '클라우드 공유 비활성화';

  @override
  String get msg6466e61e => '인터넷 공유 링크 활성화';

  @override
  String web_share_internet_failed(String error) {
    return '인터넷 공유 링크 활성화 실패: $error';
  }

  @override
  String ui_remote_load_failed(String error) {
    return '원격 디렉터리를 불러오지 못했습니다: $error';
  }

  @override
  String get msg67bd9375 => '처리 중...';

  @override
  String get msg3fa72416 => '파일 이름 변경 중...';

  @override
  String get msg7dbbef0e => '잠시만 기다려 주세요, 폴더 내용을 업데이트하고 있습니다';

  @override
  String get msg1a2d9a44 => '원래 이름 (%)';

  @override
  String get msgcb029197 => '순차 번호 (#)';

  @override
  String get msgb6d8a14f => '세 자리 순차 번호 (###)';

  @override
  String n(Object n) {
    return '확장자 없는 파일 이름 ($n)';
  }

  @override
  String de(Object de) {
    return '점이 포함된 확장자 ($de)';
  }

  @override
  String e22(Object e) {
    return '점 없는 확장자 ($e)';
  }

  @override
  String n1(Object N) {
    return '확장자가 포함된 전체 파일 이름 ($N)';
  }

  @override
  String get msg0e9dc63a => '이름 패턴';

  @override
  String get msg4a63edba => '확장자';

  @override
  String get msga420ad79 => '시작 번호';

  @override
  String get msg9857973d => '텍스트 찾기';

  @override
  String get msg1605701e => '다음으로 바꾸기';

  @override
  String get msgd35f80c8 => '내용 바꾸기';

  @override
  String get msg32c61dab => '이름 변경 미리보기';

  @override
  String get msg92642e0e => '편집으로 돌아가기';

  @override
  String get msgde88d67a => '파일이 이미 존재합니다';

  @override
  String get msge59e35b5 => '모든 남은 충돌에 적용';

  @override
  String get msg27dfaae5 => '둘 다 유지';

  @override
  String get msg6cfbf05d => '파일 이름 바꾸기';

  @override
  String get msg25f747ce => '압축 파일 만들기';

  @override
  String get msged5f808e => '압축 형식';

  @override
  String get mb => '분할 크기 (MB, 선택 사항)';

  @override
  String get msgac52af6a => '비워두면 단일 압축 파일 생성';

  @override
  String get msgdf2ef7f5 => '각 파일에 대해 별도의 압축 파일 생성';

  @override
  String get msgb52d4a73 => '새 탭';

  @override
  String get msg4e9c344a => '탭 복제';

  @override
  String get msg7716532d => '다른 탭 닫기';

  @override
  String get msgd78603eb => '두 번 탭하여 탭 닫기';

  @override
  String selectedcount(Object selectedCount) {
    return '$selectedCount개 항목';
  }

  @override
  String e23(Object e) {
    return '압축 파일 생성 실패: $e';
  }

  @override
  String get msgc4d7eece => '압축 파일 압축 해제';

  @override
  String get msgf15821d0 => '폴에 압축 해제';

  @override
  String get msg_extract_to => '압축 해제 위치…';

  @override
  String get ui_current_directory => '현재 폴';

  @override
  String get ui_custom_directory => '사용자 지정 폴';

  @override
  String get msgff69affd => '비밀번호 (암호화된 경우)';

  @override
  String get msg67eda5e6 => '모든 파일';

  @override
  String get msg8b2fcb31 => '이 디렉토리의 모든 파일 및 폴더 표시';

  @override
  String get pdfword => 'PDF, Word 문서, 스프레드시트, 텍스트 및 전자책';

  @override
  String get jpegpngwebp => 'JPEG, PNG, WebP 및 RAW 사진 형식';

  @override
  String get mp3wavaac => 'MP3, WAV, AAC 및 고음질 오디오';

  @override
  String get mp4mkvwebm => 'MP4, MKV, WebM 및 고해상도 비디오 클립';

  @override
  String get zip7zrar => 'ZIP, 7Z, RAR 및 기타 압축 파일';

  @override
  String get msg6d3e48cc => '일치하는 파일만 표시하도록 카테고리를 선택하세요';

  @override
  String e24(Object e) {
    return '원격 썸네일 로드 실패: $e';
  }

  @override
  String get msg32a1bd25 => '1개 항목';

  @override
  String count4(Object count) {
    return '$count개 항목';
  }

  @override
  String get msg9d69d7a0 => '파일 이동 중...';

  @override
  String get ui_transferring_files => '파일 전송 중';

  @override
  String get ui_time_remaining => '남음';

  @override
  String get zenfile6 => 'ZenFile 사용자 정의 네이티브 경험';

  @override
  String get built_in_zenfile_viewer => 'ZenFile 내장 뷰어';

  @override
  String get msg42be43e6 => '시스템 외부 앱';

  @override
  String get msgd1fca831 => '기기의 서드파티 앱으로 열기';

  @override
  String get msgdb75b769 => '한 번만';

  @override
  String get msg959429a5 => '기기 파일 탐색';

  @override
  String get msgc31116e3 => '새 연결 추가';

  @override
  String get msgf1d4ff50 => '사용자 정의';

  @override
  String get msg490ac572 => '고정된 바로가기가 없습니다. 사용자 정의를 탭하여 추가하세요.';

  @override
  String get msg445a43cb => '드래그 핸들(=)을 사용하여 홈 페이지 아이콘을 재배치하세요.';

  @override
  String get msg944d5ecd => '폴더/파일 바로가기 추가';

  @override
  String get msg4f356348 => '사용자 정의 경로';

  @override
  String get msg94733bec => '바로가기 삭제';

  @override
  String get msg5c29ad2f => '위치 복원';

  @override
  String get msg21de5dd7 => '사용자 정의 스캔 위치:';

  @override
  String get msg4bb81f99 => '추가된 사용자 정의 경로가 없습니다.';

  @override
  String get msgf544c399 => '10월';

  @override
  String get msgc0615eb3 => '12월';

  @override
  String get msg54355dd8 => '최근 파일';

  @override
  String get msgd5eac3a3 => '제한된 시스템 폴더';

  @override
  String get android11androiddataandroidobbzenfile =>
      'Android 11+에서는 앱 데이터를 보호하기 위해 Android/data 및 Android/obb 폴더에 대한 표준 접근을 제한합니다. 이 파일을 보고 수정하려면 ZenFile에 고급 권한이 필요합니다.';

  @override
  String get root => '루트 접근 사용 (슈퍼유저)';

  @override
  String get shizukuroot => 'Shizuku 접근 권한 부여 (루트 불필요)';

  @override
  String get fusebypass => '一键兼容访问';

  @override
  String selectedcount1(Object selectedCount) {
    return '$selectedCount개 항목 선택됨';
  }

  @override
  String selectedcount2(Object selectedCount) {
    return '$selectedCount개 항목을 삭제하시겠습니까? 이 작업은 취소할 수 없습니다.';
  }

  @override
  String get msga9b87614 => '선택된 항목의 고정이 해제되었습니다';

  @override
  String get msg84e4fac9 => '고정 해제';

  @override
  String get msg3be9abab => '크기 계산 중...';

  @override
  String get msg7704aa2c => '선택된 경로:';

  @override
  String label1(Object label) {
    return '$label이(가) 클립보드에 복사되었습니다';
  }

  @override
  String selectedcount3(Object selectedCount) {
    return '$selectedCount개 항목 선택됨';
  }

  @override
  String get msg8b73264b => '파일 (길게 눌러 다른 앱으로 열기 선택)';

  @override
  String get msgc5c0646c => '선택 항목 복사';

  @override
  String get msg8e6d4604 => '선택 항목 잘라내기';

  @override
  String get msg1058354c => '속성 및 정보';

  @override
  String usedstoragestr(Object usedStorageStr) {
    return '$usedStorageStr 사용됨';
  }

  @override
  String freestoragestr(Object freeStorageStr) {
    return '$freeStorageStr 사용 가능';
  }

  @override
  String get msgc823e21b => '탭 고정 해제';

  @override
  String get msg7d6c1284 => '일치하는 디렉토리 또는 파일을 찾을 수 없습니다';

  @override
  String path(Object path) {
    return '경로가 존재하지 않습니다: $path';
  }

  @override
  String get msg6cbbf7d9 => '절대 경로 입력...';

  @override
  String get msgf13fc21c => '원격';

  @override
  String get msg41e625d1 => '원격 연결 추가';

  @override
  String get msg8755e992 => '라이트 모드';

  @override
  String get msg1cf6fcd3 => '더 많은 설정';

  @override
  String get msgeef7e30c => '프리미엄 미디어 스위트';

  @override
  String msg2ad64aa7(Object urlString) {
    return '링크를 열 수 없습니다: $urlString';
  }

  @override
  String get msg30d17f96 => '주요 특징';

  @override
  String get msgaba638c4 => '금고 보안';

  @override
  String get msgd309e9ea => '서버 센터';

  @override
  String get msg4a5f936c => '연락처 및 공유';

  @override
  String get msg4d48a010 => 'ZenFile - 아름다운 파일 관리자';

  @override
  String get msg1f4c0192 => '작성자에게 커피 한 잔 사기';

  @override
  String get msg2eceaa85 => '작성자에게 후원하기';

  @override
  String get msg305734ce => '변경 이력';

  @override
  String get msg1c80891a => '탐색 페이지에 원격 파일 썸네일 미리보기 추가';

  @override
  String get msg212f8f9e => '원격 파일 열기/재생 불가 문제 수정';

  @override
  String get msgd0cf310e => '통합 원격 파일 캐시 디렉토리 관리 최적화';

  @override
  String get msg072f2022 => '한 손가락 스와이프가 두 손가락 스와이프로 변경 (의도치 않은 뒤로 가기 제스처 방지)';

  @override
  String get msg66517dc4 => '글꼴 옵션 제목 완전 현지화';

  @override
  String get msgacad92c8 => '\'왼쪽 뒤로 가기 제스처로 드로어 열기 방지\' 기능 제거';

  @override
  String get msg09d0e1b6 => '수정: 대체 아이콘 전환이 작동하지 않는 문제';

  @override
  String get msg2d1872c8 => '텍스트 편집기 메뉴 완전 현지화';

  @override
  String get msg2e35eef7 => '듀얼 패널 파일 탐색기';

  @override
  String get msge96aa2cd => '내장 미디어 플레이어';

  @override
  String get msg49a6c41e => '앱 아이콘 전환 (여러 스타일 사용 가능)';

  @override
  String get msg4d82be7c => '다음 버전 업데이트 계획';

  @override
  String get msg2c8957dd => '알려진 문제';

  @override
  String get msg11cb01fc => '원격 서버 비디오 캐싱 중 재생';

  @override
  String get msg60a4d643 =>
      '사용자 정의 아이콘이 업로드 후 데스크톱 아이콘을 변경하지 않음 (다음 버전에서 개선 예정)';

  @override
  String get msg9e68ea42 => '저장 실패, 다시 시도해 주세요';

  @override
  String get cat_images => '이미지';

  @override
  String get cat_videos => '비디오';

  @override
  String get cat_audios => '오디오';

  @override
  String get cat_documents => '문서';

  @override
  String get cat_downloads => '다운로드';

  @override
  String get cat_screenshots => '스크린샷';

  @override
  String get cat_recent => '최근';

  @override
  String get cat_network => '원격';

  @override
  String get cat_apps => '앱';

  @override
  String get cat_settings => '설정';

  @override
  String get cat_storage => '공간';

  @override
  String get cat_service => '서비스';

  @override
  String get cat_manage => '관리';

  @override
  String get cat_config => '구성';

  @override
  String get cat_analyze => '분석';

  @override
  String get cat_clean => '정리';

  @override
  String get junk_clean_title => '정크 파일 정리';

  @override
  String get junk_clean_scanning => '정크 파일 스캔 중…';

  @override
  String junk_clean_scannable(Object size) {
    return '$size 정리 가능';
  }

  @override
  String get junk_clean_button => '정리';

  @override
  String get junk_clean_confirm_title => '정크 파일 정리';

  @override
  String junk_clean_confirm_body(Object size) {
    return '앱 캐시와 임시 파일을 정리하여 약 $size를 확보합니다. 백업, 크래시 리포트, 전송받은 파일은 삭제되지 않습니다.';
  }

  @override
  String get junk_clean_cache_item => '앱 캐시(섬네일, 원격 캐시)';

  @override
  String get junk_clean_temp_item => '임시 파일(다운로드 잔여물 등)';

  @override
  String junk_clean_done(Object size) {
    return '$size 확보됨';
  }

  @override
  String get junk_clean_none => '정리할 정크 파일이 없습니다';

  @override
  String get junk_clean_failed => '정리에 실패했습니다. 나중에 다시 시도해 주세요';

  @override
  String get cat_vault => '금고';

  @override
  String get cat_vault_desc => '안전 저장';

  @override
  String get cat_quick_categories => '카테고리';

  @override
  String get ui_nav => '로컬';

  @override
  String e25(Object e) {
    return '이름 바꾸기 실패: $e';
  }

  @override
  String e26(Object e) {
    return '열기 실패: $e';
  }

  @override
  String get rename_failed => '이름 바꾸기 실패';

  @override
  String get delete_failed => '삭제 실패';

  @override
  String get reload_page => '새로 고침';

  @override
  String get display_settings => '표시 설정';

  @override
  String get empty_table => '빈 표';

  @override
  String get find_hint => '찾기...';

  @override
  String get volume => '볼륨';

  @override
  String get mute => '음소거';

  @override
  String get unmute => '음소거 해제';

  @override
  String get fullscreen => '전체 화면';

  @override
  String get exit_fullscreen => '전체 화면 종료';

  @override
  String get pin_tab => '탭 고정';

  @override
  String paste_here_count(Object count) {
    return '여기에 붙여넣기 ($count)';
  }

  @override
  String items_copied_to_clipboard(Object count) {
    return '$count개 항목을 클립보드에 복사했습니다 ✓';
  }

  @override
  String preview_image_failed(Object e) {
    return '이미지를 미리 볼 수 없습니다: $e';
  }

  @override
  String get delete_items_failed => '항목 삭제 실패';

  @override
  String get restricted_dir_unauthorized =>
      '선택한 제한 디렉터리 파일에 접근할 수 없습니다. Android/data 접근이 허용되었는지 확인하세요.';

  @override
  String get tar_zstd_size_warning =>
      'TAR.ZSTD 및 TAR.LZ4 형식은 메모리 사용량이 매우 높아 600MB 이하 파일에 최적화되어 있습니다. 더 큰 파일에는 ZIP 또는 TAR 형식을 사용하세요.';

  @override
  String get port_label => '포트';

  @override
  String get port_range_hint => '범위: 1024 - 65535';

  @override
  String get image_fallback_title => '이미지';

  @override
  String get video_fallback_title => '동영상';

  @override
  String get external_subtitle_track => '외부';

  @override
  String desktop_lyric_overlay_failed(Object e) {
    return '오버레이 표시 실패: $e';
  }

  @override
  String get install_status_installed => '설치됨';

  @override
  String get install_status_not_installed => '설치되지 않음';

  @override
  String get ui_backup_passphrase_title => '백업 암호';

  @override
  String get ui_backup_passphrase_hint =>
      '백업 중인 민감 정보(원격 연결 비밀번호, 금고 비밀번호 등)를 암호화할 암호를 입력하세요. 비워 두면 민감 정보가 백업되지 않으며 복원 후 수동으로 다시 설정해야 합니다.';

  @override
  String get ui_backup_passphrase_optional_hint => '선택 사항, 비워 두면 암호화되지 않습니다';

  @override
  String get ui_backup_encrypt_option => '이 백업 암호화 (암호 설정, 복원 시 필수)';

  @override
  String get ui_backup_passphrase_empty =>
      '암호를 입력해 주세요. 암호를 입력하거나 암호화 선택을 해제하세요.';

  @override
  String get ui_restore_passphrase_title => '백업 암호 입력';

  @override
  String get ui_restore_passphrase_hint =>
      '이 백업에는 암호화된 민감 정보가 포함되어 있습니다. 복원하려면 백업 암호를 입력하세요. 건너뛰면 복원 후 수동으로 다시 설정해야 합니다.';

  @override
  String get ui_backup_passphrase_wrong => '암호가 올바르지 않습니다. 다시 입력하세요';

  @override
  String get ui_restore_secrets_skipped =>
      '민감 정보 복원을 건너뛰었습니다. 비밀번호는 수동으로 다시 설정해야 합니다';

  @override
  String get ui_restore_passphrase_required =>
      '복원 취소: 이 백업은 암호화되어 있어 올바른 암호를 입력해야 복원할 수 있습니다.';

  @override
  String get update_err_network => '서버에 연결할 수 없습니다. 네트워크를 확인한 후 다시 시도하세요';

  @override
  String get update_err_timeout =>
      '연결 시간이 초과되었습니다. 네트워크 또는 프록시를 확인한 후 다시 시도하세요';

  @override
  String get update_err_rate_limit => 'GitHub 요청 한도를 초과했습니다. 잠시 후 다시 시도하세요';

  @override
  String update_err_http(String code) {
    return '서버가 오류를 반환했습니다 (HTTP $code)';
  }

  @override
  String get update_err_malformed => '서버 응답 데이터가 비정상입니다. 잠시 후 다시 시도하세요';

  @override
  String get update_err_version_unknown =>
      '현재 버전 번호를 가져올 수 없습니다. 앱을 다시 시작한 후 시도하세요';

  @override
  String update_remote_version(String version) {
    return '최신: $version';
  }

  @override
  String update_checked_at(String time) {
    return '확인 시각: $time';
  }

  @override
  String get update_degraded_hint => '웹 검사로 전환됨(앱 내 다운로드 불가)';

  @override
  String get update_source_label => '업데이트 소스';

  @override
  String get update_source_default => 'GitHub 공식';

  @override
  String get update_source_custom => '사용자 지정 소스';

  @override
  String get update_source_dialog_title => '사용자 지정 업데이트 소스';

  @override
  String get update_source_dialog_desc =>
      '비워 두면 GitHub 공식 API를 사용합니다. 미러 또는 자체 엔드포인트(동일한 구조의 JSON 반환)를 입력할 수 있으며, 주소의 REPO는 저장소 경로를 의미합니다.';

  @override
  String get update_source_hint => 'https://example.com/…/releases/latest';

  @override
  String get update_source_invalid =>
      '주소가 올바르지 않습니다. http:// 또는 https://로 시작해야 합니다';

  @override
  String get ui_paste_and_clear => '붙여넣기 후 비우기';

  @override
  String get ui_cut_paste_hint => '잘라내기는 이동입니다. 붙여넣은 후 자동으로 비워집니다';

  @override
  String get ui_search_in_settings => '설정에서 검색';

  @override
  String get ui_search_group_nav => '탐색';

  @override
  String get ui_home => '홈';

  @override
  String get ui_recycle_bin => '휴지통';

  @override
  String get ui_dark_mode => '다크 모드';

  @override
  String get ui_personalize_settings => '설정';

  @override
  String get ui_compress => '압축';

  @override
  String get ui_copy => '복사';

  @override
  String get ui_cut => '잘라내기';

  @override
  String get ui_move => 'Move';

  @override
  String get ui_apply => 'Apply';

  @override
  String get ui_delete => '삭제';

  @override
  String get ui_select_all => '전체 선택';

  @override
  String get ui_invert_selection => '선택 반전';

  @override
  String get ui_cancel => '취소';

  @override
  String get ui_confirm => '확인';

  @override
  String get ui_move_here => '여기로 이동';

  @override
  String get ui_properties => '속성';

  @override
  String get ui_info => '정보';

  @override
  String get ui_open => '열기';

  @override
  String get ui_close => '닫기';

  @override
  String get ui_more => '더보기';

  @override
  String get ui_appearance_theme => '외관 및 테마';

  @override
  String get ui_list_layout_style => '목록 및 레이아웃 스타일';

  @override
  String get ui_media_preferences => '미디어 환경 설정';

  @override
  String get ui_file_actions_viewers => '파일 작업 및 뷰어';

  @override
  String get ui_no_settings_found => '설정을 찾을 수 없습니다';

  @override
  String get ui_show_action_bar => '작업 모음 표시';

  @override
  String get ui_show_remote_cloud_badge => '원격 파일 구름 배지 표시';

  @override
  String get msg_remote_cloud_badge =>
      '브라우저에서 원격 파일과 폴더 왼쪽 위에 구름 아이콘을 표시해 로컬 항목과 구분합니다';

  @override
  String get ui_use_24h_format => '24시간제 사용';

  @override
  String get ui_show_folder_contents_count => '폴더 내용 수 표시';

  @override
  String get ui_set_as_home => '홈으로 설정';

  @override
  String get ui_show_folder_size => '폴더 크기 표시';

  @override
  String get ui_show_bottom_action_bar => '탐색 막대 위치';

  @override
  String get ui_hide_action_text => '액션 바 텍스트 레이블 숨기기';

  @override
  String get ui_show_media_previews => '로컬 미디어 썸네일';

  @override
  String get ui_adaptive_multiline_names => '적응형 다중 줄 파일 이름';

  @override
  String get ui_hide_action_menu_buttons => '액션 메뉴 버튼 숨기기';

  @override
  String get ui_show_action_menu_buttons => '액션 메뉴 버튼 표시';

  @override
  String get ui_action_menu_subtitle =>
      '점 3개 메뉴 버튼의 표시 모드를 선택합니다. 끄면 파일과 폴더 오른쪽에 점 3개 버튼이 표시되지 않습니다.';

  @override
  String get ui_action_menu_mode_all => '모두 표시';

  @override
  String get ui_action_menu_mode_single => '단일 창 모드만';

  @override
  String get ui_action_menu_mode_dual => '듀얼 창 모드만';

  @override
  String get ui_time_date_format => '날짜 및 시간 표시';

  @override
  String get ui_select_time_date_format => '날짜 및 시간 형식 선택';

  @override
  String get ui_date_format => '날짜 형식';

  @override
  String get ui_time_format => '시간 형식';

  @override
  String get ui_date_fmt_dmy => '일/월/년';

  @override
  String get ui_date_fmt_mdy => '월/일/년';

  @override
  String get ui_date_fmt_ymd => '년/월/일';

  @override
  String get ui_time_fmt_12h => '12시간제(오전/오후)';

  @override
  String get ui_time_fmt_24h => '24시간제';

  @override
  String get ui_select_action_menu_mode => '표시 모드 선택';

  @override
  String get ui_enable_drag_drop => '드래그 앤 드롭 활성화';

  @override
  String get ui_confirm_drag_drop => '드래그 앤 드롭 확인';

  @override
  String get ui_enable_multi_tabs => '여러 탭 활성화';

  @override
  String get ui_multi_tab_scope_title => '여러 탭 적용 범위';

  @override
  String get ui_multi_tab_scope_single_only => '단일 창에서만';

  @override
  String get ui_multi_tab_scope_split_only => '분할 창에서만';

  @override
  String get ui_multi_tab_scope_all => '모든 창';

  @override
  String get ui_multi_tab_scope_split_only_desc => '이중 창 분할 모드에서만 다중 탭 활성화';

  @override
  String get ui_multi_tab_scope_all_desc => '단일 창과 이중 창 모두에서 다중 탭 활성화';

  @override
  String get ui_multi_tab_scope_subtitle => '다중 탭이 적용되는 창 범위 선택';

  @override
  String get ui_enable_split_screen => '분할 화면 활성화';

  @override
  String get ui_password_auth => '비밀번호 인증';

  @override
  String get ui_ssh_key_auth => 'SSH 키 인증';

  @override
  String get ui_private_key_file => '개인 키 파일';

  @override
  String get ui_passphrase => '암호 문구';

  @override
  String get ui_optional => '옵션';

  @override
  String get ui_ssh_key_password_hint => '개인 키가 암호로 보호된 경우에만 필요';

  @override
  String get ui_single_window => '단일 창';

  @override
  String get ui_dual_window => '이중 창';

  @override
  String get ui_swap_panes => '좌우 창 바꾸기';

  @override
  String get ui_filter_by_category => '카테고리별 필터';

  @override
  String get ui_all_files => '전체';

  @override
  String get ui_filter_others => '기타';

  @override
  String get ui_remember_filter => '필터 기억';

  @override
  String get msg_remember_filter_desc => '꺼두면 이번 세션에만 적용';

  @override
  String get ui_app_icon => '앱 아이콘';

  @override
  String get ui_emerald_green => '네온 시안';

  @override
  String get ui_deep_red => '딥 레드';

  @override
  String get ui_square => '사각형';

  @override
  String get ui_circle => '원형';

  @override
  String get ui_1_day_after => '1일 후';

  @override
  String get ui_no_auto_clean => '자동 정리 안 함';

  @override
  String get ui_daily => '매일';

  @override
  String get ui_weekly => '매주';

  @override
  String get ui_monthly => '매월';

  @override
  String ui_every_n_days(Object days) {
    return '$days일마다';
  }

  @override
  String ui_clear_cache_failed(Object e) {
    return '캐시 삭제 실패: $e';
  }

  @override
  String get ui_clear_remote_cache => '원격 캐시 삭제';

  @override
  String get ui_view_cache_dir => '캐시 디렉토리 보기';

  @override
  String get ui_remote_media_thumbnail => '원격 미디어 썸네일';

  @override
  String ui_auto_clean_remote_cache(Object label) {
    return '원격 서버 캐시를 주기적으로 자동 정리: $label';
  }

  @override
  String ui_custom_font_with_name(Object name) {
    return '사용자 정의 글꼴 ($name)';
  }

  @override
  String get ui_import_custom_font => '사용자 정의 글꼴 파일 가져오기 (.ttf/.otf)';

  @override
  String ui_custom_font_applied(Object name) {
    return '사용자 정의 글꼴 \"$name\"이(가) 성공적으로 적용되었습니다!';
  }

  @override
  String get ui_invalid_file_type => '잘못된 파일 형식';

  @override
  String get ui_language => '언어';

  @override
  String get ui_follow_system => '자동 (시스템 따르기)';

  @override
  String get ui_follow_system_font => '시스템 글꼴 사용';

  @override
  String get ui_follow_system_font_desc =>
      '시스템이 현재 표시하는 글꼴을 사용합니다. 시스템 설정이나 테마에서 선택한 글꼴도 포함됩니다.';

  @override
  String get ui_hide_nav_labels => '내비게이션 바 레이블 숨기기';

  @override
  String get ui_reset_default_viewers => '기본 파일 뷰어 초기화';

  @override
  String get ui_trailing_info_when_hidden => '메뉴 숨김 시 후행 정보';

  @override
  String get ui_go_up => '상위로 이동';

  @override
  String ui_cut_copy_items(String prefix, int count) {
    return '$prefix · $count개 항목';
  }

  @override
  String get ui_clipboard => '클립보드';

  @override
  String get ui_clear => '지우기';

  @override
  String get ui_paste => '붙여넣기';

  @override
  String get ui_file_name => '파일 이름';

  @override
  String get ui_create => '만들기';

  @override
  String get ui_create_new_directory => '새 디렉토리 만들기';

  @override
  String get ui_layout_mode => '레이아웃 모드';

  @override
  String get ui_grid_view => '그리드 보기';

  @override
  String get ui_name_asc => '이름 (A-Z)';

  @override
  String get ui_newest => '최신순';

  @override
  String get ui_oldest => '오래된 순';

  @override
  String get ui_size_small => '크기 (작은 순)';

  @override
  String get ui_type => '유형';

  @override
  String get ui_storage_volume => '저장소 볼륨';

  @override
  String get ui_browse => '탐색';

  @override
  String get ui_new => '새로 만들기';

  @override
  String ui_folders_count(int count) {
    return '폴더: $count';
  }

  @override
  String ui_files_count(int count) {
    return '파일: $count';
  }

  @override
  String get ui_selection_mode => '선택 모드';

  @override
  String get ui_storage_and_sd => '저장소 및 SD 카드';

  @override
  String get ui_images_only => '이미지만';

  @override
  String get ui_videos_only => '비디지만';

  @override
  String get ui_show_folders => '폴더 표시';

  @override
  String get ui_files => '파일';

  @override
  String get ui_delete_file_confirm => '이 파일을 삭제하시겠습니까? 이 작업은 취소할 수 없습니다.';

  @override
  String get ui_done => '완료';

  @override
  String get ui_name => '이름';

  @override
  String get ui_path => '경로';

  @override
  String get ui_size => '크기';

  @override
  String get ui_permissions => '권한';

  @override
  String get ui_contains => '포함';

  @override
  String get ui_extract => '압축 해제';

  @override
  String get ui_pin_to_top => '상단에 고정';

  @override
  String get msg_select_all => '전체 선택';

  @override
  String get ui_pinned_selected => '선택한 항목이 고정되었습니다';

  @override
  String get ui_filter_by_type => '유형별 파일 필터';

  @override
  String get ui_default_scan_locations => '기본 스캔 위치:';

  @override
  String get ui_exclude_location => '위치 제외';

  @override
  String get ui_add_custom_path => '사용자 정의 경로 추가';

  @override
  String ui_added_custom_paths(int count) {
    return '$count개 사용자 정의 경로가 추가되었습니다';
  }

  @override
  String get ui_close_tab => '탭 닫기';

  @override
  String get ui_close_tab_hint => '두 번 탭하면 이 탭이 닫힙니다';

  @override
  String get ui_close_all_tabs => '모든 탭 닫기';

  @override
  String get ui_close_current_tab => '현재 탭 닫기';

  @override
  String get ui_close_all_tabs_message => '열려 있는 모든 탭을 닫을까요? 이 작업은 취소할 수 없습니다.';

  @override
  String ui_not_found_title(String title) {
    return '$title을(를) 찾을 수 없습니다';
  }

  @override
  String get ui_oldest_first => '오래된 순';

  @override
  String get ui_sort_options => '정렬 옵션';

  @override
  String get ui_show_player_controller => '플레이어 컨트롤러 표시';

  @override
  String get ui_hide_player_controller => '플레이어 컨트롤러 숨기기';

  @override
  String get ui_scanning_category => '기본 폴더를 스캔하는 중… 불러온 항목은 계속 사용할 수 있어요';

  @override
  String get ui_refresh => '새로고침';

  @override
  String get ui_refresh_done => '새로고침 완료';

  @override
  String ui_selected_count(int count) {
    return '$count개 선택됨';
  }

  @override
  String ui_permanently_delete_name(String name) {
    return '\"$name\"을(를) 영구적으로 삭제하시겠습니까?';
  }

  @override
  String ui_copied_count(int count) {
    return '$count개 항목이 클립보드에 복사되었습니다';
  }

  @override
  String ui_cut_count(int count) {
    return '$count개 항목이 클립보드에 잘라내기 되었습니다';
  }

  @override
  String get ui_read => '읽기';

  @override
  String get ui_write => '쓰기';

  @override
  String get ui_file => '파일';

  @override
  String get ui_backup_settings => '백업 시작';

  @override
  String get ui_restore_settings => '복원 시작';

  @override
  String get ui_backup_info => '백업 정보';

  @override
  String get ui_backup_file => '백업 파일';

  @override
  String get ui_no_backup_file => '백업 파일 없음';

  @override
  String get ui_remote_connection => '원격 연결';

  @override
  String ui_step_n_of_3(Object step) {
    return '단계 $step / 3';
  }

  @override
  String get ui_choose_network_service => '네트워크 서비스 선택';

  @override
  String get ui_connection_name => '연결 이름';

  @override
  String get ui_protocol => '프로토콜';

  @override
  String get ui_port => '포트';

  @override
  String get ui_path_label => '경로';

  @override
  String get ui_username_optional => '사용자 이름 (선택 사항)';

  @override
  String get ui_share_name_optional => '공유 이름 (선택사항)';

  @override
  String get ui_share_name_hint => '예: /Public 또는 비워두면 자동 감지';

  @override
  String get ui_smb_desc => '근거리 통신망 & SMB NAS 공유';

  @override
  String get ui_connection_suffix => '연결';

  @override
  String get ui_back => '뒤로';

  @override
  String get ui_connect => '연결';

  @override
  String get ui_web_share => '웹 공유';

  @override
  String get ui_network => '원격';

  @override
  String get log_i18n_full => '중국어/영어 UI 완전 국제화';

  @override
  String get log_fix_selection_count => '파일 선택 수 표시 안 되는 문제 수정';

  @override
  String get log_fix_remote_title => '원격 연결 페이지 제목 표시 문제 수정';

  @override
  String get log_svg_thumbnail_category => 'SVG 썸네일이 카테고리 페이지에 표시되도록 수정';

  @override
  String get log_language_btn_top => '언어 전환 버튼이 설정 상단으로 이동';

  @override
  String get log_fix_category_missing => '영어 모드에서 일부 카테고리가 표시되지 않는 문제 수정';

  @override
  String get log_text_editor =>
      '텍스트 편집기 새 기능: 새 파일 만들기, 다른 이름으로 저장, 실행 취소/다시 실행';

  @override
  String get log_text_editor_settings =>
      '텍스트 편집기 설정 유지 (자동 줄 바꿈, 줄 번호, 읽기 전용 모드)';

  @override
  String get log_10_languages =>
      '10개 언어 지원 (중국어, 영어, 일본어, 한국어, 독일어, 프랑스어, 스페인어, 러시아어, 아랍어)';

  @override
  String get log_fix_l10n_hardcode => '여러 l10n 하드코딩 문제 수정';

  @override
  String get log_language_scroll => '언어 선택 대화상자 스크롤 지원 최적화';

  @override
  String get log_remote_media_cache =>
      '원격 미디어 파일 클릭 후 즉시 플레이어 열기, 백그라운드 캐싱 진행률 표시';

  @override
  String get log_remote_to_remote => '원격 서버 간 복사/잘라내기 기능 추가';

  @override
  String get log_remote_cut_progress => '원격 잘라내기 작업 진행률 표시 수정';

  @override
  String get log_audio_scan_stable => '오디오 카테고리 스캔 안정성 개선';

  @override
  String get log_extract_dialog_redesign =>
      '압축 해제 대화상자 재설계 - 현재/사용자 지정 디렉토리 선택 지원';

  @override
  String get log_vault_quick_category => '빠른 카테고리에 금고 바로가기 추가 (기본 꺼짐)';

  @override
  String get log_vault_l10n_fix => '금고 화면 영어 하드코딩 및 다중 파일 추가 시 멈춤 현상 수정';

  @override
  String get log_compression_path_fix =>
      '3점 버튼과 길게 누르기 메뉴의 압축 경로 통일 및 압축 파일명 오류 수정';

  @override
  String get log_compression_progress =>
      '압축 진행률 대화상자 개선 - 다단계 진행률 표시 및 안정적인 자동 닫기';

  @override
  String get log_web_share_category =>
      '웹 공유 포털이 파일을 분류하여 표시 (폴더, 동영상, 오디오, 이미지, 문서, 기타)';

  @override
  String get log_web_share_l10n => '웹 공유 포털이 앱 로케일에 따라 다국어 표시를 지원';

  @override
  String get log_music_lyrics_fullscreen_removed => '음악 플레이어에서 가사 전체화면 패널 제거';

  @override
  String get log_music_lyrics_centered => '음악 플레이어 현재 가사 표시를 중앙 정렬로 변경';

  @override
  String get log_music_player_button => '음악 카테고리 상단에 음악 플레이어 버튼 추가';

  @override
  String get log_music_remember_progress => '음악 플레이어가 재생 위치를 기억하고 다음에 자동 재생';

  @override
  String get log_image_icon_redesign => '이미지 파일 아이콘 재설계, 포맷 라벨(jpg, png 등) 표시';

  @override
  String get log_doc_icon_redesign => '문서 파일 아이콘 재설계, 포맷 라벨 표시';

  @override
  String get log_archive_icon_redesign =>
      '압축 파일 아이콘 재설계, 포맷 라벨(zip, 7z, rar 등) 표시';

  @override
  String get log_music_lrc_lyrics => 'LRC 가사 자동 로드 및 수동 가사 파일 선택 지원';

  @override
  String get log_remote_copy_paste_fix =>
      '원격 서버에서 로컬로 복사 시 진행률 표시줄이 0%이고 파일이 나타나지 않는 문제 수정';

  @override
  String get log_navbar_position_setting =>
      'Added navigation bar position setting, support top or bottom display';

  @override
  String get log_browse_top_area_optimize =>
      'Optimized browse page top area layout when bottom navigation bar is enabled, increasing file list display space';

  @override
  String get log_thanks_feedback =>
      '다음 사용자들의 피드백과 제안에 감사드립니다: 越界, 猕猴桃, Sir Jagadeesh Chandra Bose, Silence';

  @override
  String get log_smb_native_rewrite =>
      'SMB 클라이언트를 완전히 다시 작성하여 Android 네이티브 smbj 라이브러리로 실제 SMB 프로토콜 구현, 공유 이름 자동 감지 지원';

  @override
  String get log_ftp_sftp_streaming =>
      'FTP/SFTP 스트리밍 재생 수정, 원시 Socket과 독립 데이터 연결 사용, 점진적 캐싱 지원';

  @override
  String get log_remote_l10n_fix =>
      '원격 연결 페이지의 하드코딩된 문자열 수정, SMB 프로토콜 설명 및 연결 이름 접미사에 대한 l10n 키 추가';

  @override
  String get log_image_viewer_menu =>
      '이미지 뷰어 우측 상단 메뉴를 바텀 시트로 변경, 9개 액션 항목, 가시성 향상을 위한 검은색 반투명 배경';

  @override
  String get log_breadcrumb_border =>
      'CustomPaint를 사용하여 breadcrumb 버튼에 V자형 완전 테두리 추가, 매끄러운 연결과 명확한 경계 보장';

  @override
  String get log_three_dot_button_position =>
      '파일/폴더 점 세 개 액션 버튼을 카드의 우측 상단 모서리로 이동, 드래그 중 실수로 터치하는 것 방지';

  @override
  String get log_three_dot_button_setting =>
      '점 세 개 버튼 설정을 \'점 세 개 버튼 표시\'로 이름 변경, 모두/단일 창 전용/이중 창 전용 세 가지 모드 지원';

  @override
  String get log_category_back_select =>
      '카테고리 다중 선택 모드에서 뒤로 버튼이 카테고리를 종료하는 대신 선택을 취소';

  @override
  String get log_desktop_lyric =>
      '데스크톱 가사 플로팅 창 추가, 권한 확인, 위치 드래그, 탭하여 재생/일시정지 전환 지원';

  @override
  String get log_notification_panel =>
      '알림 패널이 재생 컨트롤을 표시하지 않는 문제 수정, 일시정지 시 알림 유지, 권한 거부 시 프롬프트 표시';

  @override
  String get log_lyric_word_highlight =>
      '플로팅 가사가 SpannableStringBuilder를 사용한 단어별 하이라이트 지원, 카라오케 효과 구현';

  @override
  String get log_floating_window_resize =>
      '플로팅 가사 창이 길게 눌러 크기 조정 핸들 표시를 지원, 드래그하여 창과 텍스트 크기 조정';

  @override
  String get log_background_play_fix =>
      '백그라운드 재생 활성화 시 음악이 일시정지되는 문제 수정, attach가 플레이어 인스턴스를 재사용하여 중단 없음';

  @override
  String get log_category_button_sync =>
      '백그라운드 재생이 꺼져 있을 때 카테고리 페이지 재생 버튼이 오래된 오디오 정보를 표시하는 문제 수정, 돌아올 때 새로고침';

  @override
  String get log_build_stability =>
      'R8 컴파일 OOM, x86_64/armv7 시작 시 흰 화면 수정, Gradle JVM 메모리 및 ABI 다운로드 조정';

  @override
  String get log_lyric_scale_animation =>
      '단어별 가사 전환 애니메이션에 크기 조정 효과 추가, 동기화 문제 수정, 300ms 전환 시간 고정';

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
  String get msg_remember_choice => '이 선택을 기억하여 향후 작업에 적용';

  @override
  String get ui_caching => '캐싱 중입니다, 잠시만 기다려 주세요...';

  @override
  String get ui_username => '사용자 이름';

  @override
  String get ui_anonymous => '익명';

  @override
  String get ui_start => '시작';

  @override
  String get ui_stop => '중지';

  @override
  String get ui_connected => '연결됨';

  @override
  String get ui_activated => '활성화됨';

  @override
  String get ui_web_sharing_center => '웹 공유 센터';

  @override
  String get ui_local_web_share => '로컬 웹 공유';

  @override
  String get ui_http_local_share_server => 'HTTP 로컬 공유 서버';

  @override
  String get ui_server_idle => '서버 유휴 중';

  @override
  String get ui_pick_files_folders => '파일 및 폴더 선택';

  @override
  String get ui_secure_storage => '보안 저장소';

  @override
  String get ui_protected_total_space => '보호된 총 공간';

  @override
  String get ui_hidden_files_count => '숨겨진 파일';

  @override
  String get ui_search_obfuscated => '난독화된 파일 검색...';

  @override
  String get ui_vault_empty => '보안 금고가 비어 있습니다';

  @override
  String get ui_hide_files => '파일 숨기기';

  @override
  String get ui_global_search => '전체 검색';

  @override
  String get ui_all => '전체';

  @override
  String get ui_folders => '폴더';

  @override
  String get ui_images => '이미지';

  @override
  String get ui_videos => '비디오';

  @override
  String get ui_audio => '오디오';

  @override
  String get ui_documents => '문서';

  @override
  String get ui_no_matching_files => '일치하는 파일을 찾을 수 없습니다';

  @override
  String get ui_try_modify_search => '검색 텍스트를 수정하여 숨겨진 항목을 찾아보세요.';

  @override
  String get ui_vault_empty_desc =>
      'AES-256-GCM 암호화로 인해 파일은 시스템이나 다른 앱에서 완전히 열 수 없게 되며 미디어 스캐너에서도 숨겨집니다. 아래 버튼을 탭하여 보호하세요.';

  @override
  String ui_copied_n_items(Object count) {
    return '$count개 항목이 클립보드에 복사되었습니다';
  }

  @override
  String ui_cut_n_items(Object count) {
    return '$count개 항목이 클립보드에 잘라내기 되었습니다';
  }

  @override
  String get ui_copy_tooltip => '복사';

  @override
  String get ui_cut_tooltip => '잘라내기';

  @override
  String get ui_delete_tooltip => '삭제';

  @override
  String get ui_search_this_folder => '이 폴더에서 검색';

  @override
  String ui_search_files_subfolders_in(Object path) {
    return '파일 및 하위 폴더 검색: $path';
  }

  @override
  String get ui_no_results => '검색 결과가 없습니다';

  @override
  String ui_no_match_for(Object query) {
    return '\"$query\"에 대한 검색 결과가 없습니다';
  }

  @override
  String ui_n_selected(Object count, Object size) {
    return '$count개 선택됨 ($size)';
  }

  @override
  String get ui_select_language_title => '언어 선택';

  @override
  String get ui_select_language_desc => '선호하는 언어를 선택하세요';

  @override
  String get ui_language_chinese => '中文';

  @override
  String get ui_language_english => 'English';

  @override
  String msgDefaultZoom(Object fontSize) {
    return '기본 줌 (${fontSize}pt)';
  }

  @override
  String get msgLockZoom => '줌 잠금';

  @override
  String get ui_background => '백그라운드';

  @override
  String get ui_overall_progress => '전체 진행률';

  @override
  String get ui_archive_name => '압축 파일 이름';

  @override
  String get ui_compression_level => '압축 수준';

  @override
  String get ui_delete_source_after => '완료 후 원본 파일 삭제';

  @override
  String get ui_no_compression => '없음 (저장만)';

  @override
  String get ui_fast => '빠름';

  @override
  String get ui_standard => '표준';

  @override
  String get ui_maximum => '최대';

  @override
  String get ui_new_txt => '새 텍스트 파일';

  @override
  String get ui_save_as => '다른 이름으로 저장';

  @override
  String get ui_undo => '실행 취소';

  @override
  String get ui_redo => '다시 실행';

  @override
  String ui_add_selected(Object count) {
    return '선택 항목 추가 ($count)';
  }

  @override
  String ui_pin_selected(Object count) {
    return '선택 항목 사용 ($count)';
  }

  @override
  String get msg_file_exists => '파일이 이미 존재합니다';

  @override
  String msg_file_exists_desc(String fileName) {
    return '대상 폴더에 동일한 이름의 파일\"$fileName\"이(가) 이미 존재합니다. 어떻게 처리하시겠습니까?';
  }

  @override
  String get msg_existing_file => '기존 파일';

  @override
  String get msg_cancel_paste => '붙여넣기 취소';

  @override
  String get msg_skip_file => '건너뛰기';

  @override
  String get msg_overwrite_file => '덮어쓰기';

  @override
  String get msg_newer => '최신';

  @override
  String get msg_new_file_name => '새 파일 이름';

  @override
  String get msg_vault_choose_mode => '보호 모드 선택';

  @override
  String get msg_vault_mode_desc =>
      '선택한 파일을 보호할 방법을 선택하세요. 보안 파일은 AES-256-GCM으로 암호화됩니다.';

  @override
  String get ui_secure_import => '보안 가져오기(샌드박스)';

  @override
  String get ui_in_place_scramble => '제자리 스크램블(빠름)';

  @override
  String get msg_scrambling => '스크램블 및 보호 중...';

  @override
  String msg_protected_count(Object successCount) {
    return '$successCount개 항목을 성공적으로 보호했습니다.';
  }

  @override
  String msg_protect_failed_count(Object failCount) {
    return '$failCount개 항목 잠금에 실패했습니다.';
  }

  @override
  String msg_restored(Object name) {
    return '「$name」을(를) 원래 위치로 복원했습니다.';
  }

  @override
  String msg_restore_failed(Object error) {
    return '파일 복원 실패: $error';
  }

  @override
  String get msg_decrypting => '안전하게 복호화 중...';

  @override
  String get msg_security_details => '보안 세부정보';

  @override
  String get ui_restore_unhide => '복원(숨김 해제)';

  @override
  String get msg_permanent_delete => '영구 삭제?';

  @override
  String msg_permanent_delete_content(Object name) {
    return '「$name」을(를) 영구 삭제하시겠습니까? 이 작업은 취소할 수 없습니다.';
  }

  @override
  String get msg_file_deleted => '파일이 영구 삭제되었습니다.';

  @override
  String msg_delete_failed(Object error) {
    return '파일 삭제 실패: $error';
  }

  @override
  String get msg_original_name => '원본 이름';

  @override
  String get msg_original_path => '원본 경로';

  @override
  String get msg_scrambled_path => '스크램블 경로';

  @override
  String get msg_size_label => '크기';

  @override
  String get msg_locked_at => '잠금 시간';

  @override
  String get msg_protection_mode => '보호 모드';

  @override
  String get msg_in_place_scrambling => '제자리 스크램블';

  @override
  String get msg_isolated_move => '분리 이동(샌드박스)';

  @override
  String get web_share_search => '파일 및 폴더 검색...';

  @override
  String get web_share_upload => '업로드';

  @override
  String get web_share_drop_title => '파일을 여기에 드롭하여 업로드';

  @override
  String get web_share_drop_desc => '파일이 이 공유 폴더에 즉시 업로드됩니다';

  @override
  String get web_share_empty_search => '일치하는 항목이 없습니다';

  @override
  String get web_share_empty_desc => '철자를 확인하거나 다른 검색어를 시도하세요';

  @override
  String get web_share_copy_link => '링크 복사';

  @override
  String get web_share_download => '다운로드';

  @override
  String web_share_uploading(String name) {
    return '$name 업로드 중...';
  }

  @override
  String get web_share_upload_success => '업로드가 완료되었습니다';

  @override
  String web_share_upload_failed(String name) {
    return '$name 업로드 실패';
  }

  @override
  String get web_share_preview_unsupported => '이 파일 형식의 미리보기는 지원되지 않습니다';

  @override
  String get web_share_preview_download => '아래 다운로드 버튼을 클릭하여 기기에 저장';

  @override
  String get web_share_footer => 'ZenFile을 통해 파일을 안전하게 공유 및 스트리밍';

  @override
  String get web_share_parent_dir => '상위 디렉토리';

  @override
  String get web_share_go_up => '한 단계 위로 이동';

  @override
  String web_share_items_count(int count) {
    return '$count개 항목';
  }

  @override
  String get web_share_link_copied => '링크가 클립보드에 복사되었습니다';

  @override
  String get web_share_copy_failed => '링크 복사 실패';

  @override
  String get web_share_local => '로컬 Wi-Fi 공유';

  @override
  String get web_share_internet => '인터넷 공유';

  @override
  String get web_share_category_folders => '폴더';

  @override
  String get web_share_category_videos => '동영상';

  @override
  String get web_share_category_audio => '오디오';

  @override
  String get web_share_category_images => '이미지';

  @override
  String get web_share_category_documents => '문서';

  @override
  String get web_share_category_others => '기타';

  @override
  String get web_share_loading_preview => '미리보기 로드 중...';

  @override
  String get web_share_preview_error => '문서를 스트리밍할 수 없습니다. 직접 다운로드할 수 있습니다.';

  @override
  String get msg_custom_shortcut => '사용자 지정 아이콘';

  @override
  String get msg_add_custom_shortcut => '홈 화면에 추가';

  @override
  String get msg_shortcut_added => '홈 화면에 추가됨';

  @override
  String get msg_shortcut_failed => '추가 실패';

  @override
  String get ui_lyrics_loaded => '가사를 불러왔습니다';

  @override
  String get ui_lyrics_load_failed => '이 가사 파일을 분석할 수 없습니다';

  @override
  String get ui_select_lyrics_file => '로컬 가사 가져오기';

  @override
  String get ui_lyrics_menu => '가사 메뉴';

  @override
  String get lyric_animation_style => '가사 애니메이션 스타일';

  @override
  String get lyric_style_classic => '클래식 스윕';

  @override
  String get lyric_style_classic_desc => '글자별 스윕, 거리에 따라 인접 줄 페이드';

  @override
  String get lyric_style_typewriter => '타자기';

  @override
  String get lyric_style_typewriter_desc =>
      '글자가 한 글자씩 타자되며 현재 글자에 깜빡이는 커서, 글로우·확대 없음';

  @override
  String get lyric_style_meteor => '유성 낙하';

  @override
  String get lyric_style_meteor_desc =>
      '먼저 한 줄 전체가 밝아지고, 부른 글자가 천천히 회전하며 화면 아래로 흩날려 무작위로 쌓인다';

  @override
  String get ui_no_lyrics_found => '가사를 찾을 수 없습니다';

  @override
  String get ui_lyrics_auto_load_hint =>
      '.lrc 가사 파일을 오디오와 같은 폴더에\n(파일명도 동일하게) 두면 자동으로 불러옵니다';

  @override
  String get ui_lyrics_panel => '가사 패널';

  @override
  String get ui_show_lyrics => '가사 표시';

  @override
  String get ui_hide_lyrics => '가사 숨기기';

  @override
  String get ui_sound_effects_speed => '음향 효과 및 재생 속도';

  @override
  String get ui_pitch_adjustment => '음정 조절';

  @override
  String get ui_restore_default => '기본값 복원';

  @override
  String get ui_sound_effects => '음향 효과';

  @override
  String get eq_presets => 'EQ 프리셋';

  @override
  String get eq_custom => '사용자 정의';

  @override
  String get eq_system => '시스템 이퀄라이저';

  @override
  String get eq_unavailable => '이 기기에서 이퀄라이저를 사용할 수 없습니다';

  @override
  String get eq_open_system => '시스템 EQ 열기';

  @override
  String get eq_system_hint =>
      '내장 플레이어는 libmpv를 사용하여 오디오를 출력합니다. EQ 효과를 적용하려면 시스템 이퀄라이저를 사용하세요.';

  @override
  String get eq_apply_hint => '아래에서 프리셋을 선택한 다음 시스템 EQ 열기를 눌러 적용하세요.';

  @override
  String get eq_preset_flat => '플랫';

  @override
  String get eq_preset_vocal => 'HD 보컬';

  @override
  String get eq_preset_bass => '베이스';

  @override
  String get eq_preset_live => '라이브';

  @override
  String get eq_preset_jazz => '재즈';

  @override
  String get ui_playback_queue => '재생 대기열';

  @override
  String get ui_repeat_off => '반복: 끔';

  @override
  String get ui_repeat_one => '반복: 한 곡';

  @override
  String get ui_repeat_all => '반복: 전체';

  @override
  String get ui_shuffle_on => '임의 재생: 켬';

  @override
  String get ui_play_mode_sequential => '순차 재생';

  @override
  String get ui_play_mode_list_loop => '목록 반복';

  @override
  String get ui_play_mode_single_loop => '한 곡 반복';

  @override
  String get ui_play_mode_shuffle => '셔플';

  @override
  String get ui_lyrics_mode_off => '가사 끄기';

  @override
  String get ui_lyrics_mode_single_line => '한 줄 가사';

  @override
  String get ui_lyrics_mode_multi_line => '여러 줄 가사';

  @override
  String get ui_lyrics_mode_full_panel => '전체 가사 패널';

  @override
  String ui_minutes_format(int minutes) {
    return '$minutes분';
  }

  @override
  String ui_sleep_timer_set(int minutes) {
    return '수면 타이머가 $minutes분으로 설정되었습니다.';
  }

  @override
  String get ui_enter_minutes => '분 입력';

  @override
  String get ui_sleep_timer_end => '타이머가 종료되어 재생을 일시 중지했습니다';

  @override
  String get ui_close_player => '플레이어 닫기';

  @override
  String get ui_open_player => '플레이어 열기';

  @override
  String get ui_now_playing => '재생 중';

  @override
  String get ui_resume_playback => '재생 재개';

  @override
  String get ui_single => '싱글';

  @override
  String get ui_add_remote_path => '원격 경로 추가';

  @override
  String get ui_select_remote_server => '원격 서버 선택';

  @override
  String get ui_no_remote_connections => '저장된 원격 연결이 없음';

  @override
  String get ui_retry => '재시도';

  @override
  String get ui_media_load_failed => '미디어 로드에 실패했습니다. 저장소 권한을 확인한 후 다시 시도하세요';

  @override
  String get ui_no_subfolders => '하위 폴더 없음';

  @override
  String get ui_select_this_folder => '현재 폴더 선택';

  @override
  String ui_downloading_file(String file) {
    return '다운로드 중: $file';
  }

  @override
  String ui_sent(String amount) {
    return '전송됨: $amount';
  }

  @override
  String ui_recycle_restore_success(int count) {
    return '$count개 항목을 성공적으로 복원했습니다';
  }

  @override
  String ui_recycle_restore_failed(String error) {
    return '항목 복원 오류: $error';
  }

  @override
  String get ui_recycle_perm_delete_title => '영구적으로 삭제할까요?';

  @override
  String ui_recycle_perm_delete_message(int count) {
    return '이 $count개 항목을 영구적으로 삭제하시겠습니까? 이 작업은 취소할 수 없습니다.';
  }

  @override
  String ui_recycle_perm_delete_success(int count) {
    return '$count개 항목을 영구적으로 삭제했습니다';
  }

  @override
  String ui_recycle_perm_delete_failed(String error) {
    return '항목 삭제 오류: $error';
  }

  @override
  String get ui_recycle_empty_title => '휴지통을 비울까요?';

  @override
  String ui_recycle_empty_failed(String error) {
    return '휴지통 비우기 오류: $error';
  }

  @override
  String ui_recycle_selected_count(int count) {
    return '$count개 선택됨';
  }

  @override
  String ui_recycle_deleted_at(String date, String size) {
    return '삭제됨: $date • $size';
  }

  @override
  String get ui_recycle_restore => '복원';

  @override
  String get ui_recycle_empty_hint =>
      '휴지통이 활성화된 상태에서 삭제한 항목이 여기에 표시됩니다. 복원하거나 영구적으로 삭제할 수 있습니다.';

  @override
  String get ui_recycle_disabled_hint =>
      '回收站已关闭。开启后，删除的文件和文件夹将暂存到这里，可随时恢复或永久删除。';

  @override
  String get ui_recycle_deleted_date => '삭제 날짜';

  @override
  String get ui_recycle_type => '유형';

  @override
  String get ui_recycle_file => '파일';

  @override
  String get ui_db_browse_data => '데이터 탐색';

  @override
  String get ui_db_table_schema => '테이블 스키마';

  @override
  String get ui_db_sql_console => 'SQL 콘솔';

  @override
  String ui_db_export_success(String fileName) {
    return '$fileName(으)로 성공적으로 내보냈습니다';
  }

  @override
  String ui_db_export_failed(String error) {
    return '내보내기 실패: $error';
  }

  @override
  String get ui_db_export_csv => '테이블을 CSV로 내보내기';

  @override
  String get ui_db_primary_key => 'PK';

  @override
  String get ui_db_not_null => 'NOT NULL';

  @override
  String ui_db_type(String type) {
    return '유형: $type';
  }

  @override
  String ui_db_default(String value) {
    return '기본값: $value';
  }

  @override
  String get ui_db_execute_query => '쿼리 실행';

  @override
  String get ui_db_enter_query => '여기에 SELECT 쿼리를 입력하세요...';

  @override
  String ui_db_showing_range(int start, int end) {
    return '$start - $end 표시 중';
  }

  @override
  String ui_db_query_returned(int count) {
    return '쿼리가 $count개의 행을 반환했습니다';
  }

  @override
  String get ui_app_installed_user_apps => '설치된 사용자 앱';

  @override
  String get ui_app_system_packages => '시스템 패키지';

  @override
  String get ui_app_backup_apk => '백업된 APK';

  @override
  String get ui_app_precise_storage => '정확한 저장소 계산';

  @override
  String get ui_app_grant_usage_access => '사용량 액세스 권한 부여';

  @override
  String get ui_app_usage_access_description =>
      'APK + 데이터 + 캐시를 포함한 정확한 앱 저장소 크기를 확인하려면 시스템 설정에서 ZenFile의 사용량 액세스 권한을 활성화하세요.';

  @override
  String get ui_backup_apk_open_folder => '백업 폴더 열기';

  @override
  String ui_backup_apk_success_with_path(String path) {
    return '$path에 백업되었습니다. 폴더를 여시겠습니까?';
  }

  @override
  String get ui_backup_apk_open => '열기';

  @override
  String get ui_clear_remote_cache_success => '원격 캐시가 정리되었습니다.';

  @override
  String get ui_clear_remote_cache_failed => '원격 캐시 정리 실패.';

  @override
  String get ui_app_system_settings => '시스템 설정 / 세부 정보';

  @override
  String get ui_app_restore_install => '복원 / 앱 설치';

  @override
  String get ui_app_size_label => '크기:';

  @override
  String get ui_app_installed_label => '설치일:';

  @override
  String get ui_app_backup_date_label => '백업일:';

  @override
  String get ui_batch_backup_progress => '선택한 앱을 백업하는 중...';

  @override
  String ui_batch_backup_success(int count) {
    return '$count개 앱을 ZenFile/Backups/Apps/에 백업했습니다';
  }

  @override
  String ui_batch_backup_failed(String error) {
    return '일부 앱 백업 실패: $error';
  }

  @override
  String get ui_app_search_backup => '백업 검색...';

  @override
  String get ui_app_sort_by_install_date => '설치 날짜로 정렬';

  @override
  String get ui_app_no_backup_found => '백업을 찾을 수 없음';

  @override
  String get ui_app_backup_empty_subtitle => '백업된 APK 및 APKS 파일 목록이 여기에 표시됩니다.';

  @override
  String ui_app_backup_search_not_found(String query) {
    return '\"$query\"와 일치하는 백업을 찾을 수 없습니다';
  }

  @override
  String ui_app_backup_size_date(String size, String date) {
    return '크기: $size • 백업 날짜: $date';
  }

  @override
  String get ui_app_split_apk => '분할 APK (APKS)';

  @override
  String get ui_app_single_apk => '단일 APK';

  @override
  String get ui_desktop_lyric => '데스크톱 가사';

  @override
  String get ui_auto_download_lyrics => '가사 자동 다운로드';

  @override
  String get ui_auto_download_lyrics_desc =>
      '로컬 가사가 없으면 자동으로 온라인 검색하며, 글자 단위 가사를 우선합니다';

  @override
  String get ui_lyric_priority => '가사 표시 우선순위';

  @override
  String get ui_lyric_priority_desc => '내장 가사와 로컬 .lrc가 모두 있을 때의 읽기 순서';

  @override
  String get ui_lyric_priority_embedded => '내장 가사 우선';

  @override
  String get ui_lyric_priority_local => '로컬 .lrc 우선';

  @override
  String get ui_search_history => '검색 기록';

  @override
  String get ui_clear_search_history => '지우기';

  @override
  String get ui_lyrics_auto_downloaded => '가사를 자동으로 다운로드했습니다';

  @override
  String get msg_overlay_permission_required =>
      '데스크톱 가사를 표시하려면 오버레이 권한이 필요합니다. 설정에서 권한을 부여한 후 다시 시도하세요.';

  @override
  String get msg_notification_permission_denied =>
      '재생 제어 패널을 표시하려면 알림 권한이 필요합니다. 설정을 열어 권한을 부여하시겠습니까?';

  @override
  String get msg_open_settings => '설정으로';

  @override
  String get msg_notification_not_granted =>
      '알림 권한이 허용되지 않아 재생 제어 알림을 표시할 수 없습니다. 설정에서 알림 권한을 활성화해 주세요.';

  @override
  String get msg_notification_blocked_hint =>
      '알림이 표시되지 않습니다. 알림 채널이 비활성화되어 있거나 배터리 최적화가 백그라운드 실행을 제한하고 있을 수 있습니다. 알림 권한과 배터리 최적화 설정을 확인해 주세요.';

  @override
  String get msg_audio_service_init_failed =>
      '백그라운드 재생 서비스 초기화에 실패하여 알림 컨트롤 버튼을 표시할 수 없습니다. 앱을 다시 시작해 보세요. 문제가 지속되면 시스템 설정에서 앱 데이터를 지우고 다시 여세요.';

  @override
  String get msg_notification_channel_disabled =>
      '알림 채널이 비활성화되어 있습니다. 설정 → 앱 관리 → ZenFile → 알림으로 이동하여 \"ZenFile Audio Player\" 채널을 찾아 활성화하세요.';

  @override
  String get ui_search_lyrics_online => '온라인 가사 검색';

  @override
  String get ui_lyrics_searching => '正在搜索歌词...';

  @override
  String get ui_lyrics_download_success_enhanced => '增强歌词下载成功！逐字显示已就绪';

  @override
  String get ui_lyrics_download_success => '歌词下载成功';

  @override
  String get ui_lyrics_not_found_online => '未找到匹配的歌词，试试调整歌曲信息后重试';

  @override
  String get ui_lyric_search_source => '가사 검색 소스';

  @override
  String get ui_lyric_source_auto => '자동';

  @override
  String get ui_lyric_source_qq => 'QQ음악';

  @override
  String get ui_lyric_source_kugou => '쿠고우';

  @override
  String get ui_lyric_source_lrclib => 'LRCLIB';

  @override
  String get ui_lyric_enhanced_tag => '글자 단위';

  @override
  String get ui_lyric_plain_tag => '행 단위';

  @override
  String get ui_lyric_no_result_all_sources => '모든 가사 소스에서 찾을 수 없습니다';

  @override
  String get ui_lyric_search_song_title => '곡 제목';

  @override
  String get ui_lyric_search_artist => '아티스트';

  @override
  String get msg_rotate_video => '비디오 회전';

  @override
  String get msg_aspect_fit => '원본 비율';

  @override
  String get msg_aspect_fill => '늘려 채우기';

  @override
  String get msg_aspect_center => '가운데';

  @override
  String get msg_aspect_16_9 => '16:9';

  @override
  String get msg_aspect_4_3 => '4:3';

  @override
  String get msg_aspect_custom => '사용자 지정';

  @override
  String get msg_aspect_fill_screen => '화면 채우기';

  @override
  String get msg_custom_aspect_ratio => '사용자 지정 화멸비';

  @override
  String get drawer_tools => '도구';

  @override
  String get open_with_native => '이 앱으로 열기';

  @override
  String get open_with_external => '외부 앱으로 열기';

  @override
  String get open_once => '이번만';

  @override
  String get open_always => '항상';

  @override
  String get video_reset_zoom => '화면 초기화';

  @override
  String get gesture_settings => '제스처 설정';

  @override
  String get long_press_speed => '길게 눌러 배속';

  @override
  String get vertical_sides => '세로 스와이프';

  @override
  String get brightness_on_left => '왼쪽: 밝기, 오른쪽: 볼륨';

  @override
  String get volume_on_left => '왼쪽: 볼륨, 오른쪽: 밝기';

  @override
  String get pick_file_type => '파일 형식 선택';

  @override
  String get file_type_text => '텍스트';

  @override
  String get file_type_audio => '오디오';

  @override
  String get file_type_video => '비디오';

  @override
  String get file_type_image => '이미지';

  @override
  String get file_type_text_desc => '텍스트로 열기';

  @override
  String get file_type_audio_desc => '오디오로 재생';

  @override
  String get file_type_video_desc => '비디오로 재생';

  @override
  String get file_type_image_desc => '이미지로 보기';

  @override
  String get drawer_edit_connection => '편집';

  @override
  String get cat_system => '시스템';

  @override
  String get cat_backup_restore => '백업/복원';

  @override
  String get cat_backup_restore_desc => '백업';

  @override
  String get cat_storage_volume => '저장소';

  @override
  String get ui_columns_per_row => '행당 열 수';

  @override
  String get ui_category_card_style => '카드 표시 스타일';

  @override
  String get ui_category_card_style_filled => '테두리';

  @override
  String get ui_category_card_style_minimal => '심플';

  @override
  String get ui_category_card_style_list => '목록';

  @override
  String get ui_2columns => '2열';

  @override
  String get ui_3columns => '3열';

  @override
  String get ui_4columns => '4열';

  @override
  String get ui_show_custom_entry => '사용자 지정';

  @override
  String get msge8b8e9b3 => '빠른 작업';

  @override
  String get msg04b7de53 => '자주 사용하는 기능에 빠르게 접근';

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
  String get prop_calc_hash => '해시 계산';

  @override
  String get prop_md5 => 'MD5';

  @override
  String get prop_sha256 => 'SHA-256';

  @override
  String get prop_hashing => '해시 계산 중…';

  @override
  String get prop_hash_failed => '해시 계산 실패';

  @override
  String get prop_tab_checksum => '체크섬';

  @override
  String get prop_sha1 => 'SHA-1';

  @override
  String get prop_checksum_note => '해시는 기기에서 오프라인으로 계산되며 아무것도 전송되지 않습니다.';

  @override
  String get prop_verify_hint => '공식 해시 값을 붙여넣어 비교';

  @override
  String get prop_verify_match => '일치 — 파일이 온전합니다';

  @override
  String get prop_verify_mismatch => '불일치 — 파일이 손상되었거나 변조되었을 수 있습니다';

  @override
  String get prop_verify_unknown => '인식할 수 없는 해시 형식(32 / 40 / 64자리 16진수)';

  @override
  String get msg_add_subtitle => '자막 추가';

  @override
  String get msg_subtitle_menu => '자막';

  @override
  String get msg_subtitle_size => '자막 크기';

  @override
  String get msg_subtitle_position => '자막 위치';

  @override
  String get msg_subtitle_pos_top => '위';

  @override
  String get msg_subtitle_pos_bottom => '아래';

  @override
  String get msg_subtitle_no_background => '자막 배경 제거';

  @override
  String get msg_auto_clean_cache => '캐시 자동 정리';

  @override
  String get msg_auto_clean_cache_hint => '탭하여 자동 정리 간격 설정';

  @override
  String get msg_auto_clean_cache_picker_hint => '슬라이드하여 자동 정리 간격 선택';

  @override
  String get msg_cache_clean_unit_day => '일';

  @override
  String get msg_cache_clean_unit_hour => '시간';

  @override
  String get msg_cache_clean_unit_minute => '분';

  @override
  String get msg_cache_clean_confirm => '확인';

  @override
  String get msg_quick_actions => '빠른 작업';

  @override
  String get msg_hwdec => 'HW';

  @override
  String get msg_swdec => 'SW';

  @override
  String get msg_toggle_decode => '하드웨어/소프트웨어 디코딩 전환';

  @override
  String get msg_subtitle_on => '자막 켜기';

  @override
  String get msg_subtitle_off => '자막 끄기';

  @override
  String get msg_no_subtitle => '자막 없음';

  @override
  String get msg_audio_track => '오디오 트랙';

  @override
  String get msg_subtitle_track => '자막 트랙';

  @override
  String get msg_no_audio_track => '오디오 트랙 없음';

  @override
  String get msg_no_subtitle_track => '자막 트랙 없음';

  @override
  String get msg_playlist => '재생 목록';

  @override
  String get msg_no_playlist => '재생 목록 없음';

  @override
  String get msg_slide_to_unlock => '밀기 / 탭하여 잠금 해제';

  @override
  String get msg_seconds_short => '초';

  @override
  String msg_long_press_speed(String speed) {
    return '$speed배속';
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
  String get ui_close_category => '카테고리 비활성화';

  @override
  String get ui_open_category => '카테고리 활성화';

  @override
  String get msg_custom_scan_paths => '사용자 정의 스캔 경로';

  @override
  String get notification_web_share_local_title => 'ZenFile 로컬 웹 공유';

  @override
  String get notification_web_share_internet_title => 'ZenFile 인터넷 웹 공유';

  @override
  String notification_web_share_running(Object url) {
    return '$url에서 실행 중';
  }

  @override
  String get notification_ftp_title => 'ZenFile FTP 서버';

  @override
  String notification_ftp_running(Object ip, Object port) {
    return 'ftp://$ip:$port에서 실행 중';
  }

  @override
  String get ui_download_links => '다운로드 링크';

  @override
  String get msg_editor_lines => '줄';

  @override
  String get msg_editor_modified => '수정됨';

  @override
  String get go_to_path => '경로로 이동';

  @override
  String get copy_path => '경로 복사';

  @override
  String get enter_path_hint => '절대 경로 입력...';

  @override
  String get breadcrumb_context_title => '경로 탐색 옵션';

  @override
  String get ui_instrumental_track_hint => '이 곡에는 가사가 없습니다, 음악을 즐기세요.';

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
      '즐겨찾기: 사용자 지정 경로/이름을 수동으로 즐겨찾기에 추가할 수 있는 \'+\' 버튼을 추가했으며, 카테고리별로 그룹화하여 표시됩니다.';

  @override
  String get changelog_v1127_new_2 =>
      '즐겨찾기: 즐겨찾기 항목을 편집(이름/경로/그룹)할 수 있게 되었으며, 그룹의 접기/펴기와 영속화를 지원합니다.';

  @override
  String get changelog_v1127_new_3 =>
      '즐겨찾기: 모든 즐겨찾기 추가 진입점(점 3개 메뉴/길게 누르기/상단 \'+\' 버튼)에서 그룹 선택이 가능해졌으며, 그룹을 길게 누르면 이름 변경/삭제, 항목을 길게 누르면 편집/삭제할 수 있습니다.';

  @override
  String get changelog_v1127_opt_1 =>
      'Android 15/16의 UI 지연을 체계적으로 수정(렌더링 레이어의 Impeller 폴백 회피 + IO 레이어 + 디코딩 레이어의 3차원 최적화).';

  @override
  String get changelog_v1127_fix_1 =>
      '선택 모드의 \'즐겨찾기\' 동작에서 그룹 선택기가 표시되지 않던 문제를 수정.';

  @override
  String get changelog_v1127_known_1 =>
      'SMB / FTP / SFTP 원격 동영상 재생은 일부 상황에서 여전히 버벅일 수 있으며 지속적으로 최적화 중입니다.';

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
  String get msg_pdf_quick_presets => '빠른 성능 사전 설정';

  @override
  String get msg_pdf_smooth_mode => '부드러운 모드';

  @override
  String get msg_pdf_detail_tuning => '세부 조정 옵션';

  @override
  String get msg_pdf_large_title => 'PDF 파일이 큽니다';

  @override
  String msg_pdf_large_body(String size) {
    return '파일 크기는 약 $size입니다. 내장 뷰어는 문서 전체를 분석하므로 응답 없음으로 판정될 수 있습니다. 다른 앱으로 여는 것을 권장합니다.';
  }

  @override
  String get msg_pdf_large_try_inline => '그래도 내장 뷰어로 열기';

  @override
  String get msg_pdf_large_render_failed => '내장 뷰어로 열 수 없습니다. 다른 앱으로 여세요';

  @override
  String get msg_pdf_large_empty => '이 PDF에는 읽을 수 있는 페이지가 없습니다';

  @override
  String get msg_pdf_single_page_scroll => '한 페이지씩 넘기기';

  @override
  String get msg_pdf_horizontal_scroll => '가로 (왼쪽에서 오른쪽으로)';

  @override
  String get msg_pdf_continuous => '연속';

  @override
  String get msg_pdf_single_page => '한 페이지';

  @override
  String get msg_pdf_vertical => '세로';

  @override
  String get msg_pdf_horizontal => '가로';

  @override
  String get changelog_v1125_new_1 =>
      '오디오 플레이어의 가사 버튼이 4가지 상태를 순환 전환하도록 개선되었고, 셔플 재생이 재생 모드 버튼에 통합되었습니다.';

  @override
  String get changelog_v1125_opt_1 =>
      '앱 시작 시 미디어 스캔 스케줄링(동시성·스로틀링)을 최적화하여 일부 기기에서 실행 몇 초 후 멈추는 문제를 완화했습니다.';

  @override
  String get changelog_v1125_opt_2 =>
      '카테고리 페이지의 「네트워크」 카테고리에 저장된 서버 수가 실시간으로 표시됩니다.';

  @override
  String get changelog_v1125_opt_3 =>
      '카테고리 페이지의 개수 텍스트와 「저장소 드라이브 선택」 제목을 현지화했습니다.';

  @override
  String get changelog_v1125_fix_1 =>
      '앱 데이터 삭제 후 「모든 파일 접근」 권한 팝업이 다시 표시되지 않아 오디오 파일을 열면 강제 종료되는 문제를 수정했습니다.';

  @override
  String get changelog_v1125_fix_2 =>
      'Android 13+ 및 Android 11에서 알림 미디어 제어 카드가 표시되지 않는 문제를 수정했습니다(알림 채널 사전 생성 및 시스템 버전별 재생 상태 로직 분기).';

  @override
  String get changelog_v1125_fix_3 =>
      '카테고리 페이지 그리드 보기에서 선택된 항목을 다시 탭해도 선택 해제되지 않는 문제를 수정했습니다.';

  @override
  String get changelog_v1125_fix_4 =>
      'SMB / FTP / SFTP 원격 동영상 스트리밍 안정성을 개선하고, 재생 몇 초 후 화면이 멈추고 결국 앱이 강제 종료되는 문제를 수정했습니다.';

  @override
  String get changelog_v1125_known_1 =>
      'SMB / FTP / SFTP 원격 동영상 재생이 일부 상황에서 여전히 끊길 수 있으며, 지속적으로 최적화 중입니다.';

  @override
  String get changelog_v1126_opt_1 =>
      'SMB 다운로드 속도 향상: 더블 버퍼 프리페치를 제거하고 단일 스레드 순차 읽기/쓰기로 변경하여 대용량 파일 전송 속도를 크게 개선했습니다.';

  @override
  String get changelog_v1126_opt_2 => '백업 아이콘 세트를 제거하여 앱(APK) 설치 크기를 크게 줄였습니다.';

  @override
  String get changelog_v1126_opt_3 =>
      '세부 개선: 드로어의 \'네트워크\' 목록의 점 세 개 버튼을 오른쪽 정렬로 변경하고 빠른 작업 페이지 제목이 자동으로 줄 바꿈되도록 했습니다.';

  @override
  String get changelog_v1126_fix_1 =>
      'FTP 다운로드 속도가 잘못하여 30~40MB/s로 제한되던 문제를 수정했습니다(쓰기 플러시 간격이 너무 짧았기 때문).';

  @override
  String get changelog_v1126_fix_2 =>
      '원격 클라이언트(SMB/FTP/SFTP)의 세 가지 문제 수정: 전송 취소, 목록 지연, 페이지 새로고침.';

  @override
  String get changelog_v1126_fix_3 => 'openlist 잔여로 인한 이상 현상을 수정했습니다.';

  @override
  String get changelog_v1126_known_1 =>
      'SMB / FTP / SFTP 원격 동영상 재생은 일부 상황에서 여전히 버벅일 수 있으며 지속적으로 최적화 중입니다.';

  @override
  String get ui_select_backup_path => '백업 경로 사용자 지정';

  @override
  String get ui_backup_path_local => '로컬';

  @override
  String get ui_backup_path_remote => '원격';

  @override
  String get ui_select_remote_connection => '원격 연결 선택';

  @override
  String get ui_no_backup_files => '백업 파일 없음';

  @override
  String get ui_please_select_backup_file => '복원할 백업 파일을 선택하세요';

  @override
  String get ui_restore_restart_title => '재시작 필요';

  @override
  String get ui_restore_restart_message =>
      '일부 설정은 앱을 다시 시작해야 적용됩니다. 지금 다시 시작하시겠습니까?';

  @override
  String get ui_restart => '다시 시작';

  @override
  String get ui_later => '나중에';

  @override
  String get ui_parent_directory => '상위 디렉터리';

  @override
  String get ui_compress_progress => '正在压缩';

  @override
  String get ui_extract_progress => '正在解压';

  @override
  String get ui_speed => '속도';

  @override
  String get ui_file_size => '파일 크기';

  @override
  String get changelog_v1128_new_1 =>
      '빠른 작업에 단일/분할 창 전환 버튼 추가(설정 → 파일 탐색기 → 분할 화면과 동기화)';

  @override
  String get changelog_v1128_new_2 =>
      '정렬 및 필터에서 카테고리 다중 선택 필터 지원(이미지/동영상/오디오/문서/압축/패키지/기타 조합 가능), 필터 기억 기능 추가';

  @override
  String get changelog_v1128_new_3 => '카테고리 화면에 \'백업/복원\' 바로가기 추가(기본 켜짐)';

  @override
  String get changelog_v1128_new_4 =>
      '원격 파일 및 폴더에 클라우드 배지 표시; \'원격 클라우드 배지 표시\' 토글 추가';

  @override
  String get changelog_v1128_opt_1 =>
      '크거나 많은 파일 압축 시 충돌/멈춤 해결: 스트리밍 압축/해제(상주 메모리 약 1MB)로 변경, 메모리 임계값 보호 및 분할/병합 지원';

  @override
  String get changelog_v1128_opt_2 =>
      '원격 동영상(SMB/FTP/SFTP) 재생 끊김 개선, 간헐적 지연 제거';

  @override
  String get changelog_v1128_opt_3 => '분할 창에서 정렬·크기/간격·카테고리 필터가 양쪽 창에 동기화 적용';

  @override
  String get changelog_v1128_opt_4 => '카테고리 아이콘을 테마 색상으로 통일; 각 카테고리 사용량 크기 표시';

  @override
  String get changelog_v1128_opt_5 => '전체 검색은 현재 폴더부터 시작(저장소 루트에서는 전체 검색으로 폴백)';

  @override
  String get changelog_v1128_fix_1 => '\'필터 기억\'을 꺼도 이전 필터가 남는 문제 수정';

  @override
  String get changelog_v1128_known_1 =>
      '분할 창에서는 크기/간격 조정이 아직 적용되지 않음(추후 버전에서 개선)';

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
  String get ui_global_search_hint => '파일, 앱, 설정 검색';

  @override
  String get ui_delete_item_confirm => '이 항목을 삭제하시겠습니까? 이 작업은 취소할 수 없습니다.';

  @override
  String ui_delete_items_confirm(int count) {
    return '선택한 $count개 항목을 삭제하시겠습니까? 이 작업은 취소할 수 없습니다.';
  }

  @override
  String get changelog_v1130_new_1 =>
      '원격 보호 PIN: 4자리 PIN을 설정하면 저장된 원격 서버 접근, 편집 페이지 진입, 카테고리 페이지의 원격 범위 전환 시 먼저 잠금 해제가 필요하며 원격 데이터 프라이버시를 보호합니다';

  @override
  String get changelog_v1130_new_2 =>
      '카테고리 페이지 로컬/원격 전환: 원격 디렉터리를 지원하는 모든 카테고리에서 로컬/원격 콘텐츠를 독립적으로 전환 가능';

  @override
  String get changelog_v1130_new_3 =>
      '백업 기능(로컬→원격): 자동 백업과 지금 백업 지원, 새 파일 감지가 자동 트리거되며 해당 카테고리 형식 파일만 백업';

  @override
  String get changelog_v1130_new_4 =>
      '원격 연결 마법사에 테스트 버튼 추가: 구성 저장 전 연결을 먼저 검증 가능';

  @override
  String get changelog_v1130_new_5 => '비디오/오디오 카테고리 메뉴에 플레이어 컨트롤러 표시 스위치 추가';

  @override
  String get changelog_v1130_new_6 =>
      '열기 방식 대화상자 통합: 브라우저/최근/카테고리 페이지의 점 3개 메뉴와 길게 누르기 메뉴 모두 앱 내 선택 대화상자 표시';

  @override
  String get changelog_v1130_new_7 =>
      '알 수 없는 형식 파일에서 이 앱으로 열기 선택 시 유형 선택기(텍스트/오디오/비디오/이미지) 표시 후 내장 뷰어로 열기';

  @override
  String get changelog_v1130_opt_1 =>
      '카테고리/브라우저 페이지의 카테고리·탐색 버튼을 하나로 통합, 가운데 탭으로 전환';

  @override
  String get changelog_v1130_opt_2 =>
      '이름 바꾸기 시 파일 이름 본문(확장자 제외) 자동 선택, 커서는 확장자 앞에 위치';

  @override
  String get changelog_v1130_opt_3 => '그리드/목록 보기 전환을 정렬 메뉴에 통합';

  @override
  String get changelog_v1130_opt_4 =>
      '카테고리별로 폴더/전체 항목 보기 모드를 독립 기억, 비디오/오디오는 폴더 보기 기본';

  @override
  String get changelog_v1130_opt_5 => '다운로드 카테고리 원격 백업 지원';

  @override
  String get changelog_v1130_opt_6 => '원격 이미지/비디오 썸네일 온디맨드 다운로드 표시';

  @override
  String get changelog_v1130_opt_7 =>
      '로컬 스캔에서 앱 캐시 디렉터리 제외, 원격 썸네일 열람 후 로컬 이미지 중복 수정';

  @override
  String get changelog_v1130_opt_8 =>
      '원격 파일 점 3개 메뉴와 길게 누르기 일괄 삭제/이름 바꾸기/복사/잘라내기/위치 찾기 동작';

  @override
  String get changelog_v1130_opt_9 =>
      '원격 폴더 하위 이동 시 디렉터리 구조 유지(DCIM/Pictures 등 최상위 디렉터리)';

  @override
  String get changelog_v1130_fix_1 => 'MIUI 저장소 권한 오분류로 시작 대화상자 무한 반복되던 문제 수정';

  @override
  String get changelog_v1130_fix_2 =>
      '카테고리 페이지에서 길게 누른 채 드래그 시 아이콘이 좌우 페이지로 전환되던 문제 수정';

  @override
  String get changelog_v1130_fix_3 => '이미지 카테고리에서 폴더별 하위 이동 후 스크린샷이 사라지던 문제 수정';

  @override
  String get ui_remote_guard => '원격 가드';

  @override
  String get ui_remote_guard_desc =>
      'Set a password to protect remote server access. Enter it after app launch or manual lock.';

  @override
  String get ui_remote_guard_enabled => '사용 중';

  @override
  String get ui_remote_guard_disabled => '사용 안 함';

  @override
  String get ui_remote_guard_set_pin => 'PIN 설정';

  @override
  String get ui_remote_guard_enter_pin => 'PIN 입력';

  @override
  String get ui_remote_guard_confirm_pin => 'PIN 확인';

  @override
  String get ui_remote_guard_pin_mismatch => 'PIN이 일치하지 않습니다. 다시 시도하세요.';

  @override
  String get ui_remote_guard_wrong_pin => 'PIN이 올바르지 않습니다. 다시 시도하세요.';

  @override
  String get ui_remote_guard_change_pin => '비밀번호 변경';

  @override
  String get ui_remote_guard_pin_hint => '비밀번호(문자, 숫자 또는 기호)';

  @override
  String get ui_remote_guard_lock_now => '지금 잠금';

  @override
  String get ui_remote_guard_lock_now_desc =>
      '잠금 후 원격 서버에 접근하려면 PIN을 입력해야 합니다.';

  @override
  String get ui_security_settings => '보안 설정';

  @override
  String get ui_remote_guard_switch_desc => '저장된 원격 서버가 보호됩니다; 접근 전 PIN 필요';

  @override
  String get ui_app_lock => '앱 실행 보호';

  @override
  String get ui_app_lock_desc =>
      'Require your password to unlock the app each time it launches';

  @override
  String get ui_app_lock_set_pin_first => 'Set a password before enabling';

  @override
  String get ui_remote_guard_enter_current_pin => '현재 PIN 입력';

  @override
  String get ui_remote_guard_reencrypting => '숨긴 파일 재암호화 중…';

  @override
  String get ui_remote_guard_pin_changed => 'PIN이 변경됨';

  @override
  String get ui_remote_guard_change_pin_failed =>
      '일부 파일 재암호화에 실패했습니다. PIN은 변경되지 않았습니다.';

  @override
  String get ui_change_vault_pin_desc =>
      '보안 설정 및 금고 잠금 해제 비밀번호를 변경합니다. 암호화된 파일에는 영향을 주지 않습니다';

  @override
  String get ui_auto_backup => '자동 백업';

  @override
  String get ui_backup => '백업';

  @override
  String get ui_backup_now => '지금 백업';

  @override
  String get ui_local => '로컬';

  @override
  String get ui_no_remote_path => '사용자 지정 원격 경로가 없습니다';

  @override
  String get ui_remote => '원격';

  @override
  String get ui_sync_done => '백업 완료';

  @override
  String get ui_syncing => '백업 중...';

  @override
  String get ui_test => '테스트';

  @override
  String get ui_test_failed => '테스트 실패';

  @override
  String get ui_test_failed_reason => '실패 원인';

  @override
  String get ui_test_success => '테스트 성공';

  @override
  String get ui_test_success_desc => '연결 성공, 서버 설정이 올바릅니다';

  @override
  String get ui_show_remote_files => '원격 파일 표시';

  @override
  String get ui_hide_remote_files => '원격 파일 숨기기';

  @override
  String get changelog_v1130_new_8 =>
      '동영상 플레이어에 소프트/하드 디코딩 전환 스위치를 추가하여 디바이스 디코딩 성능에 따라 화질과 성능을 선택할 수 있습니다.';

  @override
  String get changelog_v1130_new_9 =>
      '카테고리 페이지에서 새로고침 완료 후 \"새로고침 완료\" 알림을 표시하며 다국어를 지원합니다.';

  @override
  String get changelog_v1130_opt_10 =>
      '이미지/동영상/스크린샷에 디스크 캐시를 추가하여, 매번 미디어 라이브러리를 다시 스캔하지 않고도 시작 시 카테고리 목록이 즉시 표시됩니다(대용량 다파일 기기의 약 1분 대기 문제 해결).';

  @override
  String get changelog_v1130_opt_11 =>
      '카테고리 개수가 즉시 정확해집니다. 캐시 복원 후 바로 개수와 목록을 갱신하여 이전 시작 시점의 오래된 개수를 더 이상 표시하지 않습니다.';

  @override
  String get changelog_v1130_opt_12 =>
      '오디오 로딩을 독점 우선 방식으로 변경하여, 오디오를 먼저 로드한 뒤 동영상/이미지를 로드함으로써 대용량 기기에서 미디어 라이브러리 경합으로 오디오가 0으로 사라지는 것을 방지합니다.';

  @override
  String get changelog_v1130_opt_13 =>
      '오디오 인덱스 캐시를 원자적 쓰기 + 별도 스레드 디코딩으로 변경하여, 쓰기 도중 중단되어도 손상된 파일이 남지 않고 메인 스레드도 큰 캐시로 인한 지연이나 OOM이 발생하지 않습니다.';

  @override
  String get changelog_v1130_opt_14 =>
      '오디오 로딩 재시도 시 최대 결과 집합을 유지하여, 미디어 라이브러리 사용 중 일부 결과가 이미 표시된 내용을 덮어쓰는 것을 방지합니다.';

  @override
  String get changelog_v1130_fix_4 =>
      '대용량 다파일 기기(512GB 저장소, 수만 개의 미디어 파일 등)에서 시작 후 오디오 카테고리가 비워지고 동영상/이미지 로딩 완료 후 오디오가 사라지는 문제를 수정.';

  @override
  String get changelog_v1130_fix_5 =>
      '릴리스 빌드 컴파일 오류 수정(SongModel.getMap 호출 방식, VideoController에 dispose() 없음).';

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
  String get ui_batch_backup => '백업';

  @override
  String get ui_batch_share => '공유';

  @override
  String get ui_batch_uninstall => '제거';

  @override
  String ui_batch_uninstall_confirm(Object count) {
    return '선택한 $count개의 앱을 제거하시겠습니까?';
  }

  @override
  String get ui_app_open_location => '위치 표시';

  @override
  String get img_dimensions => '크기';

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
  String get ui_draw => '그리기';

  @override
  String get ui_edit => '편집';

  @override
  String get ui_color => '색상';

  @override
  String get ui_width => '굵기';

  @override
  String get ui_text => '텍스트';

  @override
  String get ui_rect => '사각형';

  @override
  String get ui_ellipse => '타원';

  @override
  String get ui_line => '직선';

  @override
  String get ui_mosaic => '모자이크';

  @override
  String get ui_pen => '펜';

  @override
  String get ui_arrow => '화살표';

  @override
  String get ui_brush_size => '브러시 크기';

  @override
  String get editor_rotate_flip => 'Rotate & Flip';

  @override
  String get editor_flip => '뒤집기';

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
  String get editor_passport_413_531 => '여권';

  @override
  String get editor_preset_1inch => '1촌';

  @override
  String get editor_preset_2inch => '2촌';

  @override
  String get editor_preset_small_1inch => '소1촌';

  @override
  String get editor_preset_large_1inch => '대1촌';

  @override
  String get editor_preset_us_visa => '미국 비자';

  @override
  String get editor_id_presets => '증명사진 프리셋';

  @override
  String get editor_quality => '품질 (파일 크기)';

  @override
  String get editor_mode_pixel => '픽셀';

  @override
  String get editor_mode_physical => '실제 크기';

  @override
  String get editor_physical_title => '실제 크기 → 픽셀 (DPI 변환)';

  @override
  String get editor_width_mm => '너비 (mm)';

  @override
  String get editor_height_mm => '높이 (mm)';

  @override
  String get editor_dpi => 'DPI';

  @override
  String get editor_preset_id_photo => '증명사진 35×25mm';

  @override
  String get editor_preset_passport => '여권 35×45mm';

  @override
  String get editor_preset_us_visa_mm => '미국 비자 51×51mm';

  @override
  String editor_pixel_auto(int w, int h) {
    return '→ $w × $h px';
  }

  @override
  String get editor_pixel_result => '픽셀 (자동)';

  @override
  String get editor_width_px => '너비 (px)';

  @override
  String get editor_height_px => '높이 (px)';

  @override
  String get editor_file_size_limit_title => '파일 크기 제한 (JPEG)';

  @override
  String get editor_file_size_limit_label => '목표 크기 (KB), 비어있음=무제한';

  @override
  String get editor_strip_metadata => 'Remove all metadata (EXIF / GPS / ICC)';

  @override
  String get editor_save_as_copy => 'Save as copy';

  @override
  String get editor_overwrite_original => 'Overwrite original';

  @override
  String get editor_reset => '재설정';

  @override
  String get editor_exit_confirm_title => '편집을 종료할까요?';

  @override
  String get editor_exit_confirm_message => '저장하지 않은 변경 사항이 사라집니다';

  @override
  String get editor_exit_discard => '종료';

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
  String get img_rotate => '회전';

  @override
  String get img_info_format => '형식';

  @override
  String get img_info_file_time => '시간';

  @override
  String get img_info_file_info => '파일 정보';

  @override
  String get img_info_save_path => '저장 경로';

  @override
  String get img_info_shoot_location => '촬영 위치';

  @override
  String get img_info_camera_params => '촬영 매개변수';

  @override
  String get img_info_device => '기기';

  @override
  String get img_info_shutter => '셔터';

  @override
  String get img_info_iso => 'ISO';

  @override
  String get img_info_ev => 'EV';

  @override
  String get img_info_aperture => '조리개';

  @override
  String get img_info_focal_length => '초점 거리';

  @override
  String get img_info_flash => '플래시';

  @override
  String get img_info_histogram => '히스토그램';

  @override
  String get img_info_no_exif => 'EXIF 정보 없음';

  @override
  String get img_info_no_location => '위치 정보 없음';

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
  String get quick_transfer => '빠른 전송';

  @override
  String get quick_transfer_send => '보내기';

  @override
  String get quick_transfer_receive => '받기';

  @override
  String get quick_transfer_send_hint =>
      '공유할 폴더를 선택하세요. 같은 Wi-Fi의 기기가 주소를 브라우저에서 열면 다운로드합니다.';

  @override
  String get quick_transfer_receive_hint =>
      '저장 폴더를 선택하세요. 같은 Wi-Fi의 기기가 주소를 브라우저에서 열면 이 기기에 업로드합니다.';

  @override
  String get quick_transfer_share_dir => '공유 폴더';

  @override
  String get quick_transfer_save_dir => '저장 위치';

  @override
  String get quick_transfer_default_share => '기본: 내부 저장소 루트';

  @override
  String get quick_transfer_default_save => '기본: 내부 저장소 루트';

  @override
  String get quick_transfer_online => '활성';

  @override
  String get quick_transfer_address => '이 기기 주소';

  @override
  String get quick_transfer_copy => '복사';

  @override
  String get quick_transfer_copied => '주소 복사됨';

  @override
  String get quick_transfer_send_tip =>
      '위 주소를 상대방에게 보내면 브라우저에서 열어 선택한 폴더의 파일을 다운로드합니다.';

  @override
  String get quick_transfer_receive_tip =>
      '위 주소를 상대방에게 보내면 브라우저에서 열어 이 기기의 선택한 폴더로 파일을 업로드합니다.';

  @override
  String get quick_transfer_connected => '연결된 기기';

  @override
  String quick_transfer_started(Object url) {
    return '빠른 전송 시작됨: $url';
  }

  @override
  String get quick_transfer_stopped => '빠른 전송 중지됨';

  @override
  String get quick_transfer_running => '빠른 전송이 실행 중입니다. 먼저 중지하세요';

  @override
  String quick_transfer_running_at(Object url) {
    return '실행 중: $url';
  }

  @override
  String quick_transfer_failed(Object error) {
    return '빠른 전송 시작 실패: $error';
  }

  @override
  String get wol_title => 'LAN 웨이크 온';

  @override
  String get wol_add_device => '기기 추가';

  @override
  String get wol_edit_device => '기기 편집';

  @override
  String get wol_name => '기기 이름';

  @override
  String get wol_name_hint => '예: 내 PC';

  @override
  String get wol_mac => 'MAC 주소';

  @override
  String get wol_broadcast => '브로드캐스트 주소';

  @override
  String get wol_port => '포트';

  @override
  String get wol_wake => '깨우기';

  @override
  String get wol_sent => '웨이크 패킷을 전송했습니다';

  @override
  String get wol_send_failed => '전송 실패. 네트워크 연결을 확인하세요';

  @override
  String get wol_invalid_mac => 'MAC 주소 형식이 잘못되었습니다';

  @override
  String get wol_empty => '기기가 없습니다. 오른쪽 아래 버튼으로 추가하세요';

  @override
  String wol_delete_confirm(Object name) {
    return '기기 \"$name\"을(를) 삭제할까요?';
  }

  @override
  String get editor_undo => '실행 취소';

  @override
  String get editor_text_hint => '텍스트 입력';

  @override
  String get editor_font_bold => '굵게';

  @override
  String get editor_font_italic => '기울임꼴';

  @override
  String get editor_font_underline => '밑줄';

  @override
  String get wol_port_hint => '선택 사항';

  @override
  String get quick_transfer_nearby_devices => '주변 기기';

  @override
  String get quick_transfer_pair_show => '페어링 코드 표시';

  @override
  String get quick_transfer_pair_scan => '페어링 코드 스캔';

  @override
  String get quick_transfer_pair_hint => '다른 기기에서 스캔하면 자동으로 페어링됩니다';

  @override
  String get quick_transfer_pair_invalid =>
      '페어링 코드가 유효하지 않거나 만료되었습니다. 다시 생성해 주세요.';

  @override
  String get quick_transfer_scanning => '주변 기기 검색 중…';

  @override
  String get quick_transfer_scan_hint => '두 기기 모두 빠른 전송을 열고 이 화면을 전경에 유지해야 합니다';

  @override
  String get quick_transfer_tap_to_connect => '기기 이름을 탭하여 연결';

  @override
  String quick_transfer_connecting(Object name) {
    return '$name에 연결 중…';
  }

  @override
  String quick_transfer_connected_as(Object role) {
    return '연결됨(이 기기는 $role)';
  }

  @override
  String get quick_transfer_role_owner => '보낸 사람';

  @override
  String get quick_transfer_role_client => '받는 사람';

  @override
  String get quick_transfer_select_files => '보낼 파일 / 폴더 선택';

  @override
  String quick_transfer_selected_summary(Object count, Object size) {
    return '$count개 항목, 총 $size';
  }

  @override
  String get quick_transfer_begin_send => '전송 시작';

  @override
  String quick_transfer_incoming(Object name) {
    return '$name의 전송 요청 수신';
  }

  @override
  String quick_transfer_incoming_files(Object count, Object size) {
    return '$count개 파일, $size';
  }

  @override
  String get quick_transfer_accept => '수락';

  @override
  String get quick_transfer_reject => '거절';

  @override
  String get quick_transfer_sending => '보내는 중…';

  @override
  String get quick_transfer_receiving => '받는 중…';

  @override
  String get quick_transfer_complete => '전송 완료';

  @override
  String get quick_transfer_waiting_peer => '상대방의 연결 대기 중…';

  @override
  String get quick_transfer_connected_waiting_files =>
      '연결됨. 상대방이 파일을 보내기를 기다리는 중…';

  @override
  String get quick_transfer_permission_why =>
      'WiFi Direct 검색에 위치/주변 기기 권한이 필요합니다. 위치 정보는 수집되지 않습니다.';

  @override
  String get quick_transfer_permission_required =>
      '빠른 전송은 기기를 찾으려면 위치 / 주변 기기 권한이 필요합니다';

  @override
  String get quick_transfer_not_supported =>
      '이 기기는 WiFi Direct 빠른 전송을 지원하지 않습니다';

  @override
  String get quick_transfer_disconnect => '연결 해제';

  @override
  String get quick_transfer_cancel => '취소';

  @override
  String get quick_transfer_save_to => '저장 위치';

  @override
  String get quick_transfer_send_mode => '보내기';

  @override
  String get quick_transfer_receive_mode => '받기';

  @override
  String get quick_transfer_device_name => '이 기기';

  @override
  String get quick_transfer_retry => '다시 시도';

  @override
  String get quick_transfer_permission_grant => '권한 부여 및 계속';

  @override
  String get quick_transfer_open_settings => '설정 열기';

  @override
  String get quick_transfer_wifi_required =>
      'WLAN(WiFi)를 켜주세요. 빠른 전송에 WiFi Direct가 필요합니다.';

  @override
  String get quick_transfer_create_group_failed =>
      '빠른 전송 연결을 설정하지 못했습니다. WLAN을 켜고 위치/주변 기기 권한을 허용해 주세요.';

  @override
  String get quick_transfer_receive_path => '저장 경로';

  @override
  String get quick_transfer_change_path => '변경';

  @override
  String get quick_transfer_back => '뒤로';

  @override
  String get quick_transfer_send_button => '볾내기';

  @override
  String get quick_transfer_receive_button => '받기';

  @override
  String get quick_transfer_open_location => '파일 위치 열기';

  @override
  String get quick_transfer_receive_complete => '수신 완료';

  @override
  String quick_transfer_files_saved_to(Object path) {
    return '파일이 $path에 저장되었습니다';
  }

  @override
  String get quick_transfer_connect_btn => '연결';

  @override
  String get quick_transfer_connected_btn => '연결됨';

  @override
  String get quick_transfer_forget_device => '기기 삭제';

  @override
  String get quick_transfer_peer_unreachable =>
      '이 기기에 연결할 수 없습니다. 상대방이 빠른 전송을 열고 근처에 있는지 확인하세요.';

  @override
  String get quick_transfer_available_peers => '연결 가능한 기기';

  @override
  String quick_transfer_selected_count(Object count) {
    return '$count개 선택됨';
  }

  @override
  String get changelog_v1133_new_1 =>
      '빠른 전송(LAN): 독립된 보내기/받기 모드, 주변 기기 레이더 탐지, 연결 상태, 전송 전 확인, 받은 후 앱 브라우저에서 한 번에 열기, 권한 안내 포함. 10개 언어 완전 지원.';

  @override
  String get changelog_v1133_new_2 => '카테고리 아이콘 라벨 표시 전환.';

  @override
  String get changelog_v1133_new_3 => 'AMOLED 전체 페이지 순수 검은색 테마.';

  @override
  String get changelog_v1133_new_4 => '백그라운드 재생 절전 방지(배터리 최적화 화이트리스트 + 웨이크락).';

  @override
  String get changelog_v1133_new_5 =>
      '이미지 편집기: 물리적 크기(mm + DPI), 프리셋 템플릿(증명사진 / 여권 / 미국 비자), 파일 크기 제한.';

  @override
  String get changelog_v1133_new_6 =>
      '오디오 이퀄라이저 5 프리셋(원음 / HD보컬 / 베이스 / 라이브 / 재즈).';

  @override
  String get changelog_v1133_new_7 =>
      '동영상 플레이어: 내장 다중 오디오/자막 트랙 선택, 제스처 최적화(두 번 탭하여 일시정지/재생, 길게 누르기로 배속, 좌우 스와이프로 탐색).';

  @override
  String get changelog_v1133_new_8 => '드로어 / 사용자 지정 바로가기: 빠른 전송 항목 추가.';

  @override
  String get changelog_v1133_opt_1 =>
      '이미지 뷰어: 상단 정보 바 재구성(크기/시간/형식/용량/EXIF), 회전을 저장하지 않는 미리보기만으로 변경, EXIF 실시간 표시, 파일 이름 제목 복원.';

  @override
  String get changelog_v1133_opt_2 =>
      '동영상 플레이어: 하단 버튼 레이아웃/순서, 세로 넘침 수정, 시스템 회전 시 자동 가로 전체화면, 크기 조절(화면 채우기 / cover), 가로 전체화면 카메라 검은색 여백 수정.';

  @override
  String get changelog_v1133_opt_3 => '오디오 플레이어: 이퀄라이저 프리셋 전환 적용, 저음/보컬 왜곡 수정.';

  @override
  String get changelog_v1133_opt_4 =>
      '동영상 볼륨: 플레이어 슬라이더가 이제 시스템 미디어 볼륨과 실시간 동기화됩니다.';

  @override
  String get changelog_v1133_opt_5 => '오디오 재생 모드: 앱 재시작 후에도 유지됩니다.';

  @override
  String get changelog_v1133_opt_6 =>
      '이미지 편집: 자르기 비율 수정(정사각형 / 4:3 / 3:4 / 증명사진).';

  @override
  String get changelog_v1133_fix_1 =>
      '텍스트 편집기: 알 수 없는 파일을 \'텍스트로 열기\'로 열 때 하드코딩된 오류 메시지를 다국어화.';

  @override
  String get changelog_v1133_fix_2 => '데스크톱 가사: 권한 중국어 하드코딩 Toast를 다국어화.';

  @override
  String get changelog_v1133_fix_3 => '디렉터리 선택기: 중국어 하드코딩 \'선택 고정\' 버튼을 다국어화.';

  @override
  String get changelog_v1133_fix_4 =>
      '제한된 디렉터리(Android/data | obb): 로컬/원격 복사 오류 재수정(2차).';

  @override
  String get changelog_v1133_fix_5 =>
      '길게 누르기 메뉴: v1.1.32 표시 구조 복원(고대비 배경 + 테두리).';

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
  String get ftp_server_stopped => 'FTP 서버가 중지되었습니다';

  @override
  String get cat_toolbox => '도구상자';

  @override
  String get cat_toolbox_desc => '도구';

  @override
  String quick_transfer_waiting_for_x(Object name) {
    return '$name이(가) 연결을 탭할 때까지 대기 중…';
  }

  @override
  String get quick_transfer_ask_peer_connect =>
      '상대 기기에서도 빠른 전송에서 이 기기의 \'연결\' 버튼을 탭하도록 하세요';

  @override
  String get ui_scan_shares => '공유 스캔';

  @override
  String get ui_scanning_shares => '공유 스캔 중…';

  @override
  String get ui_select_share_to_fill => '공유 이름을 탭하여 입력';

  @override
  String get ui_no_shares_found => '공유를 찾을 수 없음';

  @override
  String get ui_anonymous_login => '익명 로그인';

  @override
  String ui_share_scan_failed(Object error) {
    return '공유 스캔 실패: $error';
  }

  @override
  String get ui_scan_lan_devices => 'LAN 장치 스캔';

  @override
  String get ui_scanning_lan => 'LAN 장치 스캔 중…';

  @override
  String get ui_lan_no_devices => 'LAN에서 SMB 장치를 찾을 수 없음';

  @override
  String get ui_lan_scan_hint => '장치를 탭하여 주소와 공유 이름 입력';

  @override
  String get ui_lan_no_server_devices => 'LAN에서 파일 서버를 찾을 수 없습니다';

  @override
  String ui_lan_scan_failed(Object error) {
    return 'LAN 장치 스캔 실패: $error';
  }

  @override
  String get ui_lan_tap_to_fill => '장치를 탭하여 주소와 포트 입력';

  @override
  String get ui_enter_host_first => '먼저 호스트 주소와 포트를 입력하세요';

  @override
  String get vault_enter_password => '잠금 해제하려면 비밀번호 입력';

  @override
  String get vault_set_password => '비밀번호 설정';

  @override
  String get vault_confirm_password => '확인을 위해 다시 입력';

  @override
  String get vault_pins_mismatch => '비밀번호가 일치하지 않습니다';

  @override
  String get vault_incorrect_password => '잘못된 비밀번호';

  @override
  String get vault_password_set => '비밀번호가 설정되었습니다';

  @override
  String get vault_next => '다음';

  @override
  String get vault_unlock => '잠금 해제';

  @override
  String get vault_use_keypad => '숫자 키패드 사용';

  @override
  String get vault_use_text_input => '영숫자 사용';

  @override
  String get vault_fingerprint => '지문으로 잠금 해제';

  @override
  String get vault_fingerprint_failed => '지문 인증에 실패했습니다';

  @override
  String get vault_min_length => '비밀번호는 최소 4자 이상이어야 합니다';

  @override
  String get vault_pwd_alphanumeric => '비밀번호(문자, 숫자 또는 기호)';

  @override
  String get vault_enable_fingerprint => '지문 잠금 해제 사용';

  @override
  String get vault_biometric_desc => '지문을 사용하여 금고를 빠르게 잠금 해제하세요';

  @override
  String get vault_export_backup => '백업 내보내기';

  @override
  String get vault_export_backup_desc => '암호화된 금고 백업 내보내기 (.zip)';

  @override
  String get vault_import_backup => '백업 가져오기';

  @override
  String get vault_backup_restore => '백업/복원';

  @override
  String get vault_import_backup_desc => '백업에서 금고 복원 (.zip)';

  @override
  String get vault_uninstall_warning_title => '제거 경고';

  @override
  String get vault_uninstall_warning =>
      '앱을 제거하면 샌드박스 암호화가 삭제됩니다. 먼저 백업을 내보내세요.';

  @override
  String get vault_backup_exported => '백업 내보낸 위치:';

  @override
  String get vault_backup_imported => '가져온 항목';

  @override
  String get vault_export_failed => '백업 내보내기 실패';

  @override
  String get vault_import_failed => '백업 가져오기 실패';

  @override
  String get ui_font_size => '글꼴';

  @override
  String get ui_line_width => '선 굵기';

  @override
  String archive_open_failed_with_reason(String e) {
    return '열 수 없습니다: $e';
  }

  @override
  String archive_extract_failed_with_reason(String e) {
    return '압축 해제 실패: $e';
  }

  @override
  String get archive_unsupported_format =>
      '파일이 비어 있거나 압축을 해제할 수 없습니다(파일이 너무 크거나, 손상되었거나, 지원되지 않는 압축 형식일 수 있습니다)';

  @override
  String get vault_export_backup_confirm => '백업 파일이 다음 위치에 저장됩니다:';

  @override
  String get vault_import_only_zip => '.zip 백업 파일만 지원됩니다';

  @override
  String get vault_import_password_hint =>
      '이 백업은 다른 비밀번호를 사용합니다. 백업을 만들 때 사용한 비밀번호로 금고를 다시 잠금 해제해 주세요';

  @override
  String get vault_open_backup_location => '백업이 저장된 폴더를 열까요?';

  @override
  String get open_file => 'Open';

  @override
  String get open_in_location => 'Open file location';

  @override
  String get open_with_title => 'Open with';

  @override
  String get open_with_no_apps => '이 파일을 열 수 있는 앱을 찾을 수 없습니다';

  @override
  String get share_permission_title => 'Permission required';

  @override
  String get share_permission_message =>
      'ZenFile does not have permission to access this file. Please share it again or grant permission and retry.';

  @override
  String get qqGroup => 'QQ 그룹: 792408214';

  @override
  String get emailCopied => '이메일이 클립보드에 복사되었습니다';

  @override
  String get vt_scanning => 'VirusTotal로 스캔 중(해시 조회)...';

  @override
  String get vt_uploading => 'VirusTotal에 업로드 후 분석을 기다리는 중입니다(약 1~2분)...';

  @override
  String get vt_safe_title => '검사 결과: 안전';

  @override
  String get vt_risk_title => '검사 결과: 위험 감지';

  @override
  String get vt_unknown_title => '검사 결과: 미등록';

  @override
  String vt_malicious_count(Object n) {
    return '악성 탐지 엔진: $n';
  }

  @override
  String vt_suspicious_count(Object n) {
    return '의심 엔진: $n';
  }

  @override
  String vt_harmless_count(Object n) {
    return '무해 엔진: $n';
  }

  @override
  String vt_undetected_count(Object n) {
    return '미탐지 엔진: $n';
  }

  @override
  String get vt_not_found_msg =>
      '이 파일은 아직 VirusTotal 데이터베이스에 없습니다. 전체 검사를 위해 업로드하거나 건너뛰고 설치를 계속할 수 있습니다.';

  @override
  String vt_scan_failed(Object error) {
    return '검사 실패: $error';
  }

  @override
  String get vt_no_key_msg =>
      'VirusTotal API 키가 설정되지 않아 검사를 건너뛰고 설치했습니다. 설정에서 키를 구성하면 설치 전 검사가 활성화됩니다.';

  @override
  String get vt_continue_install => '그래도 설치';

  @override
  String get vt_upload_scan => '업로드하여 전체 검사';

  @override
  String get vt_open_report => '전체 보고서 보기';

  @override
  String get vt_apikey_title => 'VirusTotal API 키';

  @override
  String get vt_apikey_subtitle => 'APK 설치 전 자동 보안 검사(virustotal.com에서 무료 발급)';

  @override
  String get vt_apikey_dialog_title => 'VirusTotal API 키 구성';

  @override
  String get vt_apikey_hint => 'API 키를 붙여넣으세요(무료: 분당 4회)';

  @override
  String get vt_save => '저장';

  @override
  String get vt_key_saved => 'VirusTotal API 키가 저장되었습니다';

  @override
  String get vt_key_invalid => 'API 키가 유효하지 않습니다. 확인 후 다시 시도하세요';

  @override
  String vt_key_masked(Object mask) {
    return '구성됨($mask)';
  }

  @override
  String get vt_scan_before_install => 'VirusTotal로 APK 검사 중...';

  @override
  String get vt_skip => '건너뛰기';

  @override
  String get vt_retry => '재시도';

  @override
  String get vt_cancel => '취소';

  @override
  String get vt_analyzing => 'VirusTotal 분석 결과를 기다리는 중...';

  @override
  String get vt_settings_title => 'APK 설치 보안 검사';

  @override
  String get vt_settings_subtitle => 'APK 설치 전 악성 소프트웨어 자동 감지(VirusTotal 기반)';

  @override
  String get vt_what_is_title => '이것은 무엇인가요?';

  @override
  String get vt_what_is_desc =>
      '활성화하면 APK 설치 전 VirusTotal로 악성 소프트웨어를 자동 검사합니다. API 키가 없어도 기존과 동일하게 설치되며 사용에 영향을 주지 않습니다.';

  @override
  String get vt_api_key_label => 'API 키';

  @override
  String get vt_current_key_configured => '구성됨';

  @override
  String get vt_not_configured => '구성되지 않음';

  @override
  String get vt_api_key_hint => 'VirusTotal API 키를 붙여넣으세요';

  @override
  String get vt_save_key => '저장 및 확인';

  @override
  String get vt_how_to_get_title => 'API 키를 얻는 방법';

  @override
  String get vt_step_1 => '1. virustotal.com을 열고 로그인(Google 계정으로 무료 가입 가능)';

  @override
  String get vt_step_2 => '2. 오른쪽 상단 아바타를 누르고 \"API key\" 선택';

  @override
  String get vt_step_3 => '3. 복사 아이콘을 눌러 API 키 복사';

  @override
  String get vt_step_4 => '4. 이 페이지로 돌아와 위 입력창에 붙여넣기';

  @override
  String get vt_step_5 => '5. \"저장 및 확인\"을 누르세요. 잘못된 키는 알림이 표시됩니다';

  @override
  String get vt_open_vt => '공식 사이트 열기';

  @override
  String get vt_limit_note => '무료 계정 한도: 분당 4회 요청. 일상적인 설치 검사에 충분합니다.';

  @override
  String get vt_privacy_note =>
      '개인정보 보호: 기본적으로 파일 해시만 조회에 전송되며 파일 자체는 전송되지 않습니다. 파일이 전송되는 것은 사용자가 \"전체 검사를 위해 업로드\"를 직접 선택한 경우에만 해당됩니다.';

  @override
  String get vt_silent_install => '자동 설치';

  @override
  String get vt_silent_install_ready =>
      'Root 또는 Shizuku 권한이 감지되었습니다 — 확인 없이 설치됩니다';

  @override
  String get vt_silent_install_requires => '활성화하려면 Root 또는 Shizuku 권한이 필요합니다';

  @override
  String get vt_install_success => '설치 성공';

  @override
  String get vt_keep_apk => '설치 후 APK 유지';

  @override
  String get vt_keep_apk_desc =>
      '설치 전 임시 복사본을 만들어 시스템 설치자가 원본 APK를 자동으로 삭제하는 것을 방지합니다';

  @override
  String get apk_open_mode_title => 'APK 열기 방식';

  @override
  String get apk_open_mode_desc =>
      'APK를 열 때 시스템 선택기를 사용하여 InstallerX 같은 서드파티 설치기가 처리하도록 합니다. 끄면 내장 설치기를 사용합니다.';

  @override
  String get vt_install => '설치';

  @override
  String get vt_direct_install => '직접 설치';

  @override
  String get biometric_verify_hint => '계속하려면 지문을 인증하세요';

  @override
  String get biometric_reason_vault => '지문 인증으로 금고 잠금을 해제합니다';

  @override
  String get biometric_reason_remote_guard => '지문 인증으로 원격 가드를 통과합니다';

  @override
  String get biometric_reason_app_lock => '지문 인증으로 앱에 들어갑니다';

  @override
  String get vt_install_settings_title => 'APK 설치 설정';

  @override
  String get vt_install_settings_subtitle => '자동 설치, 설치 프로그램 유지, 보안 검사';

  @override
  String get ui_noise_filter_images_subtitle => '아이콘과 아주 작은 이미지 숨기기 (<30KB)';

  @override
  String get ui_noise_filter_videos_subtitle => '짧은 클립과 조각 숨기기 (<1MB)';

  @override
  String get ui_noise_filter_screenshots_subtitle => '알림/바로가기 아이콘 숨기기 (<5KB)';

  @override
  String get ui_noise_filter_audios_subtitle => '효과음/알림/녹음 숨기기 (<60초)';

  @override
  String get ui_noise_filter_documents_subtitle => '손상/빈 문서 숨기기 (0KB)';

  @override
  String get ui_noise_filter_archives_subtitle => '손상/빈 압축 파일 숨기기 (<100B)';

  @override
  String get ui_noise_filter_downloads_subtitle => '손상/빈 다운로드 숨기기 (0KB)';

  @override
  String get ui_noise_filter_apks_subtitle => '손상/아주 작은 APK 숨기기 (<100KB)';

  @override
  String get ui_media_filter_title => '필터 설정';

  @override
  String get ui_media_filter_description => '이 카테고리의 파일 필터 조건을 사용자 지정';

  @override
  String get ui_media_filter_master_switch => '스마트 필터 사용';

  @override
  String get ui_media_filter_master_hint =>
      '활성화되면 아래 규칙에 따라 작은 파일, 짧은 동영상/오디오 등의 노이즈가 필터링됩니다';

  @override
  String get ui_media_filter_rules => '필터 규칙';

  @override
  String get ui_media_filter_restore_default => '기본값 복원';

  @override
  String get ui_category_settings_title => '카테고리 설정';

  @override
  String get ui_category_settings_description => '이 카테고리의 필터 규칙과 스캔 위치를 관리합니다';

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
  String get vt_extracting => '압축 해제 중…';

  @override
  String get vt_no_apk_in_bundle => '번들에서 설치 가능한 APK를 찾을 수 없습니다';

  @override
  String get vt_split_installer_launch_failed => '분할 APK 설치 프로그램을 시작할 수 없습니다';

  @override
  String get vt_extract_failed => '패키지 압축 해제 실패: ';

  @override
  String get vt_open_report_failed => '보고서 링크를 열 수 없습니다';

  @override
  String get vt_silent_fallback => '자동 설치를 시도했지만 권한이 부족합니다. 시스템 설치 프로그램을 사용합니다';

  @override
  String get ui_nav_back => '뒤로';

  @override
  String get ui_nav_forward => '앞으로';

  @override
  String get ui_custom_theme => '사용자 정의';

  @override
  String get ui_preset_colors => '미리 설정된 색상';

  @override
  String get crypt_settings_title => '비밀번호 설정';

  @override
  String get vault_config_password => '비밀번호 설정';

  @override
  String get ui_playback_resume_group => '재생 및 이어 재생';

  @override
  String get ui_show_player_controller_desc => '목록 상단에 ‘이어 재생’ 표시줄 표시';

  @override
  String get ui_remember_playback_position => '재생 위치 기억';

  @override
  String get ui_remember_playback_position_desc =>
      '끄면 재생 위치는 기억하지 않지만 마지막 재생 파일은 기록합니다(처음부터 재생)';

  @override
  String get dual_host_test_direct => '직접 연결';

  @override
  String get dual_host_test_fallback => '대체 회선';

  @override
  String get transfer_mode_title => '동시 파일 전송';

  @override
  String get transfer_mode_desc =>
      '사용 시 여러 파일을 동시에 전송하여 최대 속도를 냅니다. 비활성화 시 하나씩 순서대로 전송하며 완료되는 대로 서버에 즉시 저장하므로 연결이 끊겨도 완료된 파일은 손실되지 않습니다(모바일 데이터 / VPN 터널에 적합)';

  @override
  String get more_transfer_short => '동시 전송';

  @override
  String get more_summary_none => '없음';

  @override
  String get multi_thread_title => '멀티 스레드 전송';

  @override
  String get multi_thread_desc =>
      '큰 파일 하나를 여러 조각으로 나누어 여러 연결로 병렬 다운로드합니다. 지연이 크거나 연결별 속도 제한이 있는 서버에서 빠릅니다. WebDAV/FTP는 세그먼트를 지원하지 않으면 단일 연결로 자동 전환됩니다.';

  @override
  String get multi_thread_short => '멀티 스레드';

  @override
  String get remote_download_progress => '로컬 캐시에 다운로드 중';

  @override
  String get dual_host_title => '듀얼 라우트(원격 접속)';

  @override
  String get dual_host_desc =>
      '기본 주소는 로컬 네트워크(LAN)로 직접 연결됩니다. 1.2초 안에 연결되지 않으면 ZenFile이 아래 대체 주소로 자동 전환합니다';

  @override
  String get dual_host_fallback_host => '대체 원격 주소(예: Tailscale IP)';

  @override
  String get dual_host_fallback_port => '대체 포트';

  @override
  String get dual_host_use_proxy => '대체 주소에 SOCKS5 프록시 사용';

  @override
  String get dual_host_route_indicator => '라우트 상태 표시기 표시';

  @override
  String get dual_host_route_indicator_desc =>
      '연결 상태 표시는 탐색 모음의 생성된 이중 연결 아이콘에 표시됩니다 - 초록 집(LAN), 파란 터널(SOCKS5), 노란 검색(연결 없음).';

  @override
  String get dual_host_vpn_indicator => '시스템 VPN 활성 시 VPN 배지 표시';

  @override
  String get dual_host_vpn_indicator_desc => '연결 아이콘 왼쪽 위의 컴팩트한 VPN 배지';

  @override
  String get dual_host_ping_interval => 'NAS 탐색 간격';

  @override
  String get dual_host_seconds => '초';

  @override
  String get remote_shortcut_pin_title => '홈 화면에 추가';

  @override
  String remote_shortcut_pin_sent(String name) {
    return '\"$name\" 바로가기 생성 요청을 홈 화면에 보냈습니다';
  }

  @override
  String get remote_intent_dialog_title => '자동화 Intent(MacroDroid)';

  @override
  String get remote_intent_dialog_body_intent =>
      '1. \"Intent 보내기\" 동작 사용:\n• 대상: Activity\n• 패키지/클래스: 비워 둠\n• Extras — 유형 \"문자열\":';

  @override
  String get remote_intent_dialog_body_url => '2. 또는 \"URL 열기\" 사용:';

  @override
  String get remote_intent_label_action => 'Action(동작)';

  @override
  String get remote_intent_label_conn_id => 'Extra 1: connection_id(이름 또는 ID)';

  @override
  String get remote_intent_label_remote_path =>
      'Extra 2: remote_path(대상 폴더 경로)';

  @override
  String get remote_intent_label_uri => 'URI 링크';

  @override
  String remote_shortcut_open_failed(String name, String error) {
    return '$name을(를) 열지 못했습니다: $error';
  }

  @override
  String get cl211_features => '새 기능';

  @override
  String get cl211_feat_1 =>
      '자신의 이미지로 사용자 지정 앱 아이콘: 설정 → 화면 및 테마 → 앱 아이콘. 이미지를 선택하면 홈 화면에 바로가기나 1×1 위젯으로 추가할 수 있습니다. 또한 이전에 \"추가됨\"이라고 표시됐지만 실제로 추가되지 않던 문제를 수정했습니다. 실행기가 바로가기를 차단하면 위젯을 사용하세요.';

  @override
  String get cl211_feat_2 =>
      '삭제 확인을 끌 수 있게 되었습니다: 삭제 대화상자에 \"다시 묻지 않음\" 체크박스가 추가되고, 설정 → 파일 작업 및 뷰어에 \"삭제 전 확인\" 스위치가 추가되었습니다.';

  @override
  String get cl211_ui => 'UI 및 조작';

  @override
  String get cl211_ui_1 =>
      '모든 진행 대화상자가 이중 링으로 통일되었습니다: 바깥쪽 링은 전체 진행률, 안쪽 녹색 링은 현재 파일 진행률을 표시하며 복사/이동, 압축/해제, 암호화/복호화, 보관함 가져오기 및 복원, 카테고리 백업을 포함합니다.';

  @override
  String get cl211_ui_2 =>
      '동영상 재생 컨트롤이 작아지고 진행 표시줄 바로 위로 아래로 이동하여 화면 중앙을 가리지 않습니다.';

  @override
  String get cl211_ui_3 =>
      '보관함 내부 암호화 목록에 \"제거\" 동작이 추가되었습니다 — 목록에서만 제거되며 디스크의 암호화 파일에는 영향을 주지 않습니다.';

  @override
  String get cl211_fixes => '수정';

  @override
  String get cl211_fix_1 =>
      '일부 기기에서 동영상 재생 시 검은 화면(소리만 있고 영상 없음)이 발생하던 문제를 수정했습니다. 1.1.42에서 도입된 렌더러 호환성 문제가 원인이며, 이제 범용 렌더링을 사용하고 하드웨어 디코딩 이상 시 자동으로 소프트웨어 디코딩으로 전환하여 재생을 이어갑니다.';

  @override
  String get cl211_fix_2 =>
      'SMB / FTP / SFTP를 통한 원격 동영상 재생이 몇 초마다 멈추고, 탐색 후 진행 표시줄이 처음으로 돌아가던 문제를 수정했습니다.';

  @override
  String get cl211_fix_3 =>
      'FTP에서 디렉터리를 열거나 상위로 이동할 때 가끔 매우 오래 걸리던 문제를 수정했습니다.';

  @override
  String get cl211_fix_4 =>
      '큰 파일이나 여러 파일 압축 시 진행률이 100%에서 오래 멈추던 문제를 수정했습니다. ZIP 압축은 이제 파일 단위로 스트리밍되어 메모리 사용량이 크게 줄어들면서도 진행률이 계속 나아갑니다.';

  @override
  String get cl211_fix_5 =>
      '음악 플레이어가 모든 곡을 \"FLAC • 24-bit\"로 표시하던 문제를 수정했습니다. 이제 실제 형식이 표시되며, 무손실 형식은 실제 비트 심도도 표시됩니다.';

  @override
  String get cl211_fix_6 =>
      '보관함 암호 설정이나 내부 암호화 후, 암호화되지 않은 파일을 열 때 보관함 암호를 잘못 요구하던 문제를 수정했습니다.';

  @override
  String get cl211_fix_7 =>
      '보관함 메시지의 두 가지 오류를 수정했습니다: 암호를 틀렸을 때 \"먼저 마스터 암호를 설정하세요\"라고 잘못 표시되던 것, 그리고 암호화/복호화 결과 토스트가 비중국어 환경에서도 중국어로 표시되던 것입니다.';

  @override
  String get cl212_features => '새로운 기능';

  @override
  String get cl212_feat_1 =>
      'APK 열기 방식 전환 가능: 설정 → APK 설치 설정에 \"APK 열기 방식\"이 추가되어 내장 설치기와 시스템 선택기를 전환할 수 있습니다. 시스템 선택기를 사용하면 ZenFile이 APK 열기를 강제로 가로채지 않으므로 InstallerX, InstallWithOptions 같은 서드파티 설치기가 정상적으로 처리할 수 있고, 일괄 설치 시 매번 길게 눌러 \"열기 방식\"을 고를 필요가 없습니다.';

  @override
  String get cl212_ui => 'UI 및 상호작용';

  @override
  String get cl212_ui_1 =>
      '\"크기 및 간격\" 조정 범위 확대: 카드 간격 슬라이더 하한을 40%에서 -50%로 완화했습니다. 0%에서는 카드 테두리가 붙고, 음수값은 인접 카드 테두리가 한 줄로 겹칩니다. 또한 기본값을 0%로 변경했습니다(새 설치는 처음부터 붙고, 이미 설정한 경우 기존 값 유지).';

  @override
  String get cl212_ui_2 =>
      '사용자 지정 바로가기 대화상자: \"아이콘 모양\"과 \"한 줄당 열 수\"가 나란히 배치된 버튼에서 드롭다운으로 바뀌어 레이아웃이 더 컴팩트해졌습니다.';

  @override
  String get cl212_fixes => '버그 수정';

  @override
  String get cl212_fix_1 =>
      '지문 잠금 기본값을 끄기로 변경: 설치 후 설정 → 보안의 지문 잠금은 기본적으로 꺼져 있으며 직접 켜야 하므로, 새 설치나 업데이트 후 생체 인식 잠금이 자동으로 켜지지 않습니다.';

  @override
  String get cl212_fix_2 =>
      'APK 보안 검사 API 키를 다시 설정할 수 없던 문제 수정: 이전에는 키를 저장한 후 스위치를 끄고 다시 켜도 설정 화면이 다시 열리지 않았습니다. 이제 스위치와 카드 탭 모두에서 설정 화면이 열립니다.';

  @override
  String get cl212_fix_3 =>
      'Shizuku 권한을 부여했음에도 \"권한 부족\"이 표시되어 무음 설치가 안 되던 문제 수정: Shizuku 경로는 시스템 PackageInstaller 세션으로 설치하도록 변경되어, 일부 시스템에서 금지된 shell 설치 명령에 의존하지 않습니다.';

  @override
  String get cl213_fixes => '버그 수정';

  @override
  String get cl213_feat_2 =>
      '원격 파일「열기 방식」이 저장됩니다: 「항상 이 앱 / 외부 앱으로 열기」를 선택하면 같은 종류의 파일은 다시 묻지 않고 바로 열립니다.';

  @override
  String get cl213_fix_1 =>
      '수정: 원격 이미지 뷰어에서 좌우 스와이프가 이미 다운로드된 이미지만 반복하던 문제를 수정했습니다. 이제 원격 폴더의 다른 이미지를 넘겨 보며 필요할 때 다운로드합니다.';

  @override
  String get cl213_fix_2 =>
      '수정: 연결 테스트 창 등 일부 화면이 한국어·일본어·독일어 등에서 중국어로 표시되던 문제(미번역 placeholder)를 수정하고 각 언어 번역을 보완했습니다.';

  @override
  String get cl213_fix_3 => '수정: 번체 중국어(대만)에서 일부 문구가 간체로 표시되던 문제를 수정했습니다.';

  @override
  String get cl213_features => '원격 탐색 및 오류 표시';

  @override
  String get cl213_feat_1 =>
      'FTP / WebDAV / SFTP / SMB 등 원격 클라이언트 오류가 영문 예외 대신 명확한 다국어 메시지(연결 실패, 로그인 실패, 시간 초과, 권한 없음, 파일 없음 등)로 표시되어 원인을 쉽게 이해할 수 있습니다.';

  @override
  String get remote_err_cancelled => '작업이 취소되었습니다';

  @override
  String get remote_err_auth =>
      '로그인 실패: 사용자 이름이나 비밀번호가 잘못되었습니다. 키 로그인 시 개인키와 비밀번호를 확인하세요.';

  @override
  String get remote_err_not_connected => '서버에 연결되어 있지 않습니다. 먼저 연결한 후 다시 시도하세요.';

  @override
  String get remote_err_not_found => '파일 또는 폴더가 존재하지 않습니다(이동되거나 삭제되었을 수 있음).';

  @override
  String get remote_err_timeout =>
      '연결 시간 초과: 서버 응답이 너무 느리거나 네트워크가 불안정합니다. 나중에 다시 시도하세요.';

  @override
  String get remote_err_connection =>
      '서버에 연결할 수 없습니다: 주소, 포트, 네트워크 및 서버가 실행 중인지 확인하세요.';

  @override
  String get remote_err_reconnect => '서버와의 연결이 끊겼습니다. 다시 연결을 시도하는 중입니다.';

  @override
  String get remote_err_download => '다운로드 실패. 네트워크를 확인하고 다시 시도하세요.';

  @override
  String get remote_err_upload => '업로드 실패. 네트워크를 확인하고 다시 시도하세요.';

  @override
  String get remote_err_delete => '삭제 실패. 다시 시도하세요.';

  @override
  String get remote_err_rename => '이름 변경 실패. 다시 시도하세요.';

  @override
  String get remote_err_create_dir => '폴더 생성 실패. 다시 시도하세요.';

  @override
  String get remote_err_dir_open => '이 폴더를 열 수 없습니다. 접근 권한이 있는지 확인하세요.';

  @override
  String remote_err_server(Object code) {
    return '서버가 오류를 반환했습니다(상태 코드 $code). 서버 관리자에게 문의하세요.';
  }

  @override
  String get remote_err_generic => '작업 실패. 다시 시도하세요.';

  @override
  String get app_icon_add_title => '홈 화면에 추가';

  @override
  String get app_icon_add_body =>
      'Android는 외부 이미지로 앱 기본 아이콘을 직접 교체할 수 없습니다. 아래 방법으로 사용자 이미지를 홈 화면에 배치할 수 있습니다:';

  @override
  String get app_icon_add_shortcut => '바로가기';

  @override
  String get app_icon_add_shortcut_desc => '사용자 이미지를 사용한 실행 아이콘을 홈 화면에 추가합니다';

  @override
  String get app_icon_add_widget => '홈 화면 위젯';

  @override
  String get app_icon_add_widget_desc => '1×1 위젯, 모든 런처 지원';

  @override
  String get app_icon_add_change_image => '이미지 변경';

  @override
  String get app_icon_add_change_image_desc => '아이콘으로 사용할 이미지를 다시 선택';

  @override
  String get app_icon_add_cancelled => '추가되지 않음: 취소되었습니다';

  @override
  String get app_icon_add_unsupported =>
      '현재 런처는 자동 추가를 지원하지 않습니다. 홈 화면을 길게 눌러 직접 추가하세요';

  @override
  String get vault_encrypt_done => '암호화 성공';

  @override
  String get vault_decrypt_done => '복호화 성공';

  @override
  String vault_encrypt_partial(Object failed, Object success) {
    return '암호화 완료: 성공 $success개, 실패 $failed개';
  }

  @override
  String vault_decrypt_partial(Object failed, Object success) {
    return '복호화 완료: 성공 $success개, 실패 $failed개';
  }

  @override
  String get vault_no_encrypted_selected => '선택된 암호화 항목이 없습니다';

  @override
  String vault_decrypt_confirm_multi_desc(Object count) {
    return '선택한 암호화 파일 $count개를 복호화할까요? 복호화 후 파일은 일반 파일로 복원됩니다.';
  }

  @override
  String get vault_removed_from_list => '목록에서 제거되었습니다';

  @override
  String get cl210_feat_6 =>
      '데시벨 측정기 추가: 도구 상자나 측면 메뉴에서 열어 주변 소음을 실시간으로 측정하고, 소음 곡선과 환경 판정, 청력에 미치는 영향 안내를 함께 보여 줍니다.';

  @override
  String get cl210_features => '새로운 기능';

  @override
  String get cl210_feat_1 =>
      '동영상 백그라운드 재생: 메뉴에 「백그라운드 재생」이 추가되어 재생 화면을 닫아도 알림에서 재생, 일시정지, 진행 위치를 조작할 수 있습니다.';

  @override
  String get cl210_feat_2 =>
      '동영상 타이머 종료: 15 / 30 / 45 / 60분 후 재생을 멈출 수 있으며, 설정한 타이머는 언제든 취소할 수 있습니다.';

  @override
  String get cl210_feat_3 =>
      '폴더의 「다른 앱으로 열기」: 이전에는 파일에만 있던 항목으로, 그리드·목록·이중 창 모두에서 사용할 수 있습니다.';

  @override
  String get cl210_feat_4 =>
      '속성 항목 보강: 브라우저, 최근 항목, 카테고리 화면의 점 세 개 메뉴에서 파일과 폴더의 속성을 볼 수 있습니다.';

  @override
  String get cl210_feat_5 => '홈 폴더 해제: 이미 홈으로 지정한 폴더의 메뉴에 「홈 설정 해제」가 표시됩니다.';

  @override
  String get cl210_ui => '화면과 조작';

  @override
  String get cl210_ui_1 =>
      '점 세 개 메뉴가 아이콘 격자로 바뀌었습니다. 아이콘은 위쪽, 이름은 아래쪽에 놓이고 긴 이름은 두 줄로 표시되며 항목 수에 따라 3열 또는 4열로 정렬됩니다.';

  @override
  String get cl210_ui_2 =>
      '브라우저와 카테고리 화면의 메뉴 순서를 통일했습니다. 「홈으로 설정」은 「위치에서 보기」와 같은 자리에 놓입니다.';

  @override
  String get cl210_ui_3 =>
      '아이콘 격자의 정렬을 개선했습니다. 번역된 긴 이름이 줄바꿈되어도 같은 줄의 아이콘은 같은 높이에 놓입니다.';

  @override
  String get cl210_ui_4 =>
      '파일과 폴더의 점 세 개 버튼이 세로 방향으로 바뀌었습니다. 그리드·목록·간단히 보기 모두에 적용됩니다.';

  @override
  String get cl210_ui_5 =>
      '동영상 재생 개선: 좌우로 밀어 탐색해도 재생이 멈추지 않으며, 잠금 버튼이 왼쪽 중앙으로 이동해 항상 표시됩니다.';

  @override
  String get cl210_fixes => '수정 사항';

  @override
  String get cl210_fix_1 =>
      '제한된 Android/data, Android/obb 폴더에서 파일·폴더·압축 파일을 만들 수 없던 문제를 수정했습니다. 쓰기 경로 방식을 바로잡고 권한을 앱 폴더별로 부여하도록 변경했습니다.';

  @override
  String get cl210_fix_2 =>
      '만들기 실패가 더 이상 조용히 지나가지 않습니다. 실패하면 이유를 보여 주고, Android/data 최상위에서 만들려 하면 앱 폴더로 들어가도록 안내합니다.';

  @override
  String get cl210_fix_3 =>
      '카테고리 화면의 다중 선택 메뉴에서 「맨 위에 고정」이 동작하지 않던 문제를 수정했습니다(고정은 저장되었지만 목록이 다시 정렬되지 않았습니다). 메뉴 이름도 「고정 해제」로 바로잡았습니다.';

  @override
  String get cl210_fix_4 =>
      '「홈 설정 해제」가 동작하지 않던 문제를 수정했습니다. 홈 설정이 실제로 지워지지 않았습니다.';

  @override
  String get cl210_fix_5 => '일부 화면에서 「속성」이 반응하지 않던 문제를 수정했습니다.';

  @override
  String get cl200_notice => '버전 및 패키지 이름 변경 (반드시 읽어주세요)';

  @override
  String get cl200_notice_1 =>
      '버전이 2.0.0으로 올라가고 패키지 이름(애플리케이션 ID)이 com.sequl.zenfile에서 com.sequl.zenfile2로 바뀝니다. 2.0은 별도 앱으로 설치되며 1.x를 덮어쓰지 않습니다.';

  @override
  String get cl200_notice_2 =>
      '변경 이유: 금고의 암호화 구조가 크게 개편되어 이전 버전의 금고 데이터와 호환되지 않습니다. 패키지 이름을 바꾸면 두 버전을 함께 둘 수 있어, 덮어쓰기 설치로 인한 기존 금고 데이터 손실을 막을 수 있습니다.';

  @override
  String get cl200_notice_3 =>
      '먼저 직접 백업하세요: 이전 버전에서 「금고 → 백업/복원 → 백업 내보내기」를 실행한 뒤, 새 버전에서 「금고 → 백업/복원 → 백업 가져오기」를 실행하세요.';

  @override
  String get cl200_notice_4 =>
      '새 버전에서 데이터가 모두 확인된 뒤에야 이전 버전을 삭제하세요. 샌드박스 암호화 파일은 앱 전용 디렉터리에 있어 앱을 삭제하면 함께 지워지므로, 먼저 삭제하지 마세요.';

  @override
  String get cl200_notice_5 =>
      '패키지 이름이 바뀌었으므로 Shizuku처럼 패키지 단위로 부여되는 권한은 새 버전에서 다시 허용해야 합니다.';

  @override
  String get cl200_vault => '금고';

  @override
  String get cl200_vault_1 =>
      '여러 비밀번호 프로필: 폴더마다 다른 비밀번호 프로필을 지정할 수 있습니다. 암호화와 복호화는 모두 기기에서 이루어지며 마스터 비밀번호와 솔트는 기기 밖으로 나가지 않습니다.';

  @override
  String get cl200_vault_2 =>
      '원격 암호 폴더: 클라우드의 rclone crypt 폴더를 바로 연결해 클라이언트에서 복호화하여 일반 이름으로 표시합니다. 오디오와 비디오는 스트리밍 재생을 지원하므로 전체를 내려받을 필요가 없습니다.';

  @override
  String get cl200_vault_3 =>
      '원위치 암호화: 파일을 있던 자리에서 암호화하므로 위치와 폴더 구조가 그대로 유지됩니다. 브라우저에는 🔐 배지가 표시되고 다른 앱에는 암호문 이름만 보입니다.';

  @override
  String get cl200_vault_4 =>
      '도움말: 금고 홈 오른쪽 위의 「활성화됨」 배지가 「도움말」 버튼으로 바뀌었습니다. 주요 기능, 기본 조작, 호환성을 설명합니다.';

  @override
  String get cl200_settings => '설정 변경';

  @override
  String get cl200_settings_1 => '금고 홈에 있던 「보안 설정」이 「설정」 페이지로 이동했습니다.';

  @override
  String get cl200_fixes => '수정 및 개선';

  @override
  String get cl200_fix_1 =>
      '브라우저의 원격 암호 폴더에서 모든 파일 아이콘이 알 수 없는 형식으로 표시되던 문제를 수정했습니다.';

  @override
  String get cl200_fix_2 =>
      '원격 암호 오디오·비디오를 스트리밍 재생할 수 없고 이미지가 표시되지 않던 문제를 수정했습니다(클라우드가 파일 크기를 반환하지 않아 복호화 크기가 0이 되는 경우였습니다).';

  @override
  String get cl200_fix_3 => '원격 암호 폴더에서 썸네일이 불러와지지 않던 문제를 수정했습니다.';

  @override
  String get cl200_fix_4 =>
      '청크마다 불필요한 네트워크 요청을 없애 스트리밍 성능을 개선했습니다. 원격 암호 미디어의 재생과 탐색이 훨씬 부드러워집니다.';

  @override
  String get vault_help => '도움말';

  @override
  String get vault_help_title => '금고 도움말';

  @override
  String get vault_help_intro =>
      '금고는 rclone과 동일한 crypt 형식을 사용합니다. 암호화와 복호화는 모두 기기에서 이루어지며 키는 기기 밖으로 나가지 않습니다.';

  @override
  String get vault_help_highlights => '주요 기능';

  @override
  String get vault_help_hl1_title => '제로 지식 암호화';

  @override
  String get vault_help_hl1_desc =>
      '마스터 비밀번호와 솔트는 기기에만 저장되므로 클라우드 서비스나 제3자는 파일을 복호화할 수 없습니다.';

  @override
  String get vault_help_hl2_title => 'rclone · OpenList 호환';

  @override
  String get vault_help_hl2_desc =>
      '동일한 crypt 형식을 사용하므로 PC의 rclone으로 같은 파일을 그대로 복호화할 수 있습니다.';

  @override
  String get vault_help_hl3_title => '여러 비밀번호와 원격 직접 읽기';

  @override
  String get vault_help_hl3_desc =>
      '폴더마다 다른 비밀번호 프로필을 지정할 수 있고, 원격 암호 폴더는 전체를 내려받지 않고도 탐색·재생할 수 있습니다.';

  @override
  String get vault_help_basics => '기본 조작';

  @override
  String get vault_help_b1_title => '① 마스터 비밀번호 먼저 설정';

  @override
  String get vault_help_b1_desc =>
      '「비밀번호 설정」에서 마스터 비밀번호와 솔트를 설정하고 반드시 기억하세요. 금고 잠금 해제 비밀번호와는 별개입니다.';

  @override
  String get vault_help_b2_title => '② 파일 암호화';

  @override
  String get vault_help_b2_desc =>
      '브라우저에서 파일을 선택한 뒤 암호화를 누르고 「원위치 암호화」 또는 「샌드박스 암호화」를 고릅니다.';

  @override
  String get vault_help_b3_title => '③ 보기와 열기';

  @override
  String get vault_help_b3_desc =>
      '암호화된 항목은 금고에 목록으로 표시되며, 누르면 임시로 복호화되어 미리보기가 열립니다.';

  @override
  String get vault_help_b4_title => '④ 복호화하여 복원';

  @override
  String get vault_help_b4_desc => '항목을 선택하고 복호화하면 일반 파일로 원래 위치에 복원됩니다.';

  @override
  String get vault_help_b5_title => '⑤ 백업과 복원';

  @override
  String get vault_help_b5_desc =>
      '「백업/복원」에서 암호화 설정이 포함된 백업을 내보내세요. 앱을 삭제하기 전에 반드시 실행하세요.';

  @override
  String get vault_help_compat => '호환성';

  @override
  String get vault_help_c1_title => '암호화 형식';

  @override
  String get vault_help_c1_desc =>
      '내용은 XSalsa20-Poly1305, 파일 이름은 EME 암호화 후 base32/base64로 인코딩되며 .bin 접미사를 붙일 수 있습니다.';

  @override
  String get vault_help_c2_title => '클라우드와 동기화';

  @override
  String get vault_help_c2_desc =>
      '암호문은 어떤 클라우드나 동기화 도구로도 그대로 동기화됩니다. 서버에는 암호문만 보이며 실제 파일 이름은 노출되지 않습니다.';

  @override
  String get vault_help_c3_title => '알려진 제한';

  @override
  String get vault_help_c3_desc =>
      '암호화하면 파일 이름이 훨씬 길어져 너무 긴 이름은 실패할 수 있습니다. 이름 변경은 반드시 이 앱에서 하세요. 암호문 이름을 직접 고치면 복호화할 수 없습니다.';

  @override
  String get vault_help_inplace => '원위치 암호화';

  @override
  String get vault_help_inplace_intro =>
      '원위치 암호화는 파일을 있던 자리에서 암호화합니다. 내용과 파일 이름이 암호문으로 바뀌고, 파일은 원래 폴더에 그대로 남아 금고 전용 디렉터리로 이동하지 않습니다.';

  @override
  String get vault_help_ip1_title => '원본 폴더와의 관계';

  @override
  String get vault_help_ip1_desc =>
      '위치와 폴더 구조는 그대로이며, 브라우저에서는 암호화된 파일에 🔐 배지가 표시됩니다.';

  @override
  String get vault_help_ip2_title => '다른 앱에서 보이는 모습';

  @override
  String get vault_help_ip2_desc =>
      '다른 파일 관리자나 플레이어에는 의미 없는 암호문 이름만 보이고 열 수 없습니다. 이것이 바로 보호 효과입니다.';

  @override
  String get vault_help_ip3_title => '적합한 상황';

  @override
  String get vault_help_ip3_desc =>
      '폴더 구조를 유지하면서 서드파티 클라우드 앱이 계속 동기화하도록 하고 싶을 때 적합합니다.';

  @override
  String get vault_help_ip4_title => '위험과 권장 사항';

  @override
  String get vault_help_ip4_desc =>
      '암호화는 원본 파일을 직접 바꾸므로 중단되면 일부 파일이 남을 수 있습니다. 중요한 파일은 미리 백업하고, 복호화할 때는 대상 폴더에 쓰기 권한이 있는지 확인하세요.';

  @override
  String get vault_help_notice => '주의 사항';

  @override
  String get vault_help_n1 =>
      '이미 암호화에 사용한 비밀번호와 솔트는 변경할 수 없습니다. 바꾸려면 새 프로필을 만드세요.';

  @override
  String get vault_help_n2 => '샌드박스 암호화 파일은 앱 전용 디렉터리에 저장되며 앱을 삭제하면 함께 지워집니다.';

  @override
  String get vault_help_n3 =>
      '마스터 비밀번호를 잊으면 어떤 암호화 파일도 복구할 수 없습니다. 반드시 백업을 내보내어 보관하세요.';

  @override
  String get vault_remote_encrypt => '원격 암호화';

  @override
  String get vault_import_source_title => '암호화 소스 선택';

  @override
  String get vault_import_source_remote => '원격';

  @override
  String get vault_import_source_remote_desc =>
      '원격 암호화 폴더를 연결하거나 로컬 파일을 암호화하여 업로드';

  @override
  String get vault_link_remote_crypt_desc =>
      '서버의 기존 rclone crypt 폴더 연결 (기기에서 복호화)';

  @override
  String get vault_encrypt_upload => '암호화하여 원격에 업로드';

  @override
  String get vault_encrypt_upload_desc => '로컬 파일을 선택하여 암호화한 뒤 원격 서버에 업로드';

  @override
  String get vault_encrypt_uploading => '암호화 및 업로드 중…';

  @override
  String get vault_encrypt_upload_done => '암호화 업로드 완료';

  @override
  String get vault_encrypt_upload_failed => '암호화 업로드 실패';

  @override
  String get crypt_remote_upload => '암호화 업로드';

  @override
  String get crypt_remote_download => '복호화 다운로드';

  @override
  String get crypt_remote_downloading => '복호화 및 다운로드 중…';

  @override
  String get crypt_remote_download_done => '복호화 다운로드 완료';

  @override
  String get crypt_remote_download_failed => '복호화 다운로드 실패';

  @override
  String get vault_remote_crypt_open_failed => '원격 암호화 파일을 열지 못했습니다';

  @override
  String get vault_remote_crypt_unsupported =>
      '이 형식은 원격 암호화 스트리밍 재생을 지원하지 않습니다';

  @override
  String get vault_link_remote_crypt => '원격 암호화 폴더 연결';

  @override
  String get vault_link_remote_crypt_success => '원격 암호화 폴더를 연결했습니다';

  @override
  String get vault_unlink_remote_crypt => '연결 해제';

  @override
  String get vault_exporting => '내보내는 중...';

  @override
  String get vault_importing => '가져오는 중...';

  @override
  String get vault_importing_backup => '백업 가져오는 중...';

  @override
  String get vault_restoring => '복원하는 중...';

  @override
  String get vault_decrypting => '복호화하는 중...';

  @override
  String get vault_decrypt_open_progress => '복호화하여 여는 중...';

  @override
  String get crash_report_saved =>
      '이전 비정상 종료가 감지되었습니다. 진단 보고서가 ZenFile/crash에 저장되었습니다';

  @override
  String get vault_import_backup_confirm =>
      '가져오면 백업 내용으로 현재 금고 샌드박스와 암호화 설정을 덮어씁니다(잠금 해제 비밀번호는 영향 없음). 계속하시겠습니까?';

  @override
  String vault_load_error(Object error) {
    return '금고 로드 오류: $error';
  }

  @override
  String get vault_restore_folder_hint =>
      '폴더는 길게 눌러 「복원」을 선택하면 원래 위치에서 볼 수 있습니다';

  @override
  String vault_decrypt_open_failed(Object error) {
    return '복호화 후 열기 실패: $error';
  }

  @override
  String get vault_badge_inplace => '제자리';

  @override
  String get vault_badge_sandbox => '샌드박스';

  @override
  String get vault_item_folder => '폴더';

  @override
  String get crypt_need_master_title => '암호화 마스터 비밀번호 미설정';

  @override
  String get crypt_need_master_body =>
      '제자리 암호화와 샌드박스 암호화는 모두 「암호화 설정」의 마스터 비밀번호를 사용합니다. 먼저 설정해 주세요.';

  @override
  String get crypt_master_banner =>
      '여기서 설정한 마스터 비밀번호와 솔트는 제자리 암호화와 샌드박스 암호화에 사용됩니다. 반드시 기억하세요. 금고 잠금 해제 비밀번호와는 독립적입니다.';

  @override
  String get crypt_profile_name => '암호화 이름';

  @override
  String get crypt_profile_name_hint => '예: 업무 / 개인';

  @override
  String get crypt_profile_name_required => '암호화 이름을 입력하세요';

  @override
  String get crypt_profile_name_duplicate => '이미 존재하는 이름입니다';

  @override
  String get crypt_profile_title_new => '암호화 설정 새로 만들기';

  @override
  String get crypt_profile_title_edit => '암호화 설정 편집';

  @override
  String get crypt_profile_section => '비밀번호 설정';

  @override
  String get crypt_profile_add => '새 설정';

  @override
  String get crypt_profile_default => '기본';

  @override
  String get crypt_profile_set_default => '기본으로 설정';

  @override
  String get crypt_profile_set_default_desc => '설정이 지정되지 않은 파일은 이 설정을 사용합니다';

  @override
  String get crypt_profile_default_done => '기본 설정이 변경되었습니다';

  @override
  String get crypt_profile_delete_message =>
      '이 설정을 삭제하면 해당 설정으로 암호화된 파일은 복호화할 수 없습니다.';

  @override
  String get crypt_profile_empty => '암호화 설정이 없습니다';

  @override
  String get crypt_profile_action_config => '설정';

  @override
  String get crypt_profile_select_title => '암호화 설정 선택';

  @override
  String get crypt_profile_bound_done => '암호화 설정이 연결되었습니다';

  @override
  String get crypt_profile_credential_locked => '수정 불가';

  @override
  String get crypt_profile_credential_locked_desc =>
      '비밀번호와 솔트가 키를 결정합니다. 변경하면 기존 암호화 파일을 복호화할 수 없습니다. 변경이 필요하면 새 설정을 만드세요.';

  @override
  String get crypt_profile_suffix_none => '접미사 없음';

  @override
  String get crypt_profile_sandbox_title => '샌드박스 설정 변경';

  @override
  String get crypt_profile_sandbox_message =>
      '샌드박스는 전체가 하나의 설정을 사용합니다. 변경하면 다른 파일이 암호문으로 표시될 수 있습니다. 계속하시겠습니까?';

  @override
  String get crypt_mount_section => '암호화 위치';

  @override
  String get crypt_settings_subtitle => '암호화 폴더 및 마운트 지점 관리';

  @override
  String get crypt_add_mount => '암호화 폴더 추가';

  @override
  String get crypt_edit_mount => '암호화 폴더 편집';

  @override
  String get crypt_no_mounts_title => '암호화 폴더 없음';

  @override
  String get crypt_no_mounts_subtitle => '아래 버튼을 눌러 첫 암호화 폴더를 추가하세요';

  @override
  String get crypt_field_name => '이름';

  @override
  String get crypt_field_name_hint => '비워 두면 폴더 이름 사용';

  @override
  String get crypt_field_path => '폴더 경로';

  @override
  String get crypt_field_path_hint => '암호화할 폴더 선택';

  @override
  String get crypt_field_password => '비밀번호';

  @override
  String get crypt_field_confirm_password => '비밀번호 확인';

  @override
  String get crypt_error_path_required => '폴더 경로를 선택하세요';

  @override
  String get crypt_error_password_required => '비밀번호를 입력하세요';

  @override
  String get crypt_error_password_short => '비밀번호는 4자 이상이어야 합니다';

  @override
  String get crypt_error_password_mismatch => '비밀번호가 일치하지 않습니다';

  @override
  String get crypt_section_mode => '암호화 방식';

  @override
  String get crypt_mode_inplace => '제자리 암호화';

  @override
  String get crypt_mode_inplace_desc => '파일은 제자리에 유지되며 이름과 내용이 암호화됩니다';

  @override
  String get crypt_mode_sandbox => '샌드박스 암호화';

  @override
  String get crypt_mode_sandbox_desc => '파일을 샌드박스로 이동합니다. 더 안전하지만 약간 느립니다';

  @override
  String get crypt_section_advanced => '고급 옵션';

  @override
  String get crypt_advanced_toggle => '고급 암호화 옵션 표시';

  @override
  String get crypt_field_filename_enc => '파일 이름 암호화';

  @override
  String get crypt_field_dirname_enc => '폴더 이름 암호화';

  @override
  String get crypt_field_filename_encoding => '파일 이름 인코딩';

  @override
  String get crypt_field_suffix => '암호화 접미사';

  @override
  String get crypt_field_salt => '솔트(선택)';

  @override
  String get crypt_field_salt_hint => '비워 두면 자동 생성';

  @override
  String get crypt_action_browse => '둘러보기';

  @override
  String get crypt_delete_title => '암호화 폴더 삭제';

  @override
  String crypt_delete_message(Object name) {
    return '\"$name\"의 암호화 구성을 삭제할까요? 파일은 삭제되지 않습니다.';
  }

  @override
  String get crypt_filename_enc => '파일 이름 암호화';

  @override
  String get crypt_share_title => '암호화 폴더 공유';

  @override
  String get crypt_share_hint =>
      'QR 코드를 스캔하면 암호화 구성을 가져옵니다. 파일 복호화에는 비밀번호가 필요합니다.';

  @override
  String get crypt_action_share => '공유';

  @override
  String get crypt_share_password_note =>
      'QR 코드에는 비밀번호가 포함되지 않습니다. 안전한 채널로 별도로 공유하세요.';

  @override
  String get crypt_action_encrypt => '지금 암호화';

  @override
  String get crypt_action_decrypt => '복호화';

  @override
  String get crypt_encrypt_title => '암호화 확인';

  @override
  String get crypt_encrypt_message =>
      '모든 파일과 하위 폴더를 암호화합니다. 암호화 후 다른 파일 관리자에서는 내용과 이름을 볼 수 없습니다. 계속하시겠습니까?';

  @override
  String get crypt_encrypting => '암호화하는 중...';

  @override
  String get crypt_encrypt_success => '암호화 완료';

  @override
  String crypt_encrypt_failed(Object error) {
    return '암호화 실패: $error';
  }

  @override
  String get crypt_decrypt_title => '복호화 확인';

  @override
  String get crypt_decrypt_message =>
      '모든 파일과 하위 폴더를 복호화합니다. 복호화 후 파일은 일반 상태로 복원됩니다. 계속하시겠습니까?';

  @override
  String get crypt_decrypting => '복호화하는 중...';

  @override
  String get crypt_decrypt_success => '복호화 완료';

  @override
  String crypt_decrypt_failed(Object error) {
    return '복호화 실패: $error';
  }

  @override
  String get crypt_filename_enc_off => '끔';

  @override
  String get crypt_filename_enc_standard => '표준';

  @override
  String get crypt_filename_enc_obfuscate => '난독화';

  @override
  String get crypt_filename_enc_base64 => 'Base64';

  @override
  String get crypt_filename_enc_base32 => 'Base32';

  @override
  String get crypt_filename_enc_base32768 => 'Base32768';

  @override
  String get crypt_dirname_enc_yes => '예';

  @override
  String get crypt_dirname_enc_no => '아니요';

  @override
  String get crypt_params_locked_hint =>
      '암호화 매개변수는 생성 후 변경할 수 없습니다. 변경하면 기존 암호문을 원래 이름으로 인식할 수 없게 됩니다(디스크의 암호문 이름은 생성 시 설정으로 만들어졌습니다). 다른 매개변수가 필요하면 새 프로필을 만드세요.';

  @override
  String get vault_encrypt_new_files => '새 파일 암호화';

  @override
  String get vault_encrypt_new_files_none => '암호화할 새 파일이 없습니다';

  @override
  String get vault_encrypt_new_files_done => '새 파일을 암호화하여 이 폴더에 병합했습니다';

  @override
  String get vault_encrypt_files => '+ 파일 암호화';

  @override
  String get vault_select_encryption_method => '암호화 방식 선택';

  @override
  String get vault_inplace_encrypt => '제자리 암호화';

  @override
  String get vault_inplace_encrypt_desc =>
      '파일은 원래 디렉터리에 그대로 있고, 암호화 후 파일 이름이 암호화되며, 브라우저에 🔐 배지가 표시됩니다';

  @override
  String get vault_sandbox_encrypt => '샌드박스 암호화';

  @override
  String get vault_sandbox_encrypt_desc =>
      '파일은 금고 전용 디렉터리로 이동되고, 파일 이름이 숨겨지며, 금고 페이지에서만 보입니다';

  @override
  String get vault_need_set_password => '먼저 마스터 비밀번호 설정 필요';

  @override
  String get vault_need_set_password_desc =>
      '먼저 암호화 설정에서 암호화 마스터 비밀번호와 솔트를 구성하세요. 구성 후 제자리 암호화를 사용할 수 있습니다.';

  @override
  String get vault_go_set_password => '비밀번호 설정';

  @override
  String get vault_encrypting => '암호화하는 중...';

  @override
  String get vault_encrypting_desc => '선택한 파일/폴더를 암호화하는 중입니다. 잠시만 기다려 주세요...';

  @override
  String vault_inplace_encrypt_done(Object count) {
    return '제자리 암호화 완료, $count개 파일/폴더 암호화됨';
  }

  @override
  String vault_encrypt_failed(Object error) {
    return '암호화 실패: $error';
  }

  @override
  String get vault_inplace_section => '제자리 암호화';

  @override
  String get vault_open_location => '위치 열기';

  @override
  String get vault_decrypt_action => '복호화';

  @override
  String get vault_decrypt_confirm_title => '파일 복호화';

  @override
  String vault_decrypt_confirm_desc(Object name) {
    return '\"$name\"을(를) 복호화하시겠습니까? 복호화 후 파일은 일반 상태로 복원됩니다.';
  }

  @override
  String get vault_decrypt_success => '복호화 성공';

  @override
  String vault_decrypt_failed(Object error) {
    return '복호화 실패: $error';
  }

  @override
  String get crypt_set_master_password => '암호화 마스터 비밀번호 설정';

  @override
  String get vault_section_unencrypted => '암호화되지 않은 파일';

  @override
  String get vault_section_inplace_files => '제자리 암호화 파일';

  @override
  String get vault_section_sandbox_files => '샌드박스 암호화 파일';

  @override
  String get vault_import_files => '파일/폴더 가져오기';

  @override
  String get vault_action_encrypt => '암호화';

  @override
  String vault_import_done(Object enc, Object plain) {
    return '가져오기 완료: 암호화되지 않음 $plain개, 암호화됨 $enc개';
  }

  @override
  String vault_import_partial(Object enc, Object failed, Object plain) {
    return '가져오기 완료: 암호화되지 않음 $plain개, 암호화됨 $enc개, 실패 $failed개';
  }

  @override
  String vault_import_failed_detail(Object error) {
    return '가져오기 실패: $error';
  }

  @override
  String get vault_no_files => '파일이 없습니다';

  @override
  String get vault_decrypt_password_mismatch =>
      '설정된 비밀번호나 솔트로 이 파일을 복호화할 수 없습니다. 올바른 마스터 비밀번호와 솔트를 입력하세요.';

  @override
  String get vault_remove_from_list => '제거';

  @override
  String get security_vault_switch_desc => '개인 금고 기능을 활성화합니다';

  @override
  String get security_verify_password_desc => '보안 설정을 열려면 비밀번호를 입력하세요';

  @override
  String get vault_verify_password_title => '비밀번호 확인';

  @override
  String get vault_verify_password_hint => '보안 설정 비밀번호를 입력하세요';

  @override
  String get vault_go_security_settings => '보안 설정으로 이동';

  @override
  String get security_settings_subtitle => '금고, 원격 가드, 앱 보호 및 지문 잠금 해제';

  @override
  String get vault_disabled_hint => '금고가 비활성화되어 있습니다. 설정 → 보안 설정에서 활성화하세요';

  @override
  String get security_set_password_desc =>
      '보안 설정 접근 및 금고 잠금 해제에 사용할 보안 비밀번호를 설정하세요';

  @override
  String get security_confirm_password => '확인을 위해 비밀번호를 다시 입력하세요';

  @override
  String get biometric_reason_security_settings => '보안 설정에 접근하려면 지문을 인증하세요';

  @override
  String get toolbox_scan => '스캔';

  @override
  String get scan_result_title => '스캔 결과';

  @override
  String get scan_copy => '복사';

  @override
  String get scan_copied => '클립보드에 복사됨';

  @override
  String get scan_open_link => '링크 열기';

  @override
  String get scan_continue => '계속';

  @override
  String get scan_torch => '플래시';

  @override
  String get scan_switch_camera => '카메라 전환';

  @override
  String get scan_camera_error => '카메라에 접근할 수 없습니다. 카메라 권한을 확인하세요.';

  @override
  String get scan_hint => 'QR 코드/바코드를 프레임 안에 넣으면 자동으로 스캔됩니다';

  @override
  String get scan_from_gallery => '갤러리에서 선택';

  @override
  String get scan_no_barcode => '이미지에서 QR 코드 또는 바코드가 감지되지 않았습니다';

  @override
  String get ui_backup_confirm_title => '백업 확인';

  @override
  String ui_backup_confirm_message(String path) {
    return '다음 경로에 백업됩니다:\n$path\n\n계속하시겠습니까?';
  }

  @override
  String get ui_cancel_set_as_home => '홈 설정 해제';

  @override
  String get ui_unpin => '상단 고정 해제';

  @override
  String get decibel_meter_title => '소음 측정기';

  @override
  String get decibel_meter_current => '현재 음량';

  @override
  String get decibel_meter_verdict => '환경 판정';

  @override
  String get decibel_meter_curve => '소음 곡선';

  @override
  String get decibel_meter_start => '측정 시작';

  @override
  String get decibel_meter_stop => '측정 중지';

  @override
  String get decibel_meter_level_quiet => '조용함';

  @override
  String get decibel_meter_level_normal => '보통';

  @override
  String get decibel_meter_level_noisy => '시끄러움';

  @override
  String get decibel_meter_level_very_noisy => '매우 시끄러움';

  @override
  String get decibel_meter_level_dangerous => '위험';

  @override
  String get decibel_meter_health_impact => '인체 영향';

  @override
  String get decibel_meter_health_safe => '정상적인 환경으로 건강에 해롭지 않습니다.';

  @override
  String get decibel_meter_health_moderate =>
      '시끄러운 환경으로 장시간 노출 시 청력에 영향이 있을 수 있습니다.';

  @override
  String get decibel_meter_health_harmful =>
      '매우 시끄러운 환경으로 장시간 노출 시 청력 손상이 있을 수 있습니다.';

  @override
  String get decibel_meter_health_dangerous => '위험 수준입니다. 즉시 떨어져 청력을 보호하세요!';

  @override
  String get decibel_meter_examples => '일반적인 예시';

  @override
  String get decibel_meter_examples_safe =>
      '일반 대화(약 50-60dB), 조용한 사무실, 냉장고 소리.';

  @override
  String get decibel_meter_examples_moderate => '청소기(약 70dB), 번화한 거리, 시끄러운 식당.';

  @override
  String get decibel_meter_examples_harmful =>
      '오토바이(약 90dB), 공장 작업장, 잔디깎이, 교통 혼잡.';

  @override
  String get decibel_meter_examples_dangerous =>
      '전기톱(약 110dB), 록콘서트 앞자리, 폭죽, 제트기 이륙.';

  @override
  String get decibel_meter_perm_denied =>
      '환경 소리를 측정하려면 마이크 권한이 필요합니다. 설정에서 활성화해 주세요.';

  @override
  String get decibel_meter_perm_title => '마이크 권한이 필요합니다';

  @override
  String get decibel_meter_perm_settings =>
      '마이크 권한이 영구적으로 거부되었습니다. 시스템 설정에서 ZenFile의 마이크 권한을 활성화한 후 다시 시도하세요.';

  @override
  String get decibel_meter_perm_open_settings => '설정 열기';

  @override
  String get msg_background_play => '백그라운드 재생';

  @override
  String get msg_sleep_timer => '슬립 타이머';

  @override
  String get msg_background_play_active => '백그라운드 재생 중입니다. 알림에서 제어할 수 있습니다';

  @override
  String get ui_delete_confirm_enabled => '삭제 확인';

  @override
  String get ui_delete_confirm_subtitle =>
      '파일 삭제 전에 확인 대화상자를 표시합니다. 끄면 바로 삭제합니다.';

  @override
  String ui_delete_more_items(int count) {
    return '$count개 더 있음';
  }

  @override
  String get ui_open_with_text_editor => '텍스트 편집기로 열기';

  @override
  String get ui_delete_confirm_dont_ask => '다시 묻지 않음';

  @override
  String get ui_delete_confirm_dont_ask_title => '삭제 확인을 끄시겠습니까?';

  @override
  String get ui_delete_confirm_dont_ask_hint =>
      '앞으로 파일이 확인 없이 삭제됩니다. 다시 켜려면 \'일반 설정 → 미디어 및 기본 작업 → 삭제 확인\'에서 설정할 수 있습니다.';

  @override
  String get ui_move_to_recycle_bin => '휴지통으로 이동';

  @override
  String get video_auto_fallback_soft =>
      '하드웨어 디코딩 오류가 감지되어 소프트웨어 디코딩으로 자동 전환했습니다.';

  @override
  String get video_vo_compat => '비디오 렌더링 오류가 감지되어 호환 렌더링 모드로 전환했습니다.';

  @override
  String get audio_opensles_title => '오디오 출력(AO) 모드';

  @override
  String get audio_opensles_desc =>
      '사운드 효과 앱(RootlessJamesDSP 등)이 연결할 수 있는 것은 AudioTrack뿐입니다. OpenSL ES는 세션 ID를 시스템이 할당하므로 연결할 수 없습니다. 전환은 즉시 반영됩니다.';

  @override
  String get ui_transfers => '연결';

  @override
  String get ui_profile => '프로필';

  @override
  String get msg_coming_soon => '곧 제공 예정';

  @override
  String get toolbox_text_editor => '텍스트 편집기';

  @override
  String get ui_video_progress_always_show => '진행 바 항상 표시';

  @override
  String get video_playback_info => '재생 정보';

  @override
  String get video_screenshot => '스크린샷';

  @override
  String get video_screenshot_saved => '스크린샷을 갤러리에 저장했습니다';

  @override
  String get video_screenshot_failed => '스크린샷 실패';

  @override
  String get ui_image_fit_width => '너비에 맞추기';

  @override
  String get ui_image_fit_height => '높이에 맞추기';

  @override
  String get ui_image_fit_original => '원본 크기';

  @override
  String get ui_image_fit_mode => '표시 모드';

  @override
  String get ui_image_seamless => '이어 보기';

  @override
  String get ui_text_editor_new_file => '새 텍스트 파일';

  @override
  String get ui_text_editor_import => '텍스트 파일 가져오기';

  @override
  String get ui_bottom_tab_bar => '탐색 모음';

  @override
  String get ui_nav_bar_settings => '탐색 모음 설정';

  @override
  String get ui_show_nav_bar => '탐색 모음 표시';

  @override
  String get ui_nav_bar_opacity => '탐색 모음 불투명도';

  @override
  String get ui_nav_bar_opacity_hint => '낮을수록 투명, 최대는 완전 불투명';

  @override
  String get ui_nav_bar_opacity_reset => '기본값으로 복원';

  @override
  String get ui_category_settings => '카테고리 페이지 설정';

  @override
  String get ui_persistent_tab_bar => '다른 페이지에서도 내비게이션 바 유지';

  @override
  String get ui_pick_bottom_tab => '항목 사용자 정의';

  @override
  String get ui_long_press_switch => '길게 누르면 변경할 수 있습니다';

  @override
  String ui_bottom_tab_slot(Object index) {
    return '슬롯 $index';
  }

  @override
  String get ui_bottom_tab_custom_hint => '하단 항목은 모든 바로가기로 바꿀 수 있습니다';

  @override
  String get app_icon_original => '클래식 아이콘';

  @override
  String get cut_to_clipboard => '클립보드로 잘라내기';

  @override
  String get cut_to_other_window => '다른 창으로 잘라내기';

  @override
  String get copy_to_clipboard => '클립보드로 복사';

  @override
  String get copy_to_other_window => '다른 창으로 복사';

  @override
  String get auto_open_created_folder => '생성한 폴더 자동 열기';

  @override
  String get auto_open_created_folder_desc => '폴더 생성 후 해당 폴더로 자동 이동';

  @override
  String get paste_keep_clipboard => '붙여넣기 후 클립보드 유지';

  @override
  String get paste_keep_clipboard_desc => '체크하지 않으면 붙여넣기 후 클립보드 자동 삭제';

  @override
  String get netdisk => '클라우드 드라이브';

  @override
  String get netdisk_add => '클라우드 드라이브 추가';

  @override
  String get netdisk_quark => 'Quark 클라우드';

  @override
  String get netdisk_alipan => 'Aliyun 드라이브';

  @override
  String get netdisk_logged_in => '로그인됨';

  @override
  String get netdisk_empty => '추가된 클라우드 드라이브 없음';

  @override
  String get netdisk_empty_hint => '클라우드 드라이브를 추가하면 파일을 탐색·다운로드·재생할 수 있습니다';

  @override
  String get netdisk_login_hint => '열린 공식 페이지에서 로그인하세요. 로그인 후 자동으로 돌아갑니다';

  @override
  String get netdisk_login_loading => '로그인 페이지 불러오는 중…';

  @override
  String get netdisk_auth_expired => '로그인이 만료되었습니다. 다시 로그인하세요';

  @override
  String get netdisk_unsupported => '이 클라우드 드라이브에서는 이 작업을 지원하지 않습니다';

  @override
  String get share_quick_transfer => '퀵 공유 QR';

  @override
  String get share_quick_transfer_hint =>
      '원본 파일을 그대로 전송합니다. QR 코드를 만들어 상대가 스캔해 받게 합니다. 대용량 파일/폴더에 적합';

  @override
  String get share_normal_share => '일반 공유';

  @override
  String get share_normal_share_hint => '원본 파일을 수정하지 않고 공유합니다';

  @override
  String get share_safe_share => '안전 공유';

  @override
  String get share_safe_share_hint =>
      '위치, 카메라, 문서 작성자 등 개인 정보를 제거하며 원본 파일은 변경되지 않습니다';

  @override
  String get share_nothing_found => '공유할 항목을 찾을 수 없습니다.';

  @override
  String share_prepare_error(Object error) {
    return '파일 준비 중 오류가 발생했습니다: $error';
  }

  @override
  String get share_preparing_title => '공유 준비 중…';

  @override
  String get share_preparing_body => '파일을 처리하는 중입니다. 잠시만 기다려 주세요';

  @override
  String share_safe_unsupported(Object count) {
    return '$count개 파일은 메타데이터를 제거할 수 없어(암호화 가능성) 그대로 공유했습니다';
  }

  @override
  String get ui_ftp_password => 'FTP 비밀번호';

  @override
  String get ui_ftp_password_required =>
      '비밀번호를 설정하세요. 설정하지 않으면 FTP 서버가 모든 클라이언트의 로그인을 거부합니다';

  @override
  String get ui_web_share_password => '접근 비밀번호';

  @override
  String get ui_web_share_password_hint =>
      '비워 두면 인증을 사용하지 않습니다(신뢰할 수 있는 LAN에서만 권장)';

  @override
  String ui_web_share_password_generated(Object password) {
    return '인터넷 접근용 비밀번호가 자동 생성되었습니다: $password';
  }

  @override
  String get ui_web_share_password_required_for_tunnel =>
      '인터넷 공유에는 접근 비밀번호가 필요합니다';

  @override
  String get crypt_auto_encrypt_section => '자동 연결';

  @override
  String get crypt_auto_encrypt_title => '로컬 암호화 파일 자동 연결';

  @override
  String get crypt_auto_encrypt_desc =>
      '켜면 로컬 폴더를 탐색할 때 암호문을 자동 감지해 금고의 「제자리 암호화」 목록에 등록하고, 탐색 페이지에도 평문 이름으로 표시합니다. 끄면 디스크에 있는 그대로 표시합니다(암호화 파일은 암호문 이름으로 표시되지만, 열어서 복호화하는 것은 정상적으로 가능합니다). 기본값은 꺼짐';

  @override
  String crypt_auto_encrypt_watching(Object count) {
    return '로컬 암호화 폴더 $count개 연결됨';
  }

  @override
  String get crypt_auto_remote_title => '원격 암호화 파일 자동 연결';

  @override
  String get crypt_auto_remote_desc =>
      '켜면 원격 폴더를 탐색할 때 암호화된 파일을 자동 감지해 등록하고, 현재 폴더를 즉시 평문 이름으로 전환합니다. 이후에는 금고에서 열고 복호화할 수도 있습니다. 끄면 수동으로 연결한 원격 암호화 폴더만 적용됩니다. 기본값은 꺼짐';

  @override
  String get crypt_auto_assoc_note =>
      '참고: 두 스위치는 이미 불러온 목록만으로 판단하며(원격은 추가 네트워크 요청 없음) 성능 영향은 매우 작습니다. 「표준」 파일 이름 암호화만 안정적으로 감지할 수 있고, obfuscate 모드는 이름으로 판단할 수 없습니다.';

  @override
  String get msg_name_invalid_title => '잘못된 이름';

  @override
  String get msg_name_invalid_separator => '이름에 / 또는 \\ 같은 경로 구분자를 포함할 수 없습니다';

  @override
  String get msg_name_invalid_dot => '이름은 . 또는 .. 일 수 없습니다';

  @override
  String get msg_name_invalid_chars =>
      '이름에 잘못된 문자가 포함되어 있습니다(제어 문자 또는 마침표로 끝남)';

  @override
  String get msg_transfer_target_conflict => '같은 이름의 파일/폴더가 이미 존재하여 건너뛰었습니다';

  @override
  String get msg_archive_password_required =>
      '이 압축 파일은 암호화되어 있습니다. 비밀번호를 입력하세요';

  @override
  String get msg_archive_password_invalid => '비밀번호가 올바르지 않습니다. 다시 입력하세요';

  @override
  String get msg_archive_content_unavailable =>
      '압축 파일 내용을 읽을 수 없습니다. 파일이 손상되었거나 비밀번호가 잘못되었을 수 있습니다';

  @override
  String get msg_archive_compress_failed => '압축 실패';

  @override
  String get msg_archive_extract_failed => '압축 해제 실패';

  @override
  String get msg_extract_target_folder => '압축 해제할 폴더';

  @override
  String get lyric_display => '가사 표시';

  @override
  String get lyric_mode_off => '끄기';

  @override
  String get lyric_mode_single => '한 줄 표시';

  @override
  String get lyric_mode_half => '반화면 표시';

  @override
  String get lyric_mode_full => '전체화면';

  @override
  String get lyric_settings => '가사 설정';

  @override
  String get audioSpectrumToggle => '스펙트럼 표시';

  @override
  String get lyric_style_pv => '텍스트 PV';

  @override
  String get lyric_style_pv_desc => '한 줄 거대 글자, 글자가 날아와 흩어지며 빛 궤적과 반짝임';

  @override
  String get lyric_style_echo => '메아리 파편';

  @override
  String get lyric_style_echo_desc => '채워지는 동안 불렀던 글자가 속이 빈 파편이 되어 떠다님';

  @override
  String get lyric_style_drop => '중력 낙하';

  @override
  String get lyric_style_drop_desc =>
      '불린 글자는 위에서 떨어져 자리를 잡고 광륜과 파편이 튀며, 아직 안 불린 글자는 위에서 기다립니다';

  @override
  String get lyric_style_burst => '좌우 버스트';

  @override
  String get lyric_style_burst_desc =>
      '글자가 좌우에서 번갈아 빠르게 튀어 들어오며 잔상과 되튐이 생기고, 불린 글자는 빛줄기를 내뿜습니다';

  @override
  String get lyric_style_cube => '입체 스핀';

  @override
  String get lyric_style_cube_desc =>
      '글자가 두께와 그림자를 지닌 채 세로축으로 회전하며 들어오고, 불린 글자는 계속 자전합니다';

  @override
  String get lyric_style_punch => '임팩트 버스트';

  @override
  String get lyric_style_punch_desc =>
      '불린 글자가 두 배 크기에서 단번에 줄어 자리를 잡고 충격파 고리와 속도선이 터집니다';

  @override
  String get lyric_style_wave => '물결';

  @override
  String get lyric_style_wave_desc => '글자마다 위아래로 물결치고 아래에는 거울상 잔영이 흔들리며 사라집니다';

  @override
  String get lyric_style_mixed => '혼합';

  @override
  String get lyric_style_mixed_desc =>
      '부르고 있는 줄만 표시하며, 줄마다 열 가지 스타일 중 하나를 무작위로 적용합니다';

  @override
  String get lyric_color_settings => '가사 색상';

  @override
  String get lyric_color_unplayed => '재생 전';

  @override
  String get lyric_color_unplayed_desc => '아직 불리지 않은 가사';

  @override
  String get lyric_color_current => '재생 중';

  @override
  String get lyric_color_current_desc => '지금 불리고 있는 글자';

  @override
  String get lyric_color_played => '재생 완료';

  @override
  String get lyric_color_played_desc => '이미 불린 가사';

  @override
  String get lyric_color_default => '기본값';

  @override
  String get lyric_color_reset => '기본값으로 복원';

  @override
  String get lyric_offset => '가사 오프셋';

  @override
  String get lyric_offset_desc => '전체 가사 타이밍 조정(음수 = 앞당김, 양수 = 지연)';

  @override
  String get lyric_offset_swipe_hint =>
      '플레이어 가사 영역에서 좌우로 스와이프해 조정할 수도 있습니다: 오른쪽은 앞당기기, 왼쪽은 늦추기, 조정 후 «초기화»로 되돌리기';

  @override
  String get lyric_offset_earlier => '앞당기기';

  @override
  String get lyric_offset_later => '늦추기';

  @override
  String get lyric_offset_scope_current => '현재 곡';

  @override
  String get lyric_offset_scope_global => '전체';

  @override
  String get lyric_offset_effective => '적용값';

  @override
  String get lyric_offset_reset => '초기화';

  @override
  String get lyric_offset_clear_current => '현재 곡 오프셋 삭제';

  @override
  String get lyric_offset_input_title => '오프셋 값 입력';

  @override
  String get lyric_offset_input_hint => '오프셋(초)';

  @override
  String get ui_bottom_tab_slot_disabled => '숨김';

  @override
  String get ui_settings_general => '일반 설정';

  @override
  String get ui_settings_general_desc => '언어, 테마 외관, 날짜 및 시간, 미디어 기본 작업';

  @override
  String get ui_settings_category_page => '카테고리 페이지 설정';

  @override
  String get ui_settings_category_page_desc => '홈 화면 레이아웃 및 바로가기';

  @override
  String get ui_settings_browse_page => '탐색 페이지 설정';

  @override
  String get ui_settings_browse_page_desc => '주소창, 탭, 드래그 앤 드롭, 목록 레이아웃';

  @override
  String get ui_settings_nav_and_bar => '내비게이션 바 설정';

  @override
  String get ui_settings_nav_and_bar_desc => '표시/숨기기, 위치, 불투명도, 라벨';

  @override
  String get ui_settings_appearance_desc => '강조 색상, 아이콘, 글꼴 및 AMOLED 모드';

  @override
  String get ui_settings_behavior_desc => '기본 홈, 스와이프 모드 및 시간 형식';

  @override
  String get ui_settings_media_ops_desc => '썸네일, 열기 방식 및 뷰어 캐시';

  @override
  String get ui_settings_apk_install_desc => '자동 설치, APK 보존 및 보안 검사';

  @override
  String get ui_settings_browser_nav_desc => '주소 표시줄, 탭, 분할 화면 및 드래그 앤 드롭';

  @override
  String get ui_settings_list_layout_desc => '개수, 크기 및 메뉴 버튼';

  @override
  String get ui_clone_feature_title => '앱 클론';

  @override
  String get ui_clone_feature_desc =>
      'APK를 다른 패키지 이름으로 다시 패키징하여 원본 앱과 공존 설치하고 동시에 실행할 수 있습니다. 클론 패키지는 Backups/Apps에 저장되며 직접 설치해야 합니다.';

  @override
  String get ui_clone_menu => '앱 클론';

  @override
  String get ui_clone_limit_note =>
      '클론 패키지는 내장된 독립 서명으로 서명되어 원본 앱과 서명이 다릅니다. 은행, 결제 등 서명을 엄격히 검사하는 앱은 클론 후 실행되지 않을 수 있습니다.';

  @override
  String get ui_clone_count_title => '클론 개수';

  @override
  String ui_clone_count_desc(int n) {
    return '패키지 이름이 서로 다른 $n개의 설치 파일을 생성하여 Backups/Apps에 저장합니다. 모두 원본 앱과 공존 설치할 수 있습니다.';
  }

  @override
  String get ui_clone_working => '클론 패키지 생성 중…';

  @override
  String ui_clone_count_progress(int done, int total) {
    return '클론 패키지 생성 중($done/$total)…';
  }

  @override
  String get ui_clone_done_one => '클론 패키지가 생성되었습니다';

  @override
  String ui_clone_done_many(int n) {
    return '클론 패키지 $n개가 생성되었습니다';
  }

  @override
  String get ui_clone_view => '보기';

  @override
  String get ui_clone_split_unsupported =>
      '이 앱은 분할 APK(App Bundle)이므로 아직 클론을 지원하지 않습니다.';

  @override
  String get ui_clone_read_failed => '이 APK를 읽을 수 없습니다. 파일이 손상되었을 수 있습니다.';

  @override
  String ui_clone_failed(String e) {
    return '클론 실패: $e';
  }

  @override
  String get ui_clone_list_title => '생성된 클론 패키지';

  @override
  String get ui_clone_list_empty_title => '아직 클론 패키지가 없습니다';

  @override
  String get ui_clone_list_empty_desc => 'APK 파일 또는 설치된 앱의 「앱 클론」 메뉴에서 생성하세요';

  @override
  String get ui_clone_install => '설치';

  @override
  String get ui_clone_share => '공유';

  @override
  String get ui_clone_delete => '삭제';

  @override
  String ui_clone_delete_confirm(String name) {
    return '\"$name\"을(를) 삭제할까요?';
  }

  @override
  String get ui_clone_deleted => '삭제되었습니다';

  @override
  String get ui_clone_install_failed => '설치에 실패했습니다. 수동으로 설치해 주세요';

  @override
  String ui_clone_count_item(int n) {
    return '$n개 생성';
  }

  @override
  String ui_clone_saved_ask(String path) {
    return '$path에 저장됨. 위치를 열까요?';
  }

  @override
  String get ui_clone_open_ask => '이 앱을 열까요?';

  @override
  String get ui_clone_hardened_title => '앱 난독화/패킹 감지됨';

  @override
  String get ui_clone_hardened_warn =>
      '이 앱은 코드 난독화(실행 시 복호화되는 셸)로 보호됩니다. 패키지 이름과 프로바이더 권한은 보호된 코드나 네이티브 라이브러리에 포함되어 있습니다. 복제는 매니페스트와 리소스만 다시 쓰므로 복제본을 원본과 함께 설치할 수 있지만 실행 시 충돌하거나 제대로 작동하지 않을 수 있습니다.';

  @override
  String get ui_clone_hardened_continue => '그래도 복제';

  @override
  String get ui_proxy_settings => '프록시 설정';

  @override
  String get ui_proxy_direct => '직접 연결';

  @override
  String get ui_proxy_host => '프록시 호스트';

  @override
  String get ui_proxy_port => '프록시 포트';

  @override
  String get ui_proxy_username => '프록시 사용자 이름';

  @override
  String get ui_proxy_password => '프록시 비밀번호';

  @override
  String get ui_proxy_hint => 'SOCKS5 프록시를 통해 연결을 전달하여 가상 내부망의 서버에 접근할 수 있습니다.';

  @override
  String get ui_feedback_title => '피드백 보내기';

  @override
  String get ui_crash_dialog_title => '비정상 종료 감지됨';

  @override
  String get ui_crash_dialog_body =>
      '지난번에 앱이 비정상 종료되어 진단 보고서가 생성되었습니다. 문제를 설명하여 개발자에게 보내주시면 원인 파악에 큰 도움이 됩니다.';

  @override
  String get ui_feedback_dialog_body =>
      '문제나 제안을 설명해 주세요. 기기 정보 및 진단 로그와 함께 개발자에게 전송됩니다.';

  @override
  String get ui_feedback_hint => '문제나 제안을 입력하세요(선택 사항)';

  @override
  String get ui_feedback_email_label => '연락처 이메일(선택)';

  @override
  String get ui_feedback_email_hint => '필요할 때 개발자가 연락할 수 있습니다';

  @override
  String ui_crash_attach_logs(int count) {
    return '진단 로그 첨부($count개)';
  }

  @override
  String get ui_feedback_send => '보내기';

  @override
  String get ui_feedback_later => '나중에';

  @override
  String get ui_feedback_sent => '피드백이 전송되었습니다. 감사합니다!';

  @override
  String get ui_feedback_failed => '전송에 실패했습니다. 네트워크를 확인한 후 다시 시도해 주세요';

  @override
  String get ui_feedback_no_logs => '첨부할 진단 로그가 없습니다';

  @override
  String get ui_privacy_policy_title => '개인정보 처리방침';

  @override
  String get privacy_intro =>
      '최종 업데이트: 2026-10-30\n\nZenFile(이하 “본 앱”)은 개발자 l930203811 가 제공합니다. 당사는 최소 수집 원칙에 따라 정보를 처리합니다: 본 앱에는 광고·추적 SDK 가 포함되어 있지 않으며, 모든 파일 작업은 기기 내부에서 처리되고, 파일 내용을 업로드·판매·제3자와 공유하지 않습니다. 사용 전 본 방침을 자세히 읽어 주세요:';

  @override
  String get privacy_perm_storage =>
      '저장소 권한(모든 파일 관리 / 미디어 파일): 로컬 파일 및 음악·동영상 라이브러리의 탐색, 정리, 전송, 분류에 사용됩니다. 파일 데이터는 기기에만 저장됩니다.';

  @override
  String get privacy_perm_mic =>
      '마이크 권한: 「소음 측정기」의 실시간 소음 측정과 「음악 플레이어」의 스펙트럼 시각화에만 사용됩니다. 본 앱은 녹음하지 않고, 오디오를 저장하지 않으며, 마이크 데이터를 서버로 전송하지 않습니다.';

  @override
  String get privacy_perm_location =>
      '위치 권한(Android 12 이하는 정확한 위치, Android 13 이상은 “근처 기기”): 「빠른 전송」에서 로컬 네트워크의 근처 기기를 검색하고 전송 연결을 맺는 데에만 사용됩니다. GPS 이동 경로는 수집하지 않습니다.';

  @override
  String get privacy_perm_others =>
      '알림 권한: 백그라운드 재생 제어 및 전송 진행 상황 표시; 다른 앱 위에 표시: 데스크톱 가사; 앱 설치/삭제: 앱 관리 기능; 모든 앱 조회 및 사용 기록 접근: 앱 관리와 저장 공간 분석; 사진 위치 정보: 촬영 장소별 미디어 정리에만 사용됩니다.';

  @override
  String get privacy_logs =>
      '비정상 종료 및 진단 로그: 앱이 비정상 종료(크래시/무응답)하면 기기 내부에 크래시 리포트(스택 트레이스, 기기 모델, 시스템·앱 버전)를 생성합니다. 리포트는 사용자가 명시적으로 확인한 경우에만 업로드되며(시작 대화상자 또는 “피드백”), 결함 파악과 수정에만 사용됩니다. 업로드를 거부할 수 있고 로컬 리포트는 언제든 삭제할 수 있습니다.';

  @override
  String get privacy_local_third =>
      '데이터 저장: 위 데이터는 모두 기기 내부(앱 전용 디렉터리)에 저장되며, 사용자가 확인한 크래시 리포트를 제외하고 어떤 서버로도 전송되지 않습니다. 제3자 구성 요소: 본 앱은 크래시 통계를 위해 Tencent Bugly 를 통합하며, 사용자가 업로드에 동의한 경우에만 작동합니다.';

  @override
  String get privacy_rights =>
      '사용자의 권리: 시스템 설정에서 언제든 권한을 철회할 수 있으며, 앱 데이터를 삭제하면 모든 로컬 기록이 삭제됩니다. 본 방침에 관한 문의는 GitHub Issues(github.com/l930203811/ZenFile/issues) 또는 앱 내 “연락 및 공유”의 채널로 연락해 주세요.\n\n본 방침은 기능 업데이트에 맞춰 갱신되며, 실질적인 변경 시 다음 실행 때 다시 동의를 요청합니다.';

  @override
  String get ui_privacy_agree => '동의하고 계속';

  @override
  String get ui_privacy_disagree => '동의하지 않음';

  @override
  String get ui_privacy_read => '확인';

  @override
  String get ui_privacy_exit_title => '개인정보 처리방침 미동의';

  @override
  String get ui_privacy_exit_body => '본 앱을 사용하려면 개인정보 처리방침에 동의해야 합니다.';

  @override
  String get ui_privacy_exit_yes => '앱 종료';

  @override
  String get ui_privacy_exit_no => '다시 보기';

  @override
  String get ui_special_thanks_title => '특별 감사';

  @override
  String get thanks_donors_section => '후원자';

  @override
  String get thanks_donors_note =>
      '다음 분들의 지원과 신뢰에 감사드립니다. 여러분의 응원이 ZenFile 를 지속 개발하는 가장 큰 원동력입니다:';

  @override
  String get thanks_author_section => '원작자';

  @override
  String get thanks_author_note =>
      '본 프로젝트는 Senzme 님의 오픈소스 프로젝트 NFile 을 기반으로 개발되었습니다. 훌륭한 토대에 감사드립니다:';

  @override
  String get thanks_icon_section => '아이콘 디자인';

  @override
  String get thanks_icon_note =>
      '앱 아이콘을 디자인해 주신 사용자께 감사드립니다. ZenFile의 첫인상은 여기에서 시작됩니다:';

  @override
  String get thanks_opensource_section => '오픈소스';

  @override
  String get thanks_opensource_note =>
      'ZenFile 은 다음 훌륭한 오픈소스 구성 요소 위에 서 있습니다(순서 무관):';

  @override
  String get thanks_feedback_section => '제안 및 피드백';

  @override
  String get thanks_feedback_note =>
      '소중한 제안과 버그 신고로 ZenFile 을 더 좋게 만들어 주신 분들께 감사드립니다:';

  @override
  String get thanks_github_note => '그리고 GitHub Issues 로 피드백을 보내주신 분들:';

  @override
  String get dup_files_title => '중복 파일';

  @override
  String get dup_files_desc => '내용이 완전히 같은 파일을 찾아 오래된 사본을 기본으로 선택합니다';

  @override
  String get dup_scan_button => '중복 검사';

  @override
  String get dup_scanning => '중복 파일 검사 중…';

  @override
  String get dup_none => '중복 파일이 없습니다';

  @override
  String dup_found(int count, String size) {
    return '중복 그룹 $count개 발견, $size 확보 가능';
  }

  @override
  String get dup_auto_hint =>
      '오래된 사본이 미리 선택되어 있으며 각 그룹에서 최신 1개는 유지됩니다. 필요하면 조정한 뒤 정리하세요';

  @override
  String dup_group_count(int count) {
    return '동일한 파일 $count개';
  }

  @override
  String dup_reclaimable(String size) {
    return '$size 확보 가능';
  }

  @override
  String get dup_keep_label => '유지';

  @override
  String dup_selected(int count) {
    return '파일 $count개 선택됨';
  }

  @override
  String get dup_clean_button => '정리';

  @override
  String get dup_clean_confirm_title => '중복 파일을 정리할까요?';

  @override
  String dup_clean_confirm_body(int count, String size) {
    return '파일 $count개를 삭제하여 $size를 확보합니다. 휴지통이 켜져 있으면 되돌릴 수 있지만, 아니면 복구할 수 없습니다.';
  }

  @override
  String dup_clean_done(int count, String size) {
    return '파일 $count개를 정리하여 $size 확보';
  }

  @override
  String get dup_failed => '정리에 실패했습니다. 권한을 확인한 뒤 다시 시도하세요';

  @override
  String get smb_share_enum_failed_title => '공유 목록을 가져올 수 없습니다';

  @override
  String get smb_share_enum_failed_body =>
      '서버가 공유 목록 조회를 거부했습니다(Windows 일반 계정에서 흔함). 공유 이름을 직접 입력하면 바로 연결할 수 있습니다.';

  @override
  String get smb_share_manual_btn => '공유 이름 직접 입력';

  @override
  String get smb_share_input_title => '공유 이름 입력';

  @override
  String get smb_share_input_body =>
      '공유 자체의 이름을 입력하세요(예: Share, D, Documents). IP 주소와 슬래시는 필요 없습니다.';

  @override
  String get smb_share_input_hint => '예: Share 또는 D';

  @override
  String get smb_share_input_ok => '연결';

  @override
  String get smb_share_input_cancel => '취소';

  @override
  String docSheetPreviewTruncated(int shown) {
    return '이 시트는 크기가 커서 처음 $shown행만 미리 보기로 표시됩니다. 전체 내용은 오른쪽 위 버튼을 눌러 외부 앱에서 열어 확인하세요';
  }

  @override
  String ui_storage_total_free(Object free, Object total) {
    return '총 $total, 여유 공간 $free';
  }

  @override
  String get path_alias_mapped => '표준 경로로 매핑하여 열었습니다';

  @override
  String get path_alias_internal_mapped =>
      '이 경로는 다른 앱의 내부 비공개 디렉터리에 있습니다. 매핑된 외부 디렉터리 뷰를 열었습니다(존재하지 않으면 읽을 수 없음)';

  @override
  String get ui_category_page_enable => '카테고리 페이지 사용';

  @override
  String get ui_category_page_enable_desc =>
      '비활성화하면 앱이 탐색 페이지로 시작되며 하단 내비게이션에 카테고리 페이지가 표시되지 않습니다';

  @override
  String get ui_time_date_off => '끔 (날짜 및 시간 숨기기)';

  @override
  String get cancelling_operation => '작업을 취소하는 중…';

  @override
  String socks5_imported(String tag) {
    return 'SOCKS5 가져옴: $tag';
  }

  @override
  String get import_sagernet_link_title => 'SagerNet / SOCKS5 링크 가져오기';

  @override
  String get sagernet_link_invalid =>
      '링크 형식이 잘못되었습니다. socks5://user:pass@host:port 형식이 필요합니다';

  @override
  String get paste_sagernet_link => 'SagerNet 링크 붙여넣기 (socks5://...)';

  @override
  String get socks5_auth_failed => 'SOCKS5: 사용자 이름 또는 비밀번호가 잘못되었습니다';

  @override
  String get socks5_proxy_invalid => 'SOCKS5: 프록시 호스트 또는 포트가 잘못되었습니다';

  @override
  String get remote_err_access_denied =>
      '접근이 거부되었습니다: 서버가 이 디렉터리에 대한 접근을 거부했습니다(공유 권한 부족).';

  @override
  String get editor_toc => '목차';

  @override
  String get editor_toc_empty => '챕터를 찾을 수 없습니다';

  @override
  String get editor_prev_match => '이전 일치';

  @override
  String get editor_next_match => '다음 일치';

  @override
  String get qt_mode_p2p => 'Wi-Fi Direct';

  @override
  String get qt_mode_lan => 'LAN';

  @override
  String get qt_lan_discovered_devices => '검색된 기기';

  @override
  String get qt_scan_p2p_hint =>
      'Wi-Fi 다이렉트 페어링 코드가 감지되었습니다: Wi-Fi 다이렉트 페이지로 전환되었습니다. 다시 스캔해 주세요';

  @override
  String get qt_lan_manual_connect => '수동 연결';

  @override
  String get qt_lan_manual_hint => '상대 IP 입력(포트 선택, 기본값 8989)';

  @override
  String get qt_lan_favorites => '즐겨찾기';

  @override
  String get qt_lan_scanning_hint =>
      '같은 Wi-Fi 기기는 자동으로 나타납니다. 다른 네트워크는 QR 코드 스캔 또는 IP 입력으로 연결하세요';

  @override
  String get qt_auto_save => '자동 저장';

  @override
  String get qt_auto_save_desc => '사용 시 수신 확인 없이 자동 수신합니다';

  @override
  String get qt_lan_favorite_hint => '길게 눌러 즐겨찾기를 삭제할 수 있습니다';

  @override
  String get qt_lan_connect_failed => '연결 실패. IP와 네트워크 연결을 확인하세요';

  @override
  String get qt_pair_code_title => '내 페어링 코드';

  @override
  String get qt_pair_code_input_hint => '상대의 6자리 페어링 코드 입력';

  @override
  String get qt_pair_code_connect => '페어링 연결';

  @override
  String get qt_pair_code_not_found =>
      '일치하는 기기를 찾지 못했습니다. 상대가 LAN 탭에 있고 같은 네트워크인지 확인하세요';

  @override
  String get qt_pair_code_expires_hint => '5분간 유효, 만료 시 자동 갱신';

  @override
  String get audioSourceTitle => '음원 플러그인';

  @override
  String get audioSourceSubtitle => 'JS 음원 스크립트로 검색·재생·다운로드';

  @override
  String get audioSourceTabSources => '음원 관리';

  @override
  String get audioSourceTabSearch => '온라인 노래 검색';

  @override
  String get audioSourceImportFile => '.js 가져오기';

  @override
  String get audioSourceImportPaste => '스크립트 붙여넣기';

  @override
  String get audioSourceLoadExample => '예제 불러오기';

  @override
  String get audioSourceGuide => '스크립트 규격';

  @override
  String get audioSourceGuideBody =>
      'LX Music 사용자 지정 소스 이벤트 모델을 따르는 JS 스크립트를 가져올 수 있습니다: @name 주석으로 이름을 선언하고 lx.send(EVENT_NAMES.inited, sources)로 소스를 등록하며 lx.on(EVENT_NAMES.request, ...)로 search / musicUrl / lyric / pic을 처리하고 lx.request로 HTTP 요청을 보냅니다. ZenFile은 온라인 카탈로그를 내장하지 않으며 소스의 합법성과 정확성은 사용자 본인의 책임입니다.';

  @override
  String get audioSourceNoScripts => '가져온 음원 스크립트가 없습니다. .js文件或 예제를 불러오세요';

  @override
  String get audioSourceSelectSource => '음원 선택';

  @override
  String get audioSourceSearchHint => '검색어를 입력하세요';

  @override
  String get audioSourceSearchButton => '검색';

  @override
  String get audioSourceNoResults => '검색 결과가 없습니다';

  @override
  String get audioSourceDownload => '다운로드';

  @override
  String get audioSourceDownloading => '다운로드 중';

  @override
  String get audioSourceDownloadDone => '저장됨';

  @override
  String get audioSourcePasteTitle => '음원 스크립트 붙여넣기';

  @override
  String get audioSourcePasteHint => '전체 JS 음원 스크립트를 붙여넣으세요';

  @override
  String get audioSourceImportUrl => 'URL로 가져오기';

  @override
  String get audioSourceImportUrlTitle => 'URL로 음원 가져오기';

  @override
  String get audioSourceImportUrlHint => '음원 스크립트의 http(s) 주소 입력';

  @override
  String get audioSourceNeedSource => '음원을 하나 이상 선택해 주세요';

  @override
  String get audioSourceNoSearchSupport =>
      '선택한 음원은 검색을 지원하지 않습니다(재생 주소만 지원). 검색을 지원하는 음원을 선택하세요';

  @override
  String get audioSourceChipSearchTip => '검색 및 재생 주소 지원';

  @override
  String get audioSourceChipUrlOnlyTip => '재생 주소만 지원';

  @override
  String get audioSourcePreview => '온라인 미리듣기';

  @override
  String get audioSourceDownloadDir => '다운로드 저장 위치';

  @override
  String get audioSourceDownloadDirPick => '다운로드 디렉터리 선택';

  @override
  String get audioSourceDownloadDirReset => '기본값으로 초기화';

  @override
  String get audioSourceSearchEmpty =>
      '음원 플러그인이 아직 추가되지 않았습니다. 먼저 음원 플러그인 페이지에서 추가해 주세요';

  @override
  String get audioSourceGoAdd => '음원 추가하러 가기';

  @override
  String get sevenz_size_warning =>
      '7Z 형식은 압축 데이터를 메모리에 버퍼링하므로 메모리 사용량이 높아 600MB 미만 파일에 최적화되어 있습니다. 더 큰 파일은 ZIP 또는 TAR 형식을 사용하세요.';

  @override
  String get ui_queue_local => '로컬 음악';

  @override
  String get ui_queue_online => '온라인 미리듣기';

  @override
  String get ui_queue_new => '새 재생목록';

  @override
  String get ui_queue_delete => '재생목록 삭제';

  @override
  String get ui_queue_rename => '재생목록 이름 변경';

  @override
  String get ui_queue_empty => '재생목록이 비어 있습니다';

  @override
  String get ui_queue_name_hint => '재생목록 이름 입력';

  @override
  String ui_queue_delete_confirm(Object name) {
    return '「$name」재생목록을 삭제할까요?';
  }

  @override
  String get ui_queue_import_songs => '기존 재생목록에서 곡 가져오기';

  @override
  String get ui_queue_add_to => '재생목록에 추가';

  @override
  String get ui_queue_added => '재생목록에 추가됨';

  @override
  String ui_queue_selected_count(Object count) {
    return '$count곡 선택됨';
  }

  @override
  String get ui_file_name_lines => '파일명 표시 줄 수';

  @override
  String get ui_file_name_lines_1 => '1줄 (간결)';

  @override
  String get ui_file_name_lines_3 => '3줄';

  @override
  String get ui_file_name_lines_auto => '자동 전체 (최대 8줄)';

  @override
  String get dup_settings_title => '검사 설정';

  @override
  String get dup_scope => '검사 범위';

  @override
  String get dup_scope_all => '내부 저장소 전체';

  @override
  String dup_scope_custom(Object count) {
    return '사용자 지정 폴더 ($count개)';
  }

  @override
  String get dup_scope_pick => '검사 폴더 선택';

  @override
  String get dup_min_size => '최소 파일 크기';

  @override
  String get dup_ext_filter => '파일 형식 필터';

  @override
  String get dup_ext_hint => '예: .mp4,.mkv,.jpg (비워두면 전체)';

  @override
  String get dup_exclude_keywords => '제외 경로 키워드';

  @override
  String get dup_exclude_hint => '예: Android,DCIM/.thumb (쉼표 구분)';

  @override
  String get dup_match_mode => '판정 방식';

  @override
  String get dup_match_strict => '내용 완전 일치 (SHA-256)';

  @override
  String get dup_match_quick => '같은 이름과 크기 (빠름)';

  @override
  String get dup_keep_strategy => '기본 유지';

  @override
  String get dup_keep_newest => '최신 파일';

  @override
  String get dup_keep_oldest => '오래된 파일';

  @override
  String get dup_keep_manual => '수동 선택만';

  @override
  String get dup_settings_saved => '설정을 저장했습니다. 다시 검사 중…';

  @override
  String get analyzer_title => '파일 분석기';

  @override
  String get analyzer_desc => '큰 파일·중복·빈 파일·불필요한 패키지를 항목별로 검사하고 정리';

  @override
  String get analyzer_open_button => '분석 시작';

  @override
  String get analyzer_start_scan => '스캔 시작';

  @override
  String get analyzer_scope => '검사 폴더';

  @override
  String get analyzer_scope_all => '내부 저장소 전체';

  @override
  String analyzer_scope_custom(Object count) {
    return '사용자 지정 폴더 ($count개)';
  }

  @override
  String get analyzer_scope_pick => '폴더 선택';

  @override
  String get analyzer_scanning => '파일 분석 중…';

  @override
  String get analyzer_empty => '이 항목에서 파일을 찾지 못했습니다';

  @override
  String analyzer_found(Object count, Object size) {
    return '$count개, 총 $size';
  }

  @override
  String get analyzer_deselect_all => '전체 해제';

  @override
  String get analyzer_delete => '선택 정리';

  @override
  String analyzer_delete_confirm(Object count, Object size) {
    return '$count개 파일을 삭제하고 $size을 확보할까요? 휴지통이 켜져 있으면 복구할 수 있습니다.';
  }

  @override
  String analyzer_done(Object count, Object size) {
    return '$count개를 정리하고 $size을 확보했습니다';
  }

  @override
  String get analyzer_sort_size_desc => '크기 큰 순';

  @override
  String get analyzer_sort_size_asc => '크기 작은 순';

  @override
  String get analyzer_sort_name => '이름';

  @override
  String get analyzer_sort_date => '수정일';

  @override
  String get analyzer_dim_large => '큰 파일';

  @override
  String get analyzer_dim_large_threshold => '큰 파일 기준';

  @override
  String get analyzer_dim_duplicate => '중복 파일';

  @override
  String get analyzer_dim_empty_file => '빈 파일';

  @override
  String get analyzer_dim_empty_folder => '빈 폴더';

  @override
  String get analyzer_dim_apk => '설치 파일';

  @override
  String get analyzer_dim_archive => '압축 파일';

  @override
  String get analyzer_dim_temp => '임시 파일';

  @override
  String get analyzer_dim_similar_image => '유사 이미지';

  @override
  String get analyzer_dim_similar_video => '유사 동영상';

  @override
  String analyzer_similar_group(Object count) {
    return '유사 그룹 ($count개)';
  }

  @override
  String get analyzer_similar_hint => '유사함은 완전 일치가 아닙니다. 확인 후 삭제하세요';

  @override
  String get analyzer_rescan => '다시 분석';

  @override
  String analyzer_scanned_files(Object count) {
    return '$count개 파일 스캔';
  }

  @override
  String analyzer_delete_folder_confirm(Object count) {
    return '빈 폴더 $count개를 삭제할까요?';
  }
}
