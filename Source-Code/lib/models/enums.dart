/// Shared domain enumerations for MedCabinet.
enum MedicineCategory {
  painRelief('Pain & Fever'),
  coldAndFlu('Cold & Flu'),
  allergy('Allergy'),
  digestive('Digestive'),
  chronic('Daily / Chronic'),
  firstAidTopical('Topical / Antiseptic'),
  supplements('Vitamins & Supplements'),
  pediatric('Pediatric'),
  other('Other');

  const MedicineCategory(this.label);
  final String label;
}

enum MedicineForm {
  tablet('Tablet'),
  capsule('Capsule'),
  syrup('Syrup'),
  drops('Drops'),
  cream('Cream / Ointment'),
  spray('Spray'),
  inhaler('Inhaler'),
  sachet('Sachet'),
  other('Other');

  const MedicineForm(this.label);
  final String label;
}

enum MedicineStatus {
  healthy('In Stock'),
  expiringSoon('Expiring Soon'),
  lowStock('Low Stock'),
  outOfStock('Out of Stock'),
  expired('Expired'),
  disposed('Disposed');

  const MedicineStatus(this.label);
  final String label;
}

enum AlertType { expiry, lowStock, disposal, firstAid }

enum AlertSeverity { info, warning, critical }

enum DisposalStatus { pending, scheduled, completed }

enum FirstAidCategory {
  woundCare('Wound Care'),
  tools('Tools & Devices'),
  medications('Emergency Meds'),
  hygiene('Hygiene & Safety');

  const FirstAidCategory(this.label);
  final String label;
}
