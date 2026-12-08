import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
  ];

  /// No description provided for @account.
  ///
  /// In ru, this message translates to:
  /// **'Личный кабинет'**
  String get account;

  /// No description provided for @addToListing.
  ///
  /// In ru, this message translates to:
  /// **'Добавить в объявление'**
  String get addToListing;

  /// No description provided for @aimAtDot.
  ///
  /// In ru, this message translates to:
  /// **'Наведите круг на белую точку · осталось {left}'**
  String aimAtDot(int left);

  /// No description provided for @allCategories.
  ///
  /// In ru, this message translates to:
  /// **'Все категории'**
  String get allCategories;

  /// No description provided for @allCities.
  ///
  /// In ru, this message translates to:
  /// **'Все города'**
  String get allCities;

  /// No description provided for @alreadyInListing.
  ///
  /// In ru, this message translates to:
  /// **'Уже есть в объявлении'**
  String get alreadyInListing;

  /// No description provided for @anyMake.
  ///
  /// In ru, this message translates to:
  /// **'Любая марка'**
  String get anyMake;

  /// No description provided for @anyModel.
  ///
  /// In ru, this message translates to:
  /// **'Любая модель'**
  String get anyModel;

  /// No description provided for @appTitle.
  ///
  /// In ru, this message translates to:
  /// **'TENOT'**
  String get appTitle;

  /// No description provided for @avatarHint.
  ///
  /// In ru, this message translates to:
  /// **'Перемещайте, масштабируйте и поворачивайте фото'**
  String get avatarHint;

  /// No description provided for @basics.
  ///
  /// In ru, this message translates to:
  /// **'Основное'**
  String get basics;

  /// No description provided for @byEmail.
  ///
  /// In ru, this message translates to:
  /// **'По email'**
  String get byEmail;

  /// No description provided for @byPhone.
  ///
  /// In ru, this message translates to:
  /// **'По телефону'**
  String get byPhone;

  /// No description provided for @callPhone.
  ///
  /// In ru, this message translates to:
  /// **'Позвонить {phone}'**
  String callPhone(String phone);

  /// No description provided for @camera.
  ///
  /// In ru, this message translates to:
  /// **'Камера'**
  String get camera;

  /// No description provided for @cameraDenied.
  ///
  /// In ru, this message translates to:
  /// **'Нет доступа к камере. Разрешите его в настройках телефона.'**
  String get cameraDenied;

  /// No description provided for @cameraOpenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть камеру'**
  String get cameraOpenFailed;

  /// No description provided for @cameraUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Камера недоступна на этом устройстве'**
  String get cameraUnavailable;

  /// No description provided for @cancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get cancel;

  /// No description provided for @car.
  ///
  /// In ru, this message translates to:
  /// **'Автомобиль'**
  String get car;

  /// No description provided for @carMake.
  ///
  /// In ru, this message translates to:
  /// **'Марка'**
  String get carMake;

  /// No description provided for @carMakeFull.
  ///
  /// In ru, this message translates to:
  /// **'Марка автомобиля'**
  String get carMakeFull;

  /// No description provided for @carModel.
  ///
  /// In ru, this message translates to:
  /// **'Модель'**
  String get carModel;

  /// No description provided for @categories.
  ///
  /// In ru, this message translates to:
  /// **'Категории'**
  String get categories;

  /// No description provided for @category.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get category;

  /// No description provided for @categoryRequired.
  ///
  /// In ru, this message translates to:
  /// **'Категория *'**
  String get categoryRequired;

  /// No description provided for @changeNumber.
  ///
  /// In ru, this message translates to:
  /// **'Изменить номер'**
  String get changeNumber;

  /// No description provided for @changesSaved.
  ///
  /// In ru, this message translates to:
  /// **'Изменения сохранены'**
  String get changesSaved;

  /// No description provided for @chatsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Диалогов пока нет.\nНапишите продавцу из карточки товара.'**
  String get chatsEmpty;

  /// No description provided for @check360.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте 360°'**
  String get check360;

  /// No description provided for @chooseAnother.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать другое'**
  String get chooseAnother;

  /// No description provided for @chooseCategory.
  ///
  /// In ru, this message translates to:
  /// **'Выберите категорию'**
  String get chooseCategory;

  /// No description provided for @chooseCity.
  ///
  /// In ru, this message translates to:
  /// **'Выберите город'**
  String get chooseCity;

  /// No description provided for @chooseMake.
  ///
  /// In ru, this message translates to:
  /// **'Выберите марку'**
  String get chooseMake;

  /// No description provided for @chooseModel.
  ///
  /// In ru, this message translates to:
  /// **'Выберите модель'**
  String get chooseModel;

  /// No description provided for @chooseValue.
  ///
  /// In ru, this message translates to:
  /// **'Выберите значение'**
  String get chooseValue;

  /// No description provided for @city.
  ///
  /// In ru, this message translates to:
  /// **'Город'**
  String get city;

  /// No description provided for @close.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get close;

  /// No description provided for @continueProgress.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить ({done}/{total})'**
  String continueProgress(int done, int total);

  /// No description provided for @cover.
  ///
  /// In ru, this message translates to:
  /// **'Обложка'**
  String get cover;

  /// No description provided for @delete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get delete;

  /// No description provided for @deleteInterior.
  ///
  /// In ru, this message translates to:
  /// **'Удалить панораму салона'**
  String get deleteInterior;

  /// No description provided for @deleteInteriorQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить панораму салона?'**
  String get deleteInteriorQ;

  /// No description provided for @deleteListingQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить объявление?'**
  String get deleteListingQ;

  /// No description provided for @deleteListingText.
  ///
  /// In ru, this message translates to:
  /// **'«{title}» будет удалено без возможности восстановления.'**
  String deleteListingText(String title);

  /// No description provided for @deleteSpin.
  ///
  /// In ru, this message translates to:
  /// **'Удалить 360°-обзор'**
  String get deleteSpin;

  /// No description provided for @deleteSpinQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить 360°-обзор?'**
  String get deleteSpinQ;

  /// No description provided for @description.
  ///
  /// In ru, this message translates to:
  /// **'Описание'**
  String get description;

  /// No description provided for @descriptionHint.
  ///
  /// In ru, this message translates to:
  /// **'Состояние, комплектация, особенности'**
  String get descriptionHint;

  /// No description provided for @descriptionRequired.
  ///
  /// In ru, this message translates to:
  /// **'Описание *'**
  String get descriptionRequired;

  /// No description provided for @didYouMean.
  ///
  /// In ru, this message translates to:
  /// **'Возможно, вы имели в виду: «{q}»'**
  String didYouMean(String q);

  /// No description provided for @done.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get done;

  /// No description provided for @dontTilt.
  ///
  /// In ru, this message translates to:
  /// **'Не заваливайте телефон набок'**
  String get dontTilt;

  /// No description provided for @draft.
  ///
  /// In ru, this message translates to:
  /// **'Черновик'**
  String get draft;

  /// No description provided for @draftNote.
  ///
  /// In ru, this message translates to:
  /// **'Это черновик — покупатели его пока не видят'**
  String get draftNote;

  /// No description provided for @draftSaved.
  ///
  /// In ru, this message translates to:
  /// **'Черновик сохранён'**
  String get draftSaved;

  /// No description provided for @edit.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать'**
  String get edit;

  /// No description provided for @editProfile.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать профиль'**
  String get editProfile;

  /// No description provided for @editing.
  ///
  /// In ru, this message translates to:
  /// **'Редактирование'**
  String get editing;

  /// No description provided for @emptyHere.
  ///
  /// In ru, this message translates to:
  /// **'Здесь пока пусто'**
  String get emptyHere;

  /// No description provided for @emptyHereText.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите «+» внизу, чтобы разместить объявление'**
  String get emptyHereText;

  /// No description provided for @enterEmail.
  ///
  /// In ru, this message translates to:
  /// **'Введите email'**
  String get enterEmail;

  /// No description provided for @enterFullPhone.
  ///
  /// In ru, this message translates to:
  /// **'Введите номер полностью: +7 и 10 цифр'**
  String get enterFullPhone;

  /// No description provided for @enterPhone.
  ///
  /// In ru, this message translates to:
  /// **'Введите номер телефона'**
  String get enterPhone;

  /// No description provided for @enterSmsCode.
  ///
  /// In ru, this message translates to:
  /// **'Введите код из SMS'**
  String get enterSmsCode;

  /// No description provided for @errNoConnection.
  ///
  /// In ru, this message translates to:
  /// **'Нет соединения с сервером'**
  String get errNoConnection;

  /// No description provided for @errRequest.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка запроса ({status})'**
  String errRequest(int status);

  /// No description provided for @errServer.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка сервера ({status})'**
  String errServer(int status);

  /// No description provided for @errServerNotResponding.
  ///
  /// In ru, this message translates to:
  /// **'Сервер не отвечает'**
  String get errServerNotResponding;

  /// No description provided for @errTooManyRequests.
  ///
  /// In ru, this message translates to:
  /// **'Слишком много запросов, попробуйте чуть позже'**
  String get errTooManyRequests;

  /// No description provided for @favoritesEmptyText.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите на сердечко в объявлении, чтобы сохранить его здесь'**
  String get favoritesEmptyText;

  /// No description provided for @favoritesEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'В избранном пока пусто'**
  String get favoritesEmptyTitle;

  /// No description provided for @fillField.
  ///
  /// In ru, this message translates to:
  /// **'Заполните поле «{field}»'**
  String fillField(String field);

  /// No description provided for @fillRequired.
  ///
  /// In ru, this message translates to:
  /// **'Заполните категорию, название (от 3 символов), описание (от 10 символов) и цену'**
  String get fillRequired;

  /// No description provided for @fillSomething.
  ///
  /// In ru, this message translates to:
  /// **'Заполните хотя бы название, описание или цену'**
  String get fillSomething;

  /// No description provided for @filters.
  ///
  /// In ru, this message translates to:
  /// **'Фильтры'**
  String get filters;

  /// No description provided for @fingerControl.
  ///
  /// In ru, this message translates to:
  /// **'Управление пальцем'**
  String get fingerControl;

  /// No description provided for @finishEditing.
  ///
  /// In ru, this message translates to:
  /// **'Дописать'**
  String get finishEditing;

  /// No description provided for @foundCount.
  ///
  /// In ru, this message translates to:
  /// **'Найдено: {count}'**
  String foundCount(int count);

  /// No description provided for @framesLabel.
  ///
  /// In ru, this message translates to:
  /// **'Кадров:'**
  String get framesLabel;

  /// No description provided for @freshListings.
  ///
  /// In ru, this message translates to:
  /// **'Свежие объявления'**
  String get freshListings;

  /// No description provided for @from.
  ///
  /// In ru, this message translates to:
  /// **'от'**
  String get from;

  /// No description provided for @gallery.
  ///
  /// In ru, this message translates to:
  /// **'Галерея'**
  String get gallery;

  /// No description provided for @getCode.
  ///
  /// In ru, this message translates to:
  /// **'Получить код'**
  String get getCode;

  /// No description provided for @getCodeIn.
  ///
  /// In ru, this message translates to:
  /// **'Получить код ({seconds} с)'**
  String getCodeIn(int seconds);

  /// No description provided for @haveAccount.
  ///
  /// In ru, this message translates to:
  /// **'Уже есть аккаунт? Войти'**
  String get haveAccount;

  /// No description provided for @hero360Benefit1.
  ///
  /// In ru, this message translates to:
  /// **'Продаются быстрее — авто видно со всех сторон'**
  String get hero360Benefit1;

  /// No description provided for @hero360Benefit2.
  ///
  /// In ru, this message translates to:
  /// **'Снять — пара минут прямо в приложении'**
  String get hero360Benefit2;

  /// No description provided for @hero360Title1.
  ///
  /// In ru, this message translates to:
  /// **'Объявления с '**
  String get hero360Title1;

  /// No description provided for @hero360Title2.
  ///
  /// In ru, this message translates to:
  /// **'\nпродаются быстрее'**
  String get hero360Title2;

  /// No description provided for @heroBadge.
  ///
  /// In ru, this message translates to:
  /// **'объявления без лишнего'**
  String get heroBadge;

  /// No description provided for @heroCameraLabel.
  ///
  /// In ru, this message translates to:
  /// **'Камера снимает автомобиль по кругу — панорама 360°'**
  String get heroCameraLabel;

  /// No description provided for @heroText.
  ///
  /// In ru, this message translates to:
  /// **'Размести объявление за минуту или найди нужное — без перегруза и лишних шагов.'**
  String get heroText;

  /// No description provided for @heroTitle1.
  ///
  /// In ru, this message translates to:
  /// **'Найди или продай\n'**
  String get heroTitle1;

  /// No description provided for @heroTitle2.
  ///
  /// In ru, this message translates to:
  /// **'быстро'**
  String get heroTitle2;

  /// No description provided for @heroTitle3.
  ///
  /// In ru, this message translates to:
  /// **' и просто'**
  String get heroTitle3;

  /// No description provided for @holdStill.
  ///
  /// In ru, this message translates to:
  /// **'Замрите на секунду'**
  String get holdStill;

  /// No description provided for @holdVertical.
  ///
  /// In ru, this message translates to:
  /// **'Держите телефон вертикально'**
  String get holdVertical;

  /// No description provided for @imageOpenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть это изображение.\nВыберите другое фото.'**
  String get imageOpenFailed;

  /// No description provided for @inactive.
  ///
  /// In ru, this message translates to:
  /// **'Снято'**
  String get inactive;

  /// No description provided for @interior360.
  ///
  /// In ru, this message translates to:
  /// **'Салон 360°'**
  String get interior360;

  /// No description provided for @interiorDeleted.
  ///
  /// In ru, this message translates to:
  /// **'Панорама салона удалена'**
  String get interiorDeleted;

  /// No description provided for @interiorFull.
  ///
  /// In ru, this message translates to:
  /// **'Полностью · 28'**
  String get interiorFull;

  /// No description provided for @interiorFullHint.
  ///
  /// In ru, this message translates to:
  /// **'Три круга: по горизонту, вверх и вниз — видно и потолок, и пол. 2–3 минуты.'**
  String get interiorFullHint;

  /// No description provided for @interiorHint.
  ///
  /// In ru, this message translates to:
  /// **'Сядьте в центр салона (например, между передними сиденьями) и не сдвигайтесь. Поворачивайте только телефон, держа его вертикально, и наводите круг в центре экрана на белые точки — снимки делаются сами. Начинайте, глядя вперёд, по ходу движения.'**
  String get interiorHint;

  /// No description provided for @interiorQuick.
  ///
  /// In ru, this message translates to:
  /// **'Быстро · 12'**
  String get interiorQuick;

  /// No description provided for @interiorQuickHint.
  ///
  /// In ru, this message translates to:
  /// **'Один круг по горизонту, около минуты. Потолок и пол будут затемнены.'**
  String get interiorQuickHint;

  /// No description provided for @interiorReadyText.
  ///
  /// In ru, this message translates to:
  /// **'Она уже видна в объявлении.'**
  String get interiorReadyText;

  /// No description provided for @interiorReadyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Панорама салона готова'**
  String get interiorReadyTitle;

  /// No description provided for @interiorReviewHint.
  ///
  /// In ru, this message translates to:
  /// **'Снято: {total}. Проверьте, что снимки резкие и без пальцев в кадре.'**
  String interiorReviewHint(int total);

  /// No description provided for @interiorShotsPending.
  ///
  /// In ru, this message translates to:
  /// **'Снимков: {count} — склеим после сохранения'**
  String interiorShotsPending(int count);

  /// No description provided for @interiorStitchFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось склеить панораму — переснимите салон'**
  String get interiorStitchFailed;

  /// No description provided for @interiorStitching.
  ///
  /// In ru, this message translates to:
  /// **'Панорама салона склеивается — обычно 1–3 минуты'**
  String get interiorStitching;

  /// No description provided for @languageLabel.
  ///
  /// In ru, this message translates to:
  /// **'Язык интерфейса'**
  String get languageLabel;

  /// No description provided for @legalAccountType.
  ///
  /// In ru, this message translates to:
  /// **'Кто размещает объявления'**
  String get legalAccountType;

  /// No description provided for @legalErrBankAccount.
  ///
  /// In ru, this message translates to:
  /// **'Неверный расчётный счёт (20 цифр; проверьте и БИК)'**
  String get legalErrBankAccount;

  /// No description provided for @legalErrBankName.
  ///
  /// In ru, this message translates to:
  /// **'Укажите банк'**
  String get legalErrBankName;

  /// No description provided for @legalErrBik.
  ///
  /// In ru, this message translates to:
  /// **'Неверный БИК: 9 цифр, начинается с 04'**
  String get legalErrBik;

  /// No description provided for @legalErrCorrAccount.
  ///
  /// In ru, this message translates to:
  /// **'Неверный корр. счёт (20 цифр, начинается с 301; проверьте и БИК)'**
  String get legalErrCorrAccount;

  /// No description provided for @legalErrEmail.
  ///
  /// In ru, this message translates to:
  /// **'Неверный email'**
  String get legalErrEmail;

  /// No description provided for @legalErrInn.
  ///
  /// In ru, this message translates to:
  /// **'Неверный ИНН: 10 цифр у компании, 12 — у ИП'**
  String get legalErrInn;

  /// No description provided for @legalErrKpp.
  ///
  /// In ru, this message translates to:
  /// **'Неверный КПП: 9 знаков'**
  String get legalErrKpp;

  /// No description provided for @legalErrLegalAddress.
  ///
  /// In ru, this message translates to:
  /// **'Укажите юридический адрес'**
  String get legalErrLegalAddress;

  /// No description provided for @legalErrName.
  ///
  /// In ru, this message translates to:
  /// **'Укажите наименование'**
  String get legalErrName;

  /// No description provided for @legalErrOgrn.
  ///
  /// In ru, this message translates to:
  /// **'Неверный ОГРН: 13 цифр у компании, ОГРНИП — 15 у ИП'**
  String get legalErrOgrn;

  /// No description provided for @legalFieldBankAccount.
  ///
  /// In ru, this message translates to:
  /// **'Расчётный счёт'**
  String get legalFieldBankAccount;

  /// No description provided for @legalFieldBankName.
  ///
  /// In ru, this message translates to:
  /// **'Банк'**
  String get legalFieldBankName;

  /// No description provided for @legalFieldBik.
  ///
  /// In ru, this message translates to:
  /// **'БИК'**
  String get legalFieldBik;

  /// No description provided for @legalFieldCorrAccount.
  ///
  /// In ru, this message translates to:
  /// **'Корреспондентский счёт'**
  String get legalFieldCorrAccount;

  /// No description provided for @legalFieldEmail.
  ///
  /// In ru, this message translates to:
  /// **'Email для счетов'**
  String get legalFieldEmail;

  /// No description provided for @legalFieldInn.
  ///
  /// In ru, this message translates to:
  /// **'ИНН'**
  String get legalFieldInn;

  /// No description provided for @legalFieldKpp.
  ///
  /// In ru, this message translates to:
  /// **'КПП'**
  String get legalFieldKpp;

  /// No description provided for @legalFieldLegalAddress.
  ///
  /// In ru, this message translates to:
  /// **'Юридический адрес'**
  String get legalFieldLegalAddress;

  /// No description provided for @legalFieldName.
  ///
  /// In ru, this message translates to:
  /// **'Наименование организации'**
  String get legalFieldName;

  /// No description provided for @legalFieldNameIp.
  ///
  /// In ru, this message translates to:
  /// **'ФИО предпринимателя'**
  String get legalFieldNameIp;

  /// No description provided for @legalFieldOgrn.
  ///
  /// In ru, this message translates to:
  /// **'ОГРН'**
  String get legalFieldOgrn;

  /// No description provided for @legalFieldOgrnIp.
  ///
  /// In ru, this message translates to:
  /// **'ОГРНИП'**
  String get legalFieldOgrnIp;

  /// No description provided for @legalFixErrors.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте выделенные поля'**
  String get legalFixErrors;

  /// No description provided for @legalInvoiceHint.
  ///
  /// In ru, this message translates to:
  /// **'Реквизиты видны только вам и используются для выставления счетов. Покупатели увидят лишь тип аккаунта и наименование.'**
  String get legalInvoiceHint;

  /// No description provided for @legalMenu.
  ///
  /// In ru, this message translates to:
  /// **'Компания / ИП: реквизиты'**
  String get legalMenu;

  /// No description provided for @legalPersonHint.
  ///
  /// In ru, this message translates to:
  /// **'Продаёте как компания или ИП? Выберите тип и заполните реквизиты — они понадобятся для выставления счетов.'**
  String get legalPersonHint;

  /// No description provided for @legalSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить реквизиты'**
  String get legalSave;

  /// No description provided for @legalSaved.
  ///
  /// In ru, this message translates to:
  /// **'Реквизиты сохранены'**
  String get legalSaved;

  /// No description provided for @legalSwitchedToPerson.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт переведён на частное лицо'**
  String get legalSwitchedToPerson;

  /// No description provided for @legalTitle.
  ///
  /// In ru, this message translates to:
  /// **'Тип аккаунта и реквизиты'**
  String get legalTitle;

  /// No description provided for @legalToPerson.
  ///
  /// In ru, this message translates to:
  /// **'Перейти на частное лицо'**
  String get legalToPerson;

  /// No description provided for @legalToPersonConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить реквизиты и перейти на частное лицо?'**
  String get legalToPersonConfirm;

  /// No description provided for @legalToPersonHint.
  ///
  /// In ru, this message translates to:
  /// **'Реквизиты компании будут удалены.'**
  String get legalToPersonHint;

  /// No description provided for @legalTypeCompany.
  ///
  /// In ru, this message translates to:
  /// **'Компания'**
  String get legalTypeCompany;

  /// No description provided for @legalTypeEntrepreneur.
  ///
  /// In ru, this message translates to:
  /// **'ИП'**
  String get legalTypeEntrepreneur;

  /// No description provided for @legalTypePerson.
  ///
  /// In ru, this message translates to:
  /// **'Частное лицо'**
  String get legalTypePerson;

  /// No description provided for @linkOpenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть ссылку'**
  String get linkOpenFailed;

  /// No description provided for @listingNumber.
  ///
  /// In ru, this message translates to:
  /// **'Объявление #{id}'**
  String listingNumber(int id);

  /// No description provided for @listingPublished.
  ///
  /// In ru, this message translates to:
  /// **'Объявление опубликовано'**
  String get listingPublished;

  /// No description provided for @load360Failed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить 360°'**
  String get load360Failed;

  /// No description provided for @loadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить'**
  String get loadFailed;

  /// No description provided for @loading360.
  ///
  /// In ru, this message translates to:
  /// **'Загружаем 360°…'**
  String get loading360;

  /// No description provided for @loading360Progress.
  ///
  /// In ru, this message translates to:
  /// **'Загружаем 360°… {loaded} / {total}'**
  String loading360Progress(int loaded, int total);

  /// No description provided for @login.
  ///
  /// In ru, this message translates to:
  /// **'Вход'**
  String get login;

  /// No description provided for @loginHint.
  ///
  /// In ru, this message translates to:
  /// **'Войдите, чтобы размещать объявления'**
  String get loginHint;

  /// No description provided for @logout.
  ///
  /// In ru, this message translates to:
  /// **'Выйти'**
  String get logout;

  /// No description provided for @max10Files.
  ///
  /// In ru, this message translates to:
  /// **'Можно добавить не более 10 файлов'**
  String get max10Files;

  /// No description provided for @min6chars.
  ///
  /// In ru, this message translates to:
  /// **'Минимум 6 символов'**
  String get min6chars;

  /// No description provided for @modeTurntable.
  ///
  /// In ru, this message translates to:
  /// **'Поворот товара'**
  String get modeTurntable;

  /// No description provided for @modeWalkAround.
  ///
  /// In ru, this message translates to:
  /// **'Обход'**
  String get modeWalkAround;

  /// No description provided for @monthsGenitive.
  ///
  /// In ru, this message translates to:
  /// **'января|февраля|марта|апреля|мая|июня|июля|августа|сентября|октября|ноября|декабря'**
  String get monthsGenitive;

  /// No description provided for @monthsShort.
  ///
  /// In ru, this message translates to:
  /// **'янв.|февр.|мар.|апр.|мая|июн.|июл.|авг.|сент.|окт.|нояб.|дек.'**
  String get monthsShort;

  /// No description provided for @moveWithPhone.
  ///
  /// In ru, this message translates to:
  /// **'Двигать телефоном'**
  String get moveWithPhone;

  /// No description provided for @myListings.
  ///
  /// In ru, this message translates to:
  /// **'Мои объявления'**
  String get myListings;

  /// No description provided for @name.
  ///
  /// In ru, this message translates to:
  /// **'Имя'**
  String get name;

  /// No description provided for @nameHint.
  ///
  /// In ru, this message translates to:
  /// **'Как к вам обращаться'**
  String get nameHint;

  /// No description provided for @navAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить'**
  String get navAdd;

  /// No description provided for @navChats.
  ///
  /// In ru, this message translates to:
  /// **'Чаты'**
  String get navChats;

  /// No description provided for @navFavorites.
  ///
  /// In ru, this message translates to:
  /// **'Избранное'**
  String get navFavorites;

  /// No description provided for @navHome.
  ///
  /// In ru, this message translates to:
  /// **'Главная'**
  String get navHome;

  /// No description provided for @navLogin.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get navLogin;

  /// No description provided for @navProfile.
  ///
  /// In ru, this message translates to:
  /// **'Профиль'**
  String get navProfile;

  /// No description provided for @newListing.
  ///
  /// In ru, this message translates to:
  /// **'Новое объявление'**
  String get newListing;

  /// No description provided for @no.
  ///
  /// In ru, this message translates to:
  /// **'Нет'**
  String get no;

  /// No description provided for @noAccount.
  ///
  /// In ru, this message translates to:
  /// **'Нет аккаунта? Зарегистрироваться'**
  String get noAccount;

  /// No description provided for @noListingsYet.
  ///
  /// In ru, this message translates to:
  /// **'Пока нет объявлений'**
  String get noListingsYet;

  /// No description provided for @noMessages.
  ///
  /// In ru, this message translates to:
  /// **'Нет сообщений. Напишите первым!'**
  String get noMessages;

  /// No description provided for @noMicAccess.
  ///
  /// In ru, this message translates to:
  /// **'Нет доступа к микрофону'**
  String get noMicAccess;

  /// No description provided for @nothingFound.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не найдено'**
  String get nothingFound;

  /// No description provided for @panoramaLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить панораму'**
  String get panoramaLoadFailed;

  /// No description provided for @password.
  ///
  /// In ru, this message translates to:
  /// **'Пароль'**
  String get password;

  /// No description provided for @passwordsMismatch.
  ///
  /// In ru, this message translates to:
  /// **'Пароли не совпадают'**
  String get passwordsMismatch;

  /// No description provided for @pause.
  ///
  /// In ru, this message translates to:
  /// **'Пауза'**
  String get pause;

  /// No description provided for @phone.
  ///
  /// In ru, this message translates to:
  /// **'Телефон'**
  String get phone;

  /// No description provided for @phoneAuthHint.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт создастся автоматически при первом входе'**
  String get phoneAuthHint;

  /// No description provided for @photoProcessFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось обработать фото'**
  String get photoProcessFailed;

  /// No description provided for @photos.
  ///
  /// In ru, this message translates to:
  /// **'Фото'**
  String get photos;

  /// No description provided for @photosHint.
  ///
  /// In ru, this message translates to:
  /// **'До 10 фото. Первое фото станет обложкой.'**
  String get photosHint;

  /// No description provided for @priceFrom.
  ///
  /// In ru, this message translates to:
  /// **'от {value}'**
  String priceFrom(String value);

  /// No description provided for @priceRequired.
  ///
  /// In ru, this message translates to:
  /// **'Цена, ₽ *'**
  String get priceRequired;

  /// No description provided for @priceRub.
  ///
  /// In ru, this message translates to:
  /// **'Цена, ₽'**
  String get priceRub;

  /// No description provided for @priceTo.
  ///
  /// In ru, this message translates to:
  /// **'до {value}'**
  String priceTo(String value);

  /// No description provided for @profile.
  ///
  /// In ru, this message translates to:
  /// **'Профиль'**
  String get profile;

  /// No description provided for @profilePhoto.
  ///
  /// In ru, this message translates to:
  /// **'Фото профиля'**
  String get profilePhoto;

  /// No description provided for @profileSaved.
  ///
  /// In ru, this message translates to:
  /// **'Профиль сохранён'**
  String get profileSaved;

  /// No description provided for @publish.
  ///
  /// In ru, this message translates to:
  /// **'Опубликовать'**
  String get publish;

  /// No description provided for @publishFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось опубликовать'**
  String get publishFailed;

  /// No description provided for @publishing.
  ///
  /// In ru, this message translates to:
  /// **'Публикуем…'**
  String get publishing;

  /// No description provided for @recordStartFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось начать запись'**
  String get recordStartFailed;

  /// No description provided for @recording.
  ///
  /// In ru, this message translates to:
  /// **'Запись {time}'**
  String recording(String time);

  /// No description provided for @region.
  ///
  /// In ru, this message translates to:
  /// **'Регион'**
  String get region;

  /// No description provided for @registerHint.
  ///
  /// In ru, this message translates to:
  /// **'Создайте аккаунт, чтобы размещать объявления'**
  String get registerHint;

  /// No description provided for @registration.
  ///
  /// In ru, this message translates to:
  /// **'Регистрация'**
  String get registration;

  /// No description provided for @remove.
  ///
  /// In ru, this message translates to:
  /// **'Убрать'**
  String get remove;

  /// No description provided for @repeatPassword.
  ///
  /// In ru, this message translates to:
  /// **'Повторите пароль'**
  String get repeatPassword;

  /// No description provided for @republish.
  ///
  /// In ru, this message translates to:
  /// **'Опубликовать снова'**
  String get republish;

  /// No description provided for @resendIn.
  ///
  /// In ru, this message translates to:
  /// **'Повторно через {seconds} с'**
  String resendIn(int seconds);

  /// No description provided for @reset.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить'**
  String get reset;

  /// No description provided for @reshoot.
  ///
  /// In ru, this message translates to:
  /// **'Переснять'**
  String get reshoot;

  /// No description provided for @reshootInterior.
  ///
  /// In ru, this message translates to:
  /// **'Переснять салон 360°'**
  String get reshootInterior;

  /// No description provided for @reshootLast.
  ///
  /// In ru, this message translates to:
  /// **'Переснять последний'**
  String get reshootLast;

  /// No description provided for @reshootSpin.
  ///
  /// In ru, this message translates to:
  /// **'Переснять 360°-обзор'**
  String get reshootSpin;

  /// No description provided for @retry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get retry;

  /// No description provided for @rotate.
  ///
  /// In ru, this message translates to:
  /// **'Повернуть'**
  String get rotate;

  /// No description provided for @save.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get save;

  /// No description provided for @saveChanges.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить изменения'**
  String get saveChanges;

  /// No description provided for @saveDraft.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить черновик'**
  String get saveDraft;

  /// No description provided for @saving.
  ///
  /// In ru, this message translates to:
  /// **'Сохраняем…'**
  String get saving;

  /// No description provided for @savingListing.
  ///
  /// In ru, this message translates to:
  /// **'Сохраняем объявление...'**
  String get savingListing;

  /// No description provided for @searchHint.
  ///
  /// In ru, this message translates to:
  /// **'Поиск...'**
  String get searchHint;

  /// No description provided for @seller.
  ///
  /// In ru, this message translates to:
  /// **'Продавец'**
  String get seller;

  /// No description provided for @send.
  ///
  /// In ru, this message translates to:
  /// **'Отправить'**
  String get send;

  /// No description provided for @sendAgain.
  ///
  /// In ru, this message translates to:
  /// **'Отправить снова'**
  String get sendAgain;

  /// No description provided for @sendError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка отправки'**
  String get sendError;

  /// No description provided for @sendToStitch.
  ///
  /// In ru, this message translates to:
  /// **'Отправить на склейку'**
  String get sendToStitch;

  /// No description provided for @sendingToStitch.
  ///
  /// In ru, this message translates to:
  /// **'Отправляем на склейку…'**
  String get sendingToStitch;

  /// No description provided for @settings.
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get settings;

  /// No description provided for @shoot360.
  ///
  /// In ru, this message translates to:
  /// **'Съёмка 360°'**
  String get shoot360;

  /// No description provided for @shootInterior.
  ///
  /// In ru, this message translates to:
  /// **'Снять салон 360°'**
  String get shootInterior;

  /// No description provided for @shootSpin.
  ///
  /// In ru, this message translates to:
  /// **'Снять 360°-обзор'**
  String get shootSpin;

  /// No description provided for @shooting.
  ///
  /// In ru, this message translates to:
  /// **'Снимаем…'**
  String get shooting;

  /// No description provided for @showListings.
  ///
  /// In ru, this message translates to:
  /// **'Показать объявления'**
  String get showListings;

  /// No description provided for @showPhone.
  ///
  /// In ru, this message translates to:
  /// **'Показать телефон'**
  String get showPhone;

  /// No description provided for @signUp.
  ///
  /// In ru, this message translates to:
  /// **'Зарегистрироваться'**
  String get signUp;

  /// No description provided for @slower.
  ///
  /// In ru, this message translates to:
  /// **'Медленнее'**
  String get slower;

  /// No description provided for @smsCode.
  ///
  /// In ru, this message translates to:
  /// **'Код из SMS'**
  String get smsCode;

  /// No description provided for @specs.
  ///
  /// In ru, this message translates to:
  /// **'Характеристики'**
  String get specs;

  /// No description provided for @spin360.
  ///
  /// In ru, this message translates to:
  /// **'360°-обзор'**
  String get spin360;

  /// No description provided for @spinAdded.
  ///
  /// In ru, this message translates to:
  /// **'360°-обзор добавлен'**
  String get spinAdded;

  /// No description provided for @spinDeleted.
  ///
  /// In ru, this message translates to:
  /// **'360°-обзор удалён'**
  String get spinDeleted;

  /// No description provided for @spinFramesPending.
  ///
  /// In ru, this message translates to:
  /// **'Снято кадров: {count} — загрузится при сохранении'**
  String spinFramesPending(int count);

  /// No description provided for @spinHintCar.
  ///
  /// In ru, this message translates to:
  /// **'Обойдите автомобиль по кругу с камерой и снимите салон изнутри — покупатели смогут осмотреть его со всех сторон.'**
  String get spinHintCar;

  /// No description provided for @spinHintGood.
  ///
  /// In ru, this message translates to:
  /// **'Отлично, продолжайте обход'**
  String get spinHintGood;

  /// No description provided for @spinHintItem.
  ///
  /// In ru, this message translates to:
  /// **'Обойдите предмет по кругу с камерой — покупатели смогут покрутить его и осмотреть со всех сторон.'**
  String get spinHintItem;

  /// No description provided for @spinHintRotate.
  ///
  /// In ru, this message translates to:
  /// **'Медленно поворачивайте объект'**
  String get spinHintRotate;

  /// No description provided for @spinHintStart.
  ///
  /// In ru, this message translates to:
  /// **'Медленно обходите объект, держа его в центре кадра'**
  String get spinHintStart;

  /// No description provided for @spinReviewHint.
  ///
  /// In ru, this message translates to:
  /// **'Снято кадров: {total}. Проведите по изображению, чтобы проверить вращение. Если объект «прыгает» или уходит из кадра — лучше переснять.'**
  String spinReviewHint(int total);

  /// No description provided for @startOver.
  ///
  /// In ru, this message translates to:
  /// **'Заново'**
  String get startOver;

  /// No description provided for @startShooting.
  ///
  /// In ru, this message translates to:
  /// **'Начать съёмку'**
  String get startShooting;

  /// No description provided for @stitchFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось склеить панораму'**
  String get stitchFailed;

  /// No description provided for @stitchFailedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Не получилось склеить'**
  String get stitchFailedTitle;

  /// No description provided for @stitchingText.
  ///
  /// In ru, this message translates to:
  /// **'Обычно 1–3 минуты. Можно закрыть этот экран — панорама появится в объявлении сама.'**
  String get stitchingText;

  /// No description provided for @stitchingTitle.
  ///
  /// In ru, this message translates to:
  /// **'Склеиваем панораму'**
  String get stitchingTitle;

  /// No description provided for @swipeToRotate.
  ///
  /// In ru, this message translates to:
  /// **'⟵ Проведите, чтобы повернуть ⟶'**
  String get swipeToRotate;

  /// No description provided for @tabActive.
  ///
  /// In ru, this message translates to:
  /// **'Активные'**
  String get tabActive;

  /// No description provided for @tabArchived.
  ///
  /// In ru, this message translates to:
  /// **'Снятые'**
  String get tabArchived;

  /// No description provided for @tabDrafts.
  ///
  /// In ru, this message translates to:
  /// **'Черновики'**
  String get tabDrafts;

  /// No description provided for @titleHint.
  ///
  /// In ru, this message translates to:
  /// **'Например, iPhone 13 128 ГБ'**
  String get titleHint;

  /// No description provided for @titleRequired.
  ///
  /// In ru, this message translates to:
  /// **'Название *'**
  String get titleRequired;

  /// No description provided for @to.
  ///
  /// In ru, this message translates to:
  /// **'до'**
  String get to;

  /// No description provided for @toListing.
  ///
  /// In ru, this message translates to:
  /// **'К объявлению'**
  String get toListing;

  /// No description provided for @today.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get today;

  /// No description provided for @tourAddPlan.
  ///
  /// In ru, this message translates to:
  /// **'Добавить план'**
  String get tourAddPlan;

  /// No description provided for @tourAddRoom.
  ///
  /// In ru, this message translates to:
  /// **'Добавить комнату'**
  String get tourAddRoom;

  /// No description provided for @tourAfterSave.
  ///
  /// In ru, this message translates to:
  /// **'Недвижимость: план и 360°-панорамы комнат добавляются после сохранения — кнопкой «План и 360° комнат» на странице объявления.'**
  String get tourAfterSave;

  /// No description provided for @tourDeletePlan.
  ///
  /// In ru, this message translates to:
  /// **'Удалить план'**
  String get tourDeletePlan;

  /// No description provided for @tourDeletePlanQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить план? Комнаты останутся, но точки на этом плане пропадут.'**
  String get tourDeletePlanQ;

  /// No description provided for @tourEdit.
  ///
  /// In ru, this message translates to:
  /// **'План и 360° комнат'**
  String get tourEdit;

  /// No description provided for @tourEditIntro.
  ///
  /// In ru, this message translates to:
  /// **'Загрузите план квартиры или дома и панорамы комнат: готовую сферическую панораму 2:1 (360°-камера, «Фотосфера») или снимите комнату прямо здесь. Затем поставьте комнаты на план.'**
  String get tourEditIntro;

  /// No description provided for @tourHint.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите на точку на плане, чтобы осмотреть комнату'**
  String get tourHint;

  /// No description provided for @tourNext.
  ///
  /// In ru, this message translates to:
  /// **'Следующая'**
  String get tourNext;

  /// No description provided for @tourNoRooms.
  ///
  /// In ru, this message translates to:
  /// **'Комнат пока нет'**
  String get tourNoRooms;

  /// No description provided for @tourOnPlan.
  ///
  /// In ru, this message translates to:
  /// **'на плане'**
  String get tourOnPlan;

  /// No description provided for @tourPlanN.
  ///
  /// In ru, this message translates to:
  /// **'План {n}'**
  String tourPlanN(int n);

  /// No description provided for @tourPlanTitle.
  ///
  /// In ru, this message translates to:
  /// **'Название плана'**
  String get tourPlanTitle;

  /// No description provided for @tourPrev.
  ///
  /// In ru, this message translates to:
  /// **'Предыдущая'**
  String get tourPrev;

  /// No description provided for @tourRoomCaptureHint.
  ///
  /// In ru, this message translates to:
  /// **'Встаньте в центр комнаты и не сдвигайтесь. Поворачивайте только телефон, держа его вертикально, и наводите круг в центре экрана на белые точки — снимки делаются сами.'**
  String get tourRoomCaptureHint;

  /// No description provided for @tourRoomDeleteQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить комнату «{name}»?'**
  String tourRoomDeleteQ(String name);

  /// No description provided for @tourRoomEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Нет панорамы'**
  String get tourRoomEmpty;

  /// No description provided for @tourRoomFailed.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка склейки'**
  String get tourRoomFailed;

  /// No description provided for @tourRoomName.
  ///
  /// In ru, this message translates to:
  /// **'Название комнаты'**
  String get tourRoomName;

  /// No description provided for @tourRoomPanorama.
  ///
  /// In ru, this message translates to:
  /// **'Панорама комнаты'**
  String get tourRoomPanorama;

  /// No description provided for @tourRoomPlace.
  ///
  /// In ru, this message translates to:
  /// **'Поставить на план'**
  String get tourRoomPlace;

  /// No description provided for @tourRoomPlacing.
  ///
  /// In ru, this message translates to:
  /// **'Коснитесь плана, где находится «{name}»'**
  String tourRoomPlacing(String name);

  /// No description provided for @tourRoomProcessing.
  ///
  /// In ru, this message translates to:
  /// **'Склеивается…'**
  String get tourRoomProcessing;

  /// No description provided for @tourRoomReady.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get tourRoomReady;

  /// No description provided for @tourRoomReadyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Панорама комнаты готова'**
  String get tourRoomReadyTitle;

  /// No description provided for @tourRoomRename.
  ///
  /// In ru, this message translates to:
  /// **'Переименовать'**
  String get tourRoomRename;

  /// No description provided for @tourRoomShoot.
  ///
  /// In ru, this message translates to:
  /// **'Снять'**
  String get tourRoomShoot;

  /// No description provided for @tourRoomUnplace.
  ///
  /// In ru, this message translates to:
  /// **'Убрать с плана'**
  String get tourRoomUnplace;

  /// No description provided for @tourRoomUpload.
  ///
  /// In ru, this message translates to:
  /// **'Загрузить панораму'**
  String get tourRoomUpload;

  /// No description provided for @tourTitle.
  ///
  /// In ru, this message translates to:
  /// **'План и 360° по комнатам'**
  String get tourTitle;

  /// No description provided for @translateError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось перевести. Попробуйте позже.'**
  String get translateError;

  /// No description provided for @translateLoading.
  ///
  /// In ru, this message translates to:
  /// **'Переводим…'**
  String get translateLoading;

  /// No description provided for @translateMachineNote.
  ///
  /// In ru, this message translates to:
  /// **'Машинный перевод'**
  String get translateMachineNote;

  /// No description provided for @translateShowOriginal.
  ///
  /// In ru, this message translates to:
  /// **'Показать оригинал'**
  String get translateShowOriginal;

  /// No description provided for @translateToEnglish.
  ///
  /// In ru, this message translates to:
  /// **'Перевести на английский'**
  String get translateToEnglish;

  /// No description provided for @translateToRussian.
  ///
  /// In ru, this message translates to:
  /// **'Перевести на русский'**
  String get translateToRussian;

  /// No description provided for @tryChangeQuery.
  ///
  /// In ru, this message translates to:
  /// **'Попробуйте изменить запрос или фильтры'**
  String get tryChangeQuery;

  /// No description provided for @turntableHint.
  ///
  /// In ru, this message translates to:
  /// **'Закрепите телефон неподвижно. Ставьте товар на стол и медленно поворачивайте — кадр снимается каждые 1,5 секунды. Удобно на поворотном столике.'**
  String get turntableHint;

  /// No description provided for @unpublish.
  ///
  /// In ru, this message translates to:
  /// **'Снять с публикации'**
  String get unpublish;

  /// No description provided for @unpublished.
  ///
  /// In ru, this message translates to:
  /// **'Снято с публикации'**
  String get unpublished;

  /// No description provided for @uploadingInterior.
  ///
  /// In ru, this message translates to:
  /// **'Загружаем салон 360°...'**
  String get uploadingInterior;

  /// No description provided for @uploadingInteriorProgress.
  ///
  /// In ru, this message translates to:
  /// **'Загружаем салон 360°: {n} из {total}...'**
  String uploadingInteriorProgress(int n, int total);

  /// No description provided for @uploadingPhoto.
  ///
  /// In ru, this message translates to:
  /// **'Загружаем фото {n} из {total}...'**
  String uploadingPhoto(int n, int total);

  /// No description provided for @uploadingProgress.
  ///
  /// In ru, this message translates to:
  /// **'Загружаем {sent} из {total}…'**
  String uploadingProgress(int sent, int total);

  /// No description provided for @uploadingSpin.
  ///
  /// In ru, this message translates to:
  /// **'Загружаем 360°-обзор...'**
  String get uploadingSpin;

  /// No description provided for @uploadingSpinProgress.
  ///
  /// In ru, this message translates to:
  /// **'Загружаем 360°-обзор: {n} из {total}...'**
  String uploadingSpinProgress(int n, int total);

  /// No description provided for @user.
  ///
  /// In ru, this message translates to:
  /// **'Пользователь'**
  String get user;

  /// No description provided for @video.
  ///
  /// In ru, this message translates to:
  /// **'Видео'**
  String get video;

  /// No description provided for @view360.
  ///
  /// In ru, this message translates to:
  /// **'Смотреть 360°'**
  String get view360;

  /// No description provided for @view360Interior.
  ///
  /// In ru, this message translates to:
  /// **'Осмотреть салон 360°'**
  String get view360Interior;

  /// No description provided for @viewAllListings.
  ///
  /// In ru, this message translates to:
  /// **'Посмотреть все объявления'**
  String get viewAllListings;

  /// No description provided for @voiceMessage.
  ///
  /// In ru, this message translates to:
  /// **'Голосовое сообщение'**
  String get voiceMessage;

  /// No description provided for @voicePlayFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось воспроизвести голосовое сообщение'**
  String get voicePlayFailed;

  /// No description provided for @voiceSendError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка отправки голосового'**
  String get voiceSendError;

  /// No description provided for @walkAroundHint.
  ///
  /// In ru, this message translates to:
  /// **'Встаньте в 2–3 м от машины. Держите телефон горизонтально на уровне груди и медленно обойдите её по кругу, не отрывая от центра кадра. Кадры снимаются автоматически.'**
  String get walkAroundHint;

  /// No description provided for @withInteriorStitching.
  ///
  /// In ru, this message translates to:
  /// **'{msg}. Панорама салона склеивается — обычно 1–3 минуты'**
  String withInteriorStitching(String msg);

  /// No description provided for @writeMessage.
  ///
  /// In ru, this message translates to:
  /// **'Написать сообщение...'**
  String get writeMessage;

  /// No description provided for @writeToChat.
  ///
  /// In ru, this message translates to:
  /// **'Написать в чат'**
  String get writeToChat;

  /// No description provided for @wrongEmailOrPassword.
  ///
  /// In ru, this message translates to:
  /// **'Неверный email или пароль'**
  String get wrongEmailOrPassword;

  /// No description provided for @yearFrom.
  ///
  /// In ru, this message translates to:
  /// **'с'**
  String get yearFrom;

  /// No description provided for @yearHint.
  ///
  /// In ru, this message translates to:
  /// **'Например, 2015'**
  String get yearHint;

  /// No description provided for @yearOfManufacture.
  ///
  /// In ru, this message translates to:
  /// **'Год выпуска'**
  String get yearOfManufacture;

  /// No description provided for @yearShort.
  ///
  /// In ru, this message translates to:
  /// **'{year} г.'**
  String yearShort(int year);

  /// No description provided for @yearTo.
  ///
  /// In ru, this message translates to:
  /// **'по'**
  String get yearTo;

  /// No description provided for @yearsToPresent.
  ///
  /// In ru, this message translates to:
  /// **'н.в.'**
  String get yearsToPresent;

  /// No description provided for @yes.
  ///
  /// In ru, this message translates to:
  /// **'Да'**
  String get yes;

  /// No description provided for @yesterday.
  ///
  /// In ru, this message translates to:
  /// **'Вчера'**
  String get yesterday;

  /// No description provided for @youPrefix.
  ///
  /// In ru, this message translates to:
  /// **'Вы: '**
  String get youPrefix;

  /// No description provided for @yourListing.
  ///
  /// In ru, this message translates to:
  /// **'Это ваше объявление'**
  String get yourListing;

  /// No description provided for @zoomIn.
  ///
  /// In ru, this message translates to:
  /// **'Увеличить'**
  String get zoomIn;

  /// No description provided for @zoomOut.
  ///
  /// In ru, this message translates to:
  /// **'Уменьшить'**
  String get zoomOut;

  /// No description provided for @accountBlocked.
  ///
  /// In ru, this message translates to:
  /// **'Ваш аккаунт заблокирован администрацией.'**
  String get accountBlocked;

  /// No description provided for @accountBlockedReason.
  ///
  /// In ru, this message translates to:
  /// **'Ваш аккаунт заблокирован администрацией. Причина: {reason}'**
  String accountBlockedReason(String reason);

  /// No description provided for @verifiedSeller.
  ///
  /// In ru, this message translates to:
  /// **'Проверенный продавец'**
  String get verifiedSeller;

  /// No description provided for @captchaTitle.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердите, что вы не робот'**
  String get captchaTitle;

  /// No description provided for @captchaText.
  ///
  /// In ru, this message translates to:
  /// **'С вашего адреса открыто слишком много объявлений. Пройдите проверку, чтобы продолжить.'**
  String get captchaText;

  /// No description provided for @captchaFakeButton.
  ///
  /// In ru, this message translates to:
  /// **'Я не робот'**
  String get captchaFakeButton;

  /// No description provided for @captchaFailed.
  ///
  /// In ru, this message translates to:
  /// **'Проверка не пройдена, попробуйте ещё раз'**
  String get captchaFailed;

  /// No description provided for @captchaLoadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить капчу. Проверьте соединение и попробуйте ещё раз.'**
  String get captchaLoadError;

  /// No description provided for @carGuideTitle.
  ///
  /// In ru, this message translates to:
  /// **'Как снимать салон'**
  String get carGuideTitle;

  /// No description provided for @carGuideIntro.
  ///
  /// In ru, this message translates to:
  /// **'Снимайте из одной точки: откройте водительскую дверь, просуньте телефон в салон и держите его над центром переднего ряда — между сиденьями, на уровне подголовников. Не сдвигайте телефон, только поворачивайте его, держа вертикально.'**
  String get carGuideIntro;

  /// No description provided for @carGuideStart.
  ///
  /// In ru, this message translates to:
  /// **'Наведите телефон прямо вперёд, на центр лобового стекла, и нажмите «Начать». Дальше наводите круг на белую точку — снимки делаются сами, шаг за шагом:'**
  String get carGuideStart;

  /// No description provided for @carStepDriverSeat.
  ///
  /// In ru, this message translates to:
  /// **'Водительское сиденье'**
  String get carStepDriverSeat;

  /// No description provided for @carStepDriverSeatHint.
  ///
  /// In ru, this message translates to:
  /// **'Поверните телефон к водительскому сиденью и наклоните вниз'**
  String get carStepDriverSeatHint;

  /// No description provided for @carStepDashboard.
  ///
  /// In ru, this message translates to:
  /// **'Панель приборов'**
  String get carStepDashboard;

  /// No description provided for @carStepDashboardHint.
  ///
  /// In ru, this message translates to:
  /// **'Наведите на приборы и руль'**
  String get carStepDashboardHint;

  /// No description provided for @carStepGearbox.
  ///
  /// In ru, this message translates to:
  /// **'Коробка передач'**
  String get carStepGearbox;

  /// No description provided for @carStepGearboxHint.
  ///
  /// In ru, this message translates to:
  /// **'Опустите телефон к селектору КПП между сиденьями'**
  String get carStepGearboxHint;

  /// No description provided for @carStepWindshield.
  ///
  /// In ru, this message translates to:
  /// **'Лобовое стекло'**
  String get carStepWindshield;

  /// No description provided for @carStepWindshieldHint.
  ///
  /// In ru, this message translates to:
  /// **'Поднимите телефон на лобовое стекло'**
  String get carStepWindshieldHint;

  /// No description provided for @carStepRoof.
  ///
  /// In ru, this message translates to:
  /// **'Крыша'**
  String get carStepRoof;

  /// No description provided for @carStepRoofHint.
  ///
  /// In ru, this message translates to:
  /// **'Плавно ведите телефон вверх, на потолок'**
  String get carStepRoofHint;

  /// No description provided for @carStepAround.
  ///
  /// In ru, this message translates to:
  /// **'Салон 360°'**
  String get carStepAround;

  /// No description provided for @carStepAroundHint.
  ///
  /// In ru, this message translates to:
  /// **'Медленно поворачивайте телефон по кругу: двери, задний ряд, потолок и пол'**
  String get carStepAroundHint;

  /// No description provided for @carStepOf.
  ///
  /// In ru, this message translates to:
  /// **'Шаг {n} из {total}'**
  String carStepOf(int n, int total);

  /// No description provided for @wheelLeft.
  ///
  /// In ru, this message translates to:
  /// **'Руль слева'**
  String get wheelLeft;

  /// No description provided for @wheelRight.
  ///
  /// In ru, this message translates to:
  /// **'Руль справа'**
  String get wheelRight;

  /// No description provided for @carGuideHelp.
  ///
  /// In ru, this message translates to:
  /// **'Как снимать'**
  String get carGuideHelp;

  /// No description provided for @panoramaTour.
  ///
  /// In ru, this message translates to:
  /// **'Экскурсия'**
  String get panoramaTour;

  /// No description provided for @panoramaTourStop.
  ///
  /// In ru, this message translates to:
  /// **'Стоп'**
  String get panoramaTourStop;

  /// No description provided for @cat360Title.
  ///
  /// In ru, this message translates to:
  /// **'Объявления 360°'**
  String get cat360Title;

  /// No description provided for @cat360Subtitle.
  ///
  /// In ru, this message translates to:
  /// **'Товары, авто и недвижимость с круговым обзором, панорамой салона или виртуальным туром'**
  String get cat360Subtitle;

  /// No description provided for @cat360Kind.
  ///
  /// In ru, this message translates to:
  /// **'Тип обзора'**
  String get cat360Kind;

  /// No description provided for @cat360KindAll.
  ///
  /// In ru, this message translates to:
  /// **'Любой'**
  String get cat360KindAll;

  /// No description provided for @cat360KindSpin.
  ///
  /// In ru, this message translates to:
  /// **'Круговой обзор 360°'**
  String get cat360KindSpin;

  /// No description provided for @cat360KindInterior.
  ///
  /// In ru, this message translates to:
  /// **'Панорама салона'**
  String get cat360KindInterior;

  /// No description provided for @cat360KindTour.
  ///
  /// In ru, this message translates to:
  /// **'Виртуальный тур'**
  String get cat360KindTour;

  /// No description provided for @sortBy.
  ///
  /// In ru, this message translates to:
  /// **'Сортировка'**
  String get sortBy;

  /// No description provided for @sortRelevance.
  ///
  /// In ru, this message translates to:
  /// **'По релевантности'**
  String get sortRelevance;

  /// No description provided for @sortCheap.
  ///
  /// In ru, this message translates to:
  /// **'Сначала дешевле'**
  String get sortCheap;

  /// No description provided for @sortExpensive.
  ///
  /// In ru, this message translates to:
  /// **'Сначала дороже'**
  String get sortExpensive;

  /// No description provided for @sortNew.
  ///
  /// In ru, this message translates to:
  /// **'По дате'**
  String get sortNew;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
