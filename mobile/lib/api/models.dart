import '../l10n/l10n.dart';
import '../screens/capture360/interior_plan.dart' show GuideStep;

// Модели данных — по frontend/services/*.ts.

int _int(dynamic v) => v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);
int? _intN(dynamic v) => v == null ? null : _int(v);
double _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

class IdName {
  final int id;
  final String name;
  const IdName(this.id, this.name);

  static IdName? fromJson(dynamic j) =>
      // nameEn есть у категорий: показываем его в EN-интерфейсе
      j is Map<String, dynamic> ? IdName(_int(j['id']), L10n.pick('${j['name'] ?? ''}', j['nameEn'] as String?)) : null;
}

class ListingImage {
  final int id;
  final String url;
  final String type;
  final bool isCover;

  ListingImage.fromJson(Map<String, dynamic> j)
      : id = _int(j['id']),
        url = '${j['url'] ?? ''}',
        type = '${j['type'] ?? 'image'}',
        isCover = j['isCover'] == true;

  bool get isImage => type == 'image';
}

/// Набор кадров 360°-вращения (GET /listings/:id/360).
class Spin360 {
  final List<String> frames;
  final String previewUrl;

  Spin360.fromJson(Map<String, dynamic> j)
      : frames = (j['frames'] as List? ?? []).map((e) => '$e').toList(),
        previewUrl = '${j['previewUrl'] ?? ''}';
}

/// Панорама салона (GET /listings/:id/360 → interior).
class Interior360 {
  final String? url;
  final String? previewUrl;
  /// processing | ready | failed
  final String status;
  final String? error;

  /// Шаги экскурсии (сиденье → приборы → КПП → лобовое → крыша → 360°), как их снимали.
  /// Пусто — панорама снята до пошаговой съёмки.
  final List<GuideStep> guide;

  Interior360.fromJson(Map<String, dynamic> j)
      : url = j['url'] as String?,
        previewUrl = j['previewUrl'] as String?,
        status = '${j['status'] ?? 'ready'}',
        error = j['error'] as String?,
        guide = j['guide'] is List
            ? (j['guide'] as List).map(GuideStep.fromJson).whereType<GuideStep>().toList()
            : const [];

  bool get isProcessing => status == 'processing';
  bool get isFailed => status == 'failed';
}

/// Весь 360°-контент объявления.
class Media360 {
  final Spin360? spin;
  final Interior360? interior;

  Media360.fromJson(Map<String, dynamic> j)
      : spin = j['spin'] is Map<String, dynamic> ? Spin360.fromJson(j['spin']) : null,
        interior = j['interior'] is Map<String, dynamic> ? Interior360.fromJson(j['interior']) : null;
}

class ListingUser {
  final int id;
  final String? name;
  final String? phone;
  final String? avatarUrl;
  final String? email;

  /// PERSON | COMPANY | ENTREPRENEUR и наименование компании / ИП (реквизиты не раскрываются).
  final String accountType;
  final String? legalName;

  /// Статус «Проверенный продавец» — выставляет администратор (п. 2.14).
  final bool isVerifiedSeller;

  ListingUser.fromJson(Map<String, dynamic> j)
      : id = _int(j['id']),
        name = j['name'] as String?,
        phone = j['phone'] as String?,
        avatarUrl = j['avatarUrl'] as String?,
        email = j['email'] as String?,
        accountType = '${j['accountType'] ?? 'PERSON'}',
        legalName = j['legalProfile'] is Map ? j['legalProfile']['name'] as String? : null,
        isVerifiedSeller = j['isVerifiedSeller'] == true;

  String get displayName =>
      (name != null && name!.trim().isNotEmpty) ? name! : (email?.split('@').first ?? L10n.current.seller);
}

class ListingAttribute {
  final int fieldId;
  final String label;
  final String? unit;
  final String value;

  /// Значение в исходном виде — для предзаполнения формы редактирования.
  final Object? raw;

  ListingAttribute(this.fieldId, this.label, this.unit, this.value, this.raw);

  static ListingAttribute? fromJson(Map<String, dynamic> j) {
    final field = j['field'] as Map<String, dynamic>? ?? const {};
    String? value;
    Object? raw;
    final optsRu = (field['options'] as List? ?? []).map((e) => '$e').toList();
    final optsEn = (field['optionsEn'] as List? ?? []).map((e) => '$e').toList();
    // Значения хранятся по-русски; для EN показываем вариант с тем же индексом
    String show(String v) {
      if (!L10n.isEn) return v;
      final i = optsRu.indexOf(v);
      return i >= 0 && i < optsEn.length && optsEn[i].trim().isNotEmpty ? optsEn[i] : v;
    }
    if (j['textValue'] != null) {
      raw = '${j['textValue']}';
      value = show('${j['textValue']}');
    }
    if (j['numberValue'] != null) {
      raw = j['numberValue'];
      value = '${j['numberValue']}';
    }
    if (j['booleanValue'] != null) {
      raw = j['booleanValue'] == true;
      value = raw == true ? L10n.current.yes : L10n.current.no;
    }
    if (j['jsonValue'] is List) {
      raw = (j['jsonValue'] as List).map((e) => '$e').toList();
      value = (raw as List).map((e) => show('$e')).join(', ');
    }
    if (value == null || value.isEmpty) return null;
    return ListingAttribute(
      _int(j['categoryFieldId'] ?? field['id']),
      L10n.pick('${field['label'] ?? ''}', field['labelEn'] as String?),
      field['unit'] as String?,
      value,
      raw,
    );
  }
}

class Listing {
  final int id;
  final String title;
  final String description;
  final double price;
  final bool isActive;
  final String status;
  final int viewsCount;
  final int favoritesCount;
  final DateTime createdAt;
  final IdName? category;
  final bool categoryHasCarFilter;
  final List<ListingImage> images;
  final ListingUser? user;
  final IdName? city;
  final bool allCities;
  final int? carMakeId;
  final int? carModelId;
  final int? carYear;
  final IdName? carMake;
  final IdName? carModel;
  final List<ListingAttribute> attributes;
  /// Есть 360°-вращение (бейдж «360°»).
  final bool has360;
  /// Превью 360°-вращения; сами кадры — через Api.listing360 (ленивая загрузка).
  final String? preview360;
  /// Есть панорама салона 360°.
  final bool hasInterior;
  /// Есть 360°-тур по комнатам (недвижимость).
  final bool hasTour;
  /// Превью панорамы салона; сама панорама — через Api.media360.
  final String? previewInterior;
  /// Шаблон категории — по нему видно раздел «Транспорт» (там доступна съёмка салона).
  final String? categoryTemplateKey;

  Listing.fromJson(Map<String, dynamic> j)
      : id = _int(j['id']),
        title = '${j['title'] ?? ''}',
        description = '${j['description'] ?? ''}',
        price = _num(j['price']),
        isActive = j['isActive'] != false,
        status = '${j['status'] ?? 'PUBLISHED'}',
        viewsCount = _int(j['viewsCount']),
        favoritesCount = (j['_count'] is Map) ? _int(j['_count']['favorites']) : 0,
        createdAt = DateTime.tryParse('${j['createdAt']}') ?? DateTime.now(),
        category = IdName.fromJson(j['category']),
        categoryHasCarFilter = (j['category'] is Map) && j['category']['hasCarFilter'] == true,
        images = (j['images'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(ListingImage.fromJson)
            .toList(),
        user = j['user'] is Map<String, dynamic> ? ListingUser.fromJson(j['user']) : null,
        city = IdName.fromJson(j['city']),
        allCities = j['allCities'] == true,
        carMakeId = _intN(j['carMakeId']),
        carModelId = _intN(j['carModelId']),
        carYear = _intN(j['carYear']),
        carMake = IdName.fromJson(j['carMake']),
        carModel = IdName.fromJson(j['carModel']),
        attributes = (j['attributes'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(ListingAttribute.fromJson)
            .whereType<ListingAttribute>()
            .toList(),
        has360 = j['has360'] == true,
        preview360 = _preview(j['media360'], 'spin'),
        hasInterior = j['hasInterior'] == true,
        hasTour = j['hasTour'] == true,
        previewInterior = _preview(j['media360'], 'interior'),
        categoryTemplateKey = j['category'] is Map ? j['category']['templateKey'] as String? : null;

  static String? _preview(dynamic media360, String kind) {
    if (media360 is! List) return null;
    for (final m in media360) {
      if (m is Map && m['kind'] == kind && m['previewUrl'] is String && (m['previewUrl'] as String).isNotEmpty) {
        return m['previewUrl'] as String;
      }
    }
    return null;
  }

  /// Раздел «Транспорт» — там доступна панорама салона (как isTransportCategory на сервере).
  bool get isTransport => isTransportTemplateKey(categoryTemplateKey);

  /// Раздел «Недвижимость» — доступен 360°-тур (план + панорамы комнат).
  bool get isRealEstate => isRealEstateTemplateKey(categoryTemplateKey);

  bool get isDraft => status == 'DRAFT';

  /// Как getCoverUrl во frontend/services/listings.ts.
  String? get coverUrl {
    final imgs = images.where((i) => i.isImage).toList();
    if (imgs.isEmpty) return null;
    return imgs.firstWhere((i) => i.isCover, orElse: () => imgs.first).url;
  }

  String? get cityLabel => allCities ? L10n.current.allCities : city?.name;
}

class Category {
  final int id;
  final String nameRu;
  final String? nameEn;
  final String? imageUrl;
  final int? parentId;
  final bool hasCarFilter;
  final String? templateKey;
  final List<Category> children;

  Category.fromJson(Map<String, dynamic> j)
      : id = _int(j['id']),
        nameRu = '${j['name'] ?? ''}',
        nameEn = j['nameEn'] as String?,
        imageUrl = j['imageUrl'] as String?,
        parentId = _intN(j['parentId']),
        hasCarFilter = j['hasCarFilter'] == true,
        templateKey = j['templateKey'] as String?,
        children = (j['children'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(Category.fromJson)
            .toList();

  /// Название на языке интерфейса (EN — если заполнено в админке).
  String get name => L10n.pick(nameRu, nameEn);

  /// Раздел «Транспорт» — доступна панорама салона (как isTransportCategory на сервере).
  bool get isTransport => isTransportTemplateKey(templateKey);
}

/// Как isTransportCategory в backend/api/src/listings/media360.service.ts.
bool isTransportTemplateKey(String? k) => k != null && (k == 'root:TRANSPORT' || k.startsWith('transport:'));

/// Как isRealEstateCategory в backend/api/src/listings/tour.util.ts.
bool isRealEstateTemplateKey(String? k) => k != null && (k == 'root:REAL_ESTATE' || k.startsWith('real_estate:'));

class CategoryField {
  final int id;
  final String labelRu;
  final String? labelEn;
  final List<String> optionsEn;
  final String type; // TEXT | NUMBER | BOOLEAN | SELECT | MULTISELECT
  final String? unit;
  final List<String> options;
  final bool required;
  final bool showInForm;

  CategoryField.fromJson(Map<String, dynamic> j)
      : id = _int(j['id']),
        labelRu = '${j['label'] ?? ''}',
        labelEn = j['labelEn'] as String?,
        optionsEn = (j['optionsEn'] as List? ?? []).map((e) => '$e').toList(),
        type = '${j['type'] ?? 'TEXT'}',
        unit = j['unit'] as String?,
        options = (j['options'] as List? ?? []).map((e) => '$e').toList(),
        required = j['required'] == true,
        showInForm = j['showInForm'] != false;

  String get label => L10n.pick(labelRu, labelEn);

  /// Подпись варианта (значение в БД остаётся русским).
  String optionLabel(String value) {
    final i = options.indexOf(value);
    return i >= 0 && i < optionsEn.length ? L10n.pick(value, optionsEn[i]) : value;
  }
}

class City {
  final int id;
  final String name;
  final String type;
  final String? regionName;

  City.all()
      : id = 0,
        name = L10n.current.allCities,
        type = 'ALL',
        regionName = null;

  City.fromJson(Map<String, dynamic> j)
      : id = _int(j['id']),
        name = '${j['name'] ?? ''}',
        type = '${j['type'] ?? 'CITY'}',
        regionName = (j['region'] is Map) ? '${j['region']['name']}' : null;
}

class CarModel {
  final int id;
  final String name;
  final String? generation;
  final int yearFrom;
  final int? yearTo;

  CarModel.fromJson(Map<String, dynamic> j)
      : id = _int(j['id']),
        name = '${j['name'] ?? ''}',
        generation = j['generation'] as String?,
        yearFrom = _int(j['yearFrom']),
        yearTo = _intN(j['yearTo']);

  String get label {
    final years = '$yearFrom–${yearTo ?? L10n.current.yearsToPresent}';
    return generation != null && generation!.isNotEmpty ? '$name $generation ($years)' : '$name ($years)';
  }
}

class UserProfile {
  final int id;
  final String email;
  final String? name;
  final String? phone;
  final String? avatarUrl;
  final String role;
  final IdName? city;
  final String accountType;
  final String? legalName;
  final bool isVerifiedSeller;

  UserProfile.fromJson(Map<String, dynamic> j)
      : id = _int(j['id']),
        email = '${j['email'] ?? ''}',
        name = j['name'] as String?,
        phone = j['phone'] as String?,
        avatarUrl = j['avatarUrl'] as String?,
        role = '${j['role'] ?? 'USER'}',
        city = IdName.fromJson(j['city']),
        accountType = '${j['accountType'] ?? 'PERSON'}',
        legalName = j['legalProfile'] is Map ? j['legalProfile']['name'] as String? : null,
        isVerifiedSeller = j['isVerifiedSeller'] == true;

  String get displayName => (name != null && name!.trim().isNotEmpty) ? name! : (email.isNotEmpty ? email : (phone ?? ''));
}

/// GET /users/me/legal: тип аккаунта и реквизиты (поля — как в API, см. util/legal.dart).
class LegalState {
  final String accountType;
  final Map<String, String>? profile;

  LegalState.fromJson(Map<String, dynamic> j)
      : accountType = '${j['accountType'] ?? 'PERSON'}',
        profile = j['profile'] is Map
            ? {
                for (final e in (j['profile'] as Map).entries)
                  if (e.value != null) '${e.key}': '${e.value}',
              }
            : null;
}

/// Фильтры поиска — те же параметры, что у getListings на сайте.
/// Виртуальная категория «Объявления 360°» (GET /categories/special/360).
class Category360 {
  final bool showOnHome;
  final String? imageUrl;
  final int count;

  Category360.fromJson(Map<String, dynamic> j)
      : showOnHome = j['showOnHome'] != false,
        imageUrl = j['imageUrl'] as String?,
        count = _int(j['count']);
}

class ListingFilter {
  String search;
  int? categoryId;
  String? categoryName;
  bool categoryHasCarFilter;
  int? cityId;
  String? cityName;
  int? minPrice;
  int? maxPrice;
  int? carMakeId;
  String? carMakeName;
  int? carModelId;
  String? carModelName;
  int? carYearFrom;
  int? carYearTo;
  /// Раздел «Объявления 360°»: только объявления с 360°-контентом и базовые фильтры.
  bool section360;
  /// Тип 360°-контента: spin | interior | tour (null — любой).
  String? kind360;
  /// relevance | cheap | expensive | new
  String sort;

  ListingFilter({
    this.search = '',
    this.categoryId,
    this.categoryName,
    this.categoryHasCarFilter = false,
    this.cityId,
    this.cityName,
    this.minPrice,
    this.maxPrice,
    this.carMakeId,
    this.carMakeName,
    this.carModelId,
    this.carModelName,
    this.carYearFrom,
    this.carYearTo,
    this.section360 = false,
    this.kind360,
    this.sort = 'relevance',
  });

  ListingFilter copy() => ListingFilter(
        search: search,
        categoryId: categoryId,
        categoryName: categoryName,
        categoryHasCarFilter: categoryHasCarFilter,
        cityId: cityId,
        cityName: cityName,
        minPrice: minPrice,
        maxPrice: maxPrice,
        carMakeId: carMakeId,
        carMakeName: carMakeName,
        carModelId: carModelId,
        carModelName: carModelName,
        carYearFrom: carYearFrom,
        carYearTo: carYearTo,
        section360: section360,
        kind360: kind360,
        sort: sort,
      );

  Map<String, String> toQuery() => {
        if (search.trim().isNotEmpty) 'search': search.trim(),
        if (categoryId != null) 'categoryId': '$categoryId',
        if (cityId != null) 'cityId': '$cityId',
        if (minPrice != null) 'minPrice': '$minPrice',
        if (maxPrice != null) 'maxPrice': '$maxPrice',
        if (carMakeId != null) 'carMakeId': '$carMakeId',
        if (carModelId != null) 'carModelId': '$carModelId',
        if (carYearFrom != null) 'carYearFrom': '$carYearFrom',
        if (carYearTo != null) 'carYearTo': '$carYearTo',
        if (section360) 'has360': 'true',
        if (section360 && kind360 != null) 'kind360': kind360!,
        if (sort != 'relevance') 'sort': sort,
      };

  int get activeCount => [
        categoryId,
        cityId,
        minPrice,
        maxPrice,
        carMakeId,
        carModelId,
        carYearFrom,
        carYearTo,
        kind360,
        if (sort != 'relevance') sort,
      ].where((e) => e != null).length;
}

// ── Чаты (frontend/services/chat.ts) ─────────────────────────────────────────

class ChatUser {
  final int id;
  final String? name;
  final String? avatarUrl;

  const ChatUser(this.id, {this.name, this.avatarUrl});

  static ChatUser? fromJson(dynamic j) => j is Map<String, dynamic>
      ? ChatUser(_int(j['id']), name: j['name'] as String?, avatarUrl: j['avatarUrl'] as String?)
      : null;

  String get displayName => (name != null && name!.trim().isNotEmpty) ? name! : L10n.current.user;
}

class Message {
  final int id;
  final int chatId;
  final int senderId;
  final String? text;
  final String? audioUrl;
  final double? audioDuration;
  final bool isRead;
  final DateTime createdAt;

  Message.fromJson(Map<String, dynamic> j)
      : id = _int(j['id']),
        chatId = _int(j['chatId']),
        senderId = _int(j['senderId']),
        text = j['text'] as String?,
        audioUrl = j['audioUrl'] as String?,
        audioDuration = j['audioDuration'] == null ? null : _num(j['audioDuration']),
        isRead = j['isRead'] == true,
        createdAt = (DateTime.tryParse('${j['createdAt']}') ?? DateTime.now()).toLocal();
}

class Chat {
  final int id;
  final int initiatorId;
  final int ownerId;
  final int listingId;
  final Message? lastMessage;
  final ChatUser? initiator;
  final ChatUser? owner;
  final String? listingTitle;
  final int unread;

  Chat.fromJson(Map<String, dynamic> j)
      : id = _int(j['id']),
        initiatorId = _int(j['initiatorId']),
        ownerId = _int(j['ownerId']),
        listingId = _int(j['listingId']),
        lastMessage = (j['messages'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(Message.fromJson)
            .firstOrNull,
        initiator = ChatUser.fromJson(j['initiator']),
        owner = ChatUser.fromJson(j['owner']),
        listingTitle = (j['listing'] is Map) ? '${j['listing']['title']}' : null,
        unread = (j['_count'] is Map) ? _int(j['_count']['messages']) : 0;

  /// Собеседник для текущего пользователя (getInterlocutor на сайте).
  ChatUser? interlocutor(int myId) => myId == initiatorId ? owner : initiator;

  int receiverId(int myId) => myId == initiatorId ? ownerId : initiatorId;
}

/// Машинный перевод объявления — ответ GET /listings/:id/translation.
class ListingTranslation {
  const ListingTranslation({required this.lang, required this.title, required this.description, this.sourceLang});
  final String lang;
  final String? sourceLang;
  final String title;
  final String description;

  factory ListingTranslation.fromJson(dynamic j) {
    final m = j is Map ? j : const {};
    return ListingTranslation(
      lang: '${m['lang'] ?? ''}',
      sourceLang: m['sourceLang'] as String?,
      title: '${m['title'] ?? ''}',
      description: '${m['description'] ?? ''}',
    );
  }
}

// ── 360°-тур по недвижимости ───────────────────────────────────────────────

/// План помещения (этаж).
class TourPlan {
  const TourPlan({required this.id, required this.url, required this.width, required this.height, this.title});
  final int id;
  final String url;
  final int width;
  final int height;
  final String? title;

  double get aspect => height > 0 ? width / height : 1;

  factory TourPlan.fromJson(Map<String, dynamic> j) => TourPlan(
        id: _int(j['id']),
        url: '${j['url'] ?? ''}',
        width: _int(j['width']),
        height: _int(j['height']),
        title: j['title'] as String?,
      );
}

/// Комната тура: панорама 2:1 и (необязательно) точка на плане (x, y — доли 0..1).
class TourRoom {
  const TourRoom({
    required this.id,
    required this.name,
    this.planId,
    this.x,
    this.y,
    this.panoramaUrl,
    this.previewUrl,
    this.status = 'empty',
    this.error,
  });
  final int id;
  final String name;
  final int? planId;
  final double? x;
  final double? y;
  final String? panoramaUrl;
  final String? previewUrl;
  /// empty | processing | ready | failed
  final String status;
  final String? error;

  bool get isReady => status == 'ready' && panoramaUrl != null;
  bool get isProcessing => status == 'processing';
  bool get isFailed => status == 'failed';
  bool get isPlaced => planId != null && x != null && y != null;

  factory TourRoom.fromJson(Map<String, dynamic> j) => TourRoom(
        id: _int(j['id']),
        name: '${j['name'] ?? ''}',
        planId: _intN(j['planId']),
        x: (j['x'] as num?)?.toDouble(),
        y: (j['y'] as num?)?.toDouble(),
        panoramaUrl: j['panoramaUrl'] as String?,
        previewUrl: j['previewUrl'] as String?,
        status: '${j['status'] ?? 'empty'}',
        error: j['error'] as String?,
      );
}

class ListingTour {
  const ListingTour({this.plans = const [], this.rooms = const [], this.editable = false});
  final List<TourPlan> plans;
  final List<TourRoom> rooms;
  final bool editable;

  List<TourRoom> get readyRooms => rooms.where((r) => r.isReady).toList();

  factory ListingTour.fromJson(dynamic j) {
    final m = j is Map<String, dynamic> ? j : const <String, dynamic>{};
    return ListingTour(
      plans: (m['plans'] as List? ?? []).whereType<Map<String, dynamic>>().map(TourPlan.fromJson).toList(),
      rooms: (m['rooms'] as List? ?? []).whereType<Map<String, dynamic>>().map(TourRoom.fromJson).toList(),
      editable: m['editable'] == true,
    );
  }
}
