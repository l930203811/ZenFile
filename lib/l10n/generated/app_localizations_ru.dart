// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class L10nRu extends L10n {
  L10nRu([String locale = 'ru']) : super(locale);

  @override
  String get msg6f3e533a => 'Открытие общего документа...';

  @override
  String get msgbca59325 => 'Анализ потока защищённого содержимого';

  @override
  String get zenfile =>
      'ZenFile требует разрешения на доступ к хранилищу для бесперебойного управления, организации и отображения ваших медиафайлов.';

  @override
  String e(Object e) {
    return 'Не удалось очистить каталог кэша: $e';
  }

  @override
  String get msg21cefa9b => 'Внутреннее Хранилище';

  @override
  String get smb => 'LAN/SMB';

  @override
  String get msg05d3c93c => 'Элементы успешно перемещены';

  @override
  String get msgb7e3a1c2 => 'Элементы успешно скопированы';

  @override
  String e1(Object e) {
    return 'Ошибка передачи: $e';
  }

  @override
  String get msga45bac47 => 'Операция отменена';

  @override
  String e2(Object e) {
    return 'Не удалось подключиться к удалённому серверу: $e';
  }

  @override
  String e3(Object e) {
    return 'Ошибка создания папки: $e';
  }

  @override
  String get msg3df5ef6c => 'Лимит сжатия превышен';

  @override
  String get msg5e32276d => 'Неизвестный Исполнитель';

  @override
  String get msg497ec49d => 'Локальные Папки';

  @override
  String e4(Object e) {
    return 'Не удалось загрузить удалённый файл: $e';
  }

  @override
  String get msg6b9ca1dd =>
      'Невозможно переместить папку в саму себя или то же место';

  @override
  String e5(Object e) {
    return 'Не удалось переместить элементы: $e';
  }

  @override
  String get msg5238524c =>
      'Невозможно скопировать папку в саму себя или то же место';

  @override
  String e6(Object e) {
    return 'Не удалось скопировать элементы: $e';
  }

  @override
  String get msgc806d0fa => 'Архив';

  @override
  String get msg03070d08 => 'APK';

  @override
  String get ftp => 'FTP Доступ';

  @override
  String get web => 'Веб Доступ';

  @override
  String get msge86bd662 => 'Галерея Устройства (Авто)';

  @override
  String get msg16166a01 => 'Библиотека Аудио Устройства (Авто)';

  @override
  String get msgbb34b7ec => 'Внутреннее Хранилище (Сканировать Все Папки)';

  @override
  String get msg26a1f2d9 => 'Галерея Устройства (Скриншоты)';

  @override
  String get msg39e11368 => 'Извлечение APK пакета...';

  @override
  String get apk => 'Устанавливаемый APK не найден в пакете';

  @override
  String get apk1 => 'Невозможно запустить установщик разделённого APK';

  @override
  String get msg2f0138ad => 'Сжатие файлов';

  @override
  String get msga2292820 => 'Архив успешно создан';

  @override
  String get msg0683ca6b => 'Распаковка архива';

  @override
  String get msg1f216eda => 'Архив успешно распакован';

  @override
  String get msg5fa802be => 'Операция не удалась';

  @override
  String get msg8fccf382 => 'Да/Нет';

  @override
  String get msgc18fb099 => 'Распаковка успешна. Открыть расположение?';

  @override
  String get msg_compress_open_location =>
      'Сжатие успешно. Открыть расположение?';

  @override
  String get msg4367e85a => 'Не найдено файлов для сжатия';

  @override
  String get msg60a4545d => 'Неподдерживаемый формат';

  @override
  String get msg226519e7 => 'Архивные файлы не найдены';

  @override
  String get msg88d150c7 => 'Нет элементов для обмена.';

  @override
  String e7(Object e) {
    return 'Ошибка чтения общего файла: $e';
  }

  @override
  String get zenfilesmbvirtualstoragebridgen =>
      'Мост виртуального хранилища ZenFile LAN/SMB\n';

  @override
  String get msgf3a485df => 'Новая Папка';

  @override
  String get msge48a7157 => 'Новый Файл';

  @override
  String get zenfilebackupssettings =>
      'Настройки сохранены в ZenFile/Backups/Settings/';

  @override
  String get json =>
      'Пожалуйста, выберите действительный файл резервной копии настроек .json';

  @override
  String e8(Object e) {
    return 'Ошибка восстановления настроек: $e';
  }

  @override
  String url(Object url) {
    return 'Невозможно открыть ссылку $url';
  }

  @override
  String get zenfile1 => 'О ZenFile';

  @override
  String get v1041 => 'v1.0.43 (Просмотр)';

  @override
  String get ui_view_update => 'Обновления версии';

  @override
  String get update_github_check => 'Проверка версии на GitHub';

  @override
  String update_current_version(String version) {
    return 'Текущая версия: $version';
  }

  @override
  String get update_checking => 'Проверка обновлений…';

  @override
  String get update_latest => 'У вас последняя версия';

  @override
  String update_new_version(String version) {
    return 'Доступна новая версия: $version';
  }

  @override
  String get update_check_failed =>
      'Не удалось проверить обновления. Проверьте сеть и повторите.';

  @override
  String get update_retry => 'Повторить';

  @override
  String get update_dialog_ignore => 'Игнорировать';

  @override
  String get update_dialog_update => 'Обновить';

  @override
  String get update_startup_prompt => 'Уведомлять при запуске';

  @override
  String get update_dialog_no_remind => 'Больше не напоминать';

  @override
  String get update_prompt_off_hint =>
      'Уведомления при запуске отключены. Снова включить можно на странице Обновление.';

  @override
  String get update_changelog_empty =>
      'Для этой версии список изменений не предоставлен';

  @override
  String get update_ignored_hint =>
      'Уведомление при запуске для этой версии отключено';

  @override
  String get update_download_install => 'Скачать и установить';

  @override
  String get update_downloading => 'Загрузка обновления…';

  @override
  String get update_download_failed => 'Ошибка загрузки. Повторите попытку.';

  @override
  String get update_view_github => 'Открыть на GitHub';

  @override
  String get zenfileflutter =>
      'ZenFile — это красивый, плавный файловый менеджер и офлайн медиацентр с открытым исходным кодом, созданный на Flutter. Разработан для максимальной производительности, чистой эстетики glassmorphism и бесшовного пользовательского опыта.';

  @override
  String get msga12ebf50 => 'Молниеносно Быстрый';

  @override
  String get msgfccb5a01 =>
      'Кэширование без состояния и асинхронное сканирование';

  @override
  String get msg6d8fbdac => 'Зашированное Безопасное Рабочее Пространство';

  @override
  String get ftpsftpwebdav => 'Поддержка FTP, LAN, SFTP и WebDAV';

  @override
  String get msge8f352b9 => 'Красивый Интерфейс';

  @override
  String get amoled => 'AMOLED Чистый Чёрный и Яркие Темы';

  @override
  String get msge8069659 => 'Звезда в Репозитории';

  @override
  String get telegram => 'Присоединиться к Каналу Telegram';

  @override
  String get msg5f84adea => 'Поделиться Приложением с Друзьями';

  @override
  String get zenfilehttpsgithubcoml930203811zenfilereleases =>
      'Рекомендуйте ZenFile, красивый офлайн файловый менеджер и медиацентр: https://github.com/l930203811/ZenFile/releases';

  @override
  String get github => 'Просмотреть Исходный Код на GitHub';

  @override
  String get officialWebsite => 'Посетить официальный сайт';

  @override
  String get sequeldpdnsorg => 'Контакт: 930203811@qq.com';

  @override
  String get msged8518d7 => 'Электронная почта скопирована в буфер обмена';

  @override
  String get qq => 'Номер группы QQ скопирован в буфер обмена';

  @override
  String get bysequel => 'Создано с ❤️ от Sequel';

  @override
  String get zenfile2 => 'Изменения © 2026 ZenFile. Все права защищены.';

  @override
  String get based_on_nfile =>
      'Основано на NFile от Senzme. Исходный copyright © 2026 NFile.';

  @override
  String get msg138d3725 => 'Ваша поддержка помогает мне двигаться дальше ❤️';

  @override
  String get msgccd097a7 => 'Alipay';

  @override
  String get msgbffe28c8 => 'WeChat Pay';

  @override
  String get msg0537b04e =>
      'Нажмите и удерживайте изображение, чтобы сохранить в галерею. Спасибо за вашу поддержку!';

  @override
  String get zenfilev1041 => 'Скачать ZenFile';

  @override
  String get msg9d287020 => '123 Cloud Drive';

  @override
  String get msgb2b41b6a => '115 Cloud Drive';

  @override
  String get msg77ee718b => 'Baidu Netdisk';

  @override
  String get msgbff1432a => 'Quark Cloud Drive';

  @override
  String get msge03395d0 => 'PikPak Cloud Drive';

  @override
  String get svg =>
      'Добавлена полная поддержка SVG (предпросмотр миниатюр и просмотр)';

  @override
  String get ziprar7ztargz =>
      'Добавлено цветовое кодирование форматов архивов (zip/rar/7z/tar/gz имеют уникальные цвета)';

  @override
  String get msg09a6e11b =>
      'Добавлена функция загрузки-перед-воспроизведением для удалённых файлов';

  @override
  String get msg1c3206b8 =>
      'Исправлено: извлечение не могло перейти на страницу обзора со страницы категорий';

  @override
  String get msgb1e4da91 =>
      'Исправлено: зависание страницы при \'Просмотр Каталога Кэша\' и \'Открыть Расположение После Извлечения\'';

  @override
  String get yyyymmdd => 'Оптимизирован формат даты файла до yyyy-MM-dd';

  @override
  String get msg4c425252 =>
      'Оптимизировано отображение времени по умолчанию в 24-часовом формате';

  @override
  String get msg1eaf4abb =>
      'Полностью оптимизирована панель пути (более компактные кнопки навигации и стили стрелок)';

  @override
  String get msgd3381817 =>
      'Панель вкладок и панель пути перемещены вверх для большего пространства списка файлов';

  @override
  String get msg342688b2 =>
      'Область заголовка двойного окна упрощена (высота уменьшена на 30%)';

  @override
  String get msg8954452f =>
      'Удалённый сервер заменяет неактивную вкладку в режиме двойного окна';

  @override
  String get msgac5a0315 =>
      'Жест возврата оптимизирован: возвращает к снятию выделения вместо выхода из страницы при выбранных элементах';

  @override
  String get msg1904388e =>
      'Свайп двумя пальцами вправо открывает боковое меню, свайп двумя пальцами влево переключает страницу категорий/обзора';

  @override
  String get msg2762c070 =>
      'Добавлено переключение свайпа двумя пальцами (можно отключить в Настройках Общего и Поведения)';

  @override
  String get msg48dca69a =>
      'Индикатор прогресса изменён на кольцевой стиль с процентами в центре';

  @override
  String get windows =>
      'Исправление совместимости удалённого пути (проблема разделителя пути на платформе Windows)';

  @override
  String get msg65eefc98 =>
      'Переключатель адресной строки теперь управляет стилизованными навигационными цепочками';

  @override
  String get msg96a6856a =>
      'Настройка домашней страницы по умолчанию (выберите категорию или страницу обзора при запуске)';

  @override
  String get msg250213fd =>
      'Новый значок установщика приложений (естественный стиль Zen)';

  @override
  String get msg7f53e8b1 =>
      'Кольцевой процентный индикатор прогресса (отображается при копировании/перемещении)';

  @override
  String get msg051469b5 =>
      'Индикатор прогресса автоматически закрывается после успешной операции, ручное подтверждение не требуется';

  @override
  String get msge4c4d5e2 =>
      'Меню операций с файлами изменено на нижнее всплывающее (больше не перекрывает панель вкладок)';

  @override
  String get msga33dbb51 =>
      'Панель действий режима выбора перемещена вниз (с индикатором количества выбранных)';

  @override
  String get msge6c84f11 =>
      'Исправлено: нажатие для входа в детали приложения после смены значка';

  @override
  String get msg46b8ca8f =>
      'Исправлено: аномальное переключение локальной страницы после удалённого копирования';

  @override
  String get msgb3dea5f5 =>
      'Меню длительного нажатия в просмотрщике текста поддерживает копирование и выбор всех';

  @override
  String get msga4c92214 =>
      'Макет всплывающего окна перетаскивания оптимизирован (более компактный)';

  @override
  String get msg32854144 =>
      'Значки страницы категорий поддерживают переключение круглого/квадратного фона';

  @override
  String get msg3a93e257 =>
      'Настройка формы значка категории (переключение в Внешний вид и Тема)';

  @override
  String get zenfile3 => 'Первый Релиз ZenFile';

  @override
  String get msg47b760ed => 'Поддержка Множества Вкладок';

  @override
  String get ftpsftpwebdavsmb =>
      'Подключение к Удалённому Серверу (FTP/SFTP/WebDAV/SMB)';

  @override
  String get msg4b736dfb => 'Шифрованное Хранилище Файлов';

  @override
  String get ftpwebdav => 'Функции FTP/WebDAV Сервера';

  @override
  String get msg03257c2d => 'Настройка Темы и Внешнего вида';

  @override
  String get msg5cce42e6 =>
      'Оптимизация операций перетаскивания файлов на удалённом сервере';

  @override
  String get msg074f1ce7 =>
      'Улучшена функция пользовательского значка рабочего стола приложения';

  @override
  String get msg5c66ffab =>
      'Длительное нажатие в списке файлов удалённого сервера может вызвать всплывающее окно перетаскивания (будет исправлено в следующей версии)';

  @override
  String get bug1sequeldpdnsorgqq792408214 =>
      'Если у вас есть предложения или вы нашли ошибки, пожалуйста, отправьте отзыв по электронной почте 930203811@qq.com или в группе QQ 792408214.';

  @override
  String get msgd054a84c => 'Нажмите и удерживайте для сохранения изображения';

  @override
  String get msgb3b83e12 => 'Не удалось загрузить изображение';

  @override
  String get msgc2790d54 =>
      'Требуется разрешение на хранилище для сохранения изображения';

  @override
  String get msg1292d351 => 'Изображение сохранено в галерею';

  @override
  String e9(Object e) {
    return 'Ошибка сохранения: $e';
  }

  @override
  String get msg7a4ee0c7 => 'Нет файлов для обмена';

  @override
  String get msg45326802 => 'Элементы успешно удалены';

  @override
  String e10(Object e) {
    return 'Ошибка обмена: $e';
  }

  @override
  String get msg4fb42e6e => 'Скопировано в буфер обмена';

  @override
  String get msge5212c58 => 'Вырезано в буфер обмена';

  @override
  String get msgc8ce4b36 => 'Переименовать';

  @override
  String get msgf139c5cf => 'Введите новое имя';

  @override
  String get msg_rename_extension_warning_title => 'Изменение расширения';

  @override
  String get msg_rename_extension_warning_content =>
      'Вы изменяете расширение файла, что может привести к невозможности его открытия. Вы уверены, что хотите продолжить?';

  @override
  String get msg_rename_extension_confirm => 'Подтвердить изменение';

  @override
  String get msg53518c22 => 'Удалить Файл';

  @override
  String get msg47809e5d => 'Нет недавних файлов';

  @override
  String get msg7a7e6c25 =>
      'Новосозданные или загруженные файлы появятся здесь.';

  @override
  String get msg765d1698 => 'Удалить Выбранные Элементы';

  @override
  String get msg365f2f0a => 'Элементы успешно удалены ✓';

  @override
  String successcount(Object successCount) {
    return 'Успешно добавлено $successCount элементов в архив ✓';
  }

  @override
  String count(Object count) {
    return 'Вставлено $count элементов в архив ✓';
  }

  @override
  String get msg39cb3352 => 'Невозможно прочитать архив';

  @override
  String get msg99abedc6 => 'Извлечь в Текущую Папку';

  @override
  String get msg8d0cfb58 => 'Добавить Файлы';

  @override
  String get msg5bf1fb72 => 'Аудио без Потерь';

  @override
  String get msg47cab5ae => 'Таймер Сна';

  @override
  String get msg50c1b248 => 'Фоновое воспроизведение остановлено';

  @override
  String get msg6d16d396 => 'Фоновое воспроизведение включено';

  @override
  String get msg3038d9b8 => 'Перемешивание: Выкл';

  @override
  String get msg29eed1da => 'Фоновое Воспроизведение';

  @override
  String get msg4aa059f7 => 'Нажмите для остановки фонового воспроизведения';

  @override
  String get msg8f7f4490 => 'Показать уведомление с элементами управления';

  @override
  String get msgb7c87215 => 'Звуковые Эффекты и Эквалайзер';

  @override
  String get msgfc449780 => 'Свойства';

  @override
  String get msgb4fbc92c => 'Резервное Копирование и Восстановление';

  @override
  String get zenfilebackupssettings1 =>
      'Создать резервную копию текущих настроек в выбранный путь';

  @override
  String get json1 =>
      'Выберите файл резервной копии из списка ниже для восстановления';

  @override
  String get msg534c621a => 'Каталог Резервных Копий';

  @override
  String get msg396b7d3f => 'Размер Файла';

  @override
  String get msgc047ee32 => 'Время Последнего Резервного Копирования';

  @override
  String get msg917fd6ef => 'Нет данных для экспорта.';

  @override
  String get sqlite => 'Читатель Баз Данных SQLite';

  @override
  String get msg03a0d224 => 'Структура Таблицы';

  @override
  String get sql => 'Консоль SQL';

  @override
  String get msge2f0fe67 => 'Не удалось открыть базу данных';

  @override
  String get msg8bb11da4 => 'Таблицы в этой базе данных не найдены.';

  @override
  String get msg7796aa3e => 'Поиск строк...';

  @override
  String get msg15f26697 => 'Строки не найдены';

  @override
  String get msg0eaa935b => 'Данные о структуре не загружены.';

  @override
  String get sql1 => 'Редактор SQL';

  @override
  String get select => 'Шаблон SELECT';

  @override
  String get csv => 'Экспортировать результаты как CSV';

  @override
  String get select1 => 'Выполните запрос SELECT для просмотра результатов.';

  @override
  String get msgd1ad9002 => 'Ошибка выполнения запроса.';

  @override
  String targetpath(Object targetPath) {
    return 'Путь скопирован: $targetPath';
  }

  @override
  String get msg6ed14da7 => 'Следующий Уровень';

  @override
  String get msgcd0b9aca => 'Удалить Выбранные';

  @override
  String get msgee14ee27 => 'Вы уверены, что хотите удалить этот элемент?';

  @override
  String filenamecreatedname(Object createdName, Object fileName) {
    return '\"$fileName\" уже существует, создано \"$createdName\".';
  }

  @override
  String foldernamecreatedname(Object createdName, Object folderName) {
    return '\"$folderName\" уже существует, создано \"$createdName\".';
  }

  @override
  String get msgbd165c40 => 'Создать новый пустой текстовый документ';

  @override
  String get msg68ac91eb => 'Новый Архив';

  @override
  String get msg881f6a80 => 'Сжать содержимое текущей папки';

  @override
  String get msg97301f64 => 'Параметры Просмотра и Сортировки';

  @override
  String get msg829cb1dd => 'Список';

  @override
  String get msg0a4ebb8d => 'Параметры Размера и Интервалов';

  @override
  String get msg88062f93 => 'Размер Значка и Папки';

  @override
  String get msga7c781f5 => 'Размер и Интервалы';

  @override
  String get msga2946a1a => 'Сортировать По';

  @override
  String get za => 'Имя (Я-А)';

  @override
  String get msg2e2a26bb => 'Размер (Большой)';

  @override
  String get msgf437ace4 => 'Только Эта Папка';

  @override
  String get msg551f98ba => 'Этот каталог не содержит файлов или подпапок.';

  @override
  String get ui_favorites => 'Избранное';

  @override
  String get ui_favorites_swipe_hint =>
      'Проведите вверх от нижнего края экрана, чтобы открыть «Избранное»';

  @override
  String get ui_pin_browse_bar => 'Закрепить панель действий';

  @override
  String get ui_pin_browse_bar_hint =>
      'Не сворачивать нижнюю панель действий автоматически при прокрутке';

  @override
  String get ui_favorites_reorder_hint =>
      'Нажмите и удерживайте элемент, чтобы перетащить и изменить порядок';

  @override
  String get ui_connection_reorder_hint =>
      'Нажмите и удерживайте карточку, чтобы перетащить и изменить порядок';

  @override
  String get ui_new_favorite => 'Добавить в избранное';

  @override
  String get ui_bookmark_this_page => 'Добавить страницу в избранное';

  @override
  String get ui_favorite => 'Избранное';

  @override
  String msg_favorited(Object name) {
    return '$name добавлено в избранное';
  }

  @override
  String get ui_add_to_favorites => 'Добавить в избранное';

  @override
  String get ui_group => 'Группа';

  @override
  String get ui_new_group => 'Новая группа';

  @override
  String get ui_group_name => 'Название группы';

  @override
  String get ui_default_group => 'По умолчанию';

  @override
  String get ui_add => 'Добавить';

  @override
  String get ui_edit_favorite => 'Изменить избранное';

  @override
  String get ui_add_favorite => 'Добавить в избранное';

  @override
  String get ui_select_group => 'Выбрать группу';

  @override
  String get ui_save => 'Сохранить';

  @override
  String get ui_rename_group => 'Переименовать группу';

  @override
  String get ui_delete_group => 'Удалить группу';

  @override
  String msg_delete_group_confirm(Object name) {
    return 'Удаление группы «$name» также удалит все содержащиеся в ней избранные элементы. Это действие необратимо.';
  }

  @override
  String get msg_please_enter_path => 'Введите путь';

  @override
  String get msg_please_enter_name => 'Введите название';

  @override
  String get msg_please_enter_group_name => 'Введите название группы';

  @override
  String get msg_favorite_exists => 'Этот путь уже в избранном';

  @override
  String get msg4dfc167a =>
      'Включить пользовательскую сортировку для этой папки';

  @override
  String get msge4c84f81 => 'Добавить Ярлык';

  @override
  String get msgd730e478 => 'Системный Корень';

  @override
  String get msg35546526 => 'Сетевые Подключения';

  @override
  String get msg67a6ea5e => 'Добавить Сетевое Подключение';

  @override
  String get msgcc51d6c2 => 'Удалить Подключение';

  @override
  String get msg6e0f9cef => 'Домашние Категории';

  @override
  String get msge9691076 => 'Пустая Папка';

  @override
  String get msg17093362 => 'Отменить Операцию';

  @override
  String get msg681c0f39 => 'Глобальный Поиск';

  @override
  String get msg0c36f64f => 'Только Документы';

  @override
  String get msg26b041dd => 'Только Аудио';

  @override
  String get msge632ba85 => 'Только Архивы';

  @override
  String label(Object label) {
    return 'Фильтр $label активирован';
  }

  @override
  String get msg0e77af8a => 'Скрытые Папки';

  @override
  String e11(Object e) {
    return 'Ошибка загрузки: $e';
  }

  @override
  String get msg5937f822 => '(Пустой Слайд)';

  @override
  String get msg360d0b37 => 'Успешно сохранено ✓';

  @override
  String get pdf => 'Настройки Отображения PDF';

  @override
  String get msg09c933bf =>
      'Оптимизировать производительность рендеринга для больших, сложных или отсканированных документов.';

  @override
  String get msg701a85d4 => 'Стандартный Режим';

  @override
  String get msg2722d1a7 => 'Лучше всего для текстовых документов';

  @override
  String get msgb2b08d54 => 'Подходит для брошюр и фотографий';

  @override
  String get msg8b519c02 => 'Макет Страницы';

  @override
  String get msg7f2cd152 => 'Непрерывный (вертикальный список прокрутки)';

  @override
  String get msg151ea324 => 'Направление Прокрутки';

  @override
  String get msg7d45ded6 => 'Вертикальное (прокрутка сверху вниз)';

  @override
  String get msg176ef589 => 'Включить Выделение Текста';

  @override
  String get msg864f8706 =>
      'Отключение может значительно улучшить скорость рендеринга страниц и устранить задержку прокрутки.';

  @override
  String get msgd28847a2 => 'Новый Документ';

  @override
  String get msg3007c452 => 'Дополнительные Параметры';

  @override
  String get msg452dba7c => 'Перенос Слов';

  @override
  String get msgc31f9440 => 'Показать Номера Строк';

  @override
  String get msg1d93c30b => 'Открыть в Другом Приложении';

  @override
  String get msgace80573 => '(Пустой Файл)';

  @override
  String get msg030f48bd => 'Открыть в Приложении';

  @override
  String get msgfd96af00 => 'Функция обмена скоро появится';

  @override
  String get ui_share => 'Поделиться';

  @override
  String get ftp1 => 'FTP сервер успешно остановлен';

  @override
  String ftpe(Object e) {
    return 'Ошибка запуска FTP сервера: $e';
  }

  @override
  String get msg5c202e56 =>
      'Пожалуйста, остановите сервер перед изменением конфигурации';

  @override
  String get msgfca29cb3 => 'Изменить Порт';

  @override
  String get msg8a0b5bf5 => 'Недопустимый номер порта';

  @override
  String get msg3bce2199 => 'Установить Имя Пользователя';

  @override
  String get msg0b62b5ce => 'Имя пользователя не может быть пустым';

  @override
  String get ftp2 => 'FTP Сервер';

  @override
  String get msg5ab96a6d =>
      'Пожалуйста, остановите сервер перед редактированием настроек';

  @override
  String get msgc400f106 => 'Изменить Каталог';

  @override
  String get msgb5eb59fc => 'Установить Пользователя';

  @override
  String get msg70c53afb => 'Анонимный Доступ';

  @override
  String get msg8e2021aa => 'Создать Ярлык';

  @override
  String get msgd70e9bdf => 'Неактивен';

  @override
  String get msg7ae644e4 => 'Статус Сети';

  @override
  String get msg5d57821d => 'Адрес Сервера';

  @override
  String get msgfefea1b3 => 'Домашний Каталог';

  @override
  String get msg124d9054 => 'Показать Скрытые Файлы';

  @override
  String get tlsftp => 'Безопасное FTP соединение на основе явного TLS';

  @override
  String get msg1f4c1042 => 'Папка';

  @override
  String get msgf2ef53c0 => 'Поиск в этой папке...';

  @override
  String get msgfff96ede => 'Дополнительные Действия';

  @override
  String get msg88e45bb8 => 'Поиск по вашему хранилищу';

  @override
  String query(Object _query) {
    return 'Не найдено результатов для \"$_query\"';
  }

  @override
  String get msge109d1ea => 'Панель управления успешно обновлена';

  @override
  String get msg05cea075 => 'Нажмите ещё раз для выхода из приложения';

  @override
  String get msg7498c202 => 'Выйти из Приложения';

  @override
  String get msg03247b17 =>
      'Вы уверены, что хотите выйти? Нажмите назад ещё раз или нажмите выйти для закрытия приложения.';

  @override
  String get msg354c1c9a => 'Обновить Панель';

  @override
  String get msg19021d08 => 'Пользовательские Быстрые Категории';

  @override
  String get html => 'Предпросмотр HTML';

  @override
  String get msgfba1f416 => 'Введите имя папки';

  @override
  String get msg33b0b21c => 'Выбрать папку';

  @override
  String get msgff3200cc => 'Очистить Выбор';

  @override
  String get msg4614630a => 'Папка пуста';

  @override
  String get msg5dc1fa7b => 'Использовать эту папку';

  @override
  String get selectStorageDrive => 'Выбрать диск хранения';

  @override
  String get markdown => 'Предпросмотр Markdown';

  @override
  String get items => 'элементов';

  @override
  String count1(Object count) {
    return 'Вы уверены, что хотите удалить $count выбранных элементов?';
  }

  @override
  String count2(Object count) {
    return 'Успешно удалено $count элементов';
  }

  @override
  String pastedcountdestdir(Object destDir, Object pastedCount) {
    return 'Вставлено $pastedCount элементов в $destDir';
  }

  @override
  String get msgfadbb0bc => 'Нет файлов для обмена.';

  @override
  String get msg3ad97542 => 'Не найдено физических файлов для переименования';

  @override
  String get msg1303e638 => 'Дата Изменения';

  @override
  String get prop_created => 'Дата Создания';

  @override
  String get msg5bab3781 => 'Информация о Медиа';

  @override
  String get msg880a18f3 => 'Выбрано Элементов';

  @override
  String get msgea9ecb93 => 'Общий Размер';

  @override
  String get msg5556baa3 => 'Долгое нажатие для открытия с помощью';

  @override
  String get msg631cd220 => 'Подтвердить Удаление';

  @override
  String name(Object name) {
    return 'Удалено $name';
  }

  @override
  String get msgcd8264f1 => 'Показать в папке';

  @override
  String get msg2a4cfb07 => 'Открыть с помощью';

  @override
  String get msg8bf52387 =>
      'Файл не найден или не может быть предоставлен для обмена.';

  @override
  String get msg419be096 => 'Вставить Сюда';

  @override
  String get msg5093bc80 => 'Сначала Новые';

  @override
  String get msgbc74b5a8 => 'По Дате';

  @override
  String get msgef7ae768 => 'Сначала Новые (сгруппировано по месяцам)';

  @override
  String get msgb8140039 => 'Сначала Старые (сгруппировано по месяцам)';

  @override
  String ui_month_group_header(int year, int month) {
    return '$month/$year';
  }

  @override
  String get msg424a0110 => 'Неизвестная Дата';

  @override
  String get msgb19671d6 => 'Все Элементы';

  @override
  String get msg11fea612 => 'Дата и Время';

  @override
  String get msg12e86877 => 'Размер Файла / Количество Элементов';

  @override
  String get msg7908038f => 'Нет / Скрыто';

  @override
  String get msg9136d4dc => 'Не показывать дополнительную информацию справа';

  @override
  String get msg84986f91 => 'Показать дату и время последнего изменения';

  @override
  String get msgfc000737 =>
      'Файлы показывают размер, папки показывают количество элементов';

  @override
  String get msg83de16cc => 'Выберите стиль конечной информации';

  @override
  String get msgaa2a18a1 =>
      'Выберите, что отображается справа от файлов и папок, когда кнопка действий с тремя точками скрыта.';

  @override
  String get msg26e4c5d6 => 'Показать Адресную Строку';

  @override
  String get windows1 =>
      'Показывать цепочку переходов текущего пути вверху списка файлов; нажмите на сегмент, чтобы перейти в нужную папку';

  @override
  String get msg74e86197 =>
      'Открывать ярлыки изображений/видео напрямую в предпочтительном виде папки (галерея)';

  @override
  String get msga1fbf3c6 => 'Скрыть Панель Навигации Android';

  @override
  String get msg02dddc02 =>
      'Скрыть нижнюю панель навигации для максимизации пространства экрана (смахните вверх для показа)';

  @override
  String get msg50923c95 =>
      'Очистить все запомненные ассоциации \'Открыть с помощью\'';

  @override
  String get msg6fdc09ac => 'Пропустить Диалог \'Открыть с помощью\'';

  @override
  String get msg0a4b0442 =>
      'Пропустить диалог выбора приложения, открывать файлы напрямую в программе просмотра по умолчанию';

  @override
  String get msge1157984 => 'Выберите запуск на странице категорий или обзора';

  @override
  String get msgae1854a2 =>
      'Свайп двумя пальцами влево/вправо для переключения страниц категорий/обзора или открытия панели';

  @override
  String get msg11b1ec65 =>
      'Показать панель действий на странице обзора (назад, вперёд, создать, дублировать вкладку, вверх)';

  @override
  String get msg7e7765b6 =>
      'Показывать системные файлы и папки, начинающиеся с точки(.); также применяется на страницах категорий';

  @override
  String get msg86f3d70f => 'Показывать заголовки с количеством папок и файлов';

  @override
  String get msg40e9c325 =>
      'Показывать общее количество папок и файлов под заголовком хранилища';

  @override
  String get ampm24 =>
      'Переключение между 12-часовым (AM/PM) и 24-часовым форматом времени в списке';

  @override
  String get msg25ee6612 => 'Скрыть время и дату в списке';

  @override
  String get msg337359a6 =>
      'Полностью скрыть дату и время изменения для файлов и папок';

  @override
  String get msga517863e =>
      'Вычислять и отображать общее количество файлов и папок в каталоге';

  @override
  String get msg59a24fcb =>
      'Вычислять и отображать общий размер всех файлов в каталоге (может повлиять на производительность списка)';

  @override
  String get msg309e2a28 => 'Показать панель навигации вверху или внизу';

  @override
  String get msge34c23ff => 'Вверху';

  @override
  String get msg3341e3ed =>
      'Панель навигации отображается в верхней части страницы';

  @override
  String get msg8c414b06 => 'Внизу';

  @override
  String get msg5d2c8e7f =>
      'Панель навигации отображается в нижней части страницы';

  @override
  String get msg9b7639ac =>
      'Показывать только значки в панели действий выбора на страницах обзора и медиа';

  @override
  String get msgdd69671b =>
      'Краткая вспышка и прокрутка к выходу из папки при возврате';

  @override
  String get msg57736228 =>
      'Показывать реальные миниатюры изображений и видео вместо стандартных значков файлов';

  @override
  String get msg1eda8a50 =>
      'Разрешить имена файлов переноситься на 3 строки вместо обрезки';

  @override
  String get msgc7196afd =>
      'Скрыть кнопку меню с тремя точками рядом с папками и файлами';

  @override
  String get msgad54815d =>
      'Долгое нажатие и перетаскивание файлов: перемещение внутри одного хранилища, копирование между хранилищами';

  @override
  String get msg5dff8f2d =>
      'Показывать всплывающее окно с опциями «Копировать» или «Переместить» при отпускании файлов';

  @override
  String get msg4b0a7063 =>
      'Разрешить открытие нескольких папок в отдельных вкладках для быстрой навигации';

  @override
  String get msgf04ac00d =>
      'Просматривать два каталога рядом и легко передавать файлы';

  @override
  String get msgd1591ba4 =>
      'Открывать последнюю просмотренную папку при запуске приложения';

  @override
  String get msg25792550 =>
      'Перемещать удалённые файлы и папки в скрытую корзину вместо окончательного удаления';

  @override
  String get msg1b9633fe => 'Цвет Темы / Динамическая Тема';

  @override
  String get msg64db4c2d => 'Стиль Значка Папки';

  @override
  String get msgece44aa5 => 'Стиль Кнопки Бокового Меню Приложения';

  @override
  String get amoled1 => 'Режим Чистого Чёрного AMOLED';

  @override
  String get amoled2 =>
      'Использовать чистый чёрный фон для AMOLED экранов в тёмном режиме';

  @override
  String get msg5228b59f => 'Типографика Приложения / Шрифт';

  @override
  String get msge7d18d73 => 'Пользовательские Ярлыки';

  @override
  String get msg036fe6a4 =>
      'Переставить и переключать видимость элементов быстрых категорий';

  @override
  String get msgead3e5c5 => 'Поиск настроек...';

  @override
  String get msg2590095f => 'Категории Настроек';

  @override
  String get msgfdae44c3 => 'Общее и Поведение';

  @override
  String get msgeae34685 =>
      'Экран по умолчанию, элементы управления навигацией и ярлыки';

  @override
  String get msg91b228b8 =>
      'Тема, значок приложения, стиль папки и типографика';

  @override
  String get msgad6e8bb8 => 'Параметры Файлового Браузера';

  @override
  String get msg8ddc4963 =>
      'Адресная строка, скрытые файлы, вкладки и перетаскивание';

  @override
  String get msg45db4e2a => 'Размер папки, количество и формат даты/времени';

  @override
  String get msg09ca4d86 =>
      'Просмотр галереи по умолчанию и предпросмотр миниатюр';

  @override
  String get msgeb3693fb =>
      'Настройка действий открытия и программы просмотра по умолчанию';

  @override
  String get msg3a6a39ae =>
      'Переключатель корзины и длительность автоматического удаления';

  @override
  String get msg9edfaff3 =>
      'Резервное копирование или восстановление всех настроек приложения';

  @override
  String get msg99c9cc56 => 'Попробуйте поискать по другим ключевым словам';

  @override
  String get msga432d127 => 'Домашняя Страница по Умолчанию';

  @override
  String get msg226fc6ae => 'Страница Категорий';

  @override
  String get msgd48a082d => 'Свайп двумя пальцами для переключения страниц';

  @override
  String get msgaac01f32 => 'Свайп Одним Пальцем';

  @override
  String get msg59c7debc => 'Запомнить Последнюю Открытую Папку';

  @override
  String get msgce732d8a =>
      'Скрыть текстовые метки в нижней панели (Главная/Обзор) для более чистого, компактного вида';

  @override
  String get msg1cfeaace => 'Файловый Браузер и Навигация';

  @override
  String get msgd33e3082 => 'Подсветить Выходящую Папку';

  @override
  String get msga4333788 => 'Медиа и Действия по Умолчанию';

  @override
  String get msg20c87c8e => 'Предпочтительный Вид Галереи по Умолчанию';

  @override
  String get msg72b1f919 =>
      'Все выбора программы просмотра по умолчанию сброшены';

  @override
  String get msge99f4762 => 'Включить Корзину';

  @override
  String get msg2c8a394a => 'Страница Обзора';

  @override
  String get msg2c3c5a35 => 'Форма Иконки';

  @override
  String get msg267fcd86 => 'Каждые 3 дня';

  @override
  String get msg9104c0c5 => 'Каждые 2 недели';

  @override
  String days(Object days) {
    return 'Каждые $days дней';
  }

  @override
  String get msg673ad9d4 => 'Кэш удалённого сервера очищен';

  @override
  String get msgd9f142c4 => 'Автоочистка Кэша';

  @override
  String get msg5472ef41 =>
      'Немедленно очистить кэшированные файлы, загруженные с сетевых серверов';

  @override
  String get msgac7687d9 =>
      'Просмотр каталога кэшированных файлов удалённого сервера';

  @override
  String get msg_remote_thumb_cache => 'Миниатюры удалённых медиа';

  @override
  String get msg_zip_thumb_cache => 'Миниатюры элементов архива';

  @override
  String get msg_temp_download_cache => 'Временные загрузки';

  @override
  String get msg_public_cache_dir =>
      'Диагностический каталог во внешнем хранилище';

  @override
  String get msg_cache_dir_private_hint =>
      'Приватный кэш приложения автоматически очищается системой при нехватке места. Нажмите «Очистить сейчас», чтобы удалить весь кэш и создать его заново.';

  @override
  String get msg225f6249 =>
      'Показывать предпросмотр миниатюр для изображений и видео на сетевых серверах';

  @override
  String get materialyou => 'Material You (Динамический Цвет Обоев)';

  @override
  String get msg05cff3ad => 'Ярко-Оранжевый';

  @override
  String get msg5ed35657 => 'Королевский Пурпурный';

  @override
  String get msge74a7283 => 'Янтарно-Золотой';

  @override
  String get msg3904ba87 => 'Кибер-Розовый';

  @override
  String get msgd58d230a => 'Сапфирово-Синий';

  @override
  String get msg508b005e => 'Лаймовый зелёный';

  @override
  String get msgefdde083 => 'Персиковый Закат';

  @override
  String get msg628e73a9 => 'Синий по Умолчанию (Фирменный Синий)';

  @override
  String get msg8244d240 => 'Классический Сплошной';

  @override
  String get msgf08d9b15 => 'Современный Скруглённый';

  @override
  String get msge5fba3dd => 'Звёздный Специальный';

  @override
  String get msgfe4254dc => 'Фрагмент Документа';

  @override
  String get msg84719fd5 => 'Минималистичный Контур';

  @override
  String get zenfile4 => 'Контур Пунктирной Линии';

  @override
  String get vuesax => 'Сетка Категорий / Сетка Vuesax';

  @override
  String get msg5dc988f4 => 'Гамбургер Меню / Классическое Меню';

  @override
  String get msgd06ba04f => 'M3 Экспрессив 1';

  @override
  String get msg5090469e => 'M3 Экспрессив 2';

  @override
  String get d => 'M3 Экспрессив 3';

  @override
  String get msg67836b24 => 'Минимализм';

  @override
  String get msgf08c8dc4 => 'Стекломорфизм';

  @override
  String get msgdesign6 => 'Киберпанк';

  @override
  String get msgdesign7 => 'Ньюморфизм';

  @override
  String get msgdesign8 => 'Классика 2';

  @override
  String get msgdesign9 => 'Классика 3';

  @override
  String get msgdesign10 => 'Пользовательский дизайн 1';

  @override
  String get msgdesign11 => 'Пользовательский дизайн 2';

  @override
  String get msg7372dc9f => 'Пользовательский Значок';

  @override
  String get msg3004e40a => 'Логотип по Умолчанию (Естественный Дзен)';

  @override
  String get msgc540e940 => 'Точечная Матрица и Sans Serif';

  @override
  String get msg00ea5776 => 'Ofit Современный Sans Serif';

  @override
  String get msg7bdbfaa5 => 'Jienao Tech Моноширинный';

  @override
  String get msgdcb4082d => 'Mont Urban Sans Serif';

  @override
  String get msg9d7001d9 => 'Пользовательский Импортированный Шрифт';

  @override
  String get msgc2f5e9e4 => 'Фирменный по Умолчанию';

  @override
  String get msg6a7c758f => 'Никогда (Отключить Автоудаление)';

  @override
  String days1(Object days) {
    return 'Через $days дней';
  }

  @override
  String get msgfe76ae54 =>
      'Выберите страницу по умолчанию при запуске приложения';

  @override
  String get msg8af2412a => 'Показывать страницу быстрых категорий при запуске';

  @override
  String get msg245c3258 => 'Показывать страницу обзора файлов при запуске';

  @override
  String get msg4439669d =>
      'Свайп двумя пальцами влево/вправо для переключения страниц категорий/обзора или открытия панели';

  @override
  String get msg46978666 =>
      'Свайп одним пальцем для переключения страницы категорий/обзора или открытия бокового меню';

  @override
  String get msgbc9bf336 => 'Свайп Двумя Пальцами';

  @override
  String get msg563871d3 =>
      'Свайп двумя пальцами для переключения страницы категорий/обзора или открытия бокового меню';

  @override
  String get msgca71ac0c => 'Выберите Цвет Темы';

  @override
  String get msg732630c1 => 'Выберите Стиль Значка Папки';

  @override
  String get msgf9224d98 => 'Выберите Стиль Кнопки Бокового Меню';

  @override
  String get msgc337ecfa => 'Выберите Форму Значка Категории';

  @override
  String get msgf18bc3d9 => 'Значок Лаунчера Приложений';

  @override
  String get logo =>
      'Выберите пользовательский логотип для значка лаунчера приложений. Некоторые лаунчеры могут обновляться с задержкой в несколько секунд.';

  @override
  String get msg64a6476a => 'По умолчанию';

  @override
  String get app_icon_classic2 => 'Классика 2';

  @override
  String get app_icon_classic3 => 'Классик Голд';

  @override
  String get app_icon_cyberpunk => 'Киберпанк';

  @override
  String get app_icon_glassmorphism => 'Стекломорфизм';

  @override
  String get app_icon_m3_expressive => 'M3 Экспрессив';

  @override
  String get app_icon_minimal_flat => 'Минимал Флэт';

  @override
  String get app_icon_neumorphism => 'Неоморфизм';

  @override
  String get app_icon_classic4 => 'Классика 4';

  @override
  String get app_icon_3d_gradient => '3D-градиент';

  @override
  String get app_icon_glossy_blue => 'Глянцевый синий';

  @override
  String get app_icon_paper_gray => 'Светло-серый';

  @override
  String get app_icon_metal_frost => 'Матовый металл';

  @override
  String get app_icon_blue_folder => 'Синяя папка';

  @override
  String get app_icon_blue_gold => 'Тёмно-синий с золотом';

  @override
  String get app_icon_blue_folder_white => 'Сине-белая папка';

  @override
  String get app_icon_blue_folder_gradient => 'Градиентная синяя папка';

  @override
  String get app_icon_deep_blue_gold => 'Темно-синяя папка с золотом';

  @override
  String get app_icon_sunset_zf => 'Закатно-пурпурный';

  @override
  String title(Object title) {
    return 'Значок приложения изменён на $title';
  }

  @override
  String get msgad76161f => 'Выбрать Пользовательский Значок';

  @override
  String get pngjpgwebp =>
      'Пожалуйста, выберите файл изображения (PNG/JPG/WEBP)';

  @override
  String get msgb06c5c34 => 'Пользовательский значок применён';

  @override
  String e12(Object e) {
    return 'Не удалось применить пользовательский значок: $e';
  }

  @override
  String get msg375c9eb8 => 'Сырой Минималистичный Геометрический Стиль';

  @override
  String get msg817e321b =>
      'Ретро Заголовок Точечной Матрицы Высоких Технологий + Чистое Основное Тело';

  @override
  String get msg3c2a24cc =>
      'Ультрагладкая, минималистичная и премиальная геометрическая эстетика';

  @override
  String get msg978f8d11 =>
      'Чистый и футуристичный моноширинный стиль разработчика';

  @override
  String get msg93b657aa =>
      'Строгая, современная и привлекающая внимание типографика';

  @override
  String get msg9db40ad6 => 'Ваш загруженный пользовательский файл шрифта';

  @override
  String get zenfile5 =>
      'Выберите красивый шрифт для настройки общей визуальной темы ZenFile';

  @override
  String get msg7372efa5 => 'Заменить Файл Пользовательского Шрифта';

  @override
  String get msg3186839b => 'Не удалось загрузить выбранный файл шрифта.';

  @override
  String get opentypeotftruetypettf =>
      'Пожалуйста, выберите действительный файл шрифта OpenType (.otf) или TrueType (.ttf).';

  @override
  String get msgcf42dedc => 'Удалить Пользовательский Шрифт';

  @override
  String get msg2b9abfaa => 'Пользовательский шрифт удалён.';

  @override
  String get msgfdef8c23 => '7 Дней';

  @override
  String get msg25436ba3 => '15 Дней';

  @override
  String get msg85e7f60c => '30 Дней (Рекомендуется)';

  @override
  String get msgd61e706f => 'Никогда (Ручная Очистка)';

  @override
  String get msgf0ef894a => 'Длительность Автоудаления Корзины';

  @override
  String get msg1200d6b7 =>
      'Элементы в корзине будут окончательно удалены по истечении этого срока.';

  @override
  String get msg432fbb31 => 'Удалить Подключение';

  @override
  String msgdeleteconn(Object name) {
    return 'Вы уверены, что хотите удалить \"$name\"?';
  }

  @override
  String get msg3358aa10 => 'Добавить Подключение';

  @override
  String get msgc9c900d0 => 'Удалённых подключений пока нет';

  @override
  String get ftpsftpwebdavsmb1 =>
      'Добавить подключение FTP, SFTP, WebDav или SMB';

  @override
  String e13(Object e) {
    return 'Ошибка подключения: $e';
  }

  @override
  String get msgb5bc0bf1 => 'Разрешение адреса хоста...';

  @override
  String get msgc3d4e5f6 => 'Проверка статуса порта...';

  @override
  String get msg3005ba4d => 'Проверка учётных данных...';

  @override
  String get msgab36a8c6 => 'Монтирование тома хранилища...';

  @override
  String name1(Object name) {
    return '\"$name\" успешно добавлено!';
  }

  @override
  String connectedtype(Object name) {
    return '\"$name\" успешно подключено!';
  }

  @override
  String get msgdf434415 => 'Системное приложение отключено';

  @override
  String get documentsui =>
      'На вашем устройстве не включено стандартное системное приложение файлов/документов (DocumentsUI),';

  @override
  String get androidnn =>
      'Это необходимо для Android, чтобы выбирать и монтировать каталоги.\n\n';

  @override
  String get saf_enable_docs =>
      'или включите его, чтобы использовать функцию каталогов SAF.';

  @override
  String get msgb2af4e30 =>
      'Пожалуйста, проверьте, отключено ли системное приложение \'Файлы\' или \'Документы\' в настройках устройства,';

  @override
  String safe(Object e) {
    return 'Не удалось запросить папку SAF: $e';
  }

  @override
  String get msg65c7ecb6 => 'Пожалуйста, введите имя подключения';

  @override
  String get msg69e3963c => 'Пожалуйста, введите адрес сервера/имя хоста';

  @override
  String get msgce1ec2ce => 'Удалённое Подключение';

  @override
  String get msg25557d1f => 'Стандартный Протокол Передачи Файлов';

  @override
  String get ssh => 'Сервер Безопасной Передачи Файлов SSH';

  @override
  String get http => 'HTTP Web Distributed Authoring';

  @override
  String get androidsd =>
      'Фреймворк Доступа к Хранилищу Android (SD Карта / Внешнее Хранилище)';

  @override
  String get msg8486035b => 'Выберите Сетевую Службу';

  @override
  String get naszenfile =>
      'Монтировать удалённый сервер или NAS ресурс как динамический диск в списке хранилищ ZenFile.';

  @override
  String selectedtype(Object _selectedType) {
    return 'Настройки $_selectedType';
  }

  @override
  String get msg5c808d9a =>
      'Введите данные подключения для связи этого тома сетевого хранилища.';

  @override
  String get nas => 'Пример: Офисный NAS, Домашний Ресурс';

  @override
  String get dav => 'Пример: 192.168.1.100 или 192.168.1.100/dav';

  @override
  String get naslocal => 'Пример: 192.168.1.100 или nas.local';

  @override
  String get dav1 => 'Пример: /dav или /';

  @override
  String get anonymousadmin => 'Пример: anonymous или admin';

  @override
  String get msgeec70cd2 => 'Пароль (Необязательно)';

  @override
  String get msgf1fa9d44 => 'Создание точки монтирования...';

  @override
  String selectedtype1(Object _selectedType) {
    return 'Пожалуйста, подождите, мы устанавливаем надёжное соединение с сервером $_selectedType.';
  }

  @override
  String e14(Object e) {
    return 'Ошибка восстановления элемента: $e';
  }

  @override
  String e15(Object e) {
    return 'Ошибка удаления элемента: $e';
  }

  @override
  String get msg62187f1b =>
      'Вы уверены, что хотите окончательно удалить все элементы в корзине? Это действие необратимо.';

  @override
  String get msg8cd6bc18 => 'Очистить Корзину';

  @override
  String get msga4dfc0c6 => 'Корзина успешно очищена';

  @override
  String get msg07d80ac5 => 'Поиск удалённых файлов...';

  @override
  String get msg96d2b75f => 'Окончательно Удалить';

  @override
  String get msg0d824a24 => 'Корзина пуста';

  @override
  String get msg4c478216 => 'Исходное Расположение';

  @override
  String get msgc44a57b6 => 'Загрузка текста...';

  @override
  String get msgd6d8292d => 'Буферизация медиа...';

  @override
  String e16(Object e) {
    return 'Ошибка загрузки: $e';
  }

  @override
  String get msg66d723c5 =>
      'Тайм-аут буферизации, проверьте сетевое подключение';

  @override
  String get msg53082c55 => 'Невозможно вставить в то же расположение';

  @override
  String get msg108feeed => 'Копирование...';

  @override
  String get msg2d4b44ec => 'Элементы успешно вставлены';

  @override
  String filenamee(Object e, Object fileName) {
    return 'Ошибка загрузки \"$fileName\": $e';
  }

  @override
  String newname(Object newName) {
    return 'Переименовано в \"$newName\"';
  }

  @override
  String get msg4b342999 => 'Удалить Элемент';

  @override
  String e17(Object e) {
    return 'Ошибка удаления: $e';
  }

  @override
  String get msg79d7fef7 => 'Новая Удалённая Папка';

  @override
  String get msga98473f2 => 'Имя Папки';

  @override
  String e18(Object e) {
    return 'Не удалось создать папку: $e';
  }

  @override
  String get msg5ca05a9b => 'Удалённый Каталог';

  @override
  String get msga636c09d => 'Копировать на Локальное Устройство';

  @override
  String get msga4c461a4 => 'Загрузить файл в локальный буфер обмена';

  @override
  String get msg425502fa => 'Загрузить и удалить с сервера';

  @override
  String get msgc2b9f4b9 => 'Корневой Каталог';

  @override
  String get msg2f7cd487 => 'Загрузить локальный буфер обмена на сервер';

  @override
  String get msg905c34fa => 'Вставить Удалённый Буфер Обмена';

  @override
  String get msg8439c155 => 'Подключение разорвано';

  @override
  String get msgda43df27 => 'Повторить Подключение';

  @override
  String get msga21f6ab1 => 'Пустой Каталог';

  @override
  String get msge1c538b8 => 'Загрузить содержимое буфера обмена сюда';

  @override
  String e19(Object e) {
    return 'Ошибка загрузки: $e';
  }

  @override
  String get msg50eaf94d => 'Подтверждение Удаления';

  @override
  String get msgcb0da17b => 'Удаление...';

  @override
  String get msg4805c385 => 'Управление Приложениями';

  @override
  String get msg93bc1f09 => 'Обновить Список';

  @override
  String get msg32e490fe => 'Установленные Пользовательские Приложения';

  @override
  String get apk2 => 'Резервные Копии APK';

  @override
  String get msg8936ded6 => 'Поиск имени пакета или приложения...';

  @override
  String get msgd8b3fc58 => 'Сортировать по Размеру';

  @override
  String get msgbe1399f0 => 'Сортировать по Алфавиту';

  @override
  String get msg9ad67f11 => 'Сортировать по Дате Резервного Копирования';

  @override
  String get msgb0681bd4 => 'Точный Расчёт Хранилища';

  @override
  String get msg34cd846c => 'Предоставить Разрешение на Доступ к Использованию';

  @override
  String get msga22ddaae => 'Анализ Хранилища';

  @override
  String get msgaae779d4 => 'Пересканировать Хранилище';

  @override
  String get msg7ae97495 => 'Сканирование хранилища устройства';

  @override
  String get msga5e5bf71 => 'Общее Хранилище';

  @override
  String get msg652be256 => 'Разбивка по Категориям';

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
  String get ui_backup_success =>
      'Настройки сохранены в ZenFile/Backups/Settings/';

  @override
  String ui_backup_failed(Object error) {
    return 'Ошибка резервного копирования: $error';
  }

  @override
  String get ui_restore_invalid_file =>
      'Выберите допустимый файл резервной копии настроек .json';

  @override
  String get ui_restore_success => 'Настройки успешно восстановлены!';

  @override
  String ui_restore_failed(Object error) {
    return 'Ошибка восстановления: $error';
  }

  @override
  String get msgeb3d7d70 => 'Удалить Приложение';

  @override
  String get msg6eb319a1 => 'Резервное копирование выбранного приложения...';

  @override
  String get msg7fbfdce6 => 'Приложения не найдены';

  @override
  String get msg753cdb55 => 'Запустить Приложение';

  @override
  String get apk3 => 'Извлечь APK';

  @override
  String get apk4 => 'Извлечение APK…';

  @override
  String get apk5 => 'Не удалось извлечь APK';

  @override
  String get apk6 => 'Поделиться Файлом APK';

  @override
  String get copy_package_name => 'Копировать имя пакета';

  @override
  String get msga0b18169 => 'Поделиться Файлом Резервной Копии';

  @override
  String get msgb443cd06 => 'Удалить Файл Резервной Копии';

  @override
  String e20(Object e) {
    return 'Ошибка загрузки файла: $e';
  }

  @override
  String get ui_text_editor_unopenable =>
      'Файл слишком большой или содержит двоичные данные и не может быть открыт в текстовом редакторе. Откройте его другим способом.';

  @override
  String get msg24c6ab0f => 'Файл успешно сохранён';

  @override
  String count3(Object count) {
    return 'Заменено $count вхождений';
  }

  @override
  String get msgffb01e5b => 'Простой Текст';

  @override
  String get msg7902d9c0 => 'Выберите Синтаксис';

  @override
  String get msgc856a077 => 'Найти / Заменить';

  @override
  String get msg7f2c95cd => 'Сохранить Файл';

  @override
  String get msg084e9388 => 'Разблокировать Масштаб';

  @override
  String get msgf387265a => 'Перенос Слов: Вкл';

  @override
  String get msg1045ba75 => 'Перенос Слов: Выкл';

  @override
  String get msg96f0ad7d => 'Блокировка Редактирования: Вкл';

  @override
  String get msg349ab61d => 'Блокировка Редактирования: Выкл';

  @override
  String get msg0cee3cd1 => 'Скрыть Номера Строк';

  @override
  String selectedlanguage(Object _selectedLanguage) {
    return 'Синтаксис ($_selectedLanguage)';
  }

  @override
  String get msg0dac421f => 'Заменить на...';

  @override
  String get msg52709ae1 => 'Заменить Все';

  @override
  String get msg4ecba8f6 => 'Табуляция';

  @override
  String e21(Object e) {
    return 'Ошибка загрузки хранилища: $e';
  }

  @override
  String get msg4828116a => 'Скрытые Файлы';

  @override
  String get msg3bf31dfe => 'Введите пароль для разблокировки';

  @override
  String get pin => 'Введите PIN для разблокировки кошелька';

  @override
  String get pin1 => 'Установите ваш 4-значный PIN кошелька';

  @override
  String get pin2 => 'Подтвердите ваш 4-значный PIN';

  @override
  String get msgbb590f19 => 'Приватное Хранилище';

  @override
  String get msgaa43fa46 => 'Очистить Всё';

  @override
  String get msgc16eed0e => 'Скорость Воспроизведения';

  @override
  String get msg8f106217 => 'Заблокировать Управление';

  @override
  String get msg1f41f25d => 'Режим Повтора';

  @override
  String get msg4d2abc8c => 'Путь медиа скопирован в буфер обмена.';

  @override
  String get http1 => 'Локальный сервер HTTP доступа остановлен.';

  @override
  String get msg2904d894 => 'Установка безопасного прокси-реле...';

  @override
  String get msga1b2c3d4 => 'Вернуться к Родительской Папке';

  @override
  String get msga1b2c3d5 => 'Как Настроить Shizuku?';

  @override
  String get msga1b2c3d6 => 'Требуется Разрешение на Хранилище';

  @override
  String get msga1b2c3d7 => 'Предоставить Разрешение';

  @override
  String get msg_media_only_permission_title => 'Только медиа-файлы';

  @override
  String get msg_media_only_permission_desc =>
      'В настоящее время предоставлен только доступ к медиафайлам. Файловый менеджер не сможет нормально использовать функции переименования, вырезания, удаления и т.д. Пожалуйста, предоставьте «Доступ ко всем файлам» для полной функциональности.';

  @override
  String get msg_grant_full_storage_permission =>
      'Предоставить полный доступ к хранилищу';

  @override
  String get msg_permission_request_title => '授权请求';

  @override
  String get msg_permission_request_desc =>
      '为了访问您设备上的文件，您需要手动为 ZenFile 授予[所有文件访问]权限，点击确定后进入设置界面，选择[ZenFile]并开启授权。';

  @override
  String get ui_open_settings => 'Открыть настройки';

  @override
  String get ui_open_settings_desc =>
      'Разрешение на хранилище было навсегда отклонено. Перейдите в системные настройки, чтобы вручную предоставить разрешение на управление файлами.';

  @override
  String get msg2c146598 =>
      'Облачный интернет-туннель активен! Временная ссылка активирована.';

  @override
  String get msg4a5d26f4 => 'Ссылка скопирована в буфер обмена!';

  @override
  String type(Object type) {
    return 'Отсканируйте другим устройством для немедленного открытия $type.';
  }

  @override
  String get msgc8390d74 => 'Центр Веб Доступа';

  @override
  String get msg5345cdce => 'Ссылка Интернет Доступа';

  @override
  String get http2 => 'Локальный Сервер HTTP Доступа';

  @override
  String get wifi =>
      'Разрешить другим устройствам в той же Wi-Fi сети получать доступ, просматривать и транслировать ваши файлы через веб-браузер.';

  @override
  String get msg73c512df => 'Сервер в сети и транслирует';

  @override
  String get url1 => 'Копировать URL';

  @override
  String get msg22b03c02 => 'QR Код';

  @override
  String sharedir(Object shareDir) {
    return 'Каталог Доступа: $shareDir';
  }

  @override
  String get msge6a29aa4 => 'Сервер неактивен';

  @override
  String get wifi1 =>
      'Пожалуйста, убедитесь, что другие устройства находятся в той же Wi-Fi сети, затем запустите сервер.';

  @override
  String get msg974465c1 => 'Запустить Веб Сервер';

  @override
  String get msg27d5bd3c =>
      'Создать безопасную временную публичную ссылку туннеля. Поделитесь этой ссылкой с любым человеком в интернете для загрузки файлов на высокой скорости, независимо от размера файла.';

  @override
  String get msg66a09a42 => 'Временная ссылка доступа (действительна 24 часа):';

  @override
  String get msg879058ce => 'Копировать Ссылку';

  @override
  String get msg7ed199f8 => 'Подключённые Клиенты Браузера';

  @override
  String get msgb77e4adf => 'Ожидание входящих интернет-загрузок...';

  @override
  String get msga61778bc => 'Интернет доступ не активирован';

  @override
  String get msga3c80551 => 'Деактивировать Облачный Доступ';

  @override
  String get msg6466e61e => 'Активировать Ссылку Интернет Доступа';

  @override
  String web_share_internet_failed(String error) {
    return 'Не удалось активировать ссылку для интернет-доступа: $error';
  }

  @override
  String ui_remote_load_failed(String error) {
    return 'Не удалось загрузить удалённый каталог: $error';
  }

  @override
  String get msg67bd9375 => 'Обработка...';

  @override
  String get msg3fa72416 => 'Переименование файлов...';

  @override
  String get msg7dbbef0e =>
      'Пожалуйста, подождите, обновление содержимого папки';

  @override
  String get msg1a2d9a44 => 'Оригинальное Имя (%)';

  @override
  String get msgcb029197 => 'Последовательный Номер (#)';

  @override
  String get msgb6d8a14f => 'Трёхзначный Последовательный Номер (###)';

  @override
  String n(Object n) {
    return 'Имя файла без расширения ($n)';
  }

  @override
  String de(Object de) {
    return 'Расширение с точкой ($de)';
  }

  @override
  String e22(Object e) {
    return 'Расширение без точки ($e)';
  }

  @override
  String n1(Object N) {
    return 'Полное имя файла с расширением ($N)';
  }

  @override
  String get msg0e9dc63a => 'Шаблон Имени';

  @override
  String get msg4a63edba => 'Расширение';

  @override
  String get msga420ad79 => 'Начальный Номер';

  @override
  String get msg9857973d => 'Найти Текст';

  @override
  String get msg1605701e => 'Заменить На';

  @override
  String get msgd35f80c8 => 'Заменить Содержимое';

  @override
  String get msg32c61dab => 'Предпросмотр Переименования';

  @override
  String get msg92642e0e => 'Вернуться к Редактированию';

  @override
  String get msgde88d67a => 'Файл Уже Существует';

  @override
  String get msge59e35b5 => 'Применить ко Всем Оставшимся Конфликтам';

  @override
  String get msg27dfaae5 => 'Сохранить Оба';

  @override
  String get msg6cfbf05d => 'Переименовать Файл';

  @override
  String get msg25f747ce => 'Создать Архив';

  @override
  String get msged5f808e => 'Формат Сжатия';

  @override
  String get mb => 'Размер Разделения (МБ, необязательно)';

  @override
  String get msgac52af6a => 'Оставьте пустым для создания одного архива';

  @override
  String get msgdf2ef7f5 => 'Создать отдельный архив для каждого файла';

  @override
  String get msgb52d4a73 => 'Новая Вкладка';

  @override
  String get msg4e9c344a => 'Дублировать Вкладку';

  @override
  String get msg7716532d => 'Закрыть Другие Вкладки';

  @override
  String get msgd78603eb => 'Двойное нажатие для Закрытия Вкладки';

  @override
  String selectedcount(Object selectedCount) {
    return '$selectedCount элементов';
  }

  @override
  String e23(Object e) {
    return 'Не удалось создать архив: $e';
  }

  @override
  String get msgc4d7eece => 'Извлечь Архив';

  @override
  String get msgf15821d0 => 'Извлечь в Папку';

  @override
  String get msg_extract_to => 'Извлечь в…';

  @override
  String get ui_current_directory => 'Текущая папка';

  @override
  String get ui_custom_directory => 'Пользовательская папка';

  @override
  String get msgff69affd => 'Пароль (если зашифрован)';

  @override
  String get msg67eda5e6 => 'Все Файлы';

  @override
  String get msg8b2fcb31 => 'Показать все файлы и папки в этом каталоге';

  @override
  String get pdfword =>
      'PDF, документы Word, таблицы, текст и электронные книги';

  @override
  String get jpegpngwebp => 'JPEG, PNG, WebP и форматы raw фотографий';

  @override
  String get mp3wavaac => 'MP3, WAV, AAC и аудио высокой точности';

  @override
  String get mp4mkvwebm => 'MP4, MKV, WebM и видеоклипы высокого разрешения';

  @override
  String get zip7zrar => 'ZIP, 7Z, RAR и другие сжатые файлы';

  @override
  String get msg6d3e48cc =>
      'Выберите категорию для показа только соответствующих файлов';

  @override
  String e24(Object e) {
    return 'Ошибка загрузки удалённой миниатюры: $e';
  }

  @override
  String get msg32a1bd25 => '1 элемент';

  @override
  String count4(Object count) {
    return '$count элементов';
  }

  @override
  String get msg9d69d7a0 => 'Перемещение файлов...';

  @override
  String get ui_transferring_files => 'Передача файлов';

  @override
  String get ui_time_remaining => 'осталось';

  @override
  String get zenfile6 => 'Пользовательский Нативный Опыт ZenFile';

  @override
  String get built_in_zenfile_viewer => 'Встроенный просмотрщик ZenFile';

  @override
  String get msg42be43e6 => 'Внешнее Системное Приложение';

  @override
  String get msgd1fca831 => 'Открыть в стороннем приложении на устройстве';

  @override
  String get msgdb75b769 => 'Только Один Раз';

  @override
  String get msg959429a5 => 'Просмотр Файлов Устройства';

  @override
  String get msgc31116e3 => 'Добавить Новое Подключение';

  @override
  String get msgf1d4ff50 => 'Пользовательский';

  @override
  String get msg490ac572 =>
      'Нет закреплённых ярлыков. Нажмите настроить для добавления.';

  @override
  String get msg445a43cb =>
      'Перетащите маркер (=) для перестановки значков на домашней странице.';

  @override
  String get msg944d5ecd => 'Добавить Ярлык Папки/Файла';

  @override
  String get msg4f356348 => 'Пользовательский Путь';

  @override
  String get msg94733bec => 'Удалить Ярлык';

  @override
  String get msg5c29ad2f => 'Восстановить Расположение';

  @override
  String get msg21de5dd7 => 'Пользовательское расположение сканирования:';

  @override
  String get msg4bb81f99 => 'Пользовательские пути не добавлены.';

  @override
  String get msgf544c399 => 'Октябрь';

  @override
  String get msgc0615eb3 => 'Декабрь';

  @override
  String get msg54355dd8 => 'Недавние Файлы';

  @override
  String get msgd5eac3a3 => 'Ограниченные Системные Папки';

  @override
  String get android11androiddataandroidobbzenfile =>
      'Android 11+ ограничивает стандартный доступ к папкам Android/data и Android/obb для защиты данных приложений. Для просмотра и изменения этих файлов ZenFile требует расширенных разрешений.';

  @override
  String get root => 'Использовать Root Доступ (Суперпользователь)';

  @override
  String get shizukuroot => 'Предоставить Доступ к Shizuku (Root Не Требуется)';

  @override
  String get fusebypass => '一键兼容访问';

  @override
  String selectedcount1(Object selectedCount) {
    return '$selectedCount элементов выбрано';
  }

  @override
  String selectedcount2(Object selectedCount) {
    return 'Вы уверены, что хотите удалить $selectedCount элементов? Это действие нельзя отменить.';
  }

  @override
  String get msga9b87614 => 'Выбранные элементы откреплены';

  @override
  String get msg84e4fac9 => 'Открепить';

  @override
  String get msg3be9abab => 'Вычисление размера...';

  @override
  String get msg7704aa2c => 'Выбранный путь:';

  @override
  String label1(Object label) {
    return '$label скопировано в буфер обмена';
  }

  @override
  String selectedcount3(Object selectedCount) {
    return '$selectedCount элементов выбрано';
  }

  @override
  String get msg8b73264b =>
      'Файлы (долгое нажатие для выбора открытия с помощью)';

  @override
  String get msgc5c0646c => 'Копировать Выбранные';

  @override
  String get msg8e6d4604 => 'Вырезать Выбранные';

  @override
  String get msg1058354c => 'Свойства и Информация';

  @override
  String usedstoragestr(Object usedStorageStr) {
    return 'Использовано $usedStorageStr';
  }

  @override
  String freestoragestr(Object freeStorageStr) {
    return '$freeStorageStr доступно';
  }

  @override
  String get msgc823e21b => 'Открепить Вкладку';

  @override
  String get msg7d6c1284 => 'Соответствующие каталоги или файлы не найдены';

  @override
  String path(Object path) {
    return 'Путь не существует: $path';
  }

  @override
  String get msg6cbbf7d9 => 'Введите абсолютный путь...';

  @override
  String get msgf13fc21c => 'Удалённое';

  @override
  String get msg41e625d1 => 'Добавить Удалённое Подключение';

  @override
  String get msg8755e992 => 'Светлый Режим';

  @override
  String get msg1cf6fcd3 => 'Дополнительные Настройки';

  @override
  String get msgeef7e30c => 'Премиальная Медиа Сюита';

  @override
  String msg2ad64aa7(Object urlString) {
    return 'Невозможно открыть ссылку: $urlString';
  }

  @override
  String get msg30d17f96 => 'Ключевые Особенности';

  @override
  String get msgaba638c4 => 'Безопасность Хранилища';

  @override
  String get msgd309e9ea => 'Центр Серверов';

  @override
  String get msg4a5f936c => 'Контакт и Обмен';

  @override
  String get msg4d48a010 => 'ZenFile — Красивый Файловый Менеджер';

  @override
  String get msg1f4c0192 => 'Угостите автора кофе';

  @override
  String get msg2eceaa85 => 'Оставить Чаевые Автору';

  @override
  String get msg305734ce => 'Список Изменений';

  @override
  String get msg1c80891a =>
      'Добавлен предпросмотр миниатюр удалённых файлов на странице обзора';

  @override
  String get msg212f8f9e =>
      'Исправлено: удалённые файлы не могут быть открыты/воспроизведены';

  @override
  String get msgd0cf310e =>
      'Оптимизировано единое управление каталогом кэша удалённых файлов';

  @override
  String get msg072f2022 =>
      'Свайп одним пальцем изменён на свайп двумя пальцами (для предотвращения случайного жеста возврата)';

  @override
  String get msg66517dc4 => 'Названия параметров шрифта полностью локализованы';

  @override
  String get msgacad92c8 =>
      'Удалена функция \'Предотвращать открытие бокового меню жестом возврата влево\'';

  @override
  String get msg09d0e1b6 =>
      'Исправлено: переключение альтернативного значка не работает';

  @override
  String get msg2d1872c8 => 'Меню текстового редактора полностью локализовано';

  @override
  String get msg2e35eef7 => 'Двухпанельный Файловый Браузер';

  @override
  String get msge96aa2cd => 'Встроенный Медиаплеер';

  @override
  String get msg49a6c41e => 'Переключение Значка Приложения (несколько стилей)';

  @override
  String get msg4d82be7c => 'План Обновления Следующей Версии';

  @override
  String get msg2c8957dd => 'Известные Проблемы';

  @override
  String get msg11cb01fc =>
      'Воспроизведение видео с удалённого сервера при кэшировании';

  @override
  String get msg60a4d643 =>
      'Пользовательский значок не изменит значок рабочего стола после загрузки (будет улучшено в следующей версии)';

  @override
  String get msg9e68ea42 => 'Ошибка сохранения, попробуйте снова';

  @override
  String get cat_images => 'Изображения';

  @override
  String get cat_videos => 'Видео';

  @override
  String get cat_audios => 'Аудио';

  @override
  String get cat_documents => 'Документы';

  @override
  String get cat_downloads => 'Загрузки';

  @override
  String get cat_screenshots => 'Скриншоты';

  @override
  String get cat_recent => 'Недавние';

  @override
  String get cat_network => 'Удалённое';

  @override
  String get cat_apps => 'Приложения';

  @override
  String get cat_settings => 'Настройки';

  @override
  String get cat_storage => 'Пространство';

  @override
  String get cat_service => 'Сервис';

  @override
  String get cat_manage => 'Управление';

  @override
  String get cat_config => 'Конфигурация';

  @override
  String get cat_analyze => 'Анализ';

  @override
  String get cat_clean => 'Очистить';

  @override
  String get junk_clean_title => 'Очистка мусора';

  @override
  String get junk_clean_scanning => 'Поиск мусорных файлов…';

  @override
  String junk_clean_scannable(Object size) {
    return 'Можно освободить $size';
  }

  @override
  String get junk_clean_button => 'Очистить';

  @override
  String get junk_clean_confirm_title => 'Очистить мусорные файлы';

  @override
  String junk_clean_confirm_body(Object size) {
    return 'Будут очищены кэш приложения и временные файлы, что освободит около $size. Резервные копии, отчёты о сбоях и полученные файлы не удаляются.';
  }

  @override
  String get junk_clean_cache_item =>
      'Кэш приложения (миниатюры, кэш удалённых файлов)';

  @override
  String get junk_clean_temp_item => 'Временные файлы (остатки загрузок)';

  @override
  String junk_clean_done(Object size) {
    return 'Освобождено $size';
  }

  @override
  String get junk_clean_none => 'Нет мусорных файлов для очистки';

  @override
  String get junk_clean_failed => 'Не удалось очистить, попробуйте позже';

  @override
  String get cat_vault => 'Сейф';

  @override
  String get cat_vault_desc => 'Безопасное хранение';

  @override
  String get cat_quick_categories => 'Категории';

  @override
  String get ui_nav => 'Локальный';

  @override
  String e25(Object e) {
    return 'Не удалось переименовать: $e';
  }

  @override
  String e26(Object e) {
    return 'Не удалось открыть: $e';
  }

  @override
  String get rename_failed => 'Не удалось переименовать';

  @override
  String get delete_failed => 'Не удалось удалить';

  @override
  String get reload_page => 'Перезагрузить';

  @override
  String get display_settings => 'Настройки отображения';

  @override
  String get empty_table => 'Пустая таблица';

  @override
  String get find_hint => 'Найти...';

  @override
  String get volume => 'Громкость';

  @override
  String get mute => 'Без звука';

  @override
  String get unmute => 'Включить звук';

  @override
  String get fullscreen => 'Полный экран';

  @override
  String get exit_fullscreen => 'Выйти из полноэкранного режима';

  @override
  String get pin_tab => 'Закрепить вкладку';

  @override
  String paste_here_count(Object count) {
    return 'Вставить сюда ($count)';
  }

  @override
  String items_copied_to_clipboard(Object count) {
    return '$count элементов скопировано в буфер обмена ✓';
  }

  @override
  String preview_image_failed(Object e) {
    return 'Не удалось просмотреть изображение: $e';
  }

  @override
  String get delete_items_failed => 'Не удалось удалить элементы';

  @override
  String get restricted_dir_unauthorized =>
      'Нет доступа к выбранным файлам в ограниченном каталоге. Подтвердите доступ к Android/data.';

  @override
  String get tar_zstd_size_warning =>
      'Форматы TAR.ZSTD и TAR.LZ4 очень требовательны к памяти и оптимизированы для файлов до 600 МБ. Для больших файлов используйте ZIP или TAR.';

  @override
  String get port_label => 'Порт';

  @override
  String get port_range_hint => 'Диапазон: 1024 - 65535';

  @override
  String get image_fallback_title => 'Изображение';

  @override
  String get video_fallback_title => 'Видео';

  @override
  String get external_subtitle_track => 'Внешние';

  @override
  String desktop_lyric_overlay_failed(Object e) {
    return 'Не удалось показать окно: $e';
  }

  @override
  String get install_status_installed => 'Установлено';

  @override
  String get install_status_not_installed => 'Не установлено';

  @override
  String get ui_backup_passphrase_title => 'Пароль резервной копии';

  @override
  String get ui_backup_passphrase_hint =>
      'Введите пароль для шифрования конфиденциальных данных в резервной копии (пароли удалённых подключений, хранилища и т.д.). Оставьте пустым, чтобы исключить их; после восстановления потребуется ручная настройка.';

  @override
  String get ui_backup_passphrase_optional_hint =>
      'Необязательно — оставьте пустым для копии без шифрования';

  @override
  String get ui_backup_encrypt_option =>
      'Шифровать эту копию (установить пароль, обязателен при восстановлении)';

  @override
  String get ui_backup_passphrase_empty =>
      'Пароль не может быть пустым. Введите пароль или отключите шифрование.';

  @override
  String get ui_restore_passphrase_title => 'Введите пароль резервной копии';

  @override
  String get ui_restore_passphrase_hint =>
      'Эта резервная копия содержит зашифрованные конфиденциальные данные. Введите пароль для их восстановления; при пропуске пароли придётся настроить вручную после восстановления.';

  @override
  String get ui_backup_passphrase_wrong => 'Неверный пароль, попробуйте снова';

  @override
  String get ui_restore_secrets_skipped =>
      'Конфиденциальные данные не восстановлены; пароли нужно настроить вручную';

  @override
  String get ui_restore_passphrase_required =>
      'Восстановление отменено: эта копия зашифрована и требует правильный пароль.';

  @override
  String get update_err_network =>
      'Не удаётся подключиться к серверу. Проверьте сеть и повторите попытку.';

  @override
  String get update_err_timeout =>
      'Время подключения истекло. Проверьте сеть или прокси и повторите попытку.';

  @override
  String get update_err_rate_limit =>
      'Достигнут лимит запросов GitHub. Повторите попытку позже.';

  @override
  String update_err_http(String code) {
    return 'Сервер вернул ошибку (HTTP $code)';
  }

  @override
  String get update_err_malformed =>
      'Неожиданный ответ сервера. Повторите попытку позже.';

  @override
  String get update_err_version_unknown =>
      'Не удаётся получить текущую версию. Перезапустите приложение и повторите попытку.';

  @override
  String update_remote_version(String version) {
    return 'Последняя: $version';
  }

  @override
  String update_checked_at(String time) {
    return 'Проверено в $time';
  }

  @override
  String get update_degraded_hint =>
      'Переключено на веб-проверку — загрузка в приложении недоступна';

  @override
  String get update_source_label => 'Источник обновлений';

  @override
  String get update_source_default => 'Официальный GitHub';

  @override
  String get update_source_custom => 'Свой источник';

  @override
  String get update_source_dialog_title => 'Свой источник обновлений';

  @override
  String get update_source_dialog_desc =>
      'Оставьте пустым, чтобы использовать официальный API GitHub. Можно указать зеркало или собственный эндпоинт, возвращающий JSON той же структуры; REPO в адресе означает путь репозитория.';

  @override
  String get update_source_hint => 'https://example.com/…/releases/latest';

  @override
  String get update_source_invalid =>
      'Неверный адрес — он должен начинаться с http:// или https://';

  @override
  String get ui_paste_and_clear => 'Вставить и очистить';

  @override
  String get ui_cut_paste_hint =>
      'Вырезание = перемещение; после вставки очищается';

  @override
  String get ui_search_in_settings => 'Поиск в настройках';

  @override
  String get ui_search_group_nav => 'Навигация';

  @override
  String get ui_home => 'Главная';

  @override
  String get ui_recycle_bin => 'Корзина';

  @override
  String get ui_dark_mode => 'Тёмный Режим';

  @override
  String get ui_personalize_settings => 'Настройки';

  @override
  String get ui_compress => 'Сжать';

  @override
  String get ui_copy => 'Копировать';

  @override
  String get ui_cut => 'Вырезать';

  @override
  String get ui_move => 'Move';

  @override
  String get ui_apply => 'Apply';

  @override
  String get ui_delete => 'Удалить';

  @override
  String get ui_select_all => 'Выделить все';

  @override
  String get ui_invert_selection => 'Инвертировать выбор';

  @override
  String get ui_cancel => 'Отмена';

  @override
  String get ui_confirm => 'Подтвердить';

  @override
  String get ui_move_here => 'Переместить Сюда';

  @override
  String get ui_properties => 'Свойства';

  @override
  String get ui_info => 'Информация';

  @override
  String get ui_open => 'Открыть';

  @override
  String get ui_close => 'Закрыть';

  @override
  String get ui_more => 'Ещё';

  @override
  String get ui_appearance_theme => 'Внешний Вид и Тема';

  @override
  String get ui_list_layout_style => 'Стиль Списка и Макета';

  @override
  String get ui_media_preferences => 'Параметры Медиа';

  @override
  String get ui_file_actions_viewers => 'Действия с Файлами и Просмотрщики';

  @override
  String get ui_no_settings_found => 'Настройки не найдены';

  @override
  String get ui_show_action_bar => 'Показать Панель Действий';

  @override
  String get ui_show_remote_cloud_badge =>
      'Показывать облачный значок для удалённых файлов';

  @override
  String get msg_remote_cloud_badge =>
      'Показывает облачный значок в левом верхнем углу удалённых файлов и папок для отличия от локальных';

  @override
  String get ui_use_24h_format => 'Использовать 24-Часовой Формат';

  @override
  String get ui_show_folder_contents_count => 'Показывать Содержимое Папок';

  @override
  String get ui_set_as_home => 'Установить как домашнюю';

  @override
  String get ui_show_folder_size => 'Показывать Размер Папки';

  @override
  String get ui_show_bottom_action_bar => 'Положение панели навигации';

  @override
  String get ui_hide_action_text => 'Скрыть Текстовые Метки Панели Действий';

  @override
  String get ui_show_media_previews => 'Локальные Медиа Миниатюры';

  @override
  String get ui_adaptive_multiline_names =>
      'Адаптивные Многострочные Имена Файлов';

  @override
  String get ui_hide_action_menu_buttons => 'Скрыть Кнопки Меню Действий';

  @override
  String get ui_show_action_menu_buttons => 'Показать Кнопки Меню Действий';

  @override
  String get ui_action_menu_subtitle =>
      'Выберите режим отображения кнопки трёх точек. При выключении кнопка не отображается рядом с файлами и папками.';

  @override
  String get ui_action_menu_mode_all => 'Показывать во всех режимах';

  @override
  String get ui_action_menu_mode_single => 'Только в однооконном режиме';

  @override
  String get ui_action_menu_mode_dual => 'Только в двухоконном режиме';

  @override
  String get ui_time_date_format => 'Отображение даты и времени';

  @override
  String get ui_select_time_date_format => 'Выбрать формат даты и времени';

  @override
  String get ui_date_format => 'Формат даты';

  @override
  String get ui_time_format => 'Формат времени';

  @override
  String get ui_date_fmt_dmy => 'День/Месяц/Год';

  @override
  String get ui_date_fmt_mdy => 'Месяц/День/Год';

  @override
  String get ui_date_fmt_ymd => 'Год/Месяц/День';

  @override
  String get ui_time_fmt_12h => '12 часов (AM/PM)';

  @override
  String get ui_time_fmt_24h => '24 часа';

  @override
  String get ui_select_action_menu_mode => 'Выбрать режим отображения';

  @override
  String get ui_enable_drag_drop => 'Включить Перетаскивание';

  @override
  String get ui_confirm_drag_drop => 'Подтверждать Перетаскивание';

  @override
  String get ui_enable_multi_tabs => 'Включить Несколько Вкладок';

  @override
  String get ui_multi_tab_scope_title => 'Область действия вкладок';

  @override
  String get ui_multi_tab_scope_single_only => 'Только в одном окне';

  @override
  String get ui_multi_tab_scope_split_only => 'Только в разделённом окне';

  @override
  String get ui_multi_tab_scope_all => 'Во всех окнах';

  @override
  String get ui_multi_tab_scope_split_only_desc =>
      'Включить несколько вкладок только в режиме двух окон';

  @override
  String get ui_multi_tab_scope_all_desc =>
      'Включить несколько вкладок в режимах одного и двух окон';

  @override
  String get ui_multi_tab_scope_subtitle =>
      'Выберите, где будут действовать несколько вкладок';

  @override
  String get ui_enable_split_screen => 'Включить Разделённый Экран';

  @override
  String get ui_password_auth => 'Парольная аутентификация';

  @override
  String get ui_ssh_key_auth => 'Аутентификация SSH-ключом';

  @override
  String get ui_private_key_file => 'Файл закрытого ключа';

  @override
  String get ui_passphrase => 'Парольная фраза';

  @override
  String get ui_optional => 'Необязательно';

  @override
  String get ui_ssh_key_password_hint =>
      'Требуется только если закрытый ключ защищён паролем';

  @override
  String get ui_single_window => 'Одиночное окно';

  @override
  String get ui_dual_window => 'Двойное окно';

  @override
  String get ui_swap_panes => 'Поменять окна местами';

  @override
  String get ui_filter_by_category => 'Фильтр по категории';

  @override
  String get ui_all_files => 'Все';

  @override
  String get ui_filter_others => 'Другое';

  @override
  String get ui_remember_filter => 'Запомнить фильтр';

  @override
  String get msg_remember_filter_desc =>
      'Действует только для текущего сеанса, если выключено';

  @override
  String get ui_app_icon => 'Значок Приложения';

  @override
  String get ui_emerald_green => 'Неоновый циан';

  @override
  String get ui_deep_red => 'Глубокий Красный';

  @override
  String get ui_square => 'Квадрат';

  @override
  String get ui_circle => 'Круг';

  @override
  String get ui_1_day_after => 'Через 1 день';

  @override
  String get ui_no_auto_clean => 'Без автоочистки';

  @override
  String get ui_daily => 'Ежедневно';

  @override
  String get ui_weekly => 'Еженедельно';

  @override
  String get ui_monthly => 'Ежемесячно';

  @override
  String ui_every_n_days(Object days) {
    return 'Каждые $days дней';
  }

  @override
  String ui_clear_cache_failed(Object e) {
    return 'Не удалось очистить кэш: $e';
  }

  @override
  String get ui_clear_remote_cache => 'Очистить Удалённый Кэш';

  @override
  String get ui_view_cache_dir => 'Просмотреть Каталог Кэша';

  @override
  String get ui_remote_media_thumbnail => 'Удалённые Медиа Миниатюры';

  @override
  String ui_auto_clean_remote_cache(Object label) {
    return 'Автоочистка кэша удалённого сервера периодически: $label';
  }

  @override
  String ui_custom_font_with_name(Object name) {
    return 'Пользовательский Шрифт ($name)';
  }

  @override
  String get ui_import_custom_font =>
      'Импортировать Пользовательский Шрифт (.ttf/.otf)';

  @override
  String ui_custom_font_applied(Object name) {
    return 'Пользовательский шрифт \"$name\" успешно применён!';
  }

  @override
  String get ui_invalid_file_type => 'Недопустимый Тип Файла';

  @override
  String get ui_language => 'Язык';

  @override
  String get ui_follow_system => 'Авто (следовать системе)';

  @override
  String get ui_follow_system_font => 'Использовать системный шрифт';

  @override
  String get ui_follow_system_font_desc =>
      'Использует шрифт, который сейчас отображает система, включая выбранный в настройках или теме системы.';

  @override
  String get ui_hide_nav_labels => 'Скрыть подписи навигации';

  @override
  String get ui_reset_default_viewers => 'Сбросить Просмотрщики по Умолчанию';

  @override
  String get ui_trailing_info_when_hidden =>
      'Конечная Информация При Скрытом Меню';

  @override
  String get ui_go_up => 'Вверх';

  @override
  String ui_cut_copy_items(String prefix, int count) {
    return '$prefix · $count элементов';
  }

  @override
  String get ui_clipboard => 'Буфер обмена';

  @override
  String get ui_clear => 'Очистить';

  @override
  String get ui_paste => 'Вставить';

  @override
  String get ui_file_name => 'Имя файла';

  @override
  String get ui_create => 'Создать';

  @override
  String get ui_create_new_directory => 'Создать новый каталог';

  @override
  String get ui_layout_mode => 'Режим Макета';

  @override
  String get ui_grid_view => 'Сетка';

  @override
  String get ui_name_asc => 'Имя (А-Я)';

  @override
  String get ui_newest => 'Новейшие';

  @override
  String get ui_oldest => 'Старейшие';

  @override
  String get ui_size_small => 'Размер (Маленький)';

  @override
  String get ui_type => 'Тип';

  @override
  String get ui_storage_volume => 'Том Хранилища';

  @override
  String get ui_browse => 'Обзор';

  @override
  String get ui_new => 'Новый';

  @override
  String ui_folders_count(int count) {
    return 'Папки: $count';
  }

  @override
  String ui_files_count(int count) {
    return 'Файлы: $count';
  }

  @override
  String get ui_selection_mode => 'Режим Выделения';

  @override
  String get ui_storage_and_sd => 'Хранилище и SD Карта';

  @override
  String get ui_images_only => 'Только Изображения';

  @override
  String get ui_videos_only => 'Только Видео';

  @override
  String get ui_show_folders => 'Показать Папки';

  @override
  String get ui_files => 'Файлы';

  @override
  String get ui_delete_file_confirm =>
      'Вы уверены, что хотите удалить этот файл? Это действие нельзя отменить.';

  @override
  String get ui_done => 'Готово';

  @override
  String get ui_name => 'Имя';

  @override
  String get ui_path => 'Путь';

  @override
  String get ui_size => 'Размер';

  @override
  String get ui_permissions => 'Разрешения';

  @override
  String get ui_contains => 'Содержит';

  @override
  String get ui_extract => 'Извлечь';

  @override
  String get ui_pin_to_top => 'Закрепить Наверху';

  @override
  String get msg_select_all => 'Выделить все';

  @override
  String get ui_pinned_selected => 'Выбранные элементы закреплены';

  @override
  String get ui_filter_by_type => 'Фильтровать Файлы по Типу';

  @override
  String get ui_default_scan_locations =>
      'Расположения сканирования по умолчанию:';

  @override
  String get ui_exclude_location => 'Исключить Расположение';

  @override
  String get ui_add_custom_path => 'Добавить Пользовательский Путь';

  @override
  String ui_added_custom_paths(int count) {
    return 'Добавлено $count пользовательских путей';
  }

  @override
  String get ui_close_tab => 'Закрыть Вкладку';

  @override
  String get ui_close_tab_hint => 'Двойной тап закрывает эту вкладку';

  @override
  String get ui_close_all_tabs => 'Закрыть все вкладки';

  @override
  String get ui_close_current_tab => 'Закрыть текущую вкладку';

  @override
  String get ui_close_all_tabs_message =>
      'Закрыть все открытые вкладки? Это действие необратимо.';

  @override
  String ui_not_found_title(String title) {
    return '$title не найдено';
  }

  @override
  String get ui_oldest_first => 'Сначала Старые';

  @override
  String get ui_sort_options => 'Параметры Сортировки';

  @override
  String get ui_show_player_controller => 'Показать панель управления плеером';

  @override
  String get ui_hide_player_controller => 'Скрыть панель управления плеером';

  @override
  String get ui_scanning_category =>
      'Сканирование стандартных папок… Загруженные элементы остаются доступными';

  @override
  String get ui_refresh => 'Обновить';

  @override
  String get ui_refresh_done => 'Обновление завершено';

  @override
  String ui_selected_count(int count) {
    return '$count Выбрано';
  }

  @override
  String ui_permanently_delete_name(String name) {
    return 'Окончательно удалить \"$name\"?';
  }

  @override
  String ui_copied_count(int count) {
    return '$count элементов скопировано в буфер обмена';
  }

  @override
  String ui_cut_count(int count) {
    return '$count элементов вырезано в буфер обмена';
  }

  @override
  String get ui_read => 'Чтение';

  @override
  String get ui_write => 'Запись';

  @override
  String get ui_file => 'Файл';

  @override
  String get ui_backup_settings => 'Начать резервное копирование';

  @override
  String get ui_restore_settings => 'Начать восстановление';

  @override
  String get ui_backup_info => 'Информация о Резервной Копии';

  @override
  String get ui_backup_file => 'Файл Резервной Копии';

  @override
  String get ui_no_backup_file => 'Нет файла резервной копии';

  @override
  String get ui_remote_connection => 'Удалённое Подключение';

  @override
  String ui_step_n_of_3(Object step) {
    return 'Шаг $step / 3';
  }

  @override
  String get ui_choose_network_service => 'Выберите Сетевую Службу';

  @override
  String get ui_connection_name => 'Имя Подключения';

  @override
  String get ui_protocol => 'Протокол';

  @override
  String get ui_port => 'Порт';

  @override
  String get ui_path_label => 'Путь';

  @override
  String get ui_username_optional => 'Имя Пользователя (Необязательно)';

  @override
  String get ui_share_name_optional => 'Имя общей папки (необязательно)';

  @override
  String get ui_share_name_hint =>
      'напр. /Public или пусто для автоопределения';

  @override
  String get ui_smb_desc => 'Локальная сеть и общий ресурс NAS SMB';

  @override
  String get ui_connection_suffix => 'Подключение';

  @override
  String get ui_back => 'Назад';

  @override
  String get ui_connect => 'Подключить';

  @override
  String get ui_web_share => 'Веб Доступ';

  @override
  String get ui_network => 'Удалённое';

  @override
  String get log_i18n_full =>
      'Полная интернационализация для китайского/английского интерфейса';

  @override
  String get log_fix_selection_count =>
      'Исправлено: количество выбранных файлов не отображается';

  @override
  String get log_fix_remote_title =>
      'Исправлено: проблема отображения заголовка страницы удалённого подключения';

  @override
  String get log_svg_thumbnail_category =>
      'Миниатюры SVG теперь отображаются на страницах категорий';

  @override
  String get log_language_btn_top =>
      'Кнопка переключения языка перемещена наверх настроек';

  @override
  String get log_fix_category_missing =>
      'Исправлено: некоторые категории не отображаются в английском режиме';

  @override
  String get log_text_editor =>
      'Новые функции текстового редактора: создать файл, сохранить как, отменить/повторить';

  @override
  String get log_text_editor_settings =>
      'Сохранение настроек текстового редактора (перенос слов, номера строк, режим чтения)';

  @override
  String get log_10_languages =>
      'Поддержка 10 языков (китайский, английский, японский, корейский, немецкий, французский, испанский, русский, арабский)';

  @override
  String get log_fix_l10n_hardcode =>
      'Исправлены множественные проблемы с жестко заданным текстом l10n';

  @override
  String get log_language_scroll =>
      'Оптимизирован диалог выбора языка с поддержкой прокрутки';

  @override
  String get log_remote_media_cache =>
      'Удаленные медиафайлы теперь открываются в плеере с фоновым кэшированием';

  @override
  String get log_remote_to_remote =>
      'Добавлена функция копирования/вырезания между удалёнными серверами';

  @override
  String get log_remote_cut_progress =>
      'Исправлено отображение прогресса при вырезании на удалённом сервере';

  @override
  String get log_audio_scan_stable =>
      'Улучшена стабильность сканирования аудиокатегории';

  @override
  String get log_extract_dialog_redesign =>
      'Диалог распаковки переработан с выбором текущего/пользовательского каталога';

  @override
  String get log_vault_quick_category =>
      'Ярлык хранилища добавлен в быстрые категории (по умолчанию выключен)';

  @override
  String get log_vault_l10n_fix =>
      'Исправлены захардкоженные английские тексты и зависание при добавлении нескольких файлов в хранилище';

  @override
  String get log_compression_path_fix =>
      'Унифицированы пути сжатия для кнопки с тремя точками и меню долгого нажатия';

  @override
  String get log_compression_progress =>
      'Улучшен диалог прогресса сжатия с многоэтапным отображением и надёжным автозакрытием';

  @override
  String get log_web_share_category =>
      'Веб-портал общего доступа теперь отображает файлы по категориям (папки, видео, аудио, изображения, документы, прочее)';

  @override
  String get log_web_share_l10n =>
      'Веб-портал общего доступа теперь поддерживает многоязычный интерфейс на основе языка приложения';

  @override
  String get log_music_lyrics_fullscreen_removed =>
      'Удалена полноэкранная панель текста песен из меню музыкального плеера';

  @override
  String get log_music_lyrics_centered =>
      'Текущий текст песни в музыкальном плеере теперь по центру';

  @override
  String get log_music_player_button =>
      'Добавлена кнопка музыкального плеера вверху категории музыки';

  @override
  String get log_music_remember_progress =>
      'Музыкальный плеер запоминает позицию воспроизведения';

  @override
  String get log_image_icon_redesign =>
      'Переработаны иконки изображений с меткой формата (jpg, png и т.д.)';

  @override
  String get log_doc_icon_redesign =>
      'Переработаны иконки документов с меткой формата';

  @override
  String get log_archive_icon_redesign =>
      'Переработаны иконки архивов с меткой формата (zip, 7z, rar и т.д.)';

  @override
  String get log_music_lrc_lyrics =>
      'Добавлена автозагрузка текстов LRC и ручной выбор файлов текстов';

  @override
  String get log_remote_copy_paste_fix =>
      'Исправлена проблема с копированием с удалённого сервера: прогресс 0% и файлы не появляются';

  @override
  String get log_navbar_position_setting =>
      'Added navigation bar position setting, support top or bottom display';

  @override
  String get log_browse_top_area_optimize =>
      'Optimized browse page top area layout when bottom navigation bar is enabled, increasing file list display space';

  @override
  String get log_thanks_feedback =>
      'Благодарим следующих пользователей за отзывы и предложения: 越界, 猕猴桃, Sir Jagadeesh Chandra Bose, Silence';

  @override
  String get log_smb_native_rewrite =>
      'Полностью переписан SMB-клиент с использованием нативной библиотеки Android smbj для реального протокола SMB, с автоматическим определением имени общего ресурса';

  @override
  String get log_ftp_sftp_streaming =>
      'Исправлена потоковая передача FTP/SFTP с использованием сырого Socket с независимым подключением данных, поддерживает прогрессивное кэширование';

  @override
  String get log_remote_l10n_fix =>
      'Исправлены жёстко закодированные строки на странице удалённого подключения, добавлены l10n-ключи для описания протокола SMB и суффикса имени подключения';

  @override
  String get log_image_viewer_menu =>
      'Меню в правом верхнем углу просмотрщика изображений изменено на нижний лист, 9 элементов действий, чёрный полупрозрачный фон для видимости';

  @override
  String get log_breadcrumb_border =>
      'Добавлена V-образная полная граница к кнопкам навигации с использованием CustomPaint, обеспечивая бесшовное соединение и чёткие границы';

  @override
  String get log_three_dot_button_position =>
      'Кнопки действия с тремя точками файлов/папок перемещены в правый верхний угол карточек для предотвращения случайных нажатий при перетаскивании';

  @override
  String get log_three_dot_button_setting =>
      'Настройка кнопки с тремя точками переименована в \'Показывать кнопки с тремя точками\' с тремя режимами: все/только одно окно/только двойное окно';

  @override
  String get log_category_back_select =>
      'В режиме множественного выбора категории кнопка «Назад» теперь отменяет выбор вместо выхода из категории';

  @override
  String get log_desktop_lyric =>
      'Добавлено плавающее окно текстов песен на рабочем столе с проверкой разрешений, перетаскиваемой позицией и нажатием для переключения воспроизведения/паузы';

  @override
  String get log_notification_panel =>
      'Исправлена панель уведомлений, не отображающая элементы управления воспроизведением, уведомление сохраняется при паузе, с подсказками при отказе в разрешении';

  @override
  String get log_lyric_word_highlight =>
      'Плавающий текст песни поддерживает пословное выделение с использованием SpannableStringBuilder для эффекта караоке';

  @override
  String get log_floating_window_resize =>
      'Плавающее окно текстов песен поддерживает долгое нажатие для отображения маркера изменения размера, перетаскивание для настройки размера окна и текста';

  @override
  String get log_background_play_fix =>
      'Исправлена пауза музыки при включении фоновой воспроизведения, attach повторно использует экземпляр плеера без прерывания';

  @override
  String get log_category_button_sync =>
      'Исправлено отображение устаревшей аудиоинформации на кнопке воспроизведения на странице категории при выключенной фоновой воспроизведении, обновляется при возврате';

  @override
  String get log_build_stability =>
      'Исправлены OOM компиляции R8, белый экран при запуске x86_64/armv7, настроена память JVM Gradle и загрузки ABI';

  @override
  String get log_lyric_scale_animation =>
      'Добавлен эффект масштабирования к анимации перехода текстов песен по словам, исправлены проблемы синхронизации, зафиксирована длительность перехода 300мс';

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
  String get msg_remember_choice => 'Запомнить этот выбор для будущих операций';

  @override
  String get ui_caching => 'Кэширование, пожалуйста, подождите...';

  @override
  String get ui_username => 'Имя Пользователя';

  @override
  String get ui_anonymous => 'Анонимный';

  @override
  String get ui_start => 'Запустить';

  @override
  String get ui_stop => 'Остановить';

  @override
  String get ui_connected => 'Подключено';

  @override
  String get ui_activated => 'Активировано';

  @override
  String get ui_web_sharing_center => 'Центр Веб Доступа';

  @override
  String get ui_local_web_share => 'Локальный Веб Доступ';

  @override
  String get ui_http_local_share_server => 'Локальный Сервер HTTP Доступа';

  @override
  String get ui_server_idle => 'Сервер Неактивен';

  @override
  String get ui_pick_files_folders => 'Выбрать Файлы и Папки';

  @override
  String get ui_secure_storage => 'Безопасное Хранилище';

  @override
  String get ui_protected_total_space => 'Защищённое Общее Пространство';

  @override
  String get ui_hidden_files_count => 'Скрытые Файлы';

  @override
  String get ui_search_obfuscated => 'Поиск обфусцированных файлов...';

  @override
  String get ui_vault_empty => 'Ваше безопасное хранилище пусто';

  @override
  String get ui_hide_files => 'Скрыть Файлы';

  @override
  String get ui_global_search => 'Глобальный Поиск';

  @override
  String get ui_all => 'Все';

  @override
  String get ui_folders => 'Папки';

  @override
  String get ui_images => 'Изображения';

  @override
  String get ui_videos => 'Видео';

  @override
  String get ui_audio => 'Аудио';

  @override
  String get ui_documents => 'Документы';

  @override
  String get ui_no_matching_files => 'Соответствующие файлы не найдены';

  @override
  String get ui_try_modify_search =>
      'Попробуйте изменить текст поиска для поиска скрытых элементов.';

  @override
  String get ui_vault_empty_desc =>
      'Шифрование AES-256-GCM делает файлы полностью недоступными для системы и других приложений и скрывает их от медиа-сканера. Нажмите кнопку ниже, чтобы защитить их.';

  @override
  String ui_copied_n_items(Object count) {
    return '$count элемент(ов) скопировано в буфер обмена';
  }

  @override
  String ui_cut_n_items(Object count) {
    return '$count элемент(ов) вырезано в буфер обмена';
  }

  @override
  String get ui_copy_tooltip => 'Копировать';

  @override
  String get ui_cut_tooltip => 'Вырезать';

  @override
  String get ui_delete_tooltip => 'Удалить';

  @override
  String get ui_search_this_folder => 'Поиск в этой папке';

  @override
  String ui_search_files_subfolders_in(Object path) {
    return 'Поиск файлов и подпапок в: $path';
  }

  @override
  String get ui_no_results => 'Результаты не найдены';

  @override
  String ui_no_match_for(Object query) {
    return 'Не найдено результатов для \"$query\"';
  }

  @override
  String ui_n_selected(Object count, Object size) {
    return '$count выбрано ($size)';
  }

  @override
  String get ui_select_language_title => 'Выберите Язык';

  @override
  String get ui_select_language_desc =>
      'Пожалуйста, выберите предпочитаемый язык';

  @override
  String get ui_language_chinese => '中文';

  @override
  String get ui_language_english => 'Английский';

  @override
  String msgDefaultZoom(Object fontSize) {
    return 'Масштаб по Умолчанию (${fontSize}pt)';
  }

  @override
  String get msgLockZoom => 'Заблокировать Масштаб';

  @override
  String get ui_background => 'Фон';

  @override
  String get ui_overall_progress => 'Общий Прогресс';

  @override
  String get ui_archive_name => 'Имя Архива';

  @override
  String get ui_compression_level => 'Уровень Сжатия';

  @override
  String get ui_delete_source_after =>
      'Удалить исходные файлы после завершения';

  @override
  String get ui_no_compression => 'Нет (Только хранение)';

  @override
  String get ui_fast => 'Быстрый';

  @override
  String get ui_standard => 'Стандартный';

  @override
  String get ui_maximum => 'Максимальный';

  @override
  String get ui_new_txt => 'Новый Текстовый Файл';

  @override
  String get ui_save_as => 'Сохранить Как';

  @override
  String get ui_undo => 'Отменить';

  @override
  String get ui_redo => 'Повторить';

  @override
  String ui_add_selected(Object count) {
    return 'Добавить Выбранные ($count)';
  }

  @override
  String ui_pin_selected(Object count) {
    return 'Использовать выбранное ($count)';
  }

  @override
  String get msg_file_exists => 'Файл уже существует';

  @override
  String msg_file_exists_desc(String fileName) {
    return 'В целевой папке уже существует файл с именем \"$fileName\". Как вы хотите поступить?';
  }

  @override
  String get msg_existing_file => 'Существующий файл';

  @override
  String get msg_cancel_paste => 'Отменить вставку';

  @override
  String get msg_skip_file => 'Пропустить';

  @override
  String get msg_overwrite_file => 'Заменить';

  @override
  String get msg_newer => 'Новее';

  @override
  String get msg_new_file_name => 'Новое имя файла';

  @override
  String get msg_vault_choose_mode => 'Выбрать режим защиты';

  @override
  String get msg_vault_mode_desc =>
      'Выберите, как защитить выбранные файлы. Защищённые файлы шифруются с помощью AES-256-GCM.';

  @override
  String get ui_secure_import => 'Безопасный импорт (Песочница)';

  @override
  String get ui_in_place_scramble => 'Перемешивание на месте (Быстро)';

  @override
  String get msg_scrambling => 'Перемешивание и защита...';

  @override
  String msg_protected_count(Object successCount) {
    return 'Успешно защищено $successCount элементов.';
  }

  @override
  String msg_protect_failed_count(Object failCount) {
    return 'Не удалось заблокировать $failCount элементов.';
  }

  @override
  String msg_restored(Object name) {
    return '「$name」восстановлен в исходное местоположение.';
  }

  @override
  String msg_restore_failed(Object error) {
    return 'Ошибка восстановления файла: $error';
  }

  @override
  String get msg_decrypting => 'Безопасное расшифрование...';

  @override
  String get msg_security_details => 'Сведения о безопасности';

  @override
  String get ui_restore_unhide => 'Восстановить (Показать)';

  @override
  String get msg_permanent_delete => 'Удалить навсегда?';

  @override
  String msg_permanent_delete_content(Object name) {
    return 'Вы уверены, что хотите навсегда удалить 「$name」? Это действие нельзя отменить.';
  }

  @override
  String get msg_file_deleted => 'Файл удален навсегда.';

  @override
  String msg_delete_failed(Object error) {
    return 'Ошибка удаления файла: $error';
  }

  @override
  String get msg_original_name => 'Исходное имя';

  @override
  String get msg_original_path => 'Исходный путь';

  @override
  String get msg_scrambled_path => 'Зашифрованный путь';

  @override
  String get msg_size_label => 'Размер';

  @override
  String get msg_locked_at => 'Заблокировано';

  @override
  String get msg_protection_mode => 'Режим защиты';

  @override
  String get msg_in_place_scrambling => 'Перемешивание на месте';

  @override
  String get msg_isolated_move => 'Изолированное перемещение (Песочница)';

  @override
  String get web_share_search => 'Поиск файлов и папок...';

  @override
  String get web_share_upload => 'Загрузить';

  @override
  String get web_share_drop_title => 'Перетащите файлы сюда для загрузки';

  @override
  String get web_share_drop_desc =>
      'Ваши файлы будут мгновенно загружены в эту общую папку';

  @override
  String get web_share_empty_search =>
      'Нет элементов, соответствующих вашему запросу';

  @override
  String get web_share_empty_desc =>
      'Проверьте правописание или попробуйте другой поисковый запрос';

  @override
  String get web_share_copy_link => 'Копировать ссылку';

  @override
  String get web_share_download => 'Скачать';

  @override
  String web_share_uploading(String name) {
    return 'Загрузка $name...';
  }

  @override
  String get web_share_upload_success => 'Загрузка успешно завершена';

  @override
  String web_share_upload_failed(String name) {
    return 'Ошибка загрузки $name';
  }

  @override
  String get web_share_preview_unsupported =>
      'Предпросмотр не поддерживается для этого типа файла';

  @override
  String get web_share_preview_download =>
      'Нажмите Скачать ниже, чтобы сохранить на вашем устройстве';

  @override
  String get web_share_footer =>
      'Безопасный обмен файлами и потоковая передача через ZenFile';

  @override
  String get web_share_parent_dir => 'Родительский каталог';

  @override
  String get web_share_go_up => 'Перейти на уровень вверх';

  @override
  String web_share_items_count(int count) {
    return '$count элементов';
  }

  @override
  String get web_share_link_copied => 'Ссылка скопирована в буфер обмена';

  @override
  String get web_share_copy_failed => 'Не удалось скопировать ссылку';

  @override
  String get web_share_local => 'Локальный Wi-Fi обмен';

  @override
  String get web_share_internet => 'Интернет-обмен';

  @override
  String get web_share_category_folders => 'Папки';

  @override
  String get web_share_category_videos => 'Видео';

  @override
  String get web_share_category_audio => 'Аудио';

  @override
  String get web_share_category_images => 'Изображения';

  @override
  String get web_share_category_documents => 'Документы';

  @override
  String get web_share_category_others => 'Другое';

  @override
  String get web_share_loading_preview => 'Загрузка предпросмотра...';

  @override
  String get web_share_preview_error =>
      'Не удалось транслировать документ. Вы можете скачать его напрямую.';

  @override
  String get msg_custom_shortcut => 'Пользовательская иконка';

  @override
  String get msg_add_custom_shortcut => 'Добавить на главный экран';

  @override
  String get msg_shortcut_added => 'Добавлено на главный экран';

  @override
  String get msg_shortcut_failed => 'Ошибка добавления';

  @override
  String get ui_lyrics_loaded => 'Текст песни загружен';

  @override
  String get ui_lyrics_load_failed => 'Не удалось разобрать файл текста';

  @override
  String get ui_select_lyrics_file => 'Импорт локального текста';

  @override
  String get ui_lyrics_menu => 'Меню текста';

  @override
  String get lyric_animation_style => 'Стиль анимации текста';

  @override
  String get lyric_style_classic => 'Классическое заполнение';

  @override
  String get lyric_style_classic_desc =>
      'Покадровое заполнение, соседние строки гаснут по расстоянию';

  @override
  String get lyric_style_typewriter => 'Печатная машинка';

  @override
  String get lyric_style_typewriter_desc =>
      'Буквы печатаются по одной с мигающим курсором, без свечения и увеличения';

  @override
  String get lyric_style_meteor => 'Метеоритный дождь';

  @override
  String get lyric_style_meteor_desc =>
      'Сначала вспыхивает вся строка, затем пропетые слова, медленно вращаясь, опускаются вниз и складываются у нижнего края';

  @override
  String get ui_no_lyrics_found => 'Текст песни не найден';

  @override
  String get ui_lyrics_auto_load_hint =>
      'Поместите файл .lrc в ту же папку, что и аудио\n(с тем же именем файла), чтобы автоматически загрузить';

  @override
  String get ui_lyrics_panel => 'Панель текста';

  @override
  String get ui_show_lyrics => 'Показать текст';

  @override
  String get ui_hide_lyrics => 'Скрыть текст';

  @override
  String get ui_sound_effects_speed => 'Звуковые эффекты и скорость';

  @override
  String get ui_pitch_adjustment => 'Регулировка тона';

  @override
  String get ui_restore_default => 'Восстановить по умолчанию';

  @override
  String get ui_sound_effects => 'Звуковые эффекты';

  @override
  String get eq_presets => 'Пресеты эквалайзера';

  @override
  String get eq_custom => 'Пользовательский';

  @override
  String get eq_system => 'Системный эквалайзер';

  @override
  String get eq_unavailable => 'Эквалайзер недоступен на этом устройстве';

  @override
  String get eq_open_system => 'Открыть системный EQ';

  @override
  String get eq_system_hint =>
      'Встроенный плеер использует libmpv для вывода звука. Чтобы применить эффекты EQ, используйте системный эквалайзер.';

  @override
  String get eq_apply_hint =>
      'Выберите пресет ниже, затем нажмите \"Открыть системный EQ\" для применения.';

  @override
  String get eq_preset_flat => 'Плоский';

  @override
  String get eq_preset_vocal => 'HD вокал';

  @override
  String get eq_preset_bass => 'Бас';

  @override
  String get eq_preset_live => 'Живой';

  @override
  String get eq_preset_jazz => 'Джаз';

  @override
  String get ui_playback_queue => 'Очередь воспроизведения';

  @override
  String get ui_repeat_off => 'Повтор: Выкл';

  @override
  String get ui_repeat_one => 'Повтор: Один трек';

  @override
  String get ui_repeat_all => 'Повтор: Все';

  @override
  String get ui_shuffle_on => 'Случайный порядок: Вкл';

  @override
  String get ui_play_mode_sequential => 'Последовательно';

  @override
  String get ui_play_mode_list_loop => 'Повтор списка';

  @override
  String get ui_play_mode_single_loop => 'Повтор трека';

  @override
  String get ui_play_mode_shuffle => 'Случайный порядок';

  @override
  String get ui_lyrics_mode_off => 'Текст выключен';

  @override
  String get ui_lyrics_mode_single_line => 'Однострочный текст';

  @override
  String get ui_lyrics_mode_multi_line => 'Многострочный текст';

  @override
  String get ui_lyrics_mode_full_panel => 'Полная панель текста';

  @override
  String ui_minutes_format(int minutes) {
    return '$minutes минут';
  }

  @override
  String ui_sleep_timer_set(int minutes) {
    return 'Таймер сна установлен на $minutes минут.';
  }

  @override
  String get ui_enter_minutes => 'Введите минуты';

  @override
  String get ui_sleep_timer_end =>
      'Таймер сработал, воспроизведение приостановлено';

  @override
  String get ui_close_player => 'Закрыть плеер';

  @override
  String get ui_open_player => 'Открыть плеер';

  @override
  String get ui_now_playing => 'Сейчас играет';

  @override
  String get ui_resume_playback => 'Возобновить';

  @override
  String get ui_single => 'Сингл';

  @override
  String get ui_add_remote_path => 'Добавить удалённый путь';

  @override
  String get ui_select_remote_server => 'Выбрать удалённый сервер';

  @override
  String get ui_no_remote_connections =>
      'Нет сохраненных удаленных подключений';

  @override
  String get ui_retry => 'Повторить';

  @override
  String get ui_media_load_failed =>
      'Не удалось загрузить медиафайлы. Проверьте разрешение на доступ к хранилищу и повторите';

  @override
  String get ui_no_subfolders => 'Нет подпапок';

  @override
  String get ui_select_this_folder => 'Выбрать эту папку';

  @override
  String ui_downloading_file(String file) {
    return 'Загрузка: $file';
  }

  @override
  String ui_sent(String amount) {
    return 'Отправлено: $amount';
  }

  @override
  String ui_recycle_restore_success(int count) {
    return 'Успешно восстановлено $count элемент(ов)';
  }

  @override
  String ui_recycle_restore_failed(String error) {
    return 'Ошибка восстановления элементов: $error';
  }

  @override
  String get ui_recycle_perm_delete_title => 'Удалить навсегда?';

  @override
  String ui_recycle_perm_delete_message(int count) {
    return 'Вы уверены, что хотите навсегда удалить эти $count элемент(ов)? Это действие нельзя отменить.';
  }

  @override
  String ui_recycle_perm_delete_success(int count) {
    return 'Навсегда удалено $count элемент(ов)';
  }

  @override
  String ui_recycle_perm_delete_failed(String error) {
    return 'Ошибка удаления элементов: $error';
  }

  @override
  String get ui_recycle_empty_title => 'Очистить Корзину?';

  @override
  String ui_recycle_empty_failed(String error) {
    return 'Ошибка очистки корзины: $error';
  }

  @override
  String ui_recycle_selected_count(int count) {
    return 'Выбрано: $count';
  }

  @override
  String ui_recycle_deleted_at(String date, String size) {
    return 'Удалено: $date • $size';
  }

  @override
  String get ui_recycle_restore => 'Восстановить';

  @override
  String get ui_recycle_empty_hint =>
      'Элементы, которые вы удаляете при включенной корзине, будут отображаться здесь. Вы можете восстановить их или удалить навсегда.';

  @override
  String get ui_recycle_disabled_hint =>
      '回收站已关闭。开启后，删除的文件和文件夹将暂存到这里，可随时恢复或永久删除。';

  @override
  String get ui_recycle_deleted_date => 'Дата удаления';

  @override
  String get ui_recycle_type => 'Тип';

  @override
  String get ui_recycle_file => 'Файл';

  @override
  String get ui_db_browse_data => 'Просмотр данных';

  @override
  String get ui_db_table_schema => 'Структура таблицы';

  @override
  String get ui_db_sql_console => 'SQL-консоль';

  @override
  String ui_db_export_success(String fileName) {
    return 'Успешно экспортировано в $fileName';
  }

  @override
  String ui_db_export_failed(String error) {
    return 'Ошибка экспорта: $error';
  }

  @override
  String get ui_db_export_csv => 'Экспорт таблицы в CSV';

  @override
  String get ui_db_primary_key => 'PK';

  @override
  String get ui_db_not_null => 'NOT NULL';

  @override
  String ui_db_type(String type) {
    return 'Тип: $type';
  }

  @override
  String ui_db_default(String value) {
    return 'По умолчанию: $value';
  }

  @override
  String get ui_db_execute_query => 'Выполнить запрос';

  @override
  String get ui_db_enter_query => 'Введите SELECT-запрос здесь...';

  @override
  String ui_db_showing_range(int start, int end) {
    return 'Показано $start - $end';
  }

  @override
  String ui_db_query_returned(int count) {
    return 'Запрос вернул $count строк';
  }

  @override
  String get ui_app_installed_user_apps => 'Установленные приложения';

  @override
  String get ui_app_system_packages => 'Системные пакеты';

  @override
  String get ui_app_backup_apk => 'Резервные APK';

  @override
  String get ui_app_precise_storage => 'Точное вычисление хранилища';

  @override
  String get ui_app_grant_usage_access => 'Предоставить доступ к использованию';

  @override
  String get ui_app_usage_access_description =>
      'Чтобы видеть точный размер хранилища приложений (APK + данные + кэш) вместо только размера установщика, включите разрешение на доступ к использованию для ZenFile в системных настройках.';

  @override
  String get ui_backup_apk_open_folder => 'Открыть папку резервных копий';

  @override
  String ui_backup_apk_success_with_path(String path) {
    return 'Успешно сохранено в $path. Открыть папку?';
  }

  @override
  String get ui_backup_apk_open => 'Открыть';

  @override
  String get ui_clear_remote_cache_success => 'Удаленный кэш очищен.';

  @override
  String get ui_clear_remote_cache_failed =>
      'Не удалось очистить удаленный кэш.';

  @override
  String get ui_app_system_settings => 'Системные настройки / Подробности';

  @override
  String get ui_app_restore_install => 'Восстановить / Установить приложение';

  @override
  String get ui_app_size_label => 'Размер:';

  @override
  String get ui_app_installed_label => 'Установлено:';

  @override
  String get ui_app_backup_date_label => 'Резерв. копия:';

  @override
  String get ui_batch_backup_progress =>
      'Резервное копирование выбранных приложений...';

  @override
  String ui_batch_backup_success(int count) {
    return 'Резервные копии $count приложений сохранены в ZenFile/Backups/Apps/';
  }

  @override
  String ui_batch_backup_failed(String error) {
    return 'Не удалось создать резервные копии некоторых приложений: $error';
  }

  @override
  String get ui_app_search_backup => 'Поиск резервных копий...';

  @override
  String get ui_app_sort_by_install_date => 'Сортировать по дате установки';

  @override
  String get ui_app_no_backup_found => 'Резервные копии не найдены';

  @override
  String get ui_app_backup_empty_subtitle =>
      'Здесь будет отображаться список ваших резервных копий файлов APK и APKS.';

  @override
  String ui_app_backup_search_not_found(String query) {
    return 'Мы не нашли резервных копий, соответствующих запросу «$query»';
  }

  @override
  String ui_app_backup_size_date(String size, String date) {
    return 'Размер: $size • Дата резервной копии: $date';
  }

  @override
  String get ui_app_split_apk => 'Разделенный APK (APKS)';

  @override
  String get ui_app_single_apk => 'Одиночный APK';

  @override
  String get ui_desktop_lyric => 'Текст на рабочем столе';

  @override
  String get ui_auto_download_lyrics => 'Автоматически загружать текст';

  @override
  String get ui_auto_download_lyrics_desc =>
      'Если локального текста нет — автоматический онлайн-поиск, приоритет у текста с отображением по словам';

  @override
  String get ui_lyric_priority => 'Приоритет отображения текста';

  @override
  String get ui_lyric_priority_desc =>
      'Порядок чтения при наличии встроенного текста и локального файла .lrc';

  @override
  String get ui_lyric_priority_embedded => 'Сначала встроенный текст';

  @override
  String get ui_lyric_priority_local => 'Сначала локальный файл .lrc';

  @override
  String get ui_search_history => 'История поиска';

  @override
  String get ui_clear_search_history => 'Очистить';

  @override
  String get ui_lyrics_auto_downloaded => 'Текст песни загружен автоматически';

  @override
  String get msg_overlay_permission_required =>
      'Для отображения текста на рабочем столе требуется разрешение на плавающее окно. Предоставьте его в Настройках и повторите попытку.';

  @override
  String get msg_notification_permission_denied =>
      'Для отображения панели управления воспроизведением требуется разрешение на уведомления. Открыть Настройки, чтобы предоставить его?';

  @override
  String get msg_open_settings => 'В настройки';

  @override
  String get msg_notification_not_granted =>
      'Разрешение на уведомления не предоставлено, поэтому уведомление об управлении воспроизведением не может быть показано. Включите разрешение на уведомления в настройках.';

  @override
  String get msg_notification_blocked_hint =>
      'Уведомление не отображается. Возможно, канал уведомлений отключён или оптимизация батареи ограничивает фоновую работу. Проверьте разрешение на уведомления и настройки оптимизации батареи.';

  @override
  String get msg_audio_service_init_failed =>
      'Служба фонового воспроизведения не смогла инициализироваться, поэтому кнопки управления уведомлениями не могут быть показаны. Перезапустите приложение; если проблема не уйдёт, очистите данные приложения в настройках системы и откройте снова.';

  @override
  String get msg_notification_channel_disabled =>
      'Канал уведомлений отключён. Перейдите в Настройки → Управление приложениями → ZenFile → Уведомления, найдите канал «ZenFile Audio Player» и включите его.';

  @override
  String get ui_search_lyrics_online => 'Искать текст онлайн';

  @override
  String get ui_lyrics_searching => '正在搜索歌词...';

  @override
  String get ui_lyrics_download_success_enhanced => '增强歌词下载成功！逐字显示已就绪';

  @override
  String get ui_lyrics_download_success => '歌词下载成功';

  @override
  String get ui_lyrics_not_found_online => '未找到匹配的歌词，试试调整歌曲信息后重试';

  @override
  String get ui_lyric_search_source => 'Источник текстов';

  @override
  String get ui_lyric_source_auto => 'Авто';

  @override
  String get ui_lyric_source_qq => 'QQ Music';

  @override
  String get ui_lyric_source_kugou => 'Kugou';

  @override
  String get ui_lyric_source_lrclib => 'LRCLIB';

  @override
  String get ui_lyric_enhanced_tag => 'Слова';

  @override
  String get ui_lyric_plain_tag => 'Строки';

  @override
  String get ui_lyric_no_result_all_sources =>
      'Не найдено ни в одном источнике';

  @override
  String get ui_lyric_search_song_title => 'Название';

  @override
  String get ui_lyric_search_artist => 'Исполнитель';

  @override
  String get msg_rotate_video => 'Повернуть видео';

  @override
  String get msg_aspect_fit => 'Исходное соотношение сторон';

  @override
  String get msg_aspect_fill => 'Растянуть';

  @override
  String get msg_aspect_center => 'По центру';

  @override
  String get msg_aspect_16_9 => '16:9';

  @override
  String get msg_aspect_4_3 => '4:3';

  @override
  String get msg_aspect_custom => 'Пользовательское';

  @override
  String get msg_aspect_fill_screen => 'Заполнить экран';

  @override
  String get msg_custom_aspect_ratio => 'Пользовательское соотношение сторон';

  @override
  String get drawer_tools => 'Инструменты';

  @override
  String get open_with_native => 'Открыть этой приложением';

  @override
  String get open_with_external => 'Открыть внешним приложением';

  @override
  String get open_once => 'Только один раз';

  @override
  String get open_always => 'Всегда';

  @override
  String get video_reset_zoom => 'Сбросить масштаб';

  @override
  String get gesture_settings => 'Настройки жестов';

  @override
  String get long_press_speed => 'Скорость при удержании';

  @override
  String get vertical_sides => 'Вертикальный свайп';

  @override
  String get brightness_on_left => 'Слева: яркость, справа: громкость';

  @override
  String get volume_on_left => 'Слева: громкость, справа: яркость';

  @override
  String get pick_file_type => 'Выберите тип файла';

  @override
  String get file_type_text => 'Текст';

  @override
  String get file_type_audio => 'Аудио';

  @override
  String get file_type_video => 'Видео';

  @override
  String get file_type_image => 'Изображение';

  @override
  String get file_type_text_desc => 'Открыть как текст';

  @override
  String get file_type_audio_desc => 'Воспроизвести как аудио';

  @override
  String get file_type_video_desc => 'Воспроизвести как видео';

  @override
  String get file_type_image_desc => 'Просмотреть как изображение';

  @override
  String get drawer_edit_connection => 'Редактировать';

  @override
  String get cat_system => 'Система';

  @override
  String get cat_backup_restore => 'Резервная копия / Восстановление';

  @override
  String get cat_backup_restore_desc => 'Резервное копирование';

  @override
  String get cat_storage_volume => 'Хранилище';

  @override
  String get ui_columns_per_row => 'Колонки в строке';

  @override
  String get ui_category_card_style => 'Стиль карточек';

  @override
  String get ui_category_card_style_filled => 'Рамка';

  @override
  String get ui_category_card_style_minimal => 'Минимальный';

  @override
  String get ui_category_card_style_list => 'Список';

  @override
  String get ui_2columns => '2 Колонки';

  @override
  String get ui_3columns => '3 Колонки';

  @override
  String get ui_4columns => '4 Колонки';

  @override
  String get ui_show_custom_entry => 'Настраиваемый';

  @override
  String get msge8b8e9b3 => 'Быстрые действия';

  @override
  String get msg04b7de53 => 'Быстрый доступ к часто используемым функциям';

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
  String get prop_calc_hash => 'Вычислить хэш';

  @override
  String get prop_md5 => 'MD5';

  @override
  String get prop_sha256 => 'SHA-256';

  @override
  String get prop_hashing => 'Вычисление хэша…';

  @override
  String get prop_hash_failed => 'Ошибка вычисления хэша';

  @override
  String get prop_tab_checksum => 'Контрольная сумма';

  @override
  String get prop_sha1 => 'SHA-1';

  @override
  String get prop_checksum_note =>
      'Хеши вычисляются локально на устройстве. Ничего не отправляется.';

  @override
  String get prop_verify_hint => 'Вставьте официальный хеш для сравнения';

  @override
  String get prop_verify_match => 'Совпадает — файл не повреждён';

  @override
  String get prop_verify_mismatch =>
      'Не совпадает — файл может быть повреждён или изменён';

  @override
  String get prop_verify_unknown =>
      'Неизвестный формат хеша (ожидается 32 / 40 / 64 шестнадцатеричных символа)';

  @override
  String get msg_add_subtitle => 'Добавить субтитры';

  @override
  String get msg_subtitle_menu => 'Субтитры';

  @override
  String get msg_subtitle_size => 'Размер субтитров';

  @override
  String get msg_subtitle_position => 'Положение субтитров';

  @override
  String get msg_subtitle_pos_top => 'Верх';

  @override
  String get msg_subtitle_pos_bottom => 'Низ';

  @override
  String get msg_subtitle_no_background => 'Убрать фон субтитров';

  @override
  String get msg_auto_clean_cache => 'Автоматическая очистка кэша';

  @override
  String get msg_auto_clean_cache_hint =>
      'Нажмите, чтобы задать интервал очистки';

  @override
  String get msg_auto_clean_cache_picker_hint =>
      'Прокрутите, чтобы выбрать интервал очистки';

  @override
  String get msg_cache_clean_unit_day => 'Дней';

  @override
  String get msg_cache_clean_unit_hour => 'Часов';

  @override
  String get msg_cache_clean_unit_minute => 'Минут';

  @override
  String get msg_cache_clean_confirm => 'Подтвердить';

  @override
  String get msg_quick_actions => 'Быстрые действия';

  @override
  String get msg_hwdec => 'HW';

  @override
  String get msg_swdec => 'SW';

  @override
  String get msg_toggle_decode =>
      'Переключить аппаратное/программное декодирование';

  @override
  String get msg_subtitle_on => 'Включить субтитры';

  @override
  String get msg_subtitle_off => 'Выключить субтитры';

  @override
  String get msg_no_subtitle => 'Нет субтитров';

  @override
  String get msg_audio_track => 'Аудиодорожка';

  @override
  String get msg_subtitle_track => 'Дорожка субтитров';

  @override
  String get msg_no_audio_track => 'Нет аудиодорожек';

  @override
  String get msg_no_subtitle_track => 'Нет дорожек субтитров';

  @override
  String get msg_playlist => 'Плейлист';

  @override
  String get msg_no_playlist => 'Нет плейлиста';

  @override
  String get msg_slide_to_unlock => 'Свайп / Нажмите для разблокировки';

  @override
  String get msg_seconds_short => 'с';

  @override
  String msg_long_press_speed(String speed) {
    return 'Скорость ${speed}x';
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
  String get ui_close_category => 'Отключить категорию';

  @override
  String get ui_open_category => 'Включить категорию';

  @override
  String get msg_custom_scan_paths => 'Пользовательские пути сканирования';

  @override
  String get notification_web_share_local_title =>
      'ZenFile Локальный веб-доступ';

  @override
  String get notification_web_share_internet_title =>
      'ZenFile Интернет веб-доступ';

  @override
  String notification_web_share_running(Object url) {
    return 'Работает на $url';
  }

  @override
  String get notification_ftp_title => 'ZenFile FTP-сервер';

  @override
  String notification_ftp_running(Object ip, Object port) {
    return 'Работает на ftp://$ip:$port';
  }

  @override
  String get ui_download_links => 'Ссылки для скачивания';

  @override
  String get msg_editor_lines => 'строк';

  @override
  String get msg_editor_modified => 'Изменено';

  @override
  String get go_to_path => 'Перейти к пути';

  @override
  String get copy_path => 'Копировать путь';

  @override
  String get enter_path_hint => 'Введите абсолютный путь...';

  @override
  String get breadcrumb_context_title => 'Параметры навигации';

  @override
  String get ui_instrumental_track_hint =>
      'В этом треке нет текста песни, наслаждайтесь музыкой.';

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
      'Избранное: добавлена кнопка \'+\' для ручного добавления пользовательских путей/имён в избранное с группировкой по категориям.';

  @override
  String get changelog_v1127_new_2 =>
      'Избранное: элементы избранного теперь можно редактировать (имя/путь/группа); группы поддерживают сворачивание/разворачивание с сохранением.';

  @override
  String get changelog_v1127_new_3 =>
      'Избранное: все точки добавления (меню из трёх точек / долгое нажатие / верхняя кнопка \'+\') теперь позволяют выбрать группу; долгое нажатие на группу — переименовать/удалить, на элемент — редактировать/удалить.';

  @override
  String get changelog_v1127_opt_1 =>
      'Системно устранены подтормаживания UI в Android 15/16 (обход отката на Impeller на уровне рендеринга + уровень ввода-вывода + уровень декодирования, трёхмерная оптимизация).';

  @override
  String get changelog_v1127_fix_1 =>
      'Исправлено: в режиме выбора действие \'В избранное\' не показывало выбор группы.';

  @override
  String get changelog_v1127_known_1 =>
      'Воспроизведение удалённого видео по SMB / FTP / SFTP в некоторых сценариях всё ещё может подтормаживать; оптимизация продолжается.';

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
  String get msg_pdf_quick_presets =>
      'Быстрые предустановки производительности';

  @override
  String get msg_pdf_smooth_mode => 'Плавный режим';

  @override
  String get msg_pdf_detail_tuning => 'Параметры детальной настройки';

  @override
  String get msg_pdf_large_title => 'Этот PDF слишком большой';

  @override
  String msg_pdf_large_body(String size) {
    return 'Размер файла — около $size. Встроенная программа просмотра анализирует весь документ и может перестать отвечать. Рекомендуется открыть в другом приложении.';
  }

  @override
  String get msg_pdf_large_try_inline =>
      'Всё равно открыть встроенным просмотрщиком';

  @override
  String get msg_pdf_large_render_failed =>
      'Встроенная отрисовка недоступна, откройте в другом приложении';

  @override
  String get msg_pdf_large_empty => 'В этом PDF нет читаемых страниц';

  @override
  String get msg_pdf_single_page_scroll =>
      'Одна страница (пролистывать по странице)';

  @override
  String get msg_pdf_horizontal_scroll =>
      'Горизонтально (пролистывать слева направо)';

  @override
  String get msg_pdf_continuous => 'Непрерывный';

  @override
  String get msg_pdf_single_page => 'Одна';

  @override
  String get msg_pdf_vertical => 'Вертикально';

  @override
  String get msg_pdf_horizontal => 'Горизонтально';

  @override
  String get changelog_v1125_new_1 =>
      'Кнопка текста песни в аудиоплеере теперь циклически переключается между четырьмя состояниями, а случайное воспроизведение объединено с кнопкой режима воспроизведения.';

  @override
  String get changelog_v1125_opt_1 =>
      'Оптимизировано планирование сканирования медиа при запуске (параллелизм и троттлинг), что уменьшает зависание приложения через несколько секунд после запуска на некоторых устройствах.';

  @override
  String get changelog_v1125_opt_2 =>
      'Категория «Сеть» теперь отображает количество сохранённых серверов в реальном времени.';

  @override
  String get changelog_v1125_opt_3 =>
      'Локализованы текст количества на страницах категорий и заголовок «Выбор накопителя».';

  @override
  String get changelog_v1125_fix_1 =>
      'Исправлено: после очистки данных приложения запрос разрешения «Доступ ко всем файлам» не появлялся снова, что приводило к сбоям при открытии аудиофайлов.';

  @override
  String get changelog_v1125_fix_2 =>
      'Исправлено: карточка управления мультимедиа в уведомлениях не отображалась на Android 13+ и Android 11 (раннее создание канала уведомлений и ветвление логики состояния воспроизведения по версии системы).';

  @override
  String get changelog_v1125_fix_3 =>
      'Исправлено: выбранные элементы в сетке страницы категорий нельзя было снять с выбора повторным нажатием.';

  @override
  String get changelog_v1125_fix_4 =>
      'Улучшена стабильность потокового воспроизведения удалённого видео по SMB / FTP / SFTP; исправлено зависание изображения через несколько секунд с последующим сбоем приложения.';

  @override
  String get changelog_v1125_known_1 =>
      'Воспроизведение удалённого видео по SMB / FTP / SFTP в некоторых сценариях всё ещё может подтормаживать; оптимизация продолжается.';

  @override
  String get changelog_v1126_opt_1 =>
      'Ускорение загрузки по SMB: удалена двойная буферизация предзагрузки, переход на однопоточное последовательное чтение/запись, что значительно повысило скорость передачи крупных файлов.';

  @override
  String get changelog_v1126_opt_2 =>
      'Удалён резервный набор значков, что заметно уменьшило размер установочного пакета (APK).';

  @override
  String get changelog_v1126_opt_3 =>
      'Доработки интерфейса: кнопка с тремя точками в списке «Сеть» в боковом меню теперь выровнена по правому краю, заголовки на странице быстрых действий переносятся автоматически.';

  @override
  String get changelog_v1126_fix_1 =>
      'Исправлена ошибка, из-за которой скорость загрузки по FTP неправильно ограничивалась 30-40 МБ/с (причиной был слишком малый интервал сброса записи).';

  @override
  String get changelog_v1126_fix_2 =>
      'Исправлены три проблемы удалённых клиентов (SMB/FTP/SFTP): отмена передачи, подвисание списка и обновление страницы.';

  @override
  String get changelog_v1126_fix_3 =>
      'Исправлены сбои, вызванные оставшимися ссылками openlist.';

  @override
  String get changelog_v1126_known_1 =>
      'Воспроизведение удалённого видео по SMB / FTP / SFTP в некоторых сценариях всё ещё может подтормаживать; оптимизация продолжается.';

  @override
  String get ui_select_backup_path => 'Свой путь резервного копирования';

  @override
  String get ui_backup_path_local => 'Локальный';

  @override
  String get ui_backup_path_remote => 'Удаленный';

  @override
  String get ui_select_remote_connection => 'Выбрать удаленное подключение';

  @override
  String get ui_no_backup_files => 'Нет файлов резервных копий';

  @override
  String get ui_please_select_backup_file =>
      'Пожалуйста, выберите файл резервной копии для восстановления';

  @override
  String get ui_restore_restart_title => 'Требуется перезагрузка';

  @override
  String get ui_restore_restart_message =>
      'Некоторые настройки требуют перезапуска приложения для применения. Перезапустить сейчас?';

  @override
  String get ui_restart => 'Перезапустить';

  @override
  String get ui_later => 'Позже';

  @override
  String get ui_parent_directory => 'Родительский каталог';

  @override
  String get ui_compress_progress => '正在压缩';

  @override
  String get ui_extract_progress => '正在解压';

  @override
  String get ui_speed => 'Скорость';

  @override
  String get ui_file_size => 'Размер файла';

  @override
  String get changelog_v1128_new_1 =>
      'Быстрые действия: переключатель одного/двух окон, синхронен с Настройки → Проводник → Разделённый экран';

  @override
  String get changelog_v1128_new_2 =>
      'Сортировка и фильтры поддерживают мультивыбор по категориям (изображения/видео/аудио/документы/архивы/пакеты/прочее, комбинируются) с запоминанием';

  @override
  String get changelog_v1128_new_3 =>
      'Страница категорий: ярлык Резервное копирование/Восстановление, включён по умолчанию';

  @override
  String get changelog_v1128_new_4 =>
      'Удалённые файлы и папки показывают облачный значок; добавлен переключатель \'Показывать облачный значок\'';

  @override
  String get changelog_v1128_opt_1 =>
      'Сжатие больших или многих файлов больше не падает: потоковое сжатие/распаковка (~1MB RAM) с защитой по памяти и разбиением/слиянием';

  @override
  String get changelog_v1128_opt_2 =>
      'Плавное воспроизведение удалённого видео (SMB/FTP/SFTP), без рывков';

  @override
  String get changelog_v1128_opt_3 =>
      'В режиме двух окон сортировка, размер/интервал и фильтр применяются к обоим панелям';

  @override
  String get changelog_v1128_opt_4 =>
      'Значки категорий в цвете темы; каждая категория показывает занятый объём';

  @override
  String get changelog_v1128_opt_5 =>
      'Глобальный поиск начинается с текущей папки (в корне — глобальный)';

  @override
  String get changelog_v1128_fix_1 =>
      'Исправлено: фильтр сохранялся после выключения \'Запомнить фильтр\'';

  @override
  String get changelog_v1128_known_1 =>
      'Размер/интервал пока не действует в режиме двух окон (будет улучшено)';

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
  String get ui_global_search_hint => 'Искать файлы, приложения и настройки';

  @override
  String get ui_delete_item_confirm =>
      'Удалить этот элемент? Это действие нельзя отменить.';

  @override
  String ui_delete_items_confirm(int count) {
    return 'Удалить выбранные элементы ($count)? Это действие нельзя отменить.';
  }

  @override
  String get changelog_v1130_new_1 =>
      'PIN защиты удалённых данных: после установки 4-значного PIN доступ к сохранённым удалённым серверам, вход на страницу редактирования и переключение категории на удалённую область требуют предварительной разблокировки, защищая конфиденциальность удалённых данных';

  @override
  String get changelog_v1130_new_2 =>
      'Переключатель «Локальное/Удалённое» на странице категорий: все категории с поддержкой удалённых каталогов могут независимо переключаться между локальным и удалённым содержимым';

  @override
  String get changelog_v1130_new_3 =>
      'Функция резервного копирования (локальное→удалённое): поддерживаются «Автокопирование» и «Копировать сейчас»; обнаружение новых файлов срабатывает автоматически, копируются только файлы формата категории';

  @override
  String get changelog_v1130_new_4 =>
      'Мастер подключения добавил кнопку «Тест» для проверки соединения перед сохранением конфигурации';

  @override
  String get changelog_v1130_new_5 =>
      'Меню категорий видео/аудио: добавлен переключатель «Показывать контроллер плеера»';

  @override
  String get changelog_v1130_new_6 =>
      'Единый диалог «Открыть с помощью»: страницы Обзор/Недавние/Категории открывают встроенный выбор из меню из трёх точек и долгого нажатия';

  @override
  String get changelog_v1130_new_7 =>
      'Для файлов неизвестного формата пункт «Открыть в этом приложении» показывает выбор типа (текст/аудио/видео/изображение) и открывает во встроенном просмотрщике';

  @override
  String get changelog_v1130_opt_1 =>
      'Кнопки «Категории» и «Обзор» объединены; переключение нажатием по центру';

  @override
  String get changelog_v1130_opt_2 =>
      'При переименовании автоматически выделяется имя файла (без расширения); курсор ставится перед расширением';

  @override
  String get changelog_v1130_opt_3 =>
      'Переключатель сетка/список интегрирован в меню сортировки';

  @override
  String get changelog_v1130_opt_4 =>
      'Каждая категория отдельно запоминает режим «Папки/Все элементы»; для видео/аудио по умолчанию — папки';

  @override
  String get changelog_v1130_opt_5 =>
      'Категория «Загрузки» поддерживает удалённое резервное копирование';

  @override
  String get changelog_v1130_opt_6 =>
      'Удалённые миниатюры изображений/видео загружаются по требованию';

  @override
  String get changelog_v1130_opt_7 =>
      'Локальное сканирование исключает каталоги кэша приложения; исправлено дублирование локальных изображений после просмотра удалённых миниатюр';

  @override
  String get changelog_v1130_opt_8 =>
      'Меню из трёх точек и долгое нажатие для удалённых файлов: массовое удаление/переименование/копирование/вырезание/поиск работают';

  @override
  String get changelog_v1130_opt_9 =>
      'Навигация по удалённым папкам сохраняет структуру каталогов (корневые каталоги вроде DCIM/Pictures)';

  @override
  String get changelog_v1130_fix_1 =>
      'Исправлено: ошибочная оценка прав доступа к хранилищу MIUI приводила к зацикливанию диалога при запуске';

  @override
  String get changelog_v1130_fix_2 =>
      'Исправлено: длительное перетаскивание на странице категорий ошибочно переключало страницы';

  @override
  String get changelog_v1130_fix_3 =>
      'Исправлено: скриншоты исчезали после навигации «По папкам» в категории изображений';

  @override
  String get ui_remote_guard => 'Удалённая защита';

  @override
  String get ui_remote_guard_desc =>
      'Set a password to protect remote server access. Enter it after app launch or manual lock.';

  @override
  String get ui_remote_guard_enabled => 'Включено';

  @override
  String get ui_remote_guard_disabled => 'Отключено';

  @override
  String get ui_remote_guard_set_pin => 'Установить PIN';

  @override
  String get ui_remote_guard_enter_pin => 'Введите PIN';

  @override
  String get ui_remote_guard_confirm_pin => 'Подтвердите PIN';

  @override
  String get ui_remote_guard_pin_mismatch =>
      'PIN-коды не совпадают. Попробуйте снова.';

  @override
  String get ui_remote_guard_wrong_pin => 'Неверный PIN. Попробуйте снова.';

  @override
  String get ui_remote_guard_change_pin => 'Изменить пароль';

  @override
  String get ui_remote_guard_pin_hint => 'Пароль (буквы, цифры или символы)';

  @override
  String get ui_remote_guard_lock_now => 'Заблокировать сейчас';

  @override
  String get ui_remote_guard_lock_now_desc =>
      'После блокировки для доступа к удалённым серверам нужно ввести PIN.';

  @override
  String get ui_security_settings => 'Настройки безопасности';

  @override
  String get ui_remote_guard_switch_desc =>
      'Сохранённые удалённые серверы защищены; для доступа требуется PIN';

  @override
  String get ui_app_lock => 'Защита запуска приложения';

  @override
  String get ui_app_lock_desc =>
      'Require your password to unlock the app each time it launches';

  @override
  String get ui_app_lock_set_pin_first => 'Set a password before enabling';

  @override
  String get ui_remote_guard_enter_current_pin => 'Введите текущий PIN';

  @override
  String get ui_remote_guard_reencrypting =>
      'Повторное шифрование скрытых файлов…';

  @override
  String get ui_remote_guard_pin_changed => 'PIN изменён';

  @override
  String get ui_remote_guard_change_pin_failed =>
      'Некоторые файлы не удалось перешифровать, PIN не изменён';

  @override
  String get ui_change_vault_pin_desc =>
      'Изменить пароль безопасности и разблокировки сейфа. Зашифрованные файлы не затрагиваются';

  @override
  String get ui_auto_backup => 'Автоматическое резервное копирование';

  @override
  String get ui_backup => 'Резервная копия';

  @override
  String get ui_backup_now => 'Создать копию сейчас';

  @override
  String get ui_local => 'Локально';

  @override
  String get ui_no_remote_path => 'Пользовательский удалённый путь не добавлен';

  @override
  String get ui_remote => 'Удалённое';

  @override
  String get ui_sync_done => 'Резервное копирование завершено';

  @override
  String get ui_syncing => 'Выполняется резервное копирование...';

  @override
  String get ui_test => 'Тест';

  @override
  String get ui_test_failed => 'Тест не пройден';

  @override
  String get ui_test_failed_reason => 'Причина сбоя';

  @override
  String get ui_test_success => 'Тест пройден';

  @override
  String get ui_test_success_desc =>
      'Соединение успешно, конфигурация сервера верна';

  @override
  String get ui_show_remote_files => 'Показать удалённые файлы';

  @override
  String get ui_hide_remote_files => 'Скрыть удалённые файлы';

  @override
  String get changelog_v1130_new_8 =>
      'В видеоплеере появился переключатель программного/аппаратного декодирования — выбирайте баланс качества и производительности по возможностям устройства.';

  @override
  String get changelog_v1130_new_9 =>
      'На странице категорий после обновления теперь показывается уведомление «Обновление завершено» с поддержкой языков.';

  @override
  String get changelog_v1130_opt_10 =>
      'Для изображений/видео/скриншотов добавлен дисковый кэш: категории появляются сразу при запуске без повторного сканирования медиатеки (устраняет ожидание ~1 минуты на устройствах с большим хранилищем и множеством файлов).';

  @override
  String get changelog_v1130_opt_11 =>
      'Счётчики категорий теперь точны сразу: после восстановления кэша числа и списки обновляются мгновенно, без устаревших значений с прошлого запуска.';

  @override
  String get changelog_v1130_opt_12 =>
      'Загрузка аудио теперь приоритетная и эксклюзивная: сначала грузится аудио, затем видео/изображения, что не даёт состязанию за медиатеку на больших устройствах обнулить аудио.';

  @override
  String get changelog_v1130_opt_13 =>
      'Кэш аудио-индекса теперь записывается атомарно и декодируется в отдельном потоке: прерывание записи не оставляет повреждённого файла, а основной поток больше не тормозит и не падает по OOM на огромных кэшах.';

  @override
  String get changelog_v1130_opt_14 =>
      'Повторные попытки загрузки аудио теперь сохраняют наибольший набор результатов, не давая частичному результату (при занятой медиатеке) перезаписать уже показанное.';

  @override
  String get changelog_v1130_fix_4 =>
      'Исправлено на устройствах с большим хранилищем (например, 512 ГБ, десятки тысяч медиафайлов): после запуска категория аудио очищалась и исчезала после завершения загрузки видео/изображений.';

  @override
  String get changelog_v1130_fix_5 =>
      'Исправлены ошибки компиляции релизной сборки (способ вызова SongModel.getMap, у VideoController нет dispose()).';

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
  String get ui_batch_backup => 'Резервная копия';

  @override
  String get ui_batch_share => 'Поделиться';

  @override
  String get ui_batch_uninstall => 'Удалить';

  @override
  String ui_batch_uninstall_confirm(Object count) {
    return 'Удалить выбранные $count приложений?';
  }

  @override
  String get ui_app_open_location => 'Показать в папке';

  @override
  String get img_dimensions => 'Размеры';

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
  String get ui_draw => 'Рисование';

  @override
  String get ui_edit => 'Изменить';

  @override
  String get ui_color => 'Цвет';

  @override
  String get ui_width => 'Толщина';

  @override
  String get ui_text => 'Текст';

  @override
  String get ui_rect => 'Прямоугольник';

  @override
  String get ui_ellipse => 'Эллипс';

  @override
  String get ui_line => 'Линия';

  @override
  String get ui_mosaic => 'Мозаика';

  @override
  String get ui_pen => 'Кисть';

  @override
  String get ui_arrow => 'Стрелка';

  @override
  String get ui_brush_size => 'Размер кисти';

  @override
  String get editor_rotate_flip => 'Rotate & Flip';

  @override
  String get editor_flip => 'Отразить';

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
  String get editor_passport_413_531 => 'Паспорт';

  @override
  String get editor_preset_1inch => '1 дюйм';

  @override
  String get editor_preset_2inch => '2 дюйма';

  @override
  String get editor_preset_small_1inch => 'Малый 1 дюйм';

  @override
  String get editor_preset_large_1inch => 'Большой 1 дюйм';

  @override
  String get editor_preset_us_visa => 'Виза США';

  @override
  String get editor_id_presets => 'Шаблоны фото';

  @override
  String get editor_quality => 'Качество (размер файла)';

  @override
  String get editor_mode_pixel => 'Пиксели';

  @override
  String get editor_mode_physical => 'Физический размер';

  @override
  String get editor_physical_title =>
      'Физический размер → Пиксели (конвертация DPI)';

  @override
  String get editor_width_mm => 'Ширина (мм)';

  @override
  String get editor_height_mm => 'Высота (мм)';

  @override
  String get editor_dpi => 'DPI';

  @override
  String get editor_preset_id_photo => 'Фото на документы 35×25mm';

  @override
  String get editor_preset_passport => 'Паспорт 35×45mm';

  @override
  String get editor_preset_us_visa_mm => 'Виза США 51×51mm';

  @override
  String editor_pixel_auto(int w, int h) {
    return '→ $w × $h px';
  }

  @override
  String get editor_pixel_result => 'пиксели (авто)';

  @override
  String get editor_width_px => 'Ширина (px)';

  @override
  String get editor_height_px => 'Высота (px)';

  @override
  String get editor_file_size_limit_title => 'Ограничение размера (JPEG)';

  @override
  String get editor_file_size_limit_label =>
      'Целевой размер (KB), пусто = без ограничений';

  @override
  String get editor_strip_metadata => 'Remove all metadata (EXIF / GPS / ICC)';

  @override
  String get editor_save_as_copy => 'Save as copy';

  @override
  String get editor_overwrite_original => 'Overwrite original';

  @override
  String get editor_reset => 'Сбросить';

  @override
  String get editor_exit_confirm_title => 'Выйти из редактора?';

  @override
  String get editor_exit_confirm_message =>
      'Несохранённые изменения будут потеряны';

  @override
  String get editor_exit_discard => 'Выйти';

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
  String get img_rotate => 'Повернуть';

  @override
  String get img_info_format => 'Формат';

  @override
  String get img_info_file_time => 'Время';

  @override
  String get img_info_file_info => 'Инфо о файле';

  @override
  String get img_info_save_path => 'Путь сохранения';

  @override
  String get img_info_shoot_location => 'Место съёмки';

  @override
  String get img_info_camera_params => 'Параметры камеры';

  @override
  String get img_info_device => 'Устройство';

  @override
  String get img_info_shutter => 'Выдержка';

  @override
  String get img_info_iso => 'ISO';

  @override
  String get img_info_ev => 'EV';

  @override
  String get img_info_aperture => 'Диафрагма';

  @override
  String get img_info_focal_length => 'Фокусное расстояние';

  @override
  String get img_info_flash => 'Вспышка';

  @override
  String get img_info_histogram => 'Гистограмма';

  @override
  String get img_info_no_exif => 'Нет данных EXIF';

  @override
  String get img_info_no_location => 'Нет данных о местоположении';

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
  String get quick_transfer => 'Быстрая передача';

  @override
  String get quick_transfer_send => 'Отправить';

  @override
  String get quick_transfer_receive => 'Получить';

  @override
  String get quick_transfer_send_hint =>
      'Выберите папку для общего доступа; устройства в той же Wi-Fi могут открыть адрес в браузере и скачать.';

  @override
  String get quick_transfer_receive_hint =>
      'Выберите папку для сохранения; устройства в той же Wi-Fi могут открыть адрес в браузере и загрузить файлы на это устройство.';

  @override
  String get quick_transfer_share_dir => 'Общая папка';

  @override
  String get quick_transfer_save_dir => 'Сохранить в';

  @override
  String get quick_transfer_default_share =>
      'По умолчанию: корень внутренней памяти';

  @override
  String get quick_transfer_default_save =>
      'По умолчанию: корень внутренней памяти';

  @override
  String get quick_transfer_online => 'Активно';

  @override
  String get quick_transfer_address => 'Адрес устройства';

  @override
  String get quick_transfer_copy => 'Копировать';

  @override
  String get quick_transfer_copied => 'Адрес скопирован';

  @override
  String get quick_transfer_send_tip =>
      'Отправьте адрес выше другому устройству; оно откроет его в браузере и скачает файлы из выбранной папки.';

  @override
  String get quick_transfer_receive_tip =>
      'Отправьте адрес выше другому устройству; оно откроет его в браузере и загрузит файлы в выбранную папку на этом устройстве.';

  @override
  String get quick_transfer_connected => 'Подключенные устройства';

  @override
  String quick_transfer_started(Object url) {
    return 'Быстрая передача запущена: $url';
  }

  @override
  String get quick_transfer_stopped => 'Быстрая передача остановлена';

  @override
  String get quick_transfer_running =>
      'Быстрая передача работает, сначала остановите';

  @override
  String quick_transfer_running_at(Object url) {
    return 'Работает: $url';
  }

  @override
  String quick_transfer_failed(Object error) {
    return 'Не удалось запустить Быструю передачу: $error';
  }

  @override
  String get wol_title => 'Wake on LAN';

  @override
  String get wol_add_device => 'Добавить устройство';

  @override
  String get wol_edit_device => 'Изменить устройство';

  @override
  String get wol_name => 'Имя устройства';

  @override
  String get wol_name_hint => 'напр. Мой ПК';

  @override
  String get wol_mac => 'MAC-адрес';

  @override
  String get wol_broadcast => 'Адрес рассылки';

  @override
  String get wol_port => 'Порт';

  @override
  String get wol_wake => 'Разбудить';

  @override
  String get wol_sent => 'Пакет пробуждения отправлен';

  @override
  String get wol_send_failed => 'Ошибка отправки, проверьте сетевое соединение';

  @override
  String get wol_invalid_mac => 'Неверный формат MAC-адреса';

  @override
  String get wol_empty => 'Нет устройств. Нажмите кнопку, чтобы добавить';

  @override
  String wol_delete_confirm(Object name) {
    return 'Удалить устройство «$name»?';
  }

  @override
  String get editor_undo => 'Отменить';

  @override
  String get editor_text_hint => 'Введите текст';

  @override
  String get editor_font_bold => 'Полужирный';

  @override
  String get editor_font_italic => 'Курсив';

  @override
  String get editor_font_underline => 'Подчёркнутый';

  @override
  String get wol_port_hint => 'Необязательно';

  @override
  String get quick_transfer_nearby_devices => 'Ближайшие устройства';

  @override
  String get quick_transfer_pair_show => 'Показать код сопряжения';

  @override
  String get quick_transfer_pair_scan => 'Сканировать код сопряжения';

  @override
  String get quick_transfer_pair_hint =>
      'Пусть другое устройство отсканирует этот код для автоматического сопряжения';

  @override
  String get quick_transfer_pair_invalid =>
      'Недействительный или устаревший код сопряжения. Создайте новый.';

  @override
  String get quick_transfer_scanning => 'Поиск ближайших устройств…';

  @override
  String get quick_transfer_scan_hint =>
      'Оба устройства должны открыть Быструю передачу и держать эту страницу на переднем плане';

  @override
  String get quick_transfer_tap_to_connect =>
      'Нажмите имя устройства, чтобы подключиться';

  @override
  String quick_transfer_connecting(Object name) {
    return 'Подключение к $name…';
  }

  @override
  String quick_transfer_connected_as(Object role) {
    return 'Подключено (это устройство — $role)';
  }

  @override
  String get quick_transfer_role_owner => 'отправитель';

  @override
  String get quick_transfer_role_client => 'получатель';

  @override
  String get quick_transfer_select_files =>
      'Выберите файлы / папки для отправки';

  @override
  String quick_transfer_selected_summary(Object count, Object size) {
    return '$count элементов, всего $size';
  }

  @override
  String get quick_transfer_begin_send => 'Начать отправку';

  @override
  String quick_transfer_incoming(Object name) {
    return 'Входящий запрос на отправку от $name';
  }

  @override
  String quick_transfer_incoming_files(Object count, Object size) {
    return '$count файлов, $size';
  }

  @override
  String get quick_transfer_accept => 'Принять';

  @override
  String get quick_transfer_reject => 'Отклонить';

  @override
  String get quick_transfer_sending => 'Отправка…';

  @override
  String get quick_transfer_receiving => 'Получение…';

  @override
  String get quick_transfer_complete => 'Передача завершена';

  @override
  String get quick_transfer_waiting_peer =>
      'Ожидание подключения другого устройства…';

  @override
  String get quick_transfer_connected_waiting_files =>
      'Подключено. Ожидание отправки файлов от отправителя…';

  @override
  String get quick_transfer_permission_why =>
      'Сканирование WiFi Direct требует разрешения на местоположение / устройства поблизости. Ваше местоположение не собирается.';

  @override
  String get quick_transfer_permission_required =>
      'Быстрой передаче нужно разрешение на доступ к местоположению / ближайшим устройствам для обнаружения устройств';

  @override
  String get quick_transfer_not_supported =>
      'Это устройство не поддерживает быструю передачу через WiFi Direct';

  @override
  String get quick_transfer_disconnect => 'Отключить';

  @override
  String get quick_transfer_cancel => 'Отмена';

  @override
  String get quick_transfer_save_to => 'Сохранить в';

  @override
  String get quick_transfer_send_mode => 'Отправить';

  @override
  String get quick_transfer_receive_mode => 'Получить';

  @override
  String get quick_transfer_device_name => 'Это устройство';

  @override
  String get quick_transfer_retry => 'Повторить';

  @override
  String get quick_transfer_permission_grant => 'Предоставить и продолжить';

  @override
  String get quick_transfer_open_settings => 'Открыть настройки';

  @override
  String get quick_transfer_wifi_required =>
      'Включите WLAN. Быстрая передача требует WiFi Direct.';

  @override
  String get quick_transfer_create_group_failed =>
      'Не удалось установить соединение. Включите WLAN и предоставьте разрешения.';

  @override
  String get quick_transfer_receive_path => 'Путь получения';

  @override
  String get quick_transfer_change_path => 'Изменить';

  @override
  String get quick_transfer_back => 'Назад';

  @override
  String get quick_transfer_send_button => 'Отправить';

  @override
  String get quick_transfer_receive_button => 'Получить';

  @override
  String get quick_transfer_open_location => 'Открыть расположение файла';

  @override
  String get quick_transfer_receive_complete => 'Получение завершено';

  @override
  String quick_transfer_files_saved_to(Object path) {
    return 'Файлы сохранены в $path';
  }

  @override
  String get quick_transfer_connect_btn => 'Подключить';

  @override
  String get quick_transfer_connected_btn => 'Подключено';

  @override
  String get quick_transfer_forget_device => 'Удалить устройство';

  @override
  String get quick_transfer_peer_unreachable =>
      'Не удаётся подключиться к этому устройству. Убедитесь, что другая сторона открыла быструю передачу и находится поблизости.';

  @override
  String get quick_transfer_available_peers => 'Доступные устройства';

  @override
  String quick_transfer_selected_count(Object count) {
    return 'Выбрано: $count';
  }

  @override
  String get changelog_v1133_new_1 =>
      'Быстрая передача (LAN): независимые режимы отправки/приёма, радарное обнаружение ближайших устройств, состояния подключения, подтверждение перед передачей, открытие в один тап в браузере приложения после получения, с пояснениями о разрешениях. Полная локализация на 10 языках.';

  @override
  String get changelog_v1133_new_2 =>
      'Переключатель видимости подписей значков категорий.';

  @override
  String get changelog_v1133_new_3 => 'Полностью чёрная AMOLED-тема страницы.';

  @override
  String get changelog_v1133_new_4 =>
      'Воспроизведение в фоне без засыпания (белый список оптимизации батареи + wake lock).';

  @override
  String get changelog_v1133_new_5 =>
      'Редактор изображений: физические размеры (мм + DPI), готовые шаблоны (фото для документов / паспорт / виза США), ограничение размера файла.';

  @override
  String get changelog_v1133_new_6 =>
      'Аудио-эквалайзер с 5 пресетами (Оригинал / HD-вокал / Басы / Живой / Джаз).';

  @override
  String get changelog_v1133_new_7 =>
      'Видеоплеер: встроенный выбор нескольких звуковых/субтитровых дорожек; оптимизация жестов (двойное нажатие для паузы/воспроизведения, долгое нажатие для скорости, свайп влево/вправо для перемотки).';

  @override
  String get changelog_v1133_new_8 =>
      'Выдвижная панель / Пользовательские ярлыки: добавлен пункт «Быстрая передача».';

  @override
  String get changelog_v1133_opt_1 =>
      'Просмотрщик изображений: верхняя инфо-панель переработана (размеры/время/формат/объём/EXIF), поворот изменён на только предпросмотр (без сохранения), живое отображение EXIF, заголовок с именем файла восстановлен.';

  @override
  String get changelog_v1133_opt_2 =>
      'Видеоплеер: компоновка/порядок нижних кнопок, исправление переполнения в портретном режиме, автоповорот в альбомный при системном повороте, масштаб (заполнение экрана / cover), исправление чёрных полос камеры в альбомном полноэкранном режиме.';

  @override
  String get changelog_v1133_opt_3 =>
      'Аудиоплеер: переключение пресетов эквалайзера вступает в силу, искажение басов/вокала исправлено.';

  @override
  String get changelog_v1133_opt_4 =>
      'Громкость видео: ползунок плеера теперь синхронизируется в реальном времени с системной медиа-громкостью.';

  @override
  String get changelog_v1133_opt_5 =>
      'Режим воспроизведения аудио: теперь сохраняется после перезапуска приложения.';

  @override
  String get changelog_v1133_opt_6 =>
      'Редактирование изображений: исправление соотношения обрезки (квадрат / 4:3 / 3:4 / фото для документов).';

  @override
  String get changelog_v1133_fix_1 =>
      'Текстовый редактор: жёстко заданное сообщение об ошибке при открытии неизвестных файлов через «Открыть как текст» теперь локализовано.';

  @override
  String get changelog_v1133_fix_2 =>
      'Настольные тексты песен: жёстко заданное китайское уведомление (Toast) о разрешениях теперь локализовано.';

  @override
  String get changelog_v1133_fix_3 =>
      'Выбор каталога: жёстко заданная китайская кнопка «Закрепить выбор» теперь локализована.';

  @override
  String get changelog_v1133_fix_4 =>
      'Ограниченные каталоги (Android/data | obb): исправлены ошибки копирования в локальное/удалённое (второе исправление).';

  @override
  String get changelog_v1133_fix_5 =>
      'Меню по долгому нажатию: восстановлена структура отображения v1.1.32 с фоном высокой контрастности и обводкой.';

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
  String get ftp_server_stopped => 'FTP-сервер остановлен';

  @override
  String get cat_toolbox => 'Ящик инструментов';

  @override
  String get cat_toolbox_desc => 'Инструменты';

  @override
  String quick_transfer_waiting_for_x(Object name) {
    return 'Ожидание нажатия «Подключить» устройством $name…';
  }

  @override
  String get quick_transfer_ask_peer_connect =>
      'Попросите другое устройство также нажать кнопку «Подключить» для этого устройства в Быстрой передаче';

  @override
  String get ui_scan_shares => 'Сканировать папки';

  @override
  String get ui_scanning_shares => 'Сканирование папок…';

  @override
  String get ui_select_share_to_fill => 'Нажмите имя папки для заполнения';

  @override
  String get ui_no_shares_found => 'Папки не найдены';

  @override
  String get ui_anonymous_login => 'Анонимный вход';

  @override
  String ui_share_scan_failed(Object error) {
    return 'Ошибка сканирования папок: $error';
  }

  @override
  String get ui_scan_lan_devices => 'Сканировать устройства LAN';

  @override
  String get ui_scanning_lan => 'Сканирование устройств LAN…';

  @override
  String get ui_lan_no_devices => 'Устройства SMB в LAN не найдены';

  @override
  String get ui_lan_scan_hint =>
      'Нажмите устройство, чтобы заполнить адрес и имя ресурса';

  @override
  String get ui_lan_no_server_devices =>
      'Файловые серверы в локальной сети не найдены';

  @override
  String ui_lan_scan_failed(Object error) {
    return 'Ошибка сканирования устройств локальной сети: $error';
  }

  @override
  String get ui_lan_tap_to_fill =>
      'Нажмите устройство, чтобы заполнить адрес и порт';

  @override
  String get ui_enter_host_first => 'Сначала введите адрес и порт хоста';

  @override
  String get vault_enter_password => 'Введите пароль для разблокировки';

  @override
  String get vault_set_password => 'Установите пароль';

  @override
  String get vault_confirm_password => 'Введите ещё раз для подтверждения';

  @override
  String get vault_pins_mismatch => 'Пароли не совпадают';

  @override
  String get vault_incorrect_password => 'Неверный пароль';

  @override
  String get vault_password_set => 'Пароль установлен';

  @override
  String get vault_next => 'Далее';

  @override
  String get vault_unlock => 'Разблокировать';

  @override
  String get vault_use_keypad => 'Использовать цифровую клавиатуру';

  @override
  String get vault_use_text_input => 'Использовать буквенно-цифровой';

  @override
  String get vault_fingerprint => 'Разблокировать отпечатком';

  @override
  String get vault_fingerprint_failed => 'Ошибка аутентификации по отпечатку';

  @override
  String get vault_min_length => 'Пароль должен содержать не менее 4 символов';

  @override
  String get vault_pwd_alphanumeric => 'Пароль (буквы, цифры или символы)';

  @override
  String get vault_enable_fingerprint => 'Включить разблокировку отпечатком';

  @override
  String get vault_biometric_desc =>
      'Используйте отпечаток для быстрой разблокировки хранилища';

  @override
  String get vault_export_backup => 'Экспорт резервной копии';

  @override
  String get vault_export_backup_desc =>
      'Экспорт зашифрованной резервной копии хранилища (.zip)';

  @override
  String get vault_import_backup => 'Импорт резервной копии';

  @override
  String get vault_backup_restore => 'Резервная копия / Восстановление';

  @override
  String get vault_import_backup_desc =>
      'Восстановить хранилище из резервной копии (.zip)';

  @override
  String get vault_uninstall_warning_title => 'Предупреждение об удалении';

  @override
  String get vault_uninstall_warning =>
      'При удалении приложения данные шифрования песочницы очищаются. Сначала экспортируйте резервную копию.';

  @override
  String get vault_backup_exported => 'Резервная копия экспортирована в';

  @override
  String get vault_backup_imported => 'Импортировано элементов';

  @override
  String get vault_export_failed => 'Ошибка экспорта резервной копии';

  @override
  String get vault_import_failed => 'Ошибка импорта резервной копии';

  @override
  String get ui_font_size => 'Шрифт';

  @override
  String get ui_line_width => 'Толщина';

  @override
  String archive_open_failed_with_reason(String e) {
    return 'Не удалось открыть: $e';
  }

  @override
  String archive_extract_failed_with_reason(String e) {
    return 'Не удалось распаковать: $e';
  }

  @override
  String get archive_unsupported_format =>
      'Файл пуст или не может быть распакован (возможно, он слишком большой, повреждён или использует неподдерживаемый формат сжатия)';

  @override
  String get vault_export_backup_confirm =>
      'Резервная копия будет сохранена в следующее место:';

  @override
  String get vault_import_only_zip =>
      'Поддерживаются только файлы резервных копий .zip';

  @override
  String get vault_import_password_hint =>
      'Эта копия создана с другим паролем. Разблокируйте хранилище паролем, использованным при её создании';

  @override
  String get vault_open_backup_location =>
      'Открыть папку, куда сохранена копия?';

  @override
  String get open_file => 'Open';

  @override
  String get open_in_location => 'Open file location';

  @override
  String get open_with_title => 'Open with';

  @override
  String get open_with_no_apps =>
      'Приложения для открытия этого файла не найдены';

  @override
  String get share_permission_title => 'Permission required';

  @override
  String get share_permission_message =>
      'ZenFile does not have permission to access this file. Please share it again or grant permission and retry.';

  @override
  String get qqGroup => 'QQ группа: 792408214';

  @override
  String get emailCopied => 'Адрес эл. почты скопирован в буфер обмена';

  @override
  String get vt_scanning => 'Проверка через VirusTotal (поиск по хешу)...';

  @override
  String get vt_uploading =>
      'Загрузка файла в VirusTotal и ожидание анализа, около 1-2 минут...';

  @override
  String get vt_safe_title => 'Результат проверки: безопасно';

  @override
  String get vt_risk_title => 'Результат проверки: обнаружена угроза';

  @override
  String get vt_unknown_title => 'Результат проверки: нет в базе';

  @override
  String vt_malicious_count(Object n) {
    return 'Обнаружили угрозу: $n';
  }

  @override
  String vt_suspicious_count(Object n) {
    return 'Подозрительных: $n';
  }

  @override
  String vt_harmless_count(Object n) {
    return 'Безопасно: $n';
  }

  @override
  String vt_undetected_count(Object n) {
    return 'Не обнаружили: $n';
  }

  @override
  String get vt_not_found_msg =>
      'Этот файл ещё не в базе VirusTotal. Можно загрузить его для полного сканирования или пропустить и продолжить установку.';

  @override
  String vt_scan_failed(Object error) {
    return 'Ошибка проверки: $error';
  }

  @override
  String get vt_no_key_msg =>
      'API-ключ VirusTotal не настроен. Проверка пропущена, установка продолжена. Настройте ключ в настройках, чтобы включить проверку перед установкой.';

  @override
  String get vt_continue_install => 'Всё равно установить';

  @override
  String get vt_upload_scan => 'Загрузить для полного сканирования';

  @override
  String get vt_open_report => 'Открыть полный отчёт';

  @override
  String get vt_apikey_title => 'API-ключ VirusTotal';

  @override
  String get vt_apikey_subtitle =>
      'Автоматическая проверка APK перед установкой (бесплатный ключ на virustotal.com)';

  @override
  String get vt_apikey_dialog_title => 'Настройка API-ключа VirusTotal';

  @override
  String get vt_apikey_hint =>
      'Вставьте ваш API-ключ (бесплатный лимит: 4 запроса/мин)';

  @override
  String get vt_save => 'Сохранить';

  @override
  String get vt_key_saved => 'API-ключ VirusTotal сохранён';

  @override
  String get vt_key_invalid => 'Неверный API-ключ, проверьте и повторите';

  @override
  String vt_key_masked(Object mask) {
    return 'Настроен ($mask)';
  }

  @override
  String get vt_scan_before_install => 'Проверка APK через VirusTotal...';

  @override
  String get vt_skip => 'Пропустить';

  @override
  String get vt_retry => 'Повторить';

  @override
  String get vt_cancel => 'Отмена';

  @override
  String get vt_analyzing => 'Ожидание анализа VirusTotal...';

  @override
  String get vt_settings_title => 'Безопасная проверка при установке APK';

  @override
  String get vt_settings_subtitle =>
      'Автоматическая проверка на вредоносное ПО перед установкой APK (VirusTotal)';

  @override
  String get vt_what_is_title => 'Что это?';

  @override
  String get vt_what_is_desc =>
      'После включения файлы автоматически проверяются через VirusTotal на вредоносное ПО перед установкой APK. Без API-ключа установка работает как раньше и не меняется.';

  @override
  String get vt_api_key_label => 'API-ключ';

  @override
  String get vt_current_key_configured => 'Настроен';

  @override
  String get vt_not_configured => 'Не настроен';

  @override
  String get vt_api_key_hint => 'Вставьте ваш API-ключ VirusTotal';

  @override
  String get vt_save_key => 'Сохранить и проверить';

  @override
  String get vt_how_to_get_title => 'Как получить API-ключ?';

  @override
  String get vt_step_1 =>
      '1. Откройте virustotal.com и войдите (бесплатная регистрация через Google)';

  @override
  String get vt_step_2 =>
      '2. Нажмите на аватар в правом верхнем углу и выберите «API key»';

  @override
  String get vt_step_3 =>
      '3. Нажмите на значок копирования, чтобы скопировать API-ключ';

  @override
  String get vt_step_4 =>
      '4. Вернитесь на эту страницу и вставьте ключ в поле выше';

  @override
  String get vt_step_5 =>
      '5. Нажмите «Сохранить и проверить»; неверный ключ будет помечен';

  @override
  String get vt_open_vt => 'Открыть сайт';

  @override
  String get vt_limit_note =>
      'Лимит бесплатного аккаунта: 4 запроса/мин, достаточно для повседневной проверки при установке.';

  @override
  String get vt_privacy_note =>
      'Приватность: по умолчанию загружается только хэш файла для поиска, а не сам файл; файл загружается только при активном выборе «Загрузить для полного сканирования».';

  @override
  String get vt_silent_install => 'Тихая установка';

  @override
  String get vt_silent_install_ready =>
      'Доступ Root или Shizuku получен — установка пройдёт без подтверждения';

  @override
  String get vt_silent_install_requires =>
      'Требуется Root или Shizuku для включения';

  @override
  String get vt_install_success => 'Установка выполнена';

  @override
  String get vt_keep_apk => 'Сохранять APK после установки';

  @override
  String get vt_keep_apk_desc =>
      'Копировать временную копию перед установкой, чтобы системный установщик не удалил исходный APK';

  @override
  String get apk_open_mode_title => 'Способ открытия APK';

  @override
  String get apk_open_mode_desc =>
      'Использовать системный выборщик для открытия APK, чтобы сторонние установщики вроде InstallerX могли их обрабатывать; при выключении используется встроенный установщик.';

  @override
  String get vt_install => 'Установить';

  @override
  String get vt_direct_install => 'Установить напрямую';

  @override
  String get biometric_verify_hint =>
      'Подтвердите отпечаток пальца, чтобы продолжить';

  @override
  String get biometric_reason_vault =>
      'Подтвердите отпечаток для разблокировки сейфа';

  @override
  String get biometric_reason_remote_guard =>
      'Подтвердите отпечаток для прохождения удалённой защиты';

  @override
  String get biometric_reason_app_lock =>
      'Подтвердите отпечаток, чтобы войти в приложение';

  @override
  String get vt_install_settings_title => 'Настройки установки APK';

  @override
  String get vt_install_settings_subtitle =>
      'Тихая установка, сохранение установщика, сканирование';

  @override
  String get ui_noise_filter_images_subtitle =>
      'Скрыть значки и крошечные изображения (<30 КБ)';

  @override
  String get ui_noise_filter_videos_subtitle =>
      'Скрыть короткие клипы и фрагменты (<1 МБ)';

  @override
  String get ui_noise_filter_screenshots_subtitle =>
      'Скрыть значки уведомлений/ярлыков (<5 КБ)';

  @override
  String get ui_noise_filter_audios_subtitle =>
      'Скрыть эффекты, оповещения и записи (<60 с)';

  @override
  String get ui_noise_filter_documents_subtitle =>
      'Скрыть пустые/повреждённые документы (0 КБ)';

  @override
  String get ui_noise_filter_archives_subtitle =>
      'Скрыть пустые/повреждённые архивы (<100 Б)';

  @override
  String get ui_noise_filter_downloads_subtitle =>
      'Скрыть пустые/повреждённые загрузки (0 КБ)';

  @override
  String get ui_noise_filter_apks_subtitle =>
      'Скрыть повреждённые/крошечные APK (<100 КБ)';

  @override
  String get ui_media_filter_title => 'Настройки Фильтра';

  @override
  String get ui_media_filter_description =>
      'Настроить условия фильтрации файлов для этой категории';

  @override
  String get ui_media_filter_master_switch => 'Включить Умный Фильтр';

  @override
  String get ui_media_filter_master_hint =>
      'При включении мелкие файлы, короткие видео/аудио и прочий шум будут отфильтрованы по правилам ниже';

  @override
  String get ui_media_filter_rules => 'Правила Фильтра';

  @override
  String get ui_media_filter_restore_default => 'Восстановить По Умолчанию';

  @override
  String get ui_category_settings_title => 'Настройки категории';

  @override
  String get ui_category_settings_description =>
      'Управление правилами фильтрации и местами сканирования этой категории';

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
  String get vt_extracting => 'Распаковка…';

  @override
  String get vt_no_apk_in_bundle => 'В бандле не найдено устанавливаемых APK';

  @override
  String get vt_split_installer_launch_failed =>
      'Не удалось запустить установщик разделённых APK';

  @override
  String get vt_extract_failed => 'Ошибка распаковки пакета: ';

  @override
  String get vt_open_report_failed => 'Не удалось открыть ссылку на отчёт';

  @override
  String get vt_silent_fallback =>
      'Попытка тихой установки не удалась из-за прав; используется системный установщик';

  @override
  String get ui_nav_back => 'Назад';

  @override
  String get ui_nav_forward => 'Вперёд';

  @override
  String get ui_custom_theme => 'Настраиваемый';

  @override
  String get ui_preset_colors => 'Предустановленные цвета';

  @override
  String get crypt_settings_title => 'Настройка пароля';

  @override
  String get vault_config_password => 'Настройка пароля';

  @override
  String get ui_playback_resume_group => 'Воспроизведение и продолжение';

  @override
  String get ui_show_player_controller_desc =>
      'Показывать панель продолжения вверху списка';

  @override
  String get ui_remember_playback_position =>
      'Запоминать позицию воспроизведения';

  @override
  String get ui_remember_playback_position_desc =>
      'При выключении позиция не запоминается, но последний воспроизведённый файл сохраняется (воспроизведение с начала)';

  @override
  String get dual_host_test_direct => 'Напрямую';

  @override
  String get dual_host_test_fallback => 'Резервный канал';

  @override
  String get transfer_mode_title => 'Параллельная передача файлов';

  @override
  String get transfer_mode_desc =>
      'При включении несколько файлов передаются параллельно для максимальной скорости; при выключении — по одному, и каждый сразу сохраняется на сервере, поэтому уже переданные файлы не теряются при обрыве связи (удобно для мобильного интернета / VPN-туннелей)';

  @override
  String get more_transfer_short => 'Параллельно';

  @override
  String get more_summary_none => 'Нет';

  @override
  String get multi_thread_title => 'Многопоточная передача';

  @override
  String get multi_thread_desc =>
      'Разделяет один большой файл на сегменты и загружает их по параллельным соединениям; быстрее при высокой задержке или ограничении скорости на соединение. WebDAV/FTP автоматически откатываются к одному соединению, если сегментация не поддерживается.';

  @override
  String get multi_thread_short => 'Многопоточность';

  @override
  String get remote_download_progress => 'Загрузка в локальный кэш';

  @override
  String get dual_host_title => 'Двойной маршрут (Удаленный доступ)';

  @override
  String get dual_host_desc =>
      'Основной адрес подключается напрямую по локальной сети (LAN). Если он недоступен в течение 1.2 сек, ZenFile переключится на резервный адрес ниже.';

  @override
  String get dual_host_fallback_host =>
      'Резервный удалённый адрес (например, IP Tailscale)';

  @override
  String get dual_host_fallback_port => 'Резервный порт';

  @override
  String get dual_host_use_proxy =>
      'Использовать SOCKS5-прокси для резервного адреса';

  @override
  String get dual_host_route_indicator =>
      'Показывать индикатор состояния маршрута';

  @override
  String get dual_host_route_indicator_desc =>
      'Индикация состояния соединения отображается в панели навигации на иконке созданного двойного соединения - зеленый домик (LAN), синий туннель (SOCKS5), желтый поиск (нет связи).';

  @override
  String get dual_host_vpn_indicator =>
      'Показывать значок VPN при активном системном VPN';

  @override
  String get dual_host_vpn_indicator_desc =>
      'Компактная плашка VPN слева вверху от иконки подключения';

  @override
  String get dual_host_ping_interval => 'Интервал проверки NAS';

  @override
  String get dual_host_seconds => 'сек';

  @override
  String get remote_shortcut_pin_title => 'Ярлык на рабочий стол';

  @override
  String remote_shortcut_pin_sent(String name) {
    return 'Запрос на создание ярлыка «$name» отправлен на рабочий стол';
  }

  @override
  String get remote_intent_dialog_title =>
      'Интент для автоматизации (MacroDroid)';

  @override
  String get remote_intent_dialog_body_intent =>
      '1. Действие «Отправить интент» (Send Intent):\n• Цель: Действие (Activity)\n• Пакет и Класс: оставить пустыми\n• Дополнения (Extras) — тип «Строковая»:';

  @override
  String get remote_intent_dialog_body_url =>
      '2. Или через «Открыть веб-сайт / URL»:';

  @override
  String get remote_intent_label_action => 'Action (Действие)';

  @override
  String get remote_intent_label_conn_id =>
      'Extra 1: connection_id (имя или ID)';

  @override
  String get remote_intent_label_remote_path =>
      'Extra 2: remote_path (путь к папке)';

  @override
  String get remote_intent_label_uri => 'URI-ссылка';

  @override
  String remote_shortcut_open_failed(String name, String error) {
    return 'Не удалось открыть $name: $error';
  }

  @override
  String get cl211_features => 'Новое';

  @override
  String get cl211_feat_1 =>
      'Собственное изображение как значок приложения: Настройки → Внешний вид и тема → Значок приложения. После выбора изображения его можно добавить на главный экран как ярлык или как виджет 1×1. Также исправлен случай, когда сообщалось «добавлено», но на деле ничего не добавлялось; если ваш лаунчер блокирует ярлыки, используйте виджет.';

  @override
  String get cl211_feat_2 =>
      'Подтверждение удаления теперь можно отключить: в диалоге удаления есть флажок «Больше не спрашивать», а в Настройки → Файловые операции и просмотр добавлён переключатель «Подтверждать перед удалением».';

  @override
  String get cl211_ui => 'Интерфейс и взаимодействие';

  @override
  String get cl211_ui_1 =>
      'Все диалоги прогресса теперь используют двойное кольцо: внешнее — для общего прогресса, внутреннее зелёное — для текущего файла. Охватывает копирование/вырезание, сжатие/распаковку, шифрование/расшифровку, импорт и восстановление хранилища, и резервное копирование по категориям.';

  @override
  String get cl211_ui_2 =>
      'Элементы управления воспроизведением видео стали меньше и опущены вниз прямо над полосой прогресса, поэтому больше не закрывают центр кадра.';

  @override
  String get cl211_ui_3 =>
      'В списке шифрования на месте хранилища появилось действие «Удалить» — оно лишь скрывает запись, зашифрованный файл на диске не затрагивается.';

  @override
  String get cl211_fixes => 'Исправления';

  @override
  String get cl211_fix_1 =>
      'Исправлен чёрный экран (только звук, нет изображения) при воспроизведении видео на некоторых устройствах, вызванный проблемой совместимости рендерера, появившейся в 1.1.42. Теперь используется универсально совместимый путь отрисовки, а при сбоях аппаратного декодирования воспроизведение автоматически переключается на программное.';

  @override
  String get cl211_fix_2 =>
      'Исправлено воспроизведение удалённого видео по SMB / FTP / SFTP, которое замирало каждые несколько секунд, и панель прогресса возвращалась в начало после перемотки.';

  @override
  String get cl211_fix_3 =>
      'Исправлено: FTP иногда очень долго открывал папку или возвращался на уровень вверх.';

  @override
  String get cl211_fix_4 =>
      'Исправлено зависание сжатия больших или многих файлов на 100 %: ZIP-сжатие теперь выполняется потоково по файлам, что резко снижает расход памяти, пока прогресс продолжается.';

  @override
  String get cl211_fix_5 =>
      'Исправлено отображение всех треков плеером как «FLAC • 24-bit»; теперь показывается реальный формат, а для lossless — фактическая битовая глубина.';

  @override
  String get cl211_fix_6 =>
      'Исправлено: после настройки хранилища или шифрования на месте незашифрованные файлы ошибочно запрашивали пароль хранилища.';

  @override
  String get cl211_fix_7 =>
      'Исправлены две ошибки сообщений хранилища: при неверном пароле ошибочно показывалось «сначала задайте мастер-пароль»; уведомления о результате шифрования/расшифровки оставались на китайском в некитайских локалях.';

  @override
  String get cl212_features => 'Новое';

  @override
  String get cl212_feat_1 =>
      'Переключаемый способ открытия APK: в Настройки → Настройки установки APK добавлен «Способ открытия APK» для выбора между встроенным установщиком и системным выборщиком. При выборе системного выборщика ZenFile больше не перехватывает открытие APK, поэтому сторонние установщики вроде InstallerX и InstallWithOptions могут их обрабатывать — при пакетной установке больше не нужно долго нажимать и выбирать «Открыть с помощью» для каждого файла.';

  @override
  String get cl212_ui => 'Интерфейс и взаимодействие';

  @override
  String get cl212_ui_1 =>
      'Шире диапазон «Размер и интервал»: нижняя граница ползунка интервала между карточками расширена с 40% до -50%. При 0% границы карточек соприкасаются, а при отрицательных значениях границы соседних карточек накладываются в одну линию. Значение по умолчанию также изменено на 0% (новые установки сразу прижаты; у уже настроенных пользователей сохраняется прежнее значение).';

  @override
  String get cl212_ui_2 =>
      'Диалог пользовательских ярлыков: «Форма значка» и «Столбцов в строке» теперь выбираются из выпадающего списка вместо кнопок бок о бок, что делает раскладку компактнее.';

  @override
  String get cl212_fixes => 'Исправления';

  @override
  String get cl212_fix_1 =>
      'Разблокировка по отпечатку теперь выключена по умолчанию: после установки разблокировка по отпечатку в Настройки → Безопасность выключена, пока вы не включите её — биометрическая разблокировка больше не включается автоматически.';

  @override
  String get cl212_fix_2 =>
      'Исправлена невозможность повторно настроить API-ключ проверки APK: раньше после сохранения ключа выключение и повторное включение переключателя не открывало страницу настроек. Теперь страница открывается и по переключателю, и по нажатию на карточку.';

  @override
  String get cl212_fix_3 =>
      'Исправлена ошибка «недостаточно прав» при тихой установке даже при авторизованном Shizuku: путь Shizuku теперь устанавливает через системную сессию PackageInstaller вместо команды shell, которую некоторые системы запрещают; путь root больше не передаёт лишний флаг понижения версии.';

  @override
  String get cl213_fixes => 'Исправления';

  @override
  String get cl213_feat_2 =>
      'Способ открытия удалённых файлов теперь запоминается: после выбора «всегда открывать в этом приложении» или внешним приложением файлы того же типа открываются сразу, без повторного запроса.';

  @override
  String get cl213_fix_1 =>
      'Исправлено: при прокрутке в просмотрщике удалённых изображений перебирались только уже загруженные файлы. Теперь можно листать другие изображения текущей удалённой папки с загрузкой по требованию.';

  @override
  String get cl213_fix_2 =>
      'Исправлено: на некоторых экранах (например, в диалоге проверки подключения) в корейском, японском, немецком и других языках отображался китайский текст — эти значения не были переведены. Теперь всё переведено.';

  @override
  String get cl213_fix_3 =>
      'Исправлено: в традиционном китайском (Тайвань) многие тексты отображались упрощёнными иероглифами.';

  @override
  String get cl213_features => 'Удалённый просмотр и сообщения об ошибках';

  @override
  String get cl213_feat_1 =>
      'Ошибки удалённых клиентов (FTP / WebDAV / SFTP / SMB) теперь показывают понятные локализованные сообщения вместо сырых английских исключений - например, подключение не удалось, ошибка входа, таймаут, нет доступа, файл не найден.';

  @override
  String get remote_err_cancelled => 'Операция отменена';

  @override
  String get remote_err_auth =>
      'Ошибка входа: неверное имя пользователя или пароль. При входе по ключу проверьте закрытый ключ и его пароль.';

  @override
  String get remote_err_not_connected =>
      'Нет подключения к серверу. Сначала подключитесь и повторите попытку.';

  @override
  String get remote_err_not_found =>
      'Файл или папка не существует (возможно, перемещены или удалены).';

  @override
  String get remote_err_timeout =>
      'Истекло время ожидания подключения: сервер отвечает слишком медленно или сеть нестабильна. Повторите позже.';

  @override
  String get remote_err_connection =>
      'Не удалось подключиться к серверу: проверьте адрес, порт, сеть и то, что сервер запущен.';

  @override
  String get remote_err_reconnect =>
      'Соединение с сервером потеряно, выполняется повторное подключение.';

  @override
  String get remote_err_download =>
      'Не удалось загрузить. Проверьте сеть и повторите попытку.';

  @override
  String get remote_err_upload =>
      'Не удалось отправить. Проверьте сеть и повторите попытку.';

  @override
  String get remote_err_delete => 'Не удалось удалить. Повторите попытку.';

  @override
  String get remote_err_rename =>
      'Не удалось переименовать. Повторите попытку.';

  @override
  String get remote_err_create_dir =>
      'Не удалось создать папку. Повторите попытку.';

  @override
  String get remote_err_dir_open =>
      'Не удаётся открыть эту папку. Убедитесь, что у вас есть доступ.';

  @override
  String remote_err_server(Object code) {
    return 'Сервер вернул ошибку (код состояния $code). Обратитесь к администратору сервера.';
  }

  @override
  String get remote_err_generic => 'Операция не выполнена. Повторите попытку.';

  @override
  String get app_icon_add_title => 'Добавить на главный экран';

  @override
  String get app_icon_add_body =>
      'Android не позволяет заменить значок приложения внешним изображением. Используйте один из способов ниже, чтобы разместить своё изображение на главном экране:';

  @override
  String get app_icon_add_shortcut => 'Ярлык';

  @override
  String get app_icon_add_shortcut_desc =>
      'Добавляет значок запуска с вашим изображением';

  @override
  String get app_icon_add_widget => 'Виджет главного экрана';

  @override
  String get app_icon_add_widget_desc =>
      'Виджет 1×1, работает с любым лаунчером';

  @override
  String get app_icon_add_change_image => 'Изменить изображение';

  @override
  String get app_icon_add_change_image_desc =>
      'Выбрать другое изображение для значка';

  @override
  String get app_icon_add_cancelled => 'Не добавлено: отменено';

  @override
  String get app_icon_add_unsupported =>
      'Ваш лаунчер не поддерживает автоматическое добавление — удерживайте главный экран, чтобы добавить вручную';

  @override
  String get vault_encrypt_done => 'Шифрование выполнено';

  @override
  String get vault_decrypt_done => 'Расшифровка выполнена';

  @override
  String vault_encrypt_partial(Object failed, Object success) {
    return 'Шифрование завершено: успешно $success, с ошибкой $failed';
  }

  @override
  String vault_decrypt_partial(Object failed, Object success) {
    return 'Расшифровка завершена: успешно $success, с ошибкой $failed';
  }

  @override
  String get vault_no_encrypted_selected =>
      'Не выбрано зашифрованных элементов';

  @override
  String vault_decrypt_confirm_multi_desc(Object count) {
    return 'Расшифровать выбранные $count файлов? После расшифровки они станут обычными файлами.';
  }

  @override
  String get vault_removed_from_list => 'Удалено из списка';

  @override
  String get cl210_feat_6 =>
      'Шумомер: открывается из набора инструментов или бокового меню и измеряет уровень шума вокруг в реальном времени, показывая кривую шума, оценку обстановки и сведения о влиянии на слух.';

  @override
  String get cl210_features => 'Новые возможности';

  @override
  String get cl210_feat_1 =>
      'Фоновое воспроизведение видео: новый пункт меню продолжает воспроизведение после выхода из плеера, а уведомление позволяет ставить паузу и перематывать.';

  @override
  String get cl210_feat_2 =>
      'Таймер сна для видео: остановка через 15, 30, 45 или 60 минут; установленный таймер можно отменить в любой момент.';

  @override
  String get cl210_feat_3 =>
      '«Открыть с помощью» для папок: раньше пункт был только у файлов; теперь он работает в сетке, списке и двухпанельном режиме.';

  @override
  String get cl210_feat_4 =>
      'Свойства везде: меню из трёх точек в браузере, в «Недавних» и в категориях показывает свойства файлов и папок.';

  @override
  String get cl210_feat_5 =>
      'Домашнюю папку можно отменить: у уже назначенной папки в меню появляется пункт «Отменить как домашнюю».';

  @override
  String get cl210_ui => 'Интерфейс и управление';

  @override
  String get cl210_ui_1 =>
      'Меню из трёх точек стало сеткой значков: значок сверху, подпись снизу, длинные названия занимают две строки, а элементы выстраиваются в три или четыре столбца.';

  @override
  String get cl210_ui_2 =>
      'Меню браузера и категорий теперь имеют одинаковый порядок: «Сделать домашней» стоит там же, где «Показать в папке».';

  @override
  String get cl210_ui_3 =>
      'Улучшено выравнивание сетки значков: даже если длинный перевод занимает две строки, значки в одном ряду остаются на одной линии.';

  @override
  String get cl210_ui_4 =>
      'Кнопка из трёх точек у файлов и папок теперь вертикальная, во всех видах: сетка, список, компактный.';

  @override
  String get cl210_ui_5 =>
      'Улучшено воспроизведение видео: перемотка свайпом больше не прерывает воспроизведение, а кнопка блокировки переместилась в середину левого края и всегда видна.';

  @override
  String get cl210_fixes => 'Исправления';

  @override
  String get cl210_fix_1 =>
      'Исправлено: в ограниченных папках Android/data и Android/obb не создавались файлы, папки и архивы. Скорректирован путь записи, а разрешение теперь выдаётся отдельно для папки каждого приложения.';

  @override
  String get cl210_fix_2 =>
      'Ошибки создания больше не остаются незаметными: теперь показывается причина, а при попытке создать объект прямо в Android/data предлагается сначала открыть папку приложения.';

  @override
  String get cl210_fix_3 =>
      'Исправлено: «Закрепить сверху» в меню множественного выбора на странице категорий не работало (закрепление сохранялось, но список не пересортировывался); пункт меню называется «Снять закрепление».';

  @override
  String get cl210_fix_4 =>
      'Исправлено: «Отменить как домашнюю» не работало, потому что настройка фактически не удалялась.';

  @override
  String get cl210_fix_5 =>
      'Исправлено: пункт «Свойства» не реагировал на некоторых страницах.';

  @override
  String get cl200_notice =>
      'Изменение версии и имени пакета (обязательно к прочтению)';

  @override
  String get cl200_notice_1 =>
      'Версия повышается до 2.0.0, а имя пакета (идентификатор приложения) меняется с com.sequl.zenfile на com.sequl.zenfile2. Версия 2.0 устанавливается как отдельное приложение и не затирает 1.x.';

  @override
  String get cl200_notice_2 =>
      'Причина: архитектура шифрования сейфа переработана и больше не совместима с данными сейфа из старых версий. Новое имя пакета позволяет обоим версиям сосуществовать и не даёт установке поверх уничтожить старые данные.';

  @override
  String get cl200_notice_3 =>
      'Сначала сделайте резервную копию сами: в старой версии откройте «Сейф → Резервное копирование → Экспорт», затем в новой — «Сейф → Резервное копирование → Импорт».';

  @override
  String get cl200_notice_4 =>
      'Удаляйте старую версию только убедившись, что в новой всё на месте. Файлы, зашифрованные в песочнице, находятся в приватном каталоге приложения и удаляются вместе с ним, поэтому никогда не удаляйте приложение первым.';

  @override
  String get cl200_notice_5 =>
      'Из-за смены имени пакета разрешения, выдаваемые по пакету, например Shizuku, нужно выдать заново в новой версии.';

  @override
  String get cl200_vault => 'Сейф';

  @override
  String get cl200_vault_1 =>
      'Несколько профилей паролей: для каждой папки можно закрепить свой профиль. Шифрование и расшифровка выполняются только на устройстве, мастер-пароль и соль никогда его не покидают.';

  @override
  String get cl200_vault_2 =>
      'Удалённые зашифрованные папки: можно напрямую связать папку rclone crypt в облаке; она расшифровывается на устройстве и показывается обычными именами, аудио и видео воспроизводятся потоком без полной загрузки.';

  @override
  String get cl200_vault_3 =>
      'Шифрование на месте: файлы шифруются там, где лежат, поэтому расположение и структура папок не меняются. В браузере появляется значок замка, а другие приложения видят только зашифрованные имена.';

  @override
  String get cl200_vault_4 =>
      'Справка: значок «Активировано» в правом верхнем углу сейфа заменён кнопкой «Справка», где описаны возможности, основные действия и совместимость.';

  @override
  String get cl200_settings => 'Изменения в настройках';

  @override
  String get cl200_settings_1 =>
      'Раздел «Настройки безопасности», раньше находившийся на главной странице сейфа, перенесён на страницу «Настройки».';

  @override
  String get cl200_fixes => 'Исправления и улучшения';

  @override
  String get cl200_fix_1 =>
      'Исправлено: в браузере все файлы удалённой зашифрованной папки отображались значком неизвестного формата.';

  @override
  String get cl200_fix_2 =>
      'Исправлено: удалённые зашифрованные аудио и видео не воспроизводились потоком, а изображения не отображались; это происходило, когда облако не сообщает размер файла и расшифрованный размер становится равен 0.';

  @override
  String get cl200_fix_3 =>
      'Исправлено: миниатюры не загружались в удалённых зашифрованных папках.';

  @override
  String get cl200_fix_4 =>
      'Улучшена производительность потоковой передачи: убран лишний сетевой запрос на каждый блок, воспроизведение и перемотка удалённых зашифрованных медиафайлов стали заметно плавнее.';

  @override
  String get vault_help => 'Справка';

  @override
  String get vault_help_title => 'Справка по сейфу';

  @override
  String get vault_help_intro =>
      'Сейф использует тот же формат crypt, что и rclone. Шифрование и расшифровка выполняются только на устройстве, ключ никогда его не покидает.';

  @override
  String get vault_help_highlights => 'Основные возможности';

  @override
  String get vault_help_hl1_title => 'Шифрование с нулевым разглашением';

  @override
  String get vault_help_hl1_desc =>
      'Мастер-пароль и соль хранятся только на устройстве, поэтому ни облако, ни третьи лица не могут расшифровать файлы.';

  @override
  String get vault_help_hl2_title => 'Совместимость с rclone и OpenList';

  @override
  String get vault_help_hl2_desc =>
      'Используется тот же формат crypt, поэтому rclone на компьютере расшифрует те же файлы.';

  @override
  String get vault_help_hl3_title => 'Несколько паролей и удалённое чтение';

  @override
  String get vault_help_hl3_desc =>
      'Для каждой папки можно закрепить свой профиль пароля, а удалённые зашифрованные папки доступны для просмотра и воспроизведения без полной загрузки.';

  @override
  String get vault_help_basics => 'Основные действия';

  @override
  String get vault_help_b1_title => '1. Сначала задайте мастер-пароль';

  @override
  String get vault_help_b1_desc =>
      'Задайте мастер-пароль и соль в разделе «Профили паролей» и запомните их; они не связаны с паролем разблокировки сейфа.';

  @override
  String get vault_help_b2_title => '2. Зашифровать файлы';

  @override
  String get vault_help_b2_desc =>
      'Выберите файлы в браузере, нажмите «Зашифровать» и выберите шифрование на месте или в песочнице.';

  @override
  String get vault_help_b3_title => '3. Просмотр и открытие';

  @override
  String get vault_help_b3_desc =>
      'Зашифрованные элементы перечислены в сейфе; нажатие временно расшифровывает их для предпросмотра.';

  @override
  String get vault_help_b4_title => '4. Расшифровать';

  @override
  String get vault_help_b4_desc =>
      'Выберите элемент и нажмите «Расшифровать», чтобы вернуть обычный файл на исходное место.';

  @override
  String get vault_help_b5_title => '5. Резервная копия и восстановление';

  @override
  String get vault_help_b5_desc =>
      'Экспортируйте резервную копию с профилями шифрования в разделе «Резервное копирование» перед удалением приложения.';

  @override
  String get vault_help_compat => 'Совместимость';

  @override
  String get vault_help_c1_title => 'Формат шифрования';

  @override
  String get vault_help_c1_desc =>
      'Содержимое — XSalsa20-Poly1305; имена шифруются через EME и кодируются в base32/base64, при необходимости с суффиксом .bin.';

  @override
  String get vault_help_c2_title => 'Облако и синхронизация';

  @override
  String get vault_help_c2_desc =>
      'Шифротекст синхронизируется любым облаком или инструментом; сервер видит только шифротекст, но не реальные имена.';

  @override
  String get vault_help_c3_title => 'Известные ограничения';

  @override
  String get vault_help_c3_desc =>
      'Зашифрованные имена намного длиннее, слишком длинные могут не обработаться; переименовывайте только в приложении, правка шифрованного имени сделает файл нечитаемым.';

  @override
  String get vault_help_inplace => 'Шифрование на месте';

  @override
  String get vault_help_inplace_intro =>
      'Шифрование на месте шифрует файлы там, где они лежат: содержимое и имя заменяются шифротекстом, файл остаётся в исходной папке и не переносится в приватный каталог сейфа.';

  @override
  String get vault_help_ip1_title => 'Связь с исходной папкой';

  @override
  String get vault_help_ip1_desc =>
      'Расположение и структура папок не меняются; в браузере зашифрованные файлы помечаются значком замка.';

  @override
  String get vault_help_ip2_title => 'Что видят другие приложения';

  @override
  String get vault_help_ip2_desc =>
      'Другие менеджеры и плееры видят лишь бессмысленные шифрованные имена и не могут их открыть — в этом и состоит защита.';

  @override
  String get vault_help_ip3_title => 'Когда применять';

  @override
  String get vault_help_ip3_desc =>
      'Когда нужно сохранить структуру папок и чтобы сторонние облачные приложения продолжали синхронизировать эти файлы.';

  @override
  String get vault_help_ip4_title => 'Риски и советы';

  @override
  String get vault_help_ip4_desc =>
      'Шифрование напрямую заменяет исходный файл, и прерывание может оставить частичные файлы. Сделайте резервную копию и проверьте права на запись при расшифровке.';

  @override
  String get vault_help_notice => 'Замечания';

  @override
  String get vault_help_n1 =>
      'Пароль и соль, уже использованные для шифрования, изменить нельзя; при необходимости создайте новый профиль.';

  @override
  String get vault_help_n2 =>
      'Файлы, зашифрованные в песочнице, хранятся в приватном каталоге приложения и удаляются вместе с ним.';

  @override
  String get vault_help_n3 =>
      'Если мастер-пароль утерян, восстановить зашифрованные файлы невозможно — всегда экспортируйте резервную копию.';

  @override
  String get vault_remote_encrypt => 'Удаленное шифрование';

  @override
  String get vault_import_source_title => 'Выберите источник шифрования';

  @override
  String get vault_import_source_remote => 'Удалённый';

  @override
  String get vault_import_source_remote_desc =>
      'Связать удалённую зашифрованную папку или зашифровать и загрузить локальные файлы';

  @override
  String get vault_link_remote_crypt_desc =>
      'Связать существующую папку rclone crypt на сервере (расшифровка на устройстве)';

  @override
  String get vault_encrypt_upload =>
      'Зашифровать и загрузить на удалённый сервер';

  @override
  String get vault_encrypt_upload_desc =>
      'Выберите локальные файлы, зашифруйте и загрузите на удалённый сервер';

  @override
  String get vault_encrypt_uploading => 'Шифрование и загрузка…';

  @override
  String get vault_encrypt_upload_done => 'Зашифрованная загрузка завершена';

  @override
  String get vault_encrypt_upload_failed => 'Ошибка зашифрованной загрузки';

  @override
  String get crypt_remote_upload => 'Зашифровать и загрузить';

  @override
  String get crypt_remote_download => 'Расшифровать и скачать';

  @override
  String get crypt_remote_downloading => 'Расшифровка и загрузка…';

  @override
  String get crypt_remote_download_done => 'Расшифрованная загрузка завершена';

  @override
  String get crypt_remote_download_failed => 'Ошибка расшифрованной загрузки';

  @override
  String get vault_remote_crypt_open_failed =>
      'Не удалось открыть удалённый зашифрованный файл';

  @override
  String get vault_remote_crypt_unsupported =>
      'Этот тип файла не поддерживается для удалённого зашифрованного потокового воспроизведения';

  @override
  String get vault_link_remote_crypt => 'Связать удалённую зашифрованную папку';

  @override
  String get vault_link_remote_crypt_success =>
      'Удалённая зашифрованная папка связана';

  @override
  String get vault_unlink_remote_crypt => 'Отвязать';

  @override
  String get vault_exporting => 'Экспорт...';

  @override
  String get vault_importing => 'Импорт...';

  @override
  String get vault_importing_backup => 'Импорт резервной копии...';

  @override
  String get vault_restoring => 'Восстановление...';

  @override
  String get vault_decrypting => 'Расшифровка...';

  @override
  String get vault_decrypt_open_progress => 'Расшифровка и открытие...';

  @override
  String get crash_report_saved =>
      'Обнаружено аварийное завершение. Отчёт диагностики сохранён в ZenFile/crash';

  @override
  String get vault_import_backup_confirm =>
      'Импорт перезапишет текущую песочницу и настройки шифрования содержимым резервной копии (пароль разблокировки не изменится). Продолжить?';

  @override
  String vault_load_error(Object error) {
    return 'Ошибка загрузки хранилища: $error';
  }

  @override
  String get vault_restore_folder_hint =>
      'Для папок используйте долгое нажатие → «Восстановить», чтобы увидеть их в исходном месте';

  @override
  String vault_decrypt_open_failed(Object error) {
    return 'Не удалось расшифровать и открыть: $error';
  }

  @override
  String get vault_badge_inplace => 'На месте';

  @override
  String get vault_badge_sandbox => 'Песочница';

  @override
  String get vault_item_folder => 'Папка';

  @override
  String get crypt_need_master_title => 'Не задан мастер-пароль шифрования';

  @override
  String get crypt_need_master_body =>
      'Шифрование на месте и в песочнице используют мастер-пароль из настроек шифрования. Сначала задайте его.';

  @override
  String get crypt_master_banner =>
      'Мастер-пароль и соль здесь используются для шифрования на месте и в песочнице. Обязательно запомните их; они не зависят от пароля разблокировки хранилища.';

  @override
  String get crypt_profile_name => 'Имя шифрования';

  @override
  String get crypt_profile_name_hint => 'например: Работа / Личное';

  @override
  String get crypt_profile_name_required => 'Введите имя шифрования';

  @override
  String get crypt_profile_name_duplicate => 'Такое имя уже существует';

  @override
  String get crypt_profile_title_new => 'Новый профиль шифрования';

  @override
  String get crypt_profile_title_edit => 'Изменить профиль шифрования';

  @override
  String get crypt_profile_section => 'Настройка пароля';

  @override
  String get crypt_profile_add => 'Новый профиль';

  @override
  String get crypt_profile_default => 'По умолчанию';

  @override
  String get crypt_profile_set_default => 'Сделать по умолчанию';

  @override
  String get crypt_profile_set_default_desc =>
      'Файлы без привязанного профиля используют этот';

  @override
  String get crypt_profile_default_done => 'Профиль по умолчанию обновлён';

  @override
  String get crypt_profile_delete_message =>
      'После удаления этого профиля зашифрованные им файлы нельзя будет расшифровать.';

  @override
  String get crypt_profile_empty => 'Профилей шифрования пока нет';

  @override
  String get crypt_profile_action_config => 'Профиль';

  @override
  String get crypt_profile_select_title => 'Выберите профиль шифрования';

  @override
  String get crypt_profile_bound_done => 'Профиль привязан';

  @override
  String get crypt_profile_credential_locked => 'Заблокировано';

  @override
  String get crypt_profile_credential_locked_desc =>
      'Пароль и соль определяют ключ. Изменение сделает зашифрованные файлы нечитаемыми — создайте новый профиль.';

  @override
  String get crypt_profile_suffix_none => 'без суффикса';

  @override
  String get crypt_profile_sandbox_title => 'Сменить профиль песочницы';

  @override
  String get crypt_profile_sandbox_message =>
      'Песочница использует один профиль целиком. После смены другие файлы могут отображаться как шифротекст. Продолжить?';

  @override
  String get crypt_mount_section => 'Зашифрованные расположения';

  @override
  String get crypt_settings_subtitle =>
      'Управление шифрованными папками и точками монтирования';

  @override
  String get crypt_add_mount => 'Добавить шифрованную папку';

  @override
  String get crypt_edit_mount => 'Изменить шифрованную папку';

  @override
  String get crypt_no_mounts_title => 'Нет шифрованных папок';

  @override
  String get crypt_no_mounts_subtitle =>
      'Нажмите кнопку ниже, чтобы добавить первую шифрованную папку';

  @override
  String get crypt_field_name => 'Название';

  @override
  String get crypt_field_name_hint =>
      'Необязательно; если пусто, используется имя папки';

  @override
  String get crypt_field_path => 'Путь к папке';

  @override
  String get crypt_field_path_hint => 'Выберите папку для шифрования';

  @override
  String get crypt_field_password => 'Пароль';

  @override
  String get crypt_field_confirm_password => 'Подтвердите пароль';

  @override
  String get crypt_error_path_required => 'Выберите путь к папке';

  @override
  String get crypt_error_password_required => 'Введите пароль';

  @override
  String get crypt_error_password_short =>
      'Пароль должен содержать не менее 4 символов';

  @override
  String get crypt_error_password_mismatch => 'Пароли не совпадают';

  @override
  String get crypt_section_mode => 'Режим шифрования';

  @override
  String get crypt_mode_inplace => 'Шифрование на месте';

  @override
  String get crypt_mode_inplace_desc =>
      'Файлы остаются на месте, шифруются имена и содержимое';

  @override
  String get crypt_mode_sandbox => 'Шифрование в песочнице';

  @override
  String get crypt_mode_sandbox_desc =>
      'Файлы перемещаются в песочницу; безопаснее, но чуть медленнее';

  @override
  String get crypt_section_advanced => 'Дополнительные параметры';

  @override
  String get crypt_advanced_toggle =>
      'Показать дополнительные параметры шифрования';

  @override
  String get crypt_field_filename_enc => 'Шифрование имён файлов';

  @override
  String get crypt_field_dirname_enc => 'Шифровать имена папок';

  @override
  String get crypt_field_filename_encoding => 'Кодирование имён файлов';

  @override
  String get crypt_field_suffix => 'Суффикс шифрования';

  @override
  String get crypt_field_salt => 'Соль (необязательно)';

  @override
  String get crypt_field_salt_hint => 'Если пусто, создаётся автоматически';

  @override
  String get crypt_action_browse => 'Просмотр';

  @override
  String get crypt_delete_title => 'Удалить шифрованную папку';

  @override
  String crypt_delete_message(Object name) {
    return 'Удалить конфигурацию шифрования для «$name»? Файлы удалены не будут.';
  }

  @override
  String get crypt_filename_enc => 'Имена файлов';

  @override
  String get crypt_share_title => 'Поделиться шифрованной папкой';

  @override
  String get crypt_share_hint =>
      'Отсканируйте QR-код, чтобы импортировать конфигурацию шифрования. Для расшифровки файлов нужен пароль.';

  @override
  String get crypt_action_share => 'Поделиться';

  @override
  String get crypt_share_password_note =>
      'Пароль НЕ включён в QR-код. Передайте его отдельно по защищённому каналу.';

  @override
  String get crypt_action_encrypt => 'Зашифровать сейчас';

  @override
  String get crypt_action_decrypt => 'Расшифровать';

  @override
  String get crypt_encrypt_title => 'Подтверждение шифрования';

  @override
  String get crypt_encrypt_message =>
      'Все файлы и подпапки будут зашифрованы. Другие файловые менеджеры не смогут видеть их содержимое и имена. Продолжить?';

  @override
  String get crypt_encrypting => 'Шифрование...';

  @override
  String get crypt_encrypt_success => 'Шифрование завершено';

  @override
  String crypt_encrypt_failed(Object error) {
    return 'Не удалось зашифровать: $error';
  }

  @override
  String get crypt_decrypt_title => 'Подтверждение расшифровки';

  @override
  String get crypt_decrypt_message =>
      'Все файлы и подпапки будут расшифрованы и вернутся к обычному виду. Продолжить?';

  @override
  String get crypt_decrypting => 'Расшифровка...';

  @override
  String get crypt_decrypt_success => 'Расшифровка завершена';

  @override
  String crypt_decrypt_failed(Object error) {
    return 'Не удалось расшифровать: $error';
  }

  @override
  String get crypt_filename_enc_off => 'Выкл.';

  @override
  String get crypt_filename_enc_standard => 'Стандарт';

  @override
  String get crypt_filename_enc_obfuscate => 'Обфускация';

  @override
  String get crypt_filename_enc_base64 => 'Base64';

  @override
  String get crypt_filename_enc_base32 => 'Base32';

  @override
  String get crypt_filename_enc_base32768 => 'Base32768';

  @override
  String get crypt_dirname_enc_yes => 'Да';

  @override
  String get crypt_dirname_enc_no => 'Нет';

  @override
  String get crypt_params_locked_hint =>
      'Параметры шифрования блокируются после создания. Их изменение делает существующие зашифрованные файлы нечитаемыми: имена на диске были созданы с этими настройками. Создайте новый профиль, если нужны другие параметры.';

  @override
  String get vault_encrypt_new_files => 'Шифровать новые файлы';

  @override
  String get vault_encrypt_new_files_none => 'Нет новых файлов для шифрования';

  @override
  String get vault_encrypt_new_files_done =>
      'Новые файлы зашифрованы и объединены с этой папкой';

  @override
  String get vault_encrypt_files => '+ Зашифровать файлы';

  @override
  String get vault_select_encryption_method => 'Выберите способ шифрования';

  @override
  String get vault_inplace_encrypt => 'Шифрование на месте';

  @override
  String get vault_inplace_encrypt_desc =>
      'Файлы остаются в исходной папке, имена шифруются; в браузере показывается значок 🔐';

  @override
  String get vault_sandbox_encrypt => 'Шифрование в песочнице';

  @override
  String get vault_sandbox_encrypt_desc =>
      'Файлы перемещаются в закрытую папку хранилища, имена скрыты; видны только на странице хранилища';

  @override
  String get vault_need_set_password => 'Сначала задайте мастер-пароль';

  @override
  String get vault_need_set_password_desc =>
      'Сначала настройте мастер-пароль и соль в настройках шифрования, затем можно выполнять шифрование на месте.';

  @override
  String get vault_go_set_password => 'Задать пароль';

  @override
  String get vault_encrypting => 'Шифрование...';

  @override
  String get vault_encrypting_desc =>
      'Шифрование выбранных файлов/папок, подождите...';

  @override
  String vault_inplace_encrypt_done(Object count) {
    return 'Шифрование на месте завершено, зашифровано файлов/папок: $count';
  }

  @override
  String vault_encrypt_failed(Object error) {
    return 'Не удалось зашифровать: $error';
  }

  @override
  String get vault_inplace_section => 'Шифрование на месте';

  @override
  String get vault_open_location => 'Открыть расположение';

  @override
  String get vault_decrypt_action => 'Расшифровать';

  @override
  String get vault_decrypt_confirm_title => 'Расшифровать файл';

  @override
  String vault_decrypt_confirm_desc(Object name) {
    return 'Расшифровать «$name»? После расшифровки файл вернётся к обычному виду.';
  }

  @override
  String get vault_decrypt_success => 'Расшифровка выполнена';

  @override
  String vault_decrypt_failed(Object error) {
    return 'Не удалось расшифровать: $error';
  }

  @override
  String get crypt_set_master_password => 'Задать мастер-пароль шифрования';

  @override
  String get vault_section_unencrypted => 'Незашифрованные файлы';

  @override
  String get vault_section_inplace_files => 'Файлы, зашифрованные на месте';

  @override
  String get vault_section_sandbox_files => 'Файлы, зашифрованные в песочнице';

  @override
  String get vault_import_files => 'Импорт файлов/папок';

  @override
  String get vault_action_encrypt => 'Зашифровать';

  @override
  String vault_import_done(Object enc, Object plain) {
    return 'Импорт завершён: не зашифровано $plain, зашифровано $enc';
  }

  @override
  String vault_import_partial(Object enc, Object failed, Object plain) {
    return 'Импорт завершён: не зашифровано $plain, зашифровано $enc, ошибок $failed';
  }

  @override
  String vault_import_failed_detail(Object error) {
    return 'Ошибка импорта: $error';
  }

  @override
  String get vault_no_files => 'Нет файлов';

  @override
  String get vault_decrypt_password_mismatch =>
      'Настроенный пароль или соль не могут расшифровать этот файл. Введите правильный мастер-пароль и соль.';

  @override
  String get vault_remove_from_list => 'Удалить';

  @override
  String get security_vault_switch_desc => 'Включить функцию личного сейфа';

  @override
  String get security_verify_password_desc =>
      'Введите пароль, чтобы открыть настройки безопасности';

  @override
  String get vault_verify_password_title => 'Подтверждение пароля';

  @override
  String get vault_verify_password_hint => 'Введите пароль безопасности';

  @override
  String get vault_go_security_settings => 'Перейти в настройки безопасности';

  @override
  String get security_settings_subtitle =>
      'Сейф, удалённая защита, защита приложения и разблокировка по отпечатку';

  @override
  String get vault_disabled_hint =>
      'Сейф отключён. Включите его в Настройках → Настройки безопасности';

  @override
  String get security_set_password_desc =>
      'Задайте пароль безопасности для доступа к настройкам безопасности и разблокировки сейфа';

  @override
  String get security_confirm_password =>
      'Введите пароль ещё раз для подтверждения';

  @override
  String get biometric_reason_security_settings =>
      'Подтвердите отпечаток пальца для доступа к настройкам безопасности';

  @override
  String get toolbox_scan => 'Сканировать';

  @override
  String get scan_result_title => 'Результат сканирования';

  @override
  String get scan_copy => 'Копировать';

  @override
  String get scan_copied => 'Скопировано в буфер обмена';

  @override
  String get scan_open_link => 'Открыть ссылку';

  @override
  String get scan_continue => 'Продолжить';

  @override
  String get scan_torch => 'Фонарик';

  @override
  String get scan_switch_camera => 'Сменить камеру';

  @override
  String get scan_camera_error =>
      'Не удалось получить доступ к камере. Проверьте разрешение.';

  @override
  String get scan_hint =>
      'Поместите QR-код/штрихкод в рамку для автоматического сканирования';

  @override
  String get scan_from_gallery => 'Из галереи';

  @override
  String get scan_no_barcode =>
      'На изображении не обнаружен QR-код или штрихкод';

  @override
  String get ui_backup_confirm_title => 'Подтвердить резервное копирование';

  @override
  String ui_backup_confirm_message(String path) {
    return 'Резервная копия будет создана по пути:\n$path\n\nПродолжить?';
  }

  @override
  String get ui_cancel_set_as_home => 'Убрать из домашней';

  @override
  String get ui_unpin => 'Открепить';

  @override
  String get decibel_meter_title => 'Шумомер';

  @override
  String get decibel_meter_current => 'Текущий уровень';

  @override
  String get decibel_meter_verdict => 'Оценка';

  @override
  String get decibel_meter_curve => 'Кривая шума';

  @override
  String get decibel_meter_start => 'Начать';

  @override
  String get decibel_meter_stop => 'Остановить';

  @override
  String get decibel_meter_level_quiet => 'Тихо';

  @override
  String get decibel_meter_level_normal => 'Нормально';

  @override
  String get decibel_meter_level_noisy => 'Шумно';

  @override
  String get decibel_meter_level_very_noisy => 'Очень шумно';

  @override
  String get decibel_meter_level_dangerous => 'Опасно';

  @override
  String get decibel_meter_health_impact => 'Влияние на здоровье';

  @override
  String get decibel_meter_health_safe =>
      'Нормальная среда, безвредно для здоровья.';

  @override
  String get decibel_meter_health_moderate =>
      'Шумно, длительное воздействие может повлиять на слух.';

  @override
  String get decibel_meter_health_harmful =>
      'Очень шумно, длительное воздействие может повредить слух.';

  @override
  String get decibel_meter_health_dangerous =>
      'Опасный уровень, отойдите и защитите слух!';

  @override
  String get decibel_meter_examples => 'Примеры';

  @override
  String get decibel_meter_examples_safe =>
      'Обычный разговор (около 50-60 дБ), тихий офис, гул холодильника.';

  @override
  String get decibel_meter_examples_moderate =>
      'Пылесос (около 70 дБ), оживлённая улица, шумный ресторан.';

  @override
  String get decibel_meter_examples_harmful =>
      'Мотоцикл (около 90 дБ), заводской цех, газонокосилка, оживлённое движение.';

  @override
  String get decibel_meter_examples_dangerous =>
      'Бензопила (около 110 дБ), рок-концерт у сцены, петарды, взлёт самолёта.';

  @override
  String get decibel_meter_perm_denied =>
      'Для измерения окружающего звука требуется разрешение на доступ к микрофону. Включите его в настройках.';

  @override
  String get decibel_meter_perm_title => 'Требуется разрешение на микрофон';

  @override
  String get decibel_meter_perm_settings =>
      'Разрешение на микрофон отклонено навсегда. Включите его для ZenFile в системных настройках и повторите попытку.';

  @override
  String get decibel_meter_perm_open_settings => 'Открыть настройки';

  @override
  String get msg_background_play => 'Фоновое воспроизведение';

  @override
  String get msg_sleep_timer => 'Таймер сна';

  @override
  String get msg_background_play_active =>
      'Фоновое воспроизведение. Управление из уведомления';

  @override
  String get ui_delete_confirm_enabled => 'Подтверждение удаления';

  @override
  String get ui_delete_confirm_subtitle =>
      'Показывать подтверждение перед удалением файлов. Выкл. = удалять сразу.';

  @override
  String ui_delete_more_items(int count) {
    return 'и ещё $count';
  }

  @override
  String get ui_open_with_text_editor => 'Открыть в текстовом редакторе';

  @override
  String get ui_delete_confirm_dont_ask => 'Больше не спрашивать';

  @override
  String get ui_delete_confirm_dont_ask_title =>
      'Отключить подтверждение удаления?';

  @override
  String get ui_delete_confirm_dont_ask_hint =>
      'Файлы будут удаляться без подтверждения. Вернуть его можно в разделе «Общие → Медиа и Действия по Умолчанию → Подтверждение удаления».';

  @override
  String get ui_move_to_recycle_bin => 'Переместить в корзину';

  @override
  String get video_auto_fallback_soft =>
      'Обнаружена проблема аппаратного декодирования. Автоматически переключено на программное.';

  @override
  String get video_vo_compat =>
      'Обнаружена проблема рендеринга видео. Переключено в режим совместимости.';

  @override
  String get audio_opensles_title => 'Режим аудиовыхода (AO)';

  @override
  String get audio_opensles_desc =>
      'Приложения звуковых эффектов (например, RootlessJamesDSP) могут подключаться только к режимам AudioTrack; в OpenSL ES идентификатор сеанса назначает система, поэтому подключиться к нему нельзя. Переключение применяется сразу.';

  @override
  String get ui_transfers => 'Подключения';

  @override
  String get ui_profile => 'Профиль';

  @override
  String get msg_coming_soon => 'Скоро';

  @override
  String get toolbox_text_editor => 'Текстовый редактор';

  @override
  String get ui_video_progress_always_show => 'Всегда показывать прогресс';

  @override
  String get video_playback_info => 'Сведения о воспроизведении';

  @override
  String get video_screenshot => 'Снимок кадра';

  @override
  String get video_screenshot_saved => 'Снимок сохранён в галерею';

  @override
  String get video_screenshot_failed => 'Не удалось сделать снимок';

  @override
  String get ui_image_fit_width => 'По ширине';

  @override
  String get ui_image_fit_height => 'По высоте';

  @override
  String get ui_image_fit_original => 'Оригинальный размер';

  @override
  String get ui_image_fit_mode => 'Режим отображения';

  @override
  String get ui_image_seamless => 'Непрерывный просмотр';

  @override
  String get ui_text_editor_new_file => 'Создать текстовый файл';

  @override
  String get ui_text_editor_import => 'Импортировать текстовый файл';

  @override
  String get ui_bottom_tab_bar => 'Панель навигации';

  @override
  String get ui_nav_bar_settings => 'Настройки панели навигации';

  @override
  String get ui_show_nav_bar => 'Показывать панель навигации';

  @override
  String get ui_nav_bar_opacity => 'Непрозрачность панели навигации';

  @override
  String get ui_nav_bar_opacity_hint =>
      'Ниже — прозрачнее, максимум — полностью непрозрачный';

  @override
  String get ui_nav_bar_opacity_reset => 'Сбросить по умолчанию';

  @override
  String get ui_category_settings => 'Настройки страницы категорий';

  @override
  String get ui_persistent_tab_bar =>
      'Сохранять панель навигации на других страницах';

  @override
  String get ui_pick_bottom_tab => 'Настроить элементы';

  @override
  String get ui_long_press_switch => 'Долгое нажатие — замена';

  @override
  String ui_bottom_tab_slot(Object index) {
    return 'Слот $index';
  }

  @override
  String get ui_bottom_tab_custom_hint =>
      'Элементы внизу можно заменить любым ярлыком';

  @override
  String get app_icon_original => 'Классическая иконка';

  @override
  String get cut_to_clipboard => 'Вырезать в буфер обмена';

  @override
  String get cut_to_other_window => 'Вырезать в другое окно';

  @override
  String get copy_to_clipboard => 'Копировать в буфер обмена';

  @override
  String get copy_to_other_window => 'Копировать в другое окно';

  @override
  String get auto_open_created_folder =>
      'Автоматически открывать созданные папки';

  @override
  String get auto_open_created_folder_desc =>
      'Автоматически входить в папку после её создания';

  @override
  String get paste_keep_clipboard => 'Сохранять буфер обмена после вставки';

  @override
  String get paste_keep_clipboard_desc =>
      'Без отметки буфер обмена очищается после вставки';

  @override
  String get netdisk => 'Облачный диск';

  @override
  String get netdisk_add => 'Добавить облачный диск';

  @override
  String get netdisk_quark => 'Quark';

  @override
  String get netdisk_alipan => 'Aliyun Drive';

  @override
  String get netdisk_logged_in => 'Выполнен вход';

  @override
  String get netdisk_empty => 'Нет облачных дисков';

  @override
  String get netdisk_empty_hint =>
      'Добавьте облачный диск, чтобы просматривать, скачивать и воспроизводить файлы';

  @override
  String get netdisk_login_hint =>
      'Войдите на открывшейся официальной странице; после входа вы вернетесь автоматически';

  @override
  String get netdisk_login_loading => 'Загрузка страницы входа…';

  @override
  String get netdisk_auth_expired => 'Срок входа истёк. Войдите снова';

  @override
  String get netdisk_unsupported =>
      'Данная операция не поддерживается для этого облачного диска';

  @override
  String get share_quick_transfer => 'QR быстрой передачи';

  @override
  String get share_quick_transfer_hint =>
      'Отправить исходные файлы без изменений; показать QR-код для сканирования получателем. Для больших файлов/папок';

  @override
  String get share_normal_share => 'Обычная отправка';

  @override
  String get share_normal_share_hint => 'Поделиться оригиналом без изменений';

  @override
  String get share_safe_share => 'Безопасная отправка';

  @override
  String get share_safe_share_hint =>
      'Удаляет местоположение, данные камеры и метаданные документа; оригинал не изменяется';

  @override
  String get share_nothing_found => 'Не найдено элементов для отправки.';

  @override
  String share_prepare_error(Object error) {
    return 'Ошибка при подготовке файлов: $error';
  }

  @override
  String get share_preparing_title => 'Подготовка к отправке…';

  @override
  String get share_preparing_body => 'Обработка файлов, подождите';

  @override
  String share_safe_unsupported(Object count) {
    return 'Не удалось удалить метаданные у $count файл(ов) (возможно, они зашифрованы) — отправлены как есть';
  }

  @override
  String get ui_ftp_password => 'Пароль FTP';

  @override
  String get ui_ftp_password_required =>
      'Установите пароль, иначе FTP-сервер будет отклонять всех клиентов';

  @override
  String get ui_web_share_password => 'Пароль доступа';

  @override
  String get ui_web_share_password_hint =>
      'Оставьте пустым, чтобы отключить аутентификацию (только доверенная LAN)';

  @override
  String ui_web_share_password_generated(Object password) {
    return 'Автоматически созданный пароль для доступа через интернет: $password';
  }

  @override
  String get ui_web_share_password_required_for_tunnel =>
      'Для общего доступа через интернет требуется пароль доступа';

  @override
  String get crypt_auto_encrypt_section => 'Автоматическая привязка';

  @override
  String get crypt_auto_encrypt_title =>
      'Автоматически связывать локальные зашифрованные файлы';

  @override
  String get crypt_auto_encrypt_desc =>
      'Если включено, при просмотре локальных папок шифрование распознаётся, добавляется в список «Шифрование на месте» в сейфе, а имена сразу отображаются в открытом виде. Если выключено, браузер показывает файлы как есть на диске (зашифрованные файлы отображаются под своими шифроименами, но открываются и расшифровываются нормально); по умолчанию выключено';

  @override
  String crypt_auto_encrypt_watching(Object count) {
    return 'Привязано локальных зашифрованных папок: $count';
  }

  @override
  String get crypt_auto_remote_title =>
      'Автоматически связывать удалённые зашифрованные файлы';

  @override
  String get crypt_auto_remote_desc =>
      'Если включено, при просмотре удалённых папок зашифрованные файлы распознаются и регистрируются, а текущая папка немедленно переключается на отображение открытых имён; позже их можно открыть и расшифровать из сейфа. Если выключено, действуют только вручную связанные удалённые папки шифрования; по умолчанию выключено';

  @override
  String get crypt_auto_assoc_note =>
      'Примечание: оба переключателя принимают решение по уже загруженному списку каталога (без дополнительных сетевых запросов), влияние на производительность минимально. Надёжно определяется только «стандартное» шифрование имён; режим obfuscate по имени определить нельзя.';

  @override
  String get msg_name_invalid_title => 'Недопустимое имя';

  @override
  String get msg_name_invalid_separator =>
      'Имя не может содержать разделители пути, такие как / или \\';

  @override
  String get msg_name_invalid_dot => 'Имя не может быть . или ..';

  @override
  String get msg_name_invalid_chars =>
      'Имя содержит недопустимые символы (управляющие символы или заканчивается точкой)';

  @override
  String get msg_transfer_target_conflict =>
      'Файл или папка с таким именем уже существует; пропущено';

  @override
  String get msg_archive_password_required =>
      'Этот архив зашифрован. Введите пароль';

  @override
  String get msg_archive_password_invalid =>
      'Неверный пароль. Попробуйте снова';

  @override
  String get msg_archive_content_unavailable =>
      'Не удалось прочитать содержимое архива. Возможно, файл повреждён или пароль неверен';

  @override
  String get msg_archive_compress_failed => 'Ошибка сжатия';

  @override
  String get msg_archive_extract_failed => 'Ошибка распаковки';

  @override
  String get msg_extract_target_folder => 'Папка назначения';

  @override
  String get lyric_display => 'Текст песни';

  @override
  String get lyric_mode_off => 'Выкл.';

  @override
  String get lyric_mode_single => 'Одна строка';

  @override
  String get lyric_mode_half => 'Полэкрана';

  @override
  String get lyric_mode_full => 'Полный экран';

  @override
  String get lyric_settings => 'Настройки текста';

  @override
  String get audioSpectrumToggle => 'Визуализация спектра';

  @override
  String get lyric_style_pv => 'Текстовый PV';

  @override
  String get lyric_style_pv_desc =>
      'Огромная строка: буквы влетают и разлетаются, со световыми треками и искрами';

  @override
  String get lyric_style_echo => 'Осколки эха';

  @override
  String get lyric_style_echo_desc =>
      'Закрашенные слова разлетаются полыми осколками, медленно уплывающими';

  @override
  String get lyric_style_drop => 'Падение';

  @override
  String get lyric_style_drop_desc =>
      'Пропетые символы падают сверху и встают на место со вспышкой кольца и искрами; остальные ждут наверху';

  @override
  String get lyric_style_burst => 'Боковой выброс';

  @override
  String get lyric_style_burst_desc =>
      'Символы влетают поочерёдно слева и справа со шлейфом и отскоком; пропетый испускает лучи';

  @override
  String get lyric_style_cube => '3D-вращение';

  @override
  String get lyric_style_cube_desc =>
      'Каждый символ входит, вращаясь вокруг вертикальной оси, с толщиной и тенью; пропетый продолжает вращаться';

  @override
  String get lyric_style_punch => 'Удар';

  @override
  String get lyric_style_punch_desc =>
      'Пропетый символ сжимается с двойного размера на место, взрываясь кольцами ударной волны и линиями скорости';

  @override
  String get lyric_style_wave => 'Волна';

  @override
  String get lyric_style_wave_desc =>
      'Символы колышутся вверх-вниз, а ниже тает зеркальное отражение';

  @override
  String get lyric_style_mixed => 'Микс';

  @override
  String get lyric_style_mixed_desc =>
      'Показывается только поющаяся строка; каждая строка получает случайный полный стиль одного из десяти';

  @override
  String get lyric_color_settings => 'Цвета текста';

  @override
  String get lyric_color_unplayed => 'Не воспроизведено';

  @override
  String get lyric_color_unplayed_desc => 'Ещё не исполненные строки';

  @override
  String get lyric_color_current => 'Сейчас играет';

  @override
  String get lyric_color_current_desc => 'Исполняемый сейчас слог';

  @override
  String get lyric_color_played => 'Воспроизведено';

  @override
  String get lyric_color_played_desc => 'Уже исполненные строки';

  @override
  String get lyric_color_default => 'По умолчанию';

  @override
  String get lyric_color_reset => 'Сбросить';

  @override
  String get lyric_offset => 'Смещение текста';

  @override
  String get lyric_offset_desc =>
      'Сдвиг тайминга всех строк: минус — раньше, плюс — позже';

  @override
  String get lyric_offset_swipe_hint =>
      'Также можно провести пальцем по области текста в плеере: вправо — раньше, влево — позже, затем нажать «Сбросить» для возврата';

  @override
  String get lyric_offset_earlier => 'Раньше';

  @override
  String get lyric_offset_later => 'Позже';

  @override
  String get lyric_offset_scope_current => 'Текущий трек';

  @override
  String get lyric_offset_scope_global => 'Глобально';

  @override
  String get lyric_offset_effective => 'Применяется';

  @override
  String get lyric_offset_reset => 'Сбросить';

  @override
  String get lyric_offset_clear_current => 'Убрать смещение трека';

  @override
  String get lyric_offset_input_title => 'Введите смещение';

  @override
  String get lyric_offset_input_hint => 'Смещение (секунды)';

  @override
  String get ui_bottom_tab_slot_disabled => 'Скрыт';

  @override
  String get ui_settings_general => 'Общие';

  @override
  String get ui_settings_general_desc =>
      'Язык, оформление, дата и время, действия с медиа';

  @override
  String get ui_settings_category_page => 'Страница категорий';

  @override
  String get ui_settings_category_page_desc => 'Макет главного экрана и ярлыки';

  @override
  String get ui_settings_browse_page => 'Страница просмотра';

  @override
  String get ui_settings_browse_page_desc =>
      'Адресная строка, вкладки, перетаскивание и список';

  @override
  String get ui_settings_nav_and_bar => 'Настройки панели навигации';

  @override
  String get ui_settings_nav_and_bar_desc =>
      'Показ, положение, прозрачность и подписи';

  @override
  String get ui_settings_appearance_desc =>
      'Акцентный цвет, значки, шрифт и чёрный режим AMOLED';

  @override
  String get ui_settings_behavior_desc =>
      'Главная страница, режим свайпов и формат времени';

  @override
  String get ui_settings_media_ops_desc =>
      'Миниатюры, открытие файлов и кэш просмотрщиков';

  @override
  String get ui_settings_apk_install_desc =>
      'Тихая установка, сохранение APK и проверка безопасности';

  @override
  String get ui_settings_browser_nav_desc =>
      'Адресная строка, вкладки, разделение экрана и перетаскивание';

  @override
  String get ui_settings_list_layout_desc => 'Счётчики, размеры и кнопки меню';

  @override
  String get ui_clone_feature_title => 'Клонирование приложений';

  @override
  String get ui_clone_feature_desc =>
      'Переупаковывает APK под другим именем пакета, чтобы клон можно было установить вместе с оригиналом и запускать одновременно. Клоны сохраняются в Backups/Apps для ручной установки.';

  @override
  String get ui_clone_menu => 'Клонировать приложение';

  @override
  String get ui_clone_limit_note =>
      'Клон подписывается встроенным ключом, отличным от подписи оригинала; приложения со строгой проверкой подписи (банковские, платёжные) после клонирования могут не работать.';

  @override
  String get ui_clone_count_title => 'Количество клонов';

  @override
  String ui_clone_count_desc(int n) {
    return 'Будет создано $n установочных пакетов с разными именами пакетов. Они сохраняются в Backups/Apps и могут устанавливаться вместе с оригиналом.';
  }

  @override
  String get ui_clone_working => 'Создание клонированного пакета…';

  @override
  String ui_clone_count_progress(int done, int total) {
    return 'Создание клонов ($done/$total)…';
  }

  @override
  String get ui_clone_done_one => 'Клонированный пакет создан';

  @override
  String ui_clone_done_many(int n) {
    return 'Создано клонированных пакетов: $n';
  }

  @override
  String get ui_clone_view => 'Открыть';

  @override
  String get ui_clone_split_unsupported =>
      'Это приложение — разделённый APK (App Bundle), клонирование пока не поддерживается.';

  @override
  String get ui_clone_read_failed =>
      'Не удалось прочитать APK; возможно, файл повреждён.';

  @override
  String ui_clone_failed(String e) {
    return 'Ошибка клонирования: $e';
  }

  @override
  String get ui_clone_list_title => 'Созданные клонированные пакеты';

  @override
  String get ui_clone_list_empty_title => 'Клонированных пакетов пока нет';

  @override
  String get ui_clone_list_empty_desc =>
      'Создавайте через меню «Клонировать приложение» у APK-файла или установленного приложения';

  @override
  String get ui_clone_install => 'Установить';

  @override
  String get ui_clone_share => 'Поделиться';

  @override
  String get ui_clone_delete => 'Удалить';

  @override
  String ui_clone_delete_confirm(String name) {
    return 'Удалить «$name»?';
  }

  @override
  String get ui_clone_deleted => 'Удалено';

  @override
  String get ui_clone_install_failed =>
      'Не удалось установить, установите вручную';

  @override
  String ui_clone_count_item(int n) {
    return 'Создать $n';
  }

  @override
  String ui_clone_saved_ask(String path) {
    return 'Сохранено в $path. Открыть расположение?';
  }

  @override
  String get ui_clone_open_ask => 'Открыть это приложение?';

  @override
  String get ui_clone_hardened_title =>
      'Обнаружено усиление защиты или упаковка приложения';

  @override
  String get ui_clone_hardened_warn =>
      'Это приложение защищено усилением кода (оболочкой, расшифровываемой во время выполнения). Его имя пакета и полномочия провайдера встроены в защищённый код или нативные библиотеки. Клонирование перезаписывает только манифест и ресурсы, поэтому клон можно установить вместе с оригиналом, но во время выполнения он, скорее всего, аварийно завершится или будет работать некорректно.';

  @override
  String get ui_clone_hardened_continue => 'Всё равно клонировать';

  @override
  String get ui_proxy_settings => 'Прокси';

  @override
  String get ui_proxy_direct => 'Напрямую';

  @override
  String get ui_proxy_host => 'Адрес прокси';

  @override
  String get ui_proxy_port => 'Порт прокси';

  @override
  String get ui_proxy_username => 'Имя пользователя прокси';

  @override
  String get ui_proxy_password => 'Пароль прокси';

  @override
  String get ui_proxy_hint =>
      'Подключения туннелируются через прокси SOCKS5 — доступ к серверам в виртуальной интрасети.';

  @override
  String get ui_feedback_title => 'Отправить отзыв';

  @override
  String get ui_crash_dialog_title => 'Обнаружен непредвиденный выход';

  @override
  String get ui_crash_dialog_body =>
      'В прошлый раз приложение завершилось аварийно и был создан диагностический отчёт. Вы можете описать проблему и отправить её разработчику, чтобы помочь нам её найти и исправить.';

  @override
  String get ui_feedback_dialog_body =>
      'Опишите проблему или предложение — они будут отправлены разработчику вместе с информацией об устройстве и журналами диагностики.';

  @override
  String get ui_feedback_hint =>
      'Опишите проблему или предложение (необязательно)';

  @override
  String get ui_feedback_email_label => 'Контактный e-mail (необязательно)';

  @override
  String get ui_feedback_email_hint =>
      'Укажите, чтобы разработчик мог связаться с вами';

  @override
  String ui_crash_attach_logs(int count) {
    return 'Прикрепить журналы диагностики ($count)';
  }

  @override
  String get ui_feedback_send => 'Отправить';

  @override
  String get ui_feedback_later => 'Позже';

  @override
  String get ui_feedback_sent => 'Отзыв отправлен. Спасибо за помощь!';

  @override
  String get ui_feedback_failed =>
      'Не удалось отправить. Проверьте сеть и повторите попытку';

  @override
  String get ui_feedback_no_logs => 'Нет доступных журналов диагностики';

  @override
  String get ui_privacy_policy_title => 'Политика конфиденциальности';

  @override
  String get privacy_intro =>
      'Дата обновления: 2026-10-30\n\nZenFile («Приложение») предоставляется разработчиком l930203811. Мы обрабатываем информацию по принципу минимальной достаточности: Приложение не содержит рекламных или следящих SDK, все операции с файлами выполняются локально на вашем устройстве, и мы никогда не загружаем, не продаём и не передаём содержимое ваших файлов третьим лицам. Пожалуйста, внимательно прочтите эту политику перед использованием:';

  @override
  String get privacy_perm_storage =>
      'Разрешение на хранение (управление всеми файлами / медиафайлы): для просмотра, упорядочивания, передачи и классификации локальных файлов, а также аудио- и видеобиблиотеки. Данные файлов хранятся только на вашем устройстве.';

  @override
  String get privacy_perm_mic =>
      'Разрешение на микрофон: только для шумомера (замер уровня окружающего шума в реальном времени) и визуализатора спектра в аудиоплеере. Приложение не записывает и не сохраняет звук и не отправляет данные микрофона ни на какой сервер.';

  @override
  String get privacy_perm_location =>
      'Разрешение на местоположение (точное до Android 12; ближайшие устройства с Android 13): только для «Быстрой передачи», чтобы находить устройства в локальной сети. Приложение никогда не отслеживает ваше GPS-местоположение и перемещения.';

  @override
  String get privacy_perm_others =>
      'Уведомления: управление фоновым воспроизведением и прогресс передачи; Поверх других окон: тексты песен на рабочем столе; Установка/удаление пакетов: управление приложениями; Доступ ко всем приложениям и статистике использования: управление приложениями и анализ хранилища; Геометки фотографий: только для сортировки медиатеки по месту съёмки.';

  @override
  String get privacy_logs =>
      'Журналы сбоев и диагностики: при аварийном завершении (сбой/нет отклика) на устройстве создаётся отчёт (стек вызовов, модель устройства, версии системы и приложения). Отчёты загружаются только после вашего явного подтверждения (диалог при запуске или «Обратная связь») и используются исключительно для поиска и устранения дефектов. Вы можете отказаться от загрузки и в любой момент удалить локальные отчёты.';

  @override
  String get privacy_local_third =>
      'Хранение данных: все перечисленные данные хранятся локально на устройстве (приватный каталог приложения). Кроме подтверждённых вами отчётов о сбоях, ничего не передаётся на серверы. Сторонние компоненты: приложение интегрирует Tencent Bugly для статистики сбоев, активную только с вашего согласия на загрузку.';

  @override
  String get privacy_rights =>
      'Ваши права: любое разрешение можно отозвать в настройках системы; очистка данных приложения удаляет все локальные записи. Вопросы по политике: через GitHub Issues (github.com/l930203811/ZenFile/issues) или каналы в разделе «Связь и обмен» внутри приложения.\n\nПолитика обновляется вместе с версиями приложения; при существенных изменениях мы повторно запросим согласие при следующем запуске.';

  @override
  String get ui_privacy_agree => 'Согласиться и продолжить';

  @override
  String get ui_privacy_disagree => 'Не соглашаться';

  @override
  String get ui_privacy_read => 'Понятно';

  @override
  String get ui_privacy_exit_title => 'Политика конфиденциальности не принята';

  @override
  String get ui_privacy_exit_body =>
      'Для использования приложения необходимо согласие с Политикой конфиденциальности.';

  @override
  String get ui_privacy_exit_yes => 'Выйти из приложения';

  @override
  String get ui_privacy_exit_no => 'Вернуться к просмотру';

  @override
  String get ui_special_thanks_title => 'Особая благодарность';

  @override
  String get thanks_donors_section => 'Спонсоры';

  @override
  String get thanks_donors_note =>
      'Спасибо следующим друзьям за поддержку и доверие — ваша щедрость — главная мотивация для дальнейшего развития ZenFile:';

  @override
  String get thanks_author_section => 'Первоначальный автор';

  @override
  String get thanks_author_note =>
      'Этот проект разработан на основе NFile — проекта с открытым исходным кодом от Senzme. Спасибо за отличную основу:';

  @override
  String get thanks_icon_section => 'Дизайн иконки';

  @override
  String get thanks_icon_note =>
      'Спасибо пользователю, который разработал иконку приложения — именно с неё начинается первое впечатление о ZenFile:';

  @override
  String get thanks_opensource_section => 'Открытый код';

  @override
  String get thanks_opensource_note =>
      'ZenFile стоит на плечах этих превосходных открытых компонентов (в произвольном порядке):';

  @override
  String get thanks_feedback_section => 'Предложения и отзывы';

  @override
  String get thanks_feedback_note =>
      'Спасибо следующим пользователям за ценные предложения и сообщения об ошибках, сделавшие ZenFile лучше:';

  @override
  String get thanks_github_note =>
      'А также всем, кто сообщал о проблемах через GitHub Issues:';

  @override
  String get dup_files_title => 'Дубликаты файлов';

  @override
  String get dup_files_desc =>
      'Находит файлы с одинаковым содержимым и заранее отмечает старые копии для очистки';

  @override
  String get dup_scan_button => 'Искать дубликаты';

  @override
  String get dup_scanning => 'Поиск дубликатов…';

  @override
  String get dup_none => 'Дубликаты не найдены';

  @override
  String dup_found(int count, String size) {
    return 'Найдено групп дубликатов: $count, можно освободить $size';
  }

  @override
  String get dup_auto_hint =>
      'Старые копии отмечены заранее, самая новая в каждой группе сохраняется; при необходимости измените выбор';

  @override
  String dup_group_count(int count) {
    return 'Одинаковых файлов: $count';
  }

  @override
  String dup_reclaimable(String size) {
    return 'Можно освободить $size';
  }

  @override
  String get dup_keep_label => 'Оставить';

  @override
  String dup_selected(int count) {
    return 'Выбрано файлов: $count';
  }

  @override
  String get dup_clean_button => 'Очистить';

  @override
  String get dup_clean_confirm_title => 'Удалить дубликаты?';

  @override
  String dup_clean_confirm_body(int count, String size) {
    return 'Будет удалено файлов: $count, освободится $size. Отменяемо при включённой корзине, иначе безвозвратно.';
  }

  @override
  String dup_clean_done(int count, String size) {
    return 'Удалено файлов: $count, освобождено $size';
  }

  @override
  String get dup_failed =>
      'Не удалось очистить, проверьте разрешения и повторите';

  @override
  String get smb_share_enum_failed_title =>
      'Не удалось получить список общих ресурсов';

  @override
  String get smb_share_enum_failed_body =>
      'Сервер отклонил запрос списка общих ресурсов (часто на Windows с обычной учётной записью). Можно ввести имя ресурса вручную и подключиться напрямую.';

  @override
  String get smb_share_manual_btn => 'Ввести имя ресурса';

  @override
  String get smb_share_input_title => 'Имя общего ресурса';

  @override
  String get smb_share_input_body =>
      'Введите имя самого ресурса (например, Share, D, Documents) — без IP-адреса и без косых черт.';

  @override
  String get smb_share_input_hint => 'например, Share или D';

  @override
  String get smb_share_input_ok => 'Подключить';

  @override
  String get smb_share_input_cancel => 'Отмена';

  @override
  String docSheetPreviewTruncated(int shown) {
    return 'Лист большой; показаны только первые $shown строк. Нажмите кнопку в правом верхнем углу, чтобы открыть файл во внешнем приложении';
  }

  @override
  String ui_storage_total_free(Object free, Object total) {
    return 'Всего $total, свободно $free';
  }

  @override
  String get path_alias_mapped =>
      'Открыто по сопоставленному стандартному пути';

  @override
  String get path_alias_internal_mapped =>
      'Этот путь находится во внутренней приватной папке другого приложения; открыто сопоставленное представление внешнего каталога (если его там нет, чтение невозможно)';

  @override
  String get ui_category_page_enable => 'Включить страницу категорий';

  @override
  String get ui_category_page_enable_desc =>
      'Если выключено, приложение запускается на странице файлов, а страница категорий не отображается в нижней навигации';

  @override
  String get ui_time_date_off => 'Выключено (скрыть дату и время)';

  @override
  String get cancelling_operation => 'Операция отменяется…';

  @override
  String socks5_imported(String tag) {
    return 'SOCKS5 импортирован: $tag';
  }

  @override
  String get import_sagernet_link_title => 'Импорт ссылки SagerNet / SOCKS5';

  @override
  String get sagernet_link_invalid =>
      'Неверный формат ссылки. Ожидается socks5://user:pass@host:port';

  @override
  String get paste_sagernet_link => 'Вставить ссылку SagerNet (socks5://...)';

  @override
  String get socks5_auth_failed => 'SOCKS5: неверный логин или пароль';

  @override
  String get socks5_proxy_invalid => 'SOCKS5: неверный адрес или порт прокси';

  @override
  String get remote_err_access_denied =>
      'Доступ запрещён: сервер отклонил запрос на доступ к этому каталогу (недостаточно прав доступа к общему ресурсу).';

  @override
  String get editor_toc => 'Оглавление';

  @override
  String get editor_toc_empty => 'Главы не найдены';

  @override
  String get editor_prev_match => 'Предыдущее совпадение';

  @override
  String get editor_next_match => 'Следующее совпадение';

  @override
  String get qt_mode_p2p => 'Wi-Fi Direct';

  @override
  String get qt_mode_lan => 'Локальная сеть';

  @override
  String get qt_lan_discovered_devices => 'Обнаруженные устройства';

  @override
  String get qt_scan_p2p_hint =>
      'Обнаружен код сопряжения Wi-Fi Direct: выполнен переход на страницу Wi-Fi Direct, отсканируйте снова';

  @override
  String get qt_lan_manual_connect => 'Подключить вручную';

  @override
  String get qt_lan_manual_hint =>
      'Введите IP устройства, при необходимости с портом (по умолчанию 8989)';

  @override
  String get qt_lan_favorites => 'Избранное';

  @override
  String get qt_lan_scanning_hint =>
      'Устройства в той же сети Wi-Fi появляются автоматически; для других сетей отсканируйте QR-код или введите IP';

  @override
  String get qt_auto_save => 'Автосохранение';

  @override
  String get qt_auto_save_desc => 'Принимать файлы без подтверждения';

  @override
  String get qt_lan_favorite_hint => 'Долгое нажатие — удалить из избранного';

  @override
  String get qt_lan_connect_failed =>
      'Не удалось подключиться. Проверьте IP и доступность сети';

  @override
  String get qt_pair_code_title => 'Мой код сопряжения';

  @override
  String get qt_pair_code_input_hint => 'Введите 6-значный код сопряжения';

  @override
  String get qt_pair_code_connect => 'Сопряжение и подключение';

  @override
  String get qt_pair_code_not_found =>
      'Устройство не найдено. Убедитесь, что у собеседника открыта вкладка «Локальная сеть» и вы в одной сети';

  @override
  String get qt_pair_code_expires_hint =>
      'Действителен 5 минут, обновляется автоматически';

  @override
  String get audioSourceTitle => 'Аудиоисточники';

  @override
  String get audioSourceSubtitle =>
      'Импорт JS-источников: поиск, воспроизведение и загрузка';

  @override
  String get audioSourceTabSources => 'Источники';

  @override
  String get audioSourceTabSearch => 'Поиск песен онлайн';

  @override
  String get audioSourceImportFile => 'Импорт .js';

  @override
  String get audioSourceImportPaste => 'Вставить скрипт';

  @override
  String get audioSourceLoadExample => 'Загрузить пример';

  @override
  String get audioSourceGuide => 'Спецификация';

  @override
  String get audioSourceGuideBody =>
      'Импорт JS-скриптов по модели событий пользовательских источников LX Music: имя через @name, источники через lx.send(EVENT_NAMES.inited, sources), обработка search / musicUrl / lyric / pic через lx.on(EVENT_NAMES.request, ...), HTTP через lx.request. ZenFile не содержит онлайн-каталогов — законность и точность источников на вашей ответственности.';

  @override
  String get audioSourceNoScripts =>
      'Скрипты ещё не импортированы. Импортируйте .js или загрузите пример';

  @override
  String get audioSourceSelectSource => 'Выбрать источник';

  @override
  String get audioSourceSearchHint => 'Введите ключевые слова';

  @override
  String get audioSourceSearchButton => 'Найти';

  @override
  String get audioSourceNoResults => 'Нет результатов';

  @override
  String get audioSourceDownload => 'Скачать';

  @override
  String get audioSourceDownloading => 'Загрузка';

  @override
  String get audioSourceDownloadDone => 'Сохранено в';

  @override
  String get audioSourcePasteTitle => 'Вставить скрипт источника';

  @override
  String get audioSourcePasteHint => 'Вставьте полный JS-скрипт';

  @override
  String get audioSourceImportUrl => 'Импорт по ссылке';

  @override
  String get audioSourceImportUrlTitle => 'Импорт источника по ссылке';

  @override
  String get audioSourceImportUrlHint =>
      'Введите http(s)-ссылку на скрипт источника';

  @override
  String get audioSourceNeedSource =>
      'Оставьте выбранным хотя бы один источник';

  @override
  String get audioSourceNoSearchSupport =>
      'Выбранные источники не поддерживают поиск (только ссылка на воспроизведение). Выберите источники с поддержкой поиска.';

  @override
  String get audioSourceChipSearchTip =>
      'Поддерживает поиск и ссылку на воспроизведение';

  @override
  String get audioSourceChipUrlOnlyTip => 'Только ссылка на воспроизведение';

  @override
  String get audioSourcePreview => 'Прослушать онлайн';

  @override
  String get audioSourceDownloadDir => 'Папка загрузок';

  @override
  String get audioSourceDownloadDirPick => 'Выбрать каталог загрузок';

  @override
  String get audioSourceDownloadDirReset => 'Сбросить по умолчанию';

  @override
  String get audioSourceSearchEmpty =>
      'Плагин источников ещё не добавлен. Сначала добавьте источники на странице плагина.';

  @override
  String get audioSourceGoAdd => 'Добавить источник';

  @override
  String get sevenz_size_warning =>
      'Создание архивов 7z буферизует сжатые данные в памяти и требует много ОЗУ; оптимизировано для файлов до 600 МБ. Для больших файлов используйте ZIP или TAR.';

  @override
  String get ui_queue_local => 'Локальная музыка';

  @override
  String get ui_queue_online => 'Онлайн-прослушивание';

  @override
  String get ui_queue_new => 'Новый список';

  @override
  String get ui_queue_delete => 'Удалить список';

  @override
  String get ui_queue_rename => 'Переименовать список';

  @override
  String get ui_queue_empty => 'Список пуст';

  @override
  String get ui_queue_name_hint => 'Название списка';

  @override
  String ui_queue_delete_confirm(Object name) {
    return 'Удалить список «$name»?';
  }

  @override
  String get ui_queue_import_songs => 'Импорт из существующих списков';

  @override
  String get ui_queue_add_to => 'Добавить в список';

  @override
  String get ui_queue_added => 'Добавлено в список';

  @override
  String ui_queue_selected_count(Object count) {
    return 'Выбрано: $count';
  }

  @override
  String get ui_file_name_lines => 'Строк в имени файла';

  @override
  String get ui_file_name_lines_1 => '1 строка (компактно)';

  @override
  String get ui_file_name_lines_3 => '3 строки';

  @override
  String get ui_file_name_lines_auto => 'Авто полностью (до 8 строк)';

  @override
  String get dup_settings_title => 'Настройки сканирования';

  @override
  String get dup_scope => 'Область';

  @override
  String get dup_scope_all => 'Всё внутреннее хранилище';

  @override
  String dup_scope_custom(Object count) {
    return 'Свои папки ($count)';
  }

  @override
  String get dup_scope_pick => 'Выбрать папки';

  @override
  String get dup_min_size => 'Минимальный размер';

  @override
  String get dup_ext_filter => 'Фильтр по типу';

  @override
  String get dup_ext_hint => 'напр. .mp4,.mkv,.jpg (пусто = все)';

  @override
  String get dup_exclude_keywords => 'Исключить по ключевым словам пути';

  @override
  String get dup_exclude_hint => 'напр. Android,DCIM/.thumb (через запятую)';

  @override
  String get dup_match_mode => 'Способ сравнения';

  @override
  String get dup_match_strict => 'Полное совпадение содержимого (SHA-256)';

  @override
  String get dup_match_quick => 'Одинаковое имя и размер (быстро)';

  @override
  String get dup_keep_strategy => 'Оставлять по умолчанию';

  @override
  String get dup_keep_newest => 'Новейший';

  @override
  String get dup_keep_oldest => 'Старейший';

  @override
  String get dup_keep_manual => 'Только вручную';

  @override
  String get dup_settings_saved =>
      'Настройки сохранены, повторное сканирование…';

  @override
  String get analyzer_title => 'Анализатор файлов';

  @override
  String get analyzer_desc =>
      'Поиск и очистка крупных файлов, дубликатов, пустых файлов и лишних пакетов';

  @override
  String get analyzer_open_button => 'Начать анализ';

  @override
  String get analyzer_start_scan => 'Начать сканирование';

  @override
  String get analyzer_scope => 'Папки';

  @override
  String get analyzer_scope_all => 'Всё внутреннее хранилище';

  @override
  String analyzer_scope_custom(Object count) {
    return 'Свои папки ($count)';
  }

  @override
  String get analyzer_scope_pick => 'Выбрать папки';

  @override
  String get analyzer_scanning => 'Анализ файлов…';

  @override
  String get analyzer_empty => 'В этой категории файлов не найдено';

  @override
  String analyzer_found(Object count, Object size) {
    return '$count элементов, всего $size';
  }

  @override
  String get analyzer_deselect_all => 'Снять выделение';

  @override
  String get analyzer_delete => 'Очистить выбранное';

  @override
  String analyzer_delete_confirm(Object count, Object size) {
    return 'Удалить $count файлов и освободить $size? При включённой корзине можно отменить.';
  }

  @override
  String analyzer_done(Object count, Object size) {
    return 'Очищено $count элементов, освобождено $size';
  }

  @override
  String get analyzer_sort_size_desc => 'По размеру: по убыванию';

  @override
  String get analyzer_sort_size_asc => 'По размеру: по возрастанию';

  @override
  String get analyzer_sort_name => 'По имени';

  @override
  String get analyzer_sort_date => 'По дате изменения';

  @override
  String get analyzer_dim_large => 'Крупные файлы';

  @override
  String get analyzer_dim_large_threshold => 'Порог';

  @override
  String get analyzer_dim_duplicate => 'Дубликаты';

  @override
  String get analyzer_dim_empty_file => 'Пустые файлы';

  @override
  String get analyzer_dim_empty_folder => 'Пустые папки';

  @override
  String get analyzer_dim_apk => 'Установочные файлы';

  @override
  String get analyzer_dim_archive => 'Архивы';

  @override
  String get analyzer_dim_temp => 'Временные файлы';

  @override
  String get analyzer_dim_similar_image => 'Похожие изображения';

  @override
  String get analyzer_dim_similar_video => 'Похожие видео';

  @override
  String analyzer_similar_group(Object count) {
    return 'Похожая группа ($count)';
  }

  @override
  String get analyzer_similar_hint =>
      'Похоже не значит одинаково — проверьте перед удалением';

  @override
  String get analyzer_rescan => 'Повторить анализ';

  @override
  String analyzer_scanned_files(Object count) {
    return 'Просканировано файлов: $count';
  }

  @override
  String analyzer_delete_folder_confirm(Object count) {
    return 'Удалить $count пустых папок?';
  }
}
