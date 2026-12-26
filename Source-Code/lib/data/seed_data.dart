import '../models/disposal_reminder.dart';
import '../models/enums.dart';
import '../models/family_member.dart';
import '../models/first_aid_item.dart';
import '../models/medicine.dart';
import 'services/service_contracts.dart';

/// Starter dataset so MedCabinet is immediately useful and verifiable on first launch.
class SeedMedCabinetRepository implements MedCabinetRepository {
  SeedMedCabinetRepository({DateTime? referenceDate})
      : _now = referenceDate ?? DateTime.now();

  final DateTime _now;

  DateTime _offsetDays(int days) =>
      DateTime(_now.year, _now.month, _now.day).add(Duration(days: days));

  @override
  List<FamilyMember> loadFamilyMembers() => const <FamilyMember>[
        FamilyMember(id: 'm1', name: 'Priya', role: 'Parent'),
        FamilyMember(
          id: 'm2',
          name: 'Karthik',
          role: 'Parent',
          allergies: <String>['Penicillin'],
        ),
        FamilyMember(id: 'm3', name: 'Aarav', role: 'Child (8 yrs)'),
        FamilyMember(
          id: 'm4',
          name: 'Amma',
          role: 'Grandparent',
          notes: 'Keep daily blood pressure meds in bottom tray.',
        ),
      ];

  @override
  List<Medicine> loadMedicines() => <Medicine>[
        Medicine(
          id: 'med1',
          name: 'Paracetamol',
          genericName: 'Acetaminophen',
          category: MedicineCategory.painRelief,
          form: MedicineForm.tablet,
          strength: '500 mg',
          quantity: 14,
          unit: 'tablets',
          minStockThreshold: 6,
          expiryDate: _offsetDays(210),
          storageLocation: 'Living Room Cabinet · Top Shelf',
          barcode: '8901234567890',
          notes: 'Max 4 tablets in 24 hours for adults.',
        ),
        Medicine(
          id: 'med2',
          name: 'Cetirizine',
          genericName: 'Cetirizine HCl',
          category: MedicineCategory.allergy,
          form: MedicineForm.tablet,
          strength: '10 mg',
          quantity: 3,
          unit: 'tablets',
          minStockThreshold: 5,
          expiryDate: _offsetDays(18),
          storageLocation: 'Living Room Cabinet · Middle Shelf',
          assignedMemberId: 'm2',
          notes: 'Take at night if drowsy.',
        ),
        Medicine(
          id: 'med3',
          name: 'Amoxicillin Suspension',
          genericName: 'Amoxicillin',
          category: MedicineCategory.pediatric,
          form: MedicineForm.syrup,
          strength: '125 mg / 5 ml',
          quantity: 1,
          unit: 'bottle',
          minStockThreshold: 1,
          expiryDate: _offsetDays(-9),
          storageLocation: 'Kitchen Fridge Door',
          assignedMemberId: 'm3',
          isPrescription: true,
          notes: 'Leftover course — do not reuse.',
        ),
        Medicine(
          id: 'med4',
          name: 'ORS Electrolyte Sachets',
          genericName: 'Oral Rehydration Salts',
          category: MedicineCategory.digestive,
          form: MedicineForm.sachet,
          strength: '21.8 g',
          quantity: 2,
          unit: 'sachets',
          minStockThreshold: 4,
          expiryDate: _offsetDays(140),
          storageLocation: 'First-Aid Drawer',
        ),
        Medicine(
          id: 'med5',
          name: 'Amlodipine',
          genericName: 'Amlodipine Besylate',
          category: MedicineCategory.chronic,
          form: MedicineForm.tablet,
          strength: '5 mg',
          quantity: 26,
          unit: 'tablets',
          minStockThreshold: 10,
          expiryDate: _offsetDays(120),
          storageLocation: 'Bedroom Organizer · Morning',
          assignedMemberId: 'm4',
          isPrescription: true,
        ),
        Medicine(
          id: 'med6',
          name: 'Antiseptic Cream',
          genericName: 'Povidone-Iodine',
          category: MedicineCategory.firstAidTopical,
          form: MedicineForm.cream,
          strength: '5% w/w',
          quantity: 1,
          unit: 'tube',
          minStockThreshold: 1,
          expiryDate: _offsetDays(12),
          storageLocation: 'First-Aid Box',
        ),
      ];

  @override
  List<FirstAidItem> loadFirstAidItems() => <FirstAidItem>[
        FirstAidItem(
          id: 'fa1',
          name: 'Adhesive Bandages (Assorted)',
          category: FirstAidCategory.woundCare,
          quantity: 20,
          targetQuantity: 20,
          unit: 'strips',
          lastCheckedAt: _offsetDays(-5),
          isChecked: true,
        ),
        FirstAidItem(
          id: 'fa2',
          name: 'Sterile Gauze Pads',
          category: FirstAidCategory.woundCare,
          quantity: 4,
          targetQuantity: 10,
          unit: 'pads',
          lastCheckedAt: _offsetDays(-14),
          isChecked: false,
          notes: 'Pack size: 4x4 in pads.',
        ),
        FirstAidItem(
          id: 'fa3',
          name: 'Antiseptic Wipes',
          category: FirstAidCategory.hygiene,
          quantity: 8,
          targetQuantity: 10,
          unit: 'wipes',
          expiryDate: _offsetDays(-3),
          lastCheckedAt: _offsetDays(-14),
          isChecked: true,
          notes: 'Replace expired pack.',
        ),
        FirstAidItem(
          id: 'fa4',
          name: 'Digital Thermometer',
          category: FirstAidCategory.tools,
          quantity: 1,
          targetQuantity: 1,
          unit: 'unit',
          lastCheckedAt: _offsetDays(-5),
          isChecked: true,
        ),
        FirstAidItem(
          id: 'fa5',
          name: 'Medical Tape & Scissors',
          category: FirstAidCategory.tools,
          quantity: 1,
          targetQuantity: 1,
          unit: 'set',
          lastCheckedAt: _offsetDays(-5),
          isChecked: true,
        ),
        const FirstAidItem(
          id: 'fa6',
          name: 'Disposable Nitrile Gloves',
          category: FirstAidCategory.hygiene,
          quantity: 0,
          targetQuantity: 6,
          unit: 'pairs',
          isChecked: false,
          notes: 'Out of stock — size M/L.',
        ),
        FirstAidItem(
          id: 'fa7',
          name: 'Instant Cold Pack',
          category: FirstAidCategory.medications,
          quantity: 1,
          targetQuantity: 2,
          unit: 'packs',
          expiryDate: _offsetDays(200),
          lastCheckedAt: _offsetDays(-20),
          isChecked: false,
        ),
      ];

  @override
  List<DisposalReminder> loadDisposalReminders() => <DisposalReminder>[
        DisposalReminder(
          id: 'dr1',
          medicineId: 'med3',
          medicineName: 'Amoxicillin Suspension (125 mg / 5 ml)',
          expiryDate: _offsetDays(-9),
          scheduledDate: _offsetDays(2),
          disposalMethod:
              'Disposal rules vary by location. Check with a local pharmacy or local medicine-waste program for prescription take-back options.',
          status: DisposalStatus.pending,
          notes: 'Keep bottle sealed until checking local drop-off hours.',
        ),
      ];
}
