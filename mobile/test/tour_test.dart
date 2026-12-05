import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:tenot/api/api.dart';
import 'package:tenot/api/models.dart';
import 'package:tenot/l10n/l10n.dart';
import 'package:tenot/screens/tour_editor_screen.dart';
import 'package:tenot/state/session.dart';
import 'package:tenot/widgets/panorama_view_screen.dart';
import 'package:tenot/widgets/realty_tour_card.dart';

class _MemoryStorage extends TokenStorage {
  @override
  Future<String?> read() async => null;
  @override
  Future<void> write(String? t) async {}
}

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

Map<String, dynamic> _room(int id, String name, {int? planId, double? x, double? y, String status = 'ready'}) => {
      'id': id,
      'name': name,
      'planId': planId,
      'x': x,
      'y': y,
      'panoramaUrl': status == 'ready' ? '/uploads/p$id.jpg' : null,
      'previewUrl': status == 'ready' ? '/uploads/v$id.jpg' : null,
      'status': status,
    };

const _plan = {'id': 5, 'url': '/uploads/plan.jpg', 'width': 1200, 'height': 800, 'title': '1 этаж'};

Future<void> _pump(WidgetTester tester, Widget child, http.Client client) async {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final session = Session(Api(baseUrl: 'https://example.test', client: client), storage: _MemoryStorage());
  await tester.pumpWidget(ChangeNotifierProvider.value(
    value: session,
    child: MaterialApp(
      locale: const Locale('ru'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: child),
    ),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  test('модели тура', () {
    final t = ListingTour.fromJson({
      'plans': [_plan],
      'rooms': [_room(1, 'Кухня', planId: 5, x: 0.2, y: 0.4), _room(2, 'Спальня', status: 'processing')],
      'editable': true,
    });
    expect(t.plans.single.aspect, 1.5);
    expect(t.rooms.first.isPlaced, isTrue);
    expect(t.rooms.last.isProcessing, isTrue);
    expect(t.readyRooms.map((r) => r.name), ['Кухня']);
    expect(isRealEstateTemplateKey('real_estate:abc'), isTrue);
    expect(isRealEstateTemplateKey('transport:abc'), isFalse);
    expect(Listing.fromJson({'id': 1, 'hasTour': true, 'category': {'templateKey': 'root:REAL_ESTATE'}}).isRealEstate, isTrue);
  });

  testWidgets('карточка тура: точки на плане и переход к панораме', (tester) async {
    final client = MockClient((req) async {
      if (req.url.path.endsWith('/listings/9/tour')) {
        return _json({
          'plans': [_plan],
          'rooms': [_room(1, 'Кухня', planId: 5, x: 0.2, y: 0.4), _room(2, 'Спальня'), _room(3, 'Ванная', status: 'empty')],
        });
      }
      return http.Response('', 404);
    });
    await _pump(tester, const SingleChildScrollView(child: RealtyTourCard(listingId: 9)), client);
    expect(find.byKey(const ValueKey('tour-dot-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('tour-dot-2')), findsNothing); // без точки — только в ленте
    expect(find.byKey(const ValueKey('tour-room-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('tour-room-3')), findsNothing); // без панорамы не показывается
    await tester.tap(find.byKey(const ValueKey('tour-dot-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final screen = tester.widget<PanoramaViewScreen>(find.byType(PanoramaViewScreen));
    expect(screen.rooms!.map((r) => r.name), ['Кухня', 'Спальня']);
    expect(screen.initialIndex, 0);
    expect(find.text('Кухня'), findsWidgets);
  });

  testWidgets('редактор: добавить комнату и поставить её на план', (tester) async {
    final rooms = <Map<String, dynamic>>[];
    final patches = <Map>[];
    final client = MockClient((req) async {
      final p = req.url.path;
      if (p.endsWith('/listings/9/tour') && req.method == 'GET') {
        return _json({'plans': [_plan], 'rooms': rooms, 'editable': true});
      }
      if (p.endsWith('/tour/rooms') && req.method == 'POST') {
        expect(req.body, contains('Гостиная'));
        rooms.add(_room(11, 'Гостиная', status: 'empty'));
        return _json(rooms.last, 201);
      }
      if (p.endsWith('/tour/rooms/11') && req.method == 'PATCH') {
        final body = jsonDecode(req.body) as Map;
        patches.add(body);
        rooms[0] = {...rooms[0], ...body};
        return _json(rooms[0]);
      }
      return http.Response('', 404);
    });
    await _pump(tester, const TourEditorScreen(listingId: 9), client);
    expect(find.text('Комнат пока нет'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tour-add-room')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('tour-name-input')), 'Гостиная');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('tour-room-11')), findsOneWidget);
    expect(find.textContaining('Нет панорамы'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tour-place-11')));
    await tester.pump();
    expect(find.textContaining('Коснитесь плана'), findsOneWidget);
    final plan = find.byKey(const ValueKey('tour-plan'));
    final rect = tester.getRect(plan);
    await tester.tapAt(Offset(rect.left + rect.width * 0.75, rect.top + rect.height * 0.5));
    await tester.pumpAndSettle();
    expect(patches.single['planId'], 5);
    expect((patches.single['x'] as num).toDouble(), closeTo(0.75, 0.01));
    expect((patches.single['y'] as num).toDouble(), closeTo(0.5, 0.01));
    expect(find.byKey(const ValueKey('tour-dot-11')), findsOneWidget);
    expect(find.textContaining('на плане'), findsOneWidget);
  });
}
