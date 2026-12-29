import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:prewev/database/app_database.dart';
import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/family_member.dart';
import 'package:prewev/models/prescription.dart';
import 'package:prewev/models/vaccine_record.dart';
import 'package:prewev/repositories/family_member_repository.dart';
import 'package:prewev/repositories/prescription_repository.dart';
import 'package:prewev/repositories/vaccine_repository.dart';
import 'package:prewev/utilities/app_settings.dart';
import 'package:prewev/widgets/delete_member_dialog.dart';

/// D4 with real counts: the delete-member question lists how many
/// prescriptions and vaccine records will go, and only what exists.

Future<Database> openDb() => databaseFactoryFfi.openDatabase(
  inMemoryDatabasePath,
  options: OpenDatabaseOptions(
    version: AppDatabase.version,
    singleInstance: false,
    onConfigure: AppDatabase.onConfigure,
    onCreate: AppDatabase.onCreate,
    onUpgrade: AppDatabase.onUpgrade,
  ),
);

void main() {
  setUpAll(sqfliteFfiInit);

  test(
    'D4: counts come from the database, and are 0 after the member is deleted',
    () async {
      final db = await openDb();
      addTearDown(db.close);
      final rafi = await FamilyMemberRepository(db).add(
        fullName: 'Rafi Islam',
        gender: Gender.male,
        dateOfBirth: DateTime(2016, 3, 12),
        relationship: FamilyRelationship.son,
      );
      final prescriptions = PrescriptionRepository(db);
      final vaccines = VaccineRepository(db);

      // Nothing yet: only the profile line.
      var counts = await MemberDataCounts.load(
        rafi.id,
        prescriptions: prescriptions,
        vaccines: vaccines,
      );
      expect(counts.lines(AppStrings('en')), ['Profile details and photo']);

      final p1 = await prescriptions.addPrescription(
        memberId: rafi.id,
        kind: PrescriptionKind.prescription,
        title: 'Fever',
        prescribedOn: DateTime(2026, 12, 1),
      );
      await prescriptions.addPrescription(
        memberId: rafi.id,
        kind: PrescriptionKind.noPrescription,
      );
      await prescriptions.addFile(
        prescriptionId: p1.id,
        kind: PrescriptionFileKind.image,
        bytes: Uint8List.fromList([1, 2, 3]),
      );
      await vaccines.markGiven(
        memberId: rafi.id,
        doses: const [GivenDose('bcg', 1), GivenDose('penta', 1)],
        givenOn: DateTime(2026, 12, 1),
        cardPhoto: Uint8List.fromList([9]),
      );
      await vaccines.markGiven(
        memberId: rafi.id,
        doses: const [GivenDose('tcv', 1)],
        givenOn: DateTime(2026, 12, 2),
      );
      await vaccines.ensurePlan(rafi.id, 'hepa'); // planned, nothing given
      await vaccines.ensurePlan(
        rafi.id,
        'tcv',
      ); // planned and given: not "planned only"

      counts = await MemberDataCounts.load(
        rafi.id,
        prescriptions: prescriptions,
        vaccines: vaccines,
      );
      expect(counts.prescriptions, 2);
      expect(counts.prescriptionFiles, 1);
      expect(counts.vaccineRecords, 3);
      expect(counts.vaccinePhotos, 1);
      expect(counts.plannedVaccines, 1);
      expect(counts.lines(AppStrings('en')), [
        'Profile details and photo',
        '2 prescriptions, medicines and photos',
        '3 vaccine records and card photos',
        '1 planned vaccine',
      ]);
      expect(counts.lines(AppStrings('bn')), [
        'প্রোফাইলের তথ্য ও ছবি',
        '২টি প্রেসক্রিপশন, তার ওষুধ ও ছবি',
        '৩টি টিকার রেকর্ড ও কার্ডের ছবি',
        'সামনে নেওয়ার ১টা টিকা',
      ]);

      // Deleting the member deletes everything with them.
      await FamilyMemberRepository(db).delete(rafi.id);
      counts = await MemberDataCounts.load(
        rafi.id,
        prescriptions: prescriptions,
        vaccines: vaccines,
      );
      expect(counts.prescriptions + counts.prescriptionFiles, 0);
      expect(
        counts.vaccineRecords + counts.vaccinePhotos + counts.plannedVaccines,
        0,
      );
    },
  );

  test('D4: no photos means the photo words are left out', () {
    const counts = MemberDataCounts(prescriptions: 1, vaccineRecords: 2);
    expect(counts.lines(AppStrings('en')), [
      'Profile details and photo',
      '1 prescription and medicines',
      '2 vaccine records',
    ]);
    expect(counts.lines(AppStrings('bn'))[1], '১টি প্রেসক্রিপশন ও তার ওষুধ');
  });

  testWidgets('D4: the dialog shows the counted lines', (tester) async {
    final member = FamilyMember(
      id: 'm1',
      fullName: 'Rafi Islam',
      gender: Gender.male,
      dateOfBirth: DateTime(2016, 3, 12),
      relationship: FamilyRelationship.son,
      isPrimary: false,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings.instance,
        child: MaterialApp(
          home: Builder(
            builder:
                (context) => TextButton(
                  onPressed:
                      () => showDeleteMemberDialog(
                        context,
                        member,
                        counts: Future.value(
                          const MemberDataCounts(
                            prescriptions: 2,
                            vaccineRecords: 5,
                          ),
                        ),
                      ),
                  child: const Text('open'),
                ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Rafi Islam?'), findsOneWidget);
    expect(find.text('• Profile details and photo'), findsOneWidget);
    expect(find.text('• 2 prescriptions and medicines'), findsOneWidget);
    expect(find.text('• 5 vaccine records'), findsOneWidget);
  });
}
