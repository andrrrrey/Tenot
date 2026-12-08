import { createHash } from 'node:crypto';
import type { FilterTemplate, FilterTemplateField, FilterTemplateNode } from './filter-templates';

/**
 * Дополнения к дереву категорий поверх filter-templates.generated.json.
 *
 * Сгенерированный файл собирается скриптом scripts/build-filter-templates.mjs из .md-выгрузок,
 * поэтому ручные расширения живут здесь: новые корневые разделы, новые подкатегории,
 * переносы и переименования существующих узлов. templateKey существующих узлов не меняется,
 * поэтому объявления и поля при переносе сохраняются.
 *
 * После правок этого файла увеличьте FILTER_TEMPLATE_VERSION в categories.service.ts —
 * тогда API при старте синхронизирует дерево в БД.
 */

// ---------- Описание узлов и полей ----------

type FieldSpec = Omit<FilterTemplateField, 'key' | 'sortOrder'> & { key?: string };
type NodeSpec = { name: string; fields: FieldSpec[]; children: NodeSpec[] };

const field = (label: string, type: FilterTemplateField['type'], options: string[] | null = null, unit: string | null = null): FieldSpec => ({
  label, type, options, unit, required: false, filterable: true, showInForm: true,
});
const txt = (label: string) => field(label, 'TEXT');
const num = (label: string, unit: string | null = null) => field(label, 'NUMBER', null, unit);
const sel = (label: string, options: string[]) => field(label, 'SELECT', options);
const multi = (label: string, options: string[]) => field(label, 'MULTISELECT', options);
const bool = (label: string) => field(label, 'BOOLEAN');

/** Узел: n('Имя', [поля], [дети]) или n('Имя', [дети]) — поля можно опустить. */
function n(name: string, a: Array<FieldSpec | NodeSpec> = [], b: NodeSpec[] = []): NodeSpec {
  const isField = (x: FieldSpec | NodeSpec): x is FieldSpec => 'type' in x;
  return { name, fields: a.filter(isField), children: [...a.filter((x): x is NodeSpec => !isField(x)), ...b] };
}
/** Список простых подкатегорий без собственных полей (поля наследуются от родителя). */
const leaves = (...names: string[]) => names.map((name) => n(name));

// ---------- Повторяющиеся наборы полей ----------

const CONDITION = sel('Состояние', ['Новое', 'Б/у']);
const DELIVERY = multi('Способ получения', ['Самовывоз', 'Доставка', 'Отправка в другой город']);

const PART_FIELDS = [txt('Марка авто'), txt('Модель авто'), txt('Номер детали (OEM)'), sel('Происхождение', ['Оригинал', 'Аналог']), txt('Производитель'), CONDITION];

const FOOD_FIELDS = [
  sel('Продавец', ['Частное лицо', 'Фермерское хозяйство', 'Производство', 'Магазин']),
  sel('Наличие', ['В наличии', 'На заказ']),
  num('Вес или объём'),
  sel('Единица', ['г', 'кг', 'мл', 'л', 'шт']),
  bool('Есть декларация или сертификат'),
  DELIVERY,
];

const CATERING_FIELDS = [
  num('Количество гостей от'),
  num('Количество гостей до'),
  num('Цена за персону', '₽'),
  num('Минимальный заказ', '₽'),
  multi('Кухня', ['Русская', 'Европейская', 'Кавказская', 'Азиатская', 'Восточная', 'Итальянская', 'Вегетарианская', 'Халяль', 'Смешанная']),
  bool('Выезд за город'),
  bool('Обслуживание персоналом'),
];

const TRAVEL_FIELDS = [
  txt('Направление'),
  num('Длительность, дней'),
  num('Количество человек'),
  multi('Что входит в стоимость', ['Проживание', 'Питание', 'Трансфер', 'Экскурсии', 'Снаряжение', 'Страховка', 'Перелёт']),
  sel('Формат', ['Групповой', 'Индивидуальный']),
];

const KIDS_AGE = sel('Возраст ребёнка', ['0–1 год', '1–3 года', '3–7 лет', '7–14 лет', 'Старше 14 лет']);

const EXCHANGE_FIELDS = [
  txt('Что хочу получить взамен'),
  sel('Доплата', ['Без доплаты', 'Готов доплатить', 'С доплатой от вас']),
  CONDITION,
];

// ---------- Новые корневые разделы ----------

type RootSpec = { profile: string; name: string; fields: FieldSpec[]; children: NodeSpec[] };

const NEW_ROOTS: RootSpec[] = [
  {
    profile: 'FOOD',
    name: 'Еда и продукты',
    fields: FOOD_FIELDS,
    children: [
      n('Домашняя кухня', [
        n('Готовые блюда'),
        n('Пельмени, вареники, полуфабрикаты'),
        n('Соленья, варенье, заготовки'),
        n('Выпечка и пироги'),
        n('Блюда на заказ'),
      ]),
      n('Торты и десерты на заказ', [txt('Начинка'), num('Вес, кг', 'кг')], leaves('Торты', 'Капкейки и пирожные', 'Пряники и печенье', 'Конфеты ручной работы')),
      n('Фермерские продукты', leaves('Мясо и птица', 'Молоко и молочные продукты', 'Яйца', 'Овощи и зелень', 'Фрукты и ягоды', 'Мёд')),
      n('Рыба и дичь', leaves('Свежая рыба', 'Копчёная и вяленая рыба', 'Дичь')),
      n('Здоровое питание', leaves('Готовые рационы', 'ПП и спортивные рационы', 'Веганское', 'Без глютена и сахара')),
      n('Кофе, чай, травы', leaves('Кофе собственной обжарки', 'Чай', 'Травяные сборы')),
      n('Продукция производителей', leaves('Оптовые поставки', 'Малое производство', 'Подарочные наборы')),
    ],
  },
  {
    profile: 'CATERING',
    name: 'Кейтеринг и мероприятия',
    fields: CATERING_FIELDS,
    children: [
      n('Фуршеты', leaves('Выездные фуршеты', 'Фуршет в офис')),
      n('Банкеты и корпоративы'),
      n('Кофе-брейки'),
      n('Корпоративное питание', leaves('Обеды в офис', 'Бизнес-ланчи по подписке')),
      n('Выездной бар', leaves('Бариста', 'Коктейльный бар')),
      n('Гриль и барбекю на выезде', leaves('Шашлык и барбекю', 'Плов и блюда в казане')),
      n('Кенди-бар и торты на мероприятие'),
      n('Повар на дом', leaves('Частный шеф', 'Ужин на дому')),
      n('Персонал для мероприятий', leaves('Официанты', 'Бармены', 'Повара', 'Хостес')),
      n('Аренда для мероприятий', [CONDITION], leaves('Посуда', 'Текстиль', 'Мебель', 'Шатры')),
      n('Банкетные залы и рестораны', [num('Вместимость, человек')]),
    ],
  },
  {
    profile: 'KIDS',
    name: 'Детский мир',
    fields: [],
    children: [
      n('Для новорождённых', [CONDITION], leaves('Конверты и пледы', 'Люльки и колыбели', 'Радионяни и видеоняни', 'Шезлонги и качели')),
      n('Кормление', [CONDITION], leaves('Бутылочки и соски', 'Стульчики для кормления', 'Молокоотсосы', 'Стерилизаторы и подогреватели', 'Детское питание')),
      n('Товары для мам', [CONDITION], leaves('Одежда для беременных', 'Слинги и эргорюкзаки')),
      n('Детский транспорт', [CONDITION], leaves('Велосипеды', 'Электромобили', 'Санки и ватрушки')),
      n('Школьные товары', [CONDITION], leaves('Ранцы и рюкзаки', 'Школьная форма', 'Канцелярия')),
      n('Развивающие игры и книги', [KIDS_AGE, CONDITION]),
      n('Услуги для детей', leaves('Кружки и секции', 'Детские праздники и аниматоры', 'Репетиторы', 'Логопеды и психологи', 'Детские лагеря')),
    ],
  },
  {
    profile: 'TRAVEL',
    name: 'Туризм и путешествия',
    fields: [],
    children: [
      n('Туры', [...TRAVEL_FIELDS], leaves('Пляжные', 'Экскурсионные', 'Горнолыжные', 'Оздоровительные', 'Гастрономические')),
      n('Экскурсии и гиды', [txt('Направление'), num('Длительность, часов'), sel('Формат', ['Групповой', 'Индивидуальный'])], leaves('Пешие', 'Автобусные', 'Индивидуальные')),
      n('Активный отдых', [...TRAVEL_FIELDS], leaves('Сплавы', 'Походы', 'Конные прогулки', 'Джип-туры', 'Туры на рыбалку и охоту')),
      n('Где остановиться', [txt('Направление'), num('Количество мест')], leaves('Базы отдыха', 'Глэмпинги', 'Турбазы', 'Гостевые дома')),
      n('Трансфер и аренда авто с водителем', [num('Количество мест')]),
      n('Прокат снаряжения', [num('Цена за сутки', '₽')], leaves('Палатки и спальники', 'SUP-доски и байдарки', 'Лыжи и сноуборды')),
      n('Визы, страхование, документы'),
    ],
  },
  {
    profile: 'EXCHANGE',
    name: 'Обмен',
    fields: EXCHANGE_FIELDS,
    children: [
      n('Электроника'),
      n('Одежда и обувь'),
      n('Детские вещи'),
      n('Для дома и дачи'),
      n('Транспорт и запчасти'),
      n('Хобби, спорт, книги'),
      n('Недвижимость', [txt('Что предлагаю'), txt('Что ищу')]),
      n('Бартер услуг', [txt('Какую услугу предлагаю'), txt('Какую услугу ищу')]),
      n('Отдам даром', [CONDITION, DELIVERY]),
      n('Другое'),
    ],
  },
];

// ---------- Подкатегории в существующих разделах ----------

/** Путь — имена узлов от корня раздела (без имени корня). Пустой путь — сам корень. */
type AddOp = { profile: string; path: string[]; nodes: NodeSpec[] };

const ADDITIONS: AddOp[] = [
  // Транспорт: запчасти по узлам
  {
    profile: 'TRANSPORT', path: ['Запчасти и аксессуары', 'Запчасти', 'Для автомобилей'],
    nodes: [
      n('Ходовая и подвеска', PART_FIELDS), n('Тормозная система', PART_FIELDS), n('Рулевое управление', PART_FIELDS),
      n('Оптика и фары', PART_FIELDS), n('Стёкла', PART_FIELDS), n('Электрика и датчики', PART_FIELDS),
      n('Охлаждение и кондиционер', PART_FIELDS), n('Выхлопная система', PART_FIELDS), n('Топливная система', PART_FIELDS),
      n('Салон', PART_FIELDS), n('Авто на разбор, контрактные агрегаты', PART_FIELDS),
    ],
  },
  {
    profile: 'TRANSPORT', path: ['Запчасти и аксессуары', 'Шины, диски и колёса'],
    nodes: [
      n('Колпаки', [num('Диаметр, дюйм'), CONDITION]),
      n('Крепёж колёс и секретки', [txt('Размер резьбы'), CONDITION]),
      n('Датчики давления в шинах', [txt('Марка авто'), CONDITION]),
      n('Камеры', [num('Диаметр, дюйм'), CONDITION]),
    ],
  },
  {
    profile: 'TRANSPORT', path: ['Запчасти и аксессуары'],
    nodes: [
      n('Тюнинг', [txt('Марка авто'), CONDITION], leaves('Обвесы и спойлеры', 'Чип-тюнинг', 'Выхлоп и впуск', 'Подвеска и занижение')),
      n('ГБО', [txt('Поколение ГБО'), CONDITION]),
      n('Радар-детекторы', [CONDITION]),
    ],
  },
  {
    profile: 'TRANSPORT', path: [],
    nodes: [
      n('Электротранспорт', [num('Запас хода, км', 'км'), num('Максимальная скорость, км/ч', 'км/ч'), CONDITION], leaves('Электросамокаты', 'Электроскутеры', 'Моноколёса', 'Электровелосипеды')),
    ],
  },

  // Растения
  {
    profile: 'HOME', path: ['Растения'],
    nodes: [
      n('Рассада', [DELIVERY], leaves('Овощная', 'Цветочная')),
      n('Семена', [DELIVERY]),
      n('Саженцы', [txt('Сорт'), num('Возраст, лет'), DELIVERY], leaves('Плодовые деревья', 'Ягодные кустарники', 'Хвойные')),
      n('Орхидеи'),
      n('Суккуленты и кактусы'),
      n('Луковичные'),
      n('Горшки и кашпо'),
      n('Гидропоника и фитолампы', [CONDITION]),
    ],
  },
  {
    profile: 'HOME', path: ['Растения', 'Садовые растения'],
    nodes: [n('Рулонный газон')],
  },

  // Мебель
  {
    profile: 'HOME', path: ['Мебель и интерьер'],
    nodes: [
      n('Офисная мебель', [txt('Материал'), CONDITION], leaves('Офисные столы', 'Офисные кресла', 'Мебель для переговорных', 'Стойки ресепшн', 'Офисные перегородки')),
      n('Мебель для кафе и ресторанов', [CONDITION], leaves('Столы', 'Стулья', 'Барные стулья', 'Диваны и банкетки')),
      n('Мебель для ванной', [txt('Материал'), num('Ширина, см', 'см'), CONDITION]),
      n('Антиквариат и винтажная мебель', [txt('Эпоха или год'), CONDITION]),
    ],
  },

  // Услуги
  {
    profile: 'SERVICES', path: [],
    nodes: [
      n('Обучение и курсы', [sel('Формат', ['Онлайн', 'Очно', 'С выездом']), num('Цена за занятие', '₽')], leaves('Репетиторы', 'Иностранные языки', 'IT и программирование', 'Автошколы', 'Музыка и творчество', 'Спорт и фитнес')),
      n('Мебель на заказ и ремонт мебели', leaves('Изготовление мебели', 'Сборка мебели', 'Перетяжка', 'Реставрация', 'Мебельные перевозки')),
      n('Ландшафтный дизайн и озеленение', leaves('Ландшафтный дизайн', 'Озеленение офисов', 'Аренда растений')),
      n('Свадьба', leaves('Ведущие', 'Декор и флористика', 'Организация свадеб')),
    ],
  },

  // Личные вещи
  {
    profile: 'PERSONAL', path: ['Красота и здоровье'],
    nodes: [n('Спортивное питание', [txt('Производитель'), txt('Срок годности')], leaves('Протеин', 'Гейнеры', 'Аминокислоты и BCAA', 'Батончики'))],
  },
  {
    profile: 'PERSONAL', path: ['Одежда, обувь, аксессуары'],
    nodes: [n('Свадебная мода', [txt('Размер'), CONDITION], leaves('Свадебные платья', 'Мужские свадебные костюмы', 'Аксессуары для невесты'))],
  },

  // Электроника
  {
    profile: 'ELECTRONICS', path: ['Аудио и видео'],
    nodes: [n('Наушники', [CONDITION]), n('Колонки и акустика', [CONDITION])],
  },
  {
    profile: 'ELECTRONICS', path: [],
    nodes: [
      n('Умные часы и браслеты', [txt('Производитель'), CONDITION]),
      n('Умный дом', [CONDITION], leaves('Умные колонки', 'Датчики и камеры', 'Умное освещение', 'Умные розетки и выключатели')),
      n('Квадрокоптеры', [txt('Производитель'), num('Время полёта, мин', 'мин'), CONDITION]),
    ],
  },

  // Животные
  {
    profile: 'ANIMALS', path: [],
    nodes: [
      n('Грызуны'),
      n('Рептилии'),
      n('Сельскохозяйственные животные', leaves('Лошади', 'Коровы и козы', 'Овцы', 'Свиньи', 'Птица (куры, утки, гуси)', 'Кролики')),
    ],
  },
  {
    profile: 'ANIMALS', path: ['Товары для животных'],
    nodes: [
      n('Для птиц', [CONDITION]),
      n('Для грызунов', [CONDITION]),
      n('Для аквариума и террариума', [CONDITION]),
      n('Корма для сельскохозяйственных животных', leaves('Сено и солома', 'Зерно и комбикорм')),
    ],
  },
];

// ---------- Переносы и переименования ----------

type Ref = { profile: string; path: string[] };
type MoveOp = { from: Ref; to: Ref; rename?: string };
type RenameOp = Ref & { name: string };

const MOVES: MoveOp[] = [
  // Еда: продукты из «Для дома и дачи» переезжают в новый раздел
  { from: { profile: 'HOME', path: ['Продукты питания'] }, to: { profile: 'FOOD', path: [] }, rename: 'Продукты' },
  // Кейтеринг: услуга переезжает в новый раздел
  { from: { profile: 'SERVICES', path: ['Доставка продуктов, десертов, кейтеринг'] }, to: { profile: 'CATERING', path: [] }, rename: 'Доставка продуктов и десертов' },
  // Детские товары из «Личных вещей» — в «Детский мир»
  { from: { profile: 'PERSONAL', path: ['Товары для детей и игрушки'] }, to: { profile: 'KIDS', path: [] }, rename: 'Товары для детей' },
  { from: { profile: 'PERSONAL', path: ['Детская одежда и обувь'] }, to: { profile: 'KIDS', path: [] } },
  // Туризм: билеты из «Хобби и отдых»
  { from: { profile: 'HOBBY', path: ['Билеты и путешествия'] }, to: { profile: 'TRAVEL', path: [] }, rename: 'Билеты' },
];

/** Недвижимость: посуточная аренда стояла внутри «Купить жильё». Узлы остаются в разделе (нужны 3D-туры). */
const REAL_ESTATE_SHORT_TERM = 'Снять посуточно';
const REAL_ESTATE_MOVES: MoveOp[] = [
  { from: { profile: 'REAL_ESTATE', path: ['Купить жильё', 'Посуточная сдача'] }, to: { profile: 'REAL_ESTATE', path: [REAL_ESTATE_SHORT_TERM] }, rename: 'Квартиры и дома посуточно' },
  { from: { profile: 'REAL_ESTATE', path: ['Купить жильё', 'Путишествия'] }, to: { profile: 'REAL_ESTATE', path: [REAL_ESTATE_SHORT_TERM] }, rename: 'Жильё для отдыха и путешествий' },
];

const RENAMES: RenameOp[] = [
  { profile: 'REAL_ESTATE', path: ['Купить жилье'], name: 'Купить жильё' },
  { profile: 'REAL_ESTATE', path: ['Купить жильё', 'Дома, дачи, и коттеджи'], name: 'Дома, дачи и коттеджи' },
  { profile: 'REAL_ESTATE', path: ['Комерческая недвижимость'], name: 'Коммерческая недвижимость' },
];

// ---------- Применение ----------

function stableId(value: string) {
  return createHash('sha1').update(value).digest('hex').slice(0, 16);
}

/** Та же нормализация ключа, что в scripts/build-filter-templates.mjs. */
function fieldKey(label: string) {
  const normalized = label.toLocaleLowerCase('ru-RU')
    .replace(/ё/g, 'е')
    .replace(/[^a-zа-я0-9]+/gi, '_')
    .replace(/^_+|_+$/g, '')
    .slice(0, 72);
  return normalized || `field_${stableId(label)}`;
}

function buildFields(specs: FieldSpec[]): FilterTemplateField[] {
  const seen = new Set<string>();
  return specs
    .map(({ key, ...rest }) => ({ ...rest, key: key ?? fieldKey(rest.label) }))
    .filter((f) => !seen.has(f.key) && !!seen.add(f.key))
    .map((f, sortOrder) => ({ ...f, sortOrder }));
}

function appendFields(node: FilterTemplateNode, specs: FieldSpec[]) {
  for (const f of buildFields(specs)) {
    if (node.fields.some((x) => x.key === f.key)) continue;
    node.fields.push({ ...f, sortOrder: node.fields.length });
  }
}

function addNode(parent: FilterTemplateNode, parentPath: string, spec: NodeSpec, prefix: string) {
  const fullPath = `${parentPath}/${spec.name}`;
  let node = parent.children.find((c) => c.name === spec.name);
  if (!node) {
    node = { name: spec.name, templateKey: `${prefix}:${stableId(fullPath)}`, fields: [], children: [] };
    parent.children.push(node);
  }
  appendFields(node, spec.fields);
  for (const child of spec.children) addNode(node, fullPath, child, prefix);
}

export function applyCategoryExtensions(base: FilterTemplate[]): FilterTemplate[] {
  const templates: FilterTemplate[] = JSON.parse(JSON.stringify(base));

  const template = (profile: string) => {
    const t = templates.find((x) => x.profile === profile);
    if (!t) throw new Error(`Category extensions: unknown profile ${profile}`);
    return t;
  };
  const locate = ({ profile, path }: Ref) => {
    const t = template(profile);
    let node = t.root;
    let parent: FilterTemplateNode | null = null;
    let fullPath = t.name;
    for (const name of path) {
      const next = node.children.find((c) => c.name === name);
      if (!next) throw new Error(`Category extensions: node not found ${profile}/${path.join('/')}`);
      parent = node;
      node = next;
      fullPath = `${fullPath}/${name}`;
    }
    return { node, parent, fullPath, prefix: profile.toLowerCase() };
  };
  const move = ({ from, to, rename }: MoveOp) => {
    const src = locate(from);
    if (!src.parent) throw new Error('Category extensions: cannot move a root');
    src.parent.children = src.parent.children.filter((c) => c !== src.node);
    if (rename) src.node.name = rename;
    locate(to).node.children.push(src.node);
  };

  for (const root of NEW_ROOTS) {
    const node: FilterTemplateNode = { name: root.name, templateKey: `root:${root.profile}`, fields: buildFields(root.fields), children: [] };
    templates.push({ profile: root.profile, name: root.name, source: 'filter-templates.extra.ts', root: node });
    for (const child of root.children) addNode(node, root.name, child, root.profile.toLowerCase());
  }

  for (const op of RENAMES) {
    const target = locate(op);
    target.node.name = op.name;
  }

  for (const op of ADDITIONS) {
    const target = locate(op);
    for (const spec of op.nodes) addNode(target.node, target.fullPath, spec, target.prefix);
  }

  const realty = locate({ profile: 'REAL_ESTATE', path: [] });
  addNode(realty.node, realty.fullPath, n(REAL_ESTATE_SHORT_TERM), realty.prefix);
  for (const op of [...MOVES, ...REAL_ESTATE_MOVES]) move(op);

  return templates;
}
