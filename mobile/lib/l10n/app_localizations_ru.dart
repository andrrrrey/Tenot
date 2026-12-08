// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get account => 'Личный кабинет';

  @override
  String get addToListing => 'Добавить в объявление';

  @override
  String aimAtDot(int left) {
    return 'Наведите круг на белую точку · осталось $left';
  }

  @override
  String get allCategories => 'Все категории';

  @override
  String get allCities => 'Все города';

  @override
  String get alreadyInListing => 'Уже есть в объявлении';

  @override
  String get anyMake => 'Любая марка';

  @override
  String get anyModel => 'Любая модель';

  @override
  String get appTitle => 'TENOT';

  @override
  String get avatarHint => 'Перемещайте, масштабируйте и поворачивайте фото';

  @override
  String get basics => 'Основное';

  @override
  String get byEmail => 'По email';

  @override
  String get byPhone => 'По телефону';

  @override
  String callPhone(String phone) {
    return 'Позвонить $phone';
  }

  @override
  String get camera => 'Камера';

  @override
  String get cameraDenied =>
      'Нет доступа к камере. Разрешите его в настройках телефона.';

  @override
  String get cameraOpenFailed => 'Не удалось открыть камеру';

  @override
  String get cameraUnavailable => 'Камера недоступна на этом устройстве';

  @override
  String get cancel => 'Отмена';

  @override
  String get car => 'Автомобиль';

  @override
  String get carMake => 'Марка';

  @override
  String get carMakeFull => 'Марка автомобиля';

  @override
  String get carModel => 'Модель';

  @override
  String get categories => 'Категории';

  @override
  String get category => 'Категория';

  @override
  String get categoryRequired => 'Категория *';

  @override
  String get changeNumber => 'Изменить номер';

  @override
  String get changesSaved => 'Изменения сохранены';

  @override
  String get chatsEmpty =>
      'Диалогов пока нет.\nНапишите продавцу из карточки товара.';

  @override
  String get check360 => 'Проверьте 360°';

  @override
  String get chooseAnother => 'Выбрать другое';

  @override
  String get chooseCategory => 'Выберите категорию';

  @override
  String get chooseCity => 'Выберите город';

  @override
  String get chooseMake => 'Выберите марку';

  @override
  String get chooseModel => 'Выберите модель';

  @override
  String get chooseValue => 'Выберите значение';

  @override
  String get city => 'Город';

  @override
  String get close => 'Закрыть';

  @override
  String continueProgress(int done, int total) {
    return 'Продолжить ($done/$total)';
  }

  @override
  String get cover => 'Обложка';

  @override
  String get delete => 'Удалить';

  @override
  String get deleteInterior => 'Удалить панораму салона';

  @override
  String get deleteInteriorQ => 'Удалить панораму салона?';

  @override
  String get deleteListingQ => 'Удалить объявление?';

  @override
  String deleteListingText(String title) {
    return '«$title» будет удалено без возможности восстановления.';
  }

  @override
  String get deleteSpin => 'Удалить 360°-обзор';

  @override
  String get deleteSpinQ => 'Удалить 360°-обзор?';

  @override
  String get description => 'Описание';

  @override
  String get descriptionHint => 'Состояние, комплектация, особенности';

  @override
  String get descriptionRequired => 'Описание *';

  @override
  String didYouMean(String q) {
    return 'Возможно, вы имели в виду: «$q»';
  }

  @override
  String get done => 'Готово';

  @override
  String get dontTilt => 'Не заваливайте телефон набок';

  @override
  String get draft => 'Черновик';

  @override
  String get draftNote => 'Это черновик — покупатели его пока не видят';

  @override
  String get draftSaved => 'Черновик сохранён';

  @override
  String get edit => 'Редактировать';

  @override
  String get editProfile => 'Редактировать профиль';

  @override
  String get editing => 'Редактирование';

  @override
  String get emptyHere => 'Здесь пока пусто';

  @override
  String get emptyHereText => 'Нажмите «+» внизу, чтобы разместить объявление';

  @override
  String get enterEmail => 'Введите email';

  @override
  String get enterFullPhone => 'Введите номер полностью: +7 и 10 цифр';

  @override
  String get enterPhone => 'Введите номер телефона';

  @override
  String get enterSmsCode => 'Введите код из SMS';

  @override
  String get errNoConnection => 'Нет соединения с сервером';

  @override
  String errRequest(int status) {
    return 'Ошибка запроса ($status)';
  }

  @override
  String errServer(int status) {
    return 'Ошибка сервера ($status)';
  }

  @override
  String get errServerNotResponding => 'Сервер не отвечает';

  @override
  String get errTooManyRequests =>
      'Слишком много запросов, попробуйте чуть позже';

  @override
  String get favoritesEmptyText =>
      'Нажмите на сердечко в объявлении, чтобы сохранить его здесь';

  @override
  String get favoritesEmptyTitle => 'В избранном пока пусто';

  @override
  String fillField(String field) {
    return 'Заполните поле «$field»';
  }

  @override
  String get fillRequired =>
      'Заполните категорию, название (от 3 символов), описание (от 10 символов) и цену';

  @override
  String get fillSomething => 'Заполните хотя бы название, описание или цену';

  @override
  String get filters => 'Фильтры';

  @override
  String get fingerControl => 'Управление пальцем';

  @override
  String get finishEditing => 'Дописать';

  @override
  String foundCount(int count) {
    return 'Найдено: $count';
  }

  @override
  String get framesLabel => 'Кадров:';

  @override
  String get freshListings => 'Свежие объявления';

  @override
  String get from => 'от';

  @override
  String get gallery => 'Галерея';

  @override
  String get getCode => 'Получить код';

  @override
  String getCodeIn(int seconds) {
    return 'Получить код ($seconds с)';
  }

  @override
  String get haveAccount => 'Уже есть аккаунт? Войти';

  @override
  String get hero360Benefit1 => 'Продаются быстрее — авто видно со всех сторон';

  @override
  String get hero360Benefit2 => 'Снять — пара минут прямо в приложении';

  @override
  String get hero360Title1 => 'Объявления с ';

  @override
  String get hero360Title2 => '\nпродаются быстрее';

  @override
  String get heroBadge => 'объявления без лишнего';

  @override
  String get heroCameraLabel =>
      'Камера снимает автомобиль по кругу — панорама 360°';

  @override
  String get heroText =>
      'Размести объявление за минуту или найди нужное — без перегруза и лишних шагов.';

  @override
  String get heroTitle1 => 'Найди или продай\n';

  @override
  String get heroTitle2 => 'быстро';

  @override
  String get heroTitle3 => ' и просто';

  @override
  String get holdStill => 'Замрите на секунду';

  @override
  String get holdVertical => 'Держите телефон вертикально';

  @override
  String get imageOpenFailed =>
      'Не удалось открыть это изображение.\nВыберите другое фото.';

  @override
  String get inactive => 'Снято';

  @override
  String get interior360 => 'Салон 360°';

  @override
  String get interiorDeleted => 'Панорама салона удалена';

  @override
  String get interiorFull => 'Полностью · 28';

  @override
  String get interiorFullHint =>
      'Три круга: по горизонту, вверх и вниз — видно и потолок, и пол. 2–3 минуты.';

  @override
  String get interiorHint =>
      'Сядьте в центр салона (например, между передними сиденьями) и не сдвигайтесь. Поворачивайте только телефон, держа его вертикально, и наводите круг в центре экрана на белые точки — снимки делаются сами. Начинайте, глядя вперёд, по ходу движения.';

  @override
  String get interiorQuick => 'Быстро · 12';

  @override
  String get interiorQuickHint =>
      'Один круг по горизонту, около минуты. Потолок и пол будут затемнены.';

  @override
  String get interiorReadyText => 'Она уже видна в объявлении.';

  @override
  String get interiorReadyTitle => 'Панорама салона готова';

  @override
  String interiorReviewHint(int total) {
    return 'Снято: $total. Проверьте, что снимки резкие и без пальцев в кадре.';
  }

  @override
  String interiorShotsPending(int count) {
    return 'Снимков: $count — склеим после сохранения';
  }

  @override
  String get interiorStitchFailed =>
      'Не удалось склеить панораму — переснимите салон';

  @override
  String get interiorStitching =>
      'Панорама салона склеивается — обычно 1–3 минуты';

  @override
  String get languageLabel => 'Язык интерфейса';

  @override
  String get legalAccountType => 'Кто размещает объявления';

  @override
  String get legalErrBankAccount =>
      'Неверный расчётный счёт (20 цифр; проверьте и БИК)';

  @override
  String get legalErrBankName => 'Укажите банк';

  @override
  String get legalErrBik => 'Неверный БИК: 9 цифр, начинается с 04';

  @override
  String get legalErrCorrAccount =>
      'Неверный корр. счёт (20 цифр, начинается с 301; проверьте и БИК)';

  @override
  String get legalErrEmail => 'Неверный email';

  @override
  String get legalErrInn => 'Неверный ИНН: 10 цифр у компании, 12 — у ИП';

  @override
  String get legalErrKpp => 'Неверный КПП: 9 знаков';

  @override
  String get legalErrLegalAddress => 'Укажите юридический адрес';

  @override
  String get legalErrName => 'Укажите наименование';

  @override
  String get legalErrOgrn =>
      'Неверный ОГРН: 13 цифр у компании, ОГРНИП — 15 у ИП';

  @override
  String get legalFieldBankAccount => 'Расчётный счёт';

  @override
  String get legalFieldBankName => 'Банк';

  @override
  String get legalFieldBik => 'БИК';

  @override
  String get legalFieldCorrAccount => 'Корреспондентский счёт';

  @override
  String get legalFieldEmail => 'Email для счетов';

  @override
  String get legalFieldInn => 'ИНН';

  @override
  String get legalFieldKpp => 'КПП';

  @override
  String get legalFieldLegalAddress => 'Юридический адрес';

  @override
  String get legalFieldName => 'Наименование организации';

  @override
  String get legalFieldNameIp => 'ФИО предпринимателя';

  @override
  String get legalFieldOgrn => 'ОГРН';

  @override
  String get legalFieldOgrnIp => 'ОГРНИП';

  @override
  String get legalFixErrors => 'Проверьте выделенные поля';

  @override
  String get legalInvoiceHint =>
      'Реквизиты видны только вам и используются для выставления счетов. Покупатели увидят лишь тип аккаунта и наименование.';

  @override
  String get legalMenu => 'Компания / ИП: реквизиты';

  @override
  String get legalPersonHint =>
      'Продаёте как компания или ИП? Выберите тип и заполните реквизиты — они понадобятся для выставления счетов.';

  @override
  String get legalSave => 'Сохранить реквизиты';

  @override
  String get legalSaved => 'Реквизиты сохранены';

  @override
  String get legalSwitchedToPerson => 'Аккаунт переведён на частное лицо';

  @override
  String get legalTitle => 'Тип аккаунта и реквизиты';

  @override
  String get legalToPerson => 'Перейти на частное лицо';

  @override
  String get legalToPersonConfirm =>
      'Удалить реквизиты и перейти на частное лицо?';

  @override
  String get legalToPersonHint => 'Реквизиты компании будут удалены.';

  @override
  String get legalTypeCompany => 'Компания';

  @override
  String get legalTypeEntrepreneur => 'ИП';

  @override
  String get legalTypePerson => 'Частное лицо';

  @override
  String get linkOpenFailed => 'Не удалось открыть ссылку';

  @override
  String listingNumber(int id) {
    return 'Объявление #$id';
  }

  @override
  String get listingPublished => 'Объявление опубликовано';

  @override
  String get load360Failed => 'Не удалось загрузить 360°';

  @override
  String get loadFailed => 'Не удалось загрузить';

  @override
  String get loading360 => 'Загружаем 360°…';

  @override
  String loading360Progress(int loaded, int total) {
    return 'Загружаем 360°… $loaded / $total';
  }

  @override
  String get login => 'Вход';

  @override
  String get loginHint => 'Войдите, чтобы размещать объявления';

  @override
  String get logout => 'Выйти';

  @override
  String get max10Files => 'Можно добавить не более 10 файлов';

  @override
  String get min6chars => 'Минимум 6 символов';

  @override
  String get modeTurntable => 'Поворот товара';

  @override
  String get modeWalkAround => 'Обход';

  @override
  String get monthsGenitive =>
      'января|февраля|марта|апреля|мая|июня|июля|августа|сентября|октября|ноября|декабря';

  @override
  String get monthsShort =>
      'янв.|февр.|мар.|апр.|мая|июн.|июл.|авг.|сент.|окт.|нояб.|дек.';

  @override
  String get moveWithPhone => 'Двигать телефоном';

  @override
  String get myListings => 'Мои объявления';

  @override
  String get name => 'Имя';

  @override
  String get nameHint => 'Как к вам обращаться';

  @override
  String get navAdd => 'Добавить';

  @override
  String get navChats => 'Чаты';

  @override
  String get navFavorites => 'Избранное';

  @override
  String get navHome => 'Главная';

  @override
  String get navLogin => 'Войти';

  @override
  String get navProfile => 'Профиль';

  @override
  String get newListing => 'Новое объявление';

  @override
  String get no => 'Нет';

  @override
  String get noAccount => 'Нет аккаунта? Зарегистрироваться';

  @override
  String get noListingsYet => 'Пока нет объявлений';

  @override
  String get noMessages => 'Нет сообщений. Напишите первым!';

  @override
  String get noMicAccess => 'Нет доступа к микрофону';

  @override
  String get nothingFound => 'Ничего не найдено';

  @override
  String get panoramaLoadFailed => 'Не удалось загрузить панораму';

  @override
  String get password => 'Пароль';

  @override
  String get passwordsMismatch => 'Пароли не совпадают';

  @override
  String get pause => 'Пауза';

  @override
  String get phone => 'Телефон';

  @override
  String get phoneAuthHint =>
      'Аккаунт создастся автоматически при первом входе';

  @override
  String get photoProcessFailed => 'Не удалось обработать фото';

  @override
  String get photos => 'Фото';

  @override
  String get photosHint => 'До 10 фото. Первое фото станет обложкой.';

  @override
  String priceFrom(String value) {
    return 'от $value';
  }

  @override
  String get priceRequired => 'Цена, ₽ *';

  @override
  String get priceRub => 'Цена, ₽';

  @override
  String priceTo(String value) {
    return 'до $value';
  }

  @override
  String get profile => 'Профиль';

  @override
  String get profilePhoto => 'Фото профиля';

  @override
  String get profileSaved => 'Профиль сохранён';

  @override
  String get publish => 'Опубликовать';

  @override
  String get publishFailed => 'Не удалось опубликовать';

  @override
  String get publishing => 'Публикуем…';

  @override
  String get recordStartFailed => 'Не удалось начать запись';

  @override
  String recording(String time) {
    return 'Запись $time';
  }

  @override
  String get region => 'Регион';

  @override
  String get registerHint => 'Создайте аккаунт, чтобы размещать объявления';

  @override
  String get registration => 'Регистрация';

  @override
  String get remove => 'Убрать';

  @override
  String get repeatPassword => 'Повторите пароль';

  @override
  String get republish => 'Опубликовать снова';

  @override
  String resendIn(int seconds) {
    return 'Повторно через $seconds с';
  }

  @override
  String get reset => 'Сбросить';

  @override
  String get reshoot => 'Переснять';

  @override
  String get reshootInterior => 'Переснять салон 360°';

  @override
  String get reshootLast => 'Переснять последний';

  @override
  String get reshootSpin => 'Переснять 360°-обзор';

  @override
  String get retry => 'Повторить';

  @override
  String get rotate => 'Повернуть';

  @override
  String get save => 'Сохранить';

  @override
  String get saveChanges => 'Сохранить изменения';

  @override
  String get saveDraft => 'Сохранить черновик';

  @override
  String get saving => 'Сохраняем…';

  @override
  String get savingListing => 'Сохраняем объявление...';

  @override
  String get searchHint => 'Поиск...';

  @override
  String get seller => 'Продавец';

  @override
  String get send => 'Отправить';

  @override
  String get sendAgain => 'Отправить снова';

  @override
  String get sendError => 'Ошибка отправки';

  @override
  String get sendToStitch => 'Отправить на склейку';

  @override
  String get sendingToStitch => 'Отправляем на склейку…';

  @override
  String get settings => 'Настройки';

  @override
  String get shoot360 => 'Съёмка 360°';

  @override
  String get shootInterior => 'Снять салон 360°';

  @override
  String get shootSpin => 'Снять 360°-обзор';

  @override
  String get shooting => 'Снимаем…';

  @override
  String get showListings => 'Показать объявления';

  @override
  String get showPhone => 'Показать телефон';

  @override
  String get signUp => 'Зарегистрироваться';

  @override
  String get slower => 'Медленнее';

  @override
  String get smsCode => 'Код из SMS';

  @override
  String get specs => 'Характеристики';

  @override
  String get spin360 => '360°-обзор';

  @override
  String get spinAdded => '360°-обзор добавлен';

  @override
  String get spinDeleted => '360°-обзор удалён';

  @override
  String spinFramesPending(int count) {
    return 'Снято кадров: $count — загрузится при сохранении';
  }

  @override
  String get spinHintCar =>
      'Обойдите автомобиль по кругу с камерой и снимите салон изнутри — покупатели смогут осмотреть его со всех сторон.';

  @override
  String get spinHintGood => 'Отлично, продолжайте обход';

  @override
  String get spinHintItem =>
      'Обойдите предмет по кругу с камерой — покупатели смогут покрутить его и осмотреть со всех сторон.';

  @override
  String get spinHintRotate => 'Медленно поворачивайте объект';

  @override
  String get spinHintStart =>
      'Медленно обходите объект, держа его в центре кадра';

  @override
  String spinReviewHint(int total) {
    return 'Снято кадров: $total. Проведите по изображению, чтобы проверить вращение. Если объект «прыгает» или уходит из кадра — лучше переснять.';
  }

  @override
  String get startOver => 'Заново';

  @override
  String get startShooting => 'Начать съёмку';

  @override
  String get stitchFailed => 'Не удалось склеить панораму';

  @override
  String get stitchFailedTitle => 'Не получилось склеить';

  @override
  String get stitchingText =>
      'Обычно 1–3 минуты. Можно закрыть этот экран — панорама появится в объявлении сама.';

  @override
  String get stitchingTitle => 'Склеиваем панораму';

  @override
  String get swipeToRotate => '⟵ Проведите, чтобы повернуть ⟶';

  @override
  String get tabActive => 'Активные';

  @override
  String get tabArchived => 'Снятые';

  @override
  String get tabDrafts => 'Черновики';

  @override
  String get titleHint => 'Например, iPhone 13 128 ГБ';

  @override
  String get titleRequired => 'Название *';

  @override
  String get to => 'до';

  @override
  String get toListing => 'К объявлению';

  @override
  String get today => 'Сегодня';

  @override
  String get tourAddPlan => 'Добавить план';

  @override
  String get tourAddRoom => 'Добавить комнату';

  @override
  String get tourAfterSave =>
      'Недвижимость: план и 360°-панорамы комнат добавляются после сохранения — кнопкой «План и 360° комнат» на странице объявления.';

  @override
  String get tourDeletePlan => 'Удалить план';

  @override
  String get tourDeletePlanQ =>
      'Удалить план? Комнаты останутся, но точки на этом плане пропадут.';

  @override
  String get tourEdit => 'План и 360° комнат';

  @override
  String get tourEditIntro =>
      'Загрузите план квартиры или дома и панорамы комнат: готовую сферическую панораму 2:1 (360°-камера, «Фотосфера») или снимите комнату прямо здесь. Затем поставьте комнаты на план.';

  @override
  String get tourHint => 'Нажмите на точку на плане, чтобы осмотреть комнату';

  @override
  String get tourNext => 'Следующая';

  @override
  String get tourNoRooms => 'Комнат пока нет';

  @override
  String get tourOnPlan => 'на плане';

  @override
  String tourPlanN(int n) {
    return 'План $n';
  }

  @override
  String get tourPlanTitle => 'Название плана';

  @override
  String get tourPrev => 'Предыдущая';

  @override
  String get tourRoomCaptureHint =>
      'Встаньте в центр комнаты и не сдвигайтесь. Поворачивайте только телефон, держа его вертикально, и наводите круг в центре экрана на белые точки — снимки делаются сами.';

  @override
  String tourRoomDeleteQ(String name) {
    return 'Удалить комнату «$name»?';
  }

  @override
  String get tourRoomEmpty => 'Нет панорамы';

  @override
  String get tourRoomFailed => 'Ошибка склейки';

  @override
  String get tourRoomName => 'Название комнаты';

  @override
  String get tourRoomPanorama => 'Панорама комнаты';

  @override
  String get tourRoomPlace => 'Поставить на план';

  @override
  String tourRoomPlacing(String name) {
    return 'Коснитесь плана, где находится «$name»';
  }

  @override
  String get tourRoomProcessing => 'Склеивается…';

  @override
  String get tourRoomReady => 'Готово';

  @override
  String get tourRoomReadyTitle => 'Панорама комнаты готова';

  @override
  String get tourRoomRename => 'Переименовать';

  @override
  String get tourRoomShoot => 'Снять';

  @override
  String get tourRoomUnplace => 'Убрать с плана';

  @override
  String get tourRoomUpload => 'Загрузить панораму';

  @override
  String get tourTitle => 'План и 360° по комнатам';

  @override
  String get translateError => 'Не удалось перевести. Попробуйте позже.';

  @override
  String get translateLoading => 'Переводим…';

  @override
  String get translateMachineNote => 'Машинный перевод';

  @override
  String get translateShowOriginal => 'Показать оригинал';

  @override
  String get translateToEnglish => 'Перевести на английский';

  @override
  String get translateToRussian => 'Перевести на русский';

  @override
  String get tryChangeQuery => 'Попробуйте изменить запрос или фильтры';

  @override
  String get turntableHint =>
      'Закрепите телефон неподвижно. Ставьте товар на стол и медленно поворачивайте — кадр снимается каждые 1,5 секунды. Удобно на поворотном столике.';

  @override
  String get unpublish => 'Снять с публикации';

  @override
  String get unpublished => 'Снято с публикации';

  @override
  String get uploadingInterior => 'Загружаем салон 360°...';

  @override
  String uploadingInteriorProgress(int n, int total) {
    return 'Загружаем салон 360°: $n из $total...';
  }

  @override
  String uploadingPhoto(int n, int total) {
    return 'Загружаем фото $n из $total...';
  }

  @override
  String uploadingProgress(int sent, int total) {
    return 'Загружаем $sent из $total…';
  }

  @override
  String get uploadingSpin => 'Загружаем 360°-обзор...';

  @override
  String uploadingSpinProgress(int n, int total) {
    return 'Загружаем 360°-обзор: $n из $total...';
  }

  @override
  String get user => 'Пользователь';

  @override
  String get video => 'Видео';

  @override
  String get view360 => 'Смотреть 360°';

  @override
  String get view360Interior => 'Осмотреть салон 360°';

  @override
  String get viewAllListings => 'Посмотреть все объявления';

  @override
  String get voiceMessage => 'Голосовое сообщение';

  @override
  String get voicePlayFailed => 'Не удалось воспроизвести голосовое сообщение';

  @override
  String get voiceSendError => 'Ошибка отправки голосового';

  @override
  String get walkAroundHint =>
      'Встаньте в 2–3 м от машины. Держите телефон горизонтально на уровне груди и медленно обойдите её по кругу, не отрывая от центра кадра. Кадры снимаются автоматически.';

  @override
  String withInteriorStitching(String msg) {
    return '$msg. Панорама салона склеивается — обычно 1–3 минуты';
  }

  @override
  String get writeMessage => 'Написать сообщение...';

  @override
  String get writeToChat => 'Написать в чат';

  @override
  String get wrongEmailOrPassword => 'Неверный email или пароль';

  @override
  String get yearFrom => 'с';

  @override
  String get yearHint => 'Например, 2015';

  @override
  String get yearOfManufacture => 'Год выпуска';

  @override
  String yearShort(int year) {
    return '$year г.';
  }

  @override
  String get yearTo => 'по';

  @override
  String get yearsToPresent => 'н.в.';

  @override
  String get yes => 'Да';

  @override
  String get yesterday => 'Вчера';

  @override
  String get youPrefix => 'Вы: ';

  @override
  String get yourListing => 'Это ваше объявление';

  @override
  String get zoomIn => 'Увеличить';

  @override
  String get zoomOut => 'Уменьшить';

  @override
  String get accountBlocked => 'Ваш аккаунт заблокирован администрацией.';

  @override
  String accountBlockedReason(String reason) {
    return 'Ваш аккаунт заблокирован администрацией. Причина: $reason';
  }

  @override
  String get verifiedSeller => 'Проверенный продавец';

  @override
  String get captchaTitle => 'Подтвердите, что вы не робот';

  @override
  String get captchaText =>
      'С вашего адреса открыто слишком много объявлений. Пройдите проверку, чтобы продолжить.';

  @override
  String get captchaFakeButton => 'Я не робот';

  @override
  String get captchaFailed => 'Проверка не пройдена, попробуйте ещё раз';

  @override
  String get captchaLoadError =>
      'Не удалось загрузить капчу. Проверьте соединение и попробуйте ещё раз.';

  @override
  String get carGuideTitle => 'Как снимать салон';

  @override
  String get carGuideIntro =>
      'Снимайте из одной точки: откройте водительскую дверь, просуньте телефон в салон и держите его над центром переднего ряда — между сиденьями, на уровне подголовников. Не сдвигайте телефон, только поворачивайте его, держа вертикально.';

  @override
  String get carGuideStart =>
      'Наведите телефон прямо вперёд, на центр лобового стекла, и нажмите «Начать». Дальше наводите круг на белую точку — снимки делаются сами, шаг за шагом:';

  @override
  String get carStepDriverSeat => 'Водительское сиденье';

  @override
  String get carStepDriverSeatHint =>
      'Поверните телефон к водительскому сиденью и наклоните вниз';

  @override
  String get carStepDashboard => 'Панель приборов';

  @override
  String get carStepDashboardHint => 'Наведите на приборы и руль';

  @override
  String get carStepGearbox => 'Коробка передач';

  @override
  String get carStepGearboxHint =>
      'Опустите телефон к селектору КПП между сиденьями';

  @override
  String get carStepWindshield => 'Лобовое стекло';

  @override
  String get carStepWindshieldHint => 'Поднимите телефон на лобовое стекло';

  @override
  String get carStepRoof => 'Крыша';

  @override
  String get carStepRoofHint => 'Плавно ведите телефон вверх, на потолок';

  @override
  String get carStepAround => 'Салон 360°';

  @override
  String get carStepAroundHint =>
      'Медленно поворачивайте телефон по кругу: двери, задний ряд, потолок и пол';

  @override
  String carStepOf(int n, int total) {
    return 'Шаг $n из $total';
  }

  @override
  String get wheelLeft => 'Руль слева';

  @override
  String get wheelRight => 'Руль справа';

  @override
  String get carGuideHelp => 'Как снимать';

  @override
  String get panoramaTour => 'Экскурсия';

  @override
  String get panoramaTourStop => 'Стоп';

  @override
  String get cat360Title => 'Объявления 360°';

  @override
  String get cat360Subtitle => 'Товары, авто и недвижимость с круговым обзором, панорамой салона или виртуальным туром';

  @override
  String get cat360Kind => 'Тип обзора';

  @override
  String get cat360KindAll => 'Любой';

  @override
  String get cat360KindSpin => 'Круговой обзор 360°';

  @override
  String get cat360KindInterior => 'Панорама салона';

  @override
  String get cat360KindTour => 'Виртуальный тур';

  @override
  String get sortBy => 'Сортировка';

  @override
  String get sortRelevance => 'По релевантности';

  @override
  String get sortCheap => 'Сначала дешевле';

  @override
  String get sortExpensive => 'Сначала дороже';

  @override
  String get sortNew => 'По дате';
}
