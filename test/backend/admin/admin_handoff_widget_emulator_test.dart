import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
// The package exposes this asset-manifest hook specifically for tests.
// ignore: implementation_imports
import 'package:google_fonts/src/google_fonts_base.dart' as font_test;
// Existing resolved dependency; root manifests are coordinator-owned.
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;
import 'package:smartnest/features/admin/data/repositories/admin_account_repository.dart';
import 'package:smartnest/features/admin/data/repositories/admin_repository.dart';
import 'package:smartnest/features/admin/data/repositories/admin_events_repository.dart';
import 'package:smartnest/features/admin/data/repositories/admin_student_callable.dart';
import 'package:smartnest/features/admin/presentation/screens/admin_main_scaffold.dart';
import 'package:smartnest/features/admin/presentation/screens/fee_management_screen.dart';
import 'package:smartnest/features/admin/presentation/widgets/admin_bottom_navigation.dart';
import 'package:smartnest/features/admin/presentation/widgets/student_management_card.dart';
import 'package:smartnest/features/admin/presentation/widgets/staff_management_card.dart';
import 'package:smartnest/features/admin/presentation/widgets/classroom_card.dart';
import 'package:smartnest/features/admin/presentation/widgets/fee_summary_card.dart';
import 'package:smartnest/features/admin/presentation/widgets/form_text_field.dart';

// Run from the module-owned emulator harness, never against a live project.
void main() {
  testWidgets(
    'admin routes, edits, payments and reports retain the emulator adapter',
    (tester) async {
      final oldOverride = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = oldOverride);
      GoogleFonts.config.allowRuntimeFetching = false;
      final fontPath = Platform.environment['SMARTNEST_TEST_FONT_PATH'];
      if (fontPath == null) {
        throw StateError('The emulator harness must supply the SDK test font.');
      }
      final font = (await tester.runAsync(() => File(fontPath).readAsBytes()))!;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      font_test.assetManifest = _FontManifest();
      messenger.setMockMessageHandler('flutter/assets', (message) async {
        final key = utf8.decode(
          message!.buffer.asUint8List(
            message.offsetInBytes,
            message.lengthInBytes,
          ),
        );
        if (key.startsWith('test-fonts/')) return ByteData.sublistView(font);
        return messenger.delegate.send('flutter/assets', message);
      });
      addTearDown(() {
        font_test.assetManifest = null;
        messenger.setMockMessageHandler('flutter/assets', null);
      });
      tester.view.physicalSize = const Size(1280, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final api = (await tester.runAsync(() async {
        final value = _EmulatorApi();
        await value.signIn();
        return value;
      }))!;
      debugPrint('Emulator UI: signed in');
      final auth = StreamController<Future<AdminClaims?>>();
      final source = _RestSource(api);
      Future<void> write(String name, Map<String, Object?> request) async {
        await api.rpc(name, request);
        await source.refresh();
      }

      final repository = FirestoreAdminRepository(
        adminClaims: () => auth.stream,
        source: source,
        studentCallable: (data) => write('adminStudentEnrollment', data),
        staffCallable: (data) => write('adminStaffEmployment', data),
        classroomCallable: (data) => write('adminClassroomManagement', data),
        billingCallable: (data) => write('adminBilling', data),
      );
      final account = _Account();
      auth.add(Future.value(api.claims));
      await tester.pump();
      await tester.runAsync(source.refresh);
      await tester.pump();
      expect(repository.error, isNull);
      expect(repository.students.single.id, 'demo-student-amaya');
      debugPrint('Emulator UI: canonical streams loaded');
      final events = FirestoreAdminEventsRepository(
        session: repository,
        watch: (_) => Stream.value(const []),
        write: (data) => write('adminNurseryEvents', data),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: AdminMainScaffold(
            repository: repository,
            account: account,
            events: events,
            reportingCall: (data) => api.rpc('adminReporting', data),
          ),
        ),
      );
      await tester.runAsync(api.drain);
      await tester.pumpAndSettle();
      debugPrint('Emulator UI: dashboard and report loaded');
      expect(find.textContaining('Emulator Administrator'), findsWidgets);
      expect(find.textContaining('Dr. Sarah Jenkins'), findsNothing);
      Future<void> tab(int index) async {
        tester
            .widget<AdminBottomNavigation>(find.byType(AdminBottomNavigation))
            .onTap(index);
        await tester.pumpAndSettle();
      }

      Future<void> scroll(Finder target) => tester.scrollUntilVisible(
        target,
        300,
        scrollable: find
            .byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.axisDirection == AxisDirection.down,
            )
            .first,
      );

      Future<void> submit(Finder button) async {
        await tester.ensureVisible(button);
        final widget = tester.widget(button);
        final dynamic callback = widget is ElevatedButton
            ? widget.onPressed
            : (widget as FilledButton).onPressed;
        await tester.runAsync(() async {
          await callback();
          await api.drain();
        });
        await tester.pumpAndSettle();
      }

      void field(String label, String value) {
        final widget = tester.widget<FormTextField>(
          find.byWidgetPredicate((w) => w is FormTextField && w.label == label),
        );
        widget.controller.text = value;
      }

      await tab(1);
      final card = find.byType(StudentManagementCard).first;
      await scroll(card);
      tester.widget<StudentManagementCard>(card).onEdit!();
      await tester.pumpAndSettle();
      field('Student Full Name', 'Amaya Emulator Edited');
      field('Parent or Guardian Full Name', 'Fictional Guardian');
      field('Guardian Phone', '0771234567');
      field('Emergency Contact', '0771234567');
      await submit(find.widgetWithText(ElevatedButton, 'Save Changes'));
      expect(repository.students.single.fullName, 'Amaya Emulator Edited');
      debugPrint('Emulator UI: student edit persisted');
      expect(find.text('Amaya Emulator Edited'), findsWidgets);
      tester
          .widget<StudentManagementCard>(
            find.byType(StudentManagementCard).first,
          )
          .onManageFees!();
      await tester.pumpAndSettle();
      expect(find.byType(FeeManagementScreen), findsOneWidget);
      final invoice = find.byType(FeeSummaryCard).first;
      await scroll(invoice);
      tester.widget<FeeSummaryCard>(invoice).onRecordPayment!();
      await tester.pumpAndSettle();
      field('Amount received (LKR)', '1.25');
      await submit(find.widgetWithText(FilledButton, 'Save Mock Payment'));
      expect(repository.fees.single.paidAmount, 5001.50);
      debugPrint('Emulator UI: payment persisted');
      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await tester.pumpAndSettle();
      await tab(2);
      await scroll(find.byType(StaffManagementCard).first);
      expect(
        tester
            .widget<StaffManagementCard>(find.byType(StaffManagementCard).first)
            .staff
            .id,
        'demo-staff-nethmi',
      );
      await tab(3);
      await scroll(find.byType(ClassroomCard).first);
      expect(
        tester
            .widget<ClassroomCard>(find.byType(ClassroomCard).first)
            .classroom
            .id,
        'demo-room-explorers',
      );
      await tab(4);
      expect(find.text('Nursery Reports'), findsWidgets);
      await scroll(find.textContaining('Invoiced:'));
      expect(find.textContaining('15,000.25'), findsWidgets);
      debugPrint('Emulator UI: staff, classroom and reports verified');
      await tester.tap(find.byKey(const Key('admin_profile_button')));
      await tester.pumpAndSettle();
      expect(find.text('Emulator Administrator'), findsOneWidget);
      expect(find.text('SmartNest Fictional Emulator Nursery'), findsOneWidget);
      debugPrint('Emulator UI: scoped profile verified');
      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await tester.pumpAndSettle();
      auth.add(Future.value(null));
      await tester.pumpAndSettle();
      expect(repository.students, isEmpty);
      expect(find.text('Sign in to view nursery records.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      debugPrint('Emulator UI: signed-out state verified');
      await tester.pumpWidget(const SizedBox());
      events.dispose();
      account.dispose();
      repository.dispose();
      api.client.close();
      unawaited(auth.close());
      unawaited(source.close());
      debugPrint('Emulator UI: disposed');
    },
    skip: !const bool.fromEnvironment('SMARTNEST_ADMIN_EMULATOR_TEST'),
  );
}

class _Account extends AdminAccountRepository {
  @override
  AdminIdentity get identity => const AdminIdentity(
    uid: 'demo-admin-north',
    fullName: 'Emulator Administrator',
    email: 'demo-admin-north@example.test',
  );
  @override
  Future<void> signOut() async {}
}

// Layout and wiring checks use an SDK font offline, without changing app assets.
class _FontManifest extends AssetManifest {
  @override
  List<String> listAssets() => [
    for (final family in [
      'Inter',
      'Poppins',
      'NotoSansSinhala',
      'NotoSansTamil',
    ])
      for (final weight in [
        'Thin',
        'ExtraLight',
        'Light',
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
        'Black',
      ])
        'test-fonts/$family-$weight.ttf',
  ];
  @override
  List<AssetMetadata>? getAssetVariants(String key) => null;
}

class _EmulatorApi {
  final Zone _ioZone = Zone.current;
  static const project = 'demo-smartnest-handoff';
  final client = http.Client();
  late String token;
  late AdminClaims claims;
  final _pending = <Future<Map<String, Object?>>>[];
  String host(String key) {
    final value = Platform.environment[key] ?? '';
    if (!RegExp(r'^(127\.0\.0\.1|localhost):\d+$').hasMatch(value)) {
      throw StateError('Loopback emulator required.');
    }
    return value;
  }

  String get root =>
      'http://${host('FIRESTORE_EMULATOR_HOST')}/v1/projects/$project/databases/(default)/documents';
  Map<String, String> get headers => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };
  Future<void> signIn() async {
    final response = await client.post(
      Uri.parse(
        'http://${host('FIREBASE_AUTH_EMULATOR_HOST')}/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=fake',
      ),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': 'demo-admin-north@example.test',
        'password': 'EmulatorOnly123!',
        'returnSecureToken': true,
      }),
    );
    expect(response.statusCode, 200);
    token = (jsonDecode(response.body) as Map)['idToken'] as String;
    claims = Map<String, dynamic>.from(
      jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))),
      ) as Map,
    );
  }

  Future<Map<String, Object?>> rpc(String name, Map<String, Object?> data) {
    return _ioZone.run(() {
      final result = _rpc(name, data);
      _pending.add(result);
      return result.whenComplete(() => _pending.remove(result));
    });
  }

  Future<Map<String, Object?>> _rpc(
    String name,
    Map<String, Object?> data,
  ) async {
    final root = Uri.parse(
      Platform.environment['SMARTNEST_ADMIN_TEST_RPC_URL'] ?? '',
    );
    if (root.scheme != 'http' ||
        !['127.0.0.1', 'localhost'].contains(root.host)) {
      throw StateError('Loopback test RPC required.');
    }
    final response = await client.post(
      root.resolve('/$name'),
      headers: headers,
      body: jsonEncode({'data': data}),
    );
    final value = jsonDecode(response.body) as Map;
    if (value['error'] != null) {
      throw AdminStudentWriteException(
        (value['error'] as Map)['message'] as String,
      );
    }
    return Map<String, Object?>.from(value['result'] as Map);
  }

  Future<void> drain() async {
    while (_pending.isNotEmpty) {
      final batch = _pending.toList();
      await Future.wait(batch);
      _pending.removeWhere(batch.contains);
    }
  }
}

// Real REST reads enforce the proposal's Security Rules. This test transport
// feeds the production adapter without requiring native Firebase plugins in a
// Flutter widget-test VM. Production still uses FirebaseAdminFirestoreSource.
class _RestSource implements AdminFirestoreSource {
  _RestSource(this.api);
  final _EmulatorApi api;
  final _streams = <AdminCollection, StreamController<List<AdminDocument>>>{};
  final _nurseries = <AdminCollection, String>{};
  @override
  Stream<List<AdminDocument>> watch(
    AdminCollection collection,
    String nurseryId,
  ) {
    final stream = StreamController<List<AdminDocument>>();
    _streams[collection] = stream;
    _nurseries[collection] = nurseryId;
    return stream.stream;
  }

  Future<void> refresh() async {
    for (final entry in _streams.entries) {
      final collection = entry.key, nurseryId = _nurseries[collection]!;
      final http.Response response;
      if (collection == AdminCollection.nursery) {
        response = await api.client.get(
          Uri.parse('${api.root}/nurseries/$nurseryId'),
          headers: api.headers,
        );
      } else {
        response = await api.client.post(
          Uri.parse('${api.root}:runQuery'),
          headers: api.headers,
          body: jsonEncode({
            'structuredQuery': {
              'from': [
                {'collectionId': collection.path},
              ],
              'where': {
                'fieldFilter': {
                  'field': {'fieldPath': 'nurseryId'},
                  'op': 'EQUAL',
                  'value': {'stringValue': nurseryId},
                },
              },
            },
          }),
        );
      }
      if (response.statusCode != 200) throw StateError(response.body);
      final decoded = jsonDecode(response.body);
      final docs = collection == AdminCollection.nursery
          ? [decoded]
          : (decoded as List)
                .map((r) => (r as Map)['document'])
                .whereType<Map>()
                .toList();
      entry.value.add([
        for (final doc in docs)
          AdminDocument(
            (doc['name'] as String).split('/').last,
            _fields(doc['fields'] as Map),
          ),
      ]);
    }
  }

  static Map<String, dynamic> _fields(Map fields) =>
      fields.map((key, value) => MapEntry(key as String, _value(value as Map)));
  static Object? _value(Map value) {
    if (value.containsKey('stringValue')) return value['stringValue'];
    if (value.containsKey('integerValue')) {
      return int.parse(value['integerValue'].toString());
    }
    if (value.containsKey('timestampValue')) {
      return Timestamp.fromDate(
        DateTime.parse(value['timestampValue'] as String),
      );
    }
    if (value.containsKey('booleanValue')) return value['booleanValue'];
    if (value.containsKey('arrayValue')) {
      return ((value['arrayValue'] as Map)['values'] as List? ?? [])
          .map((v) => _value(v as Map))
          .toList();
    }
    if (value.containsKey('mapValue')) {
      return _fields((value['mapValue'] as Map)['fields'] as Map? ?? {});
    }
    return null;
  }

  Future<void> close() async {
    for (final stream in _streams.values) {
      await stream.close();
    }
  }
}
