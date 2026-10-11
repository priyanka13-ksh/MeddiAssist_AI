/// Plain Dart model classes for Phase 1 (dummy-data driven UI).
/// These mirror the eventual SQLAlchemy/Pydantic schemas from the backend
/// so wiring up FastAPI in later phases requires minimal changes.
library;

class AppUser {
  final String id;
  final String name;
  final String email;
  AppUser({required this.id, required this.name, required this.email});
}

class Doctor {
  final String id;
  final String name;
  final String specialty;
  final double rating;
  final List<String> availableSlots;
  final String bio;
  final bool isDemo;

  Doctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.rating,
    required this.availableSlots,
    required this.bio,
    this.isDemo = true,
  });

  /// Parses the backend's DoctorOut schema
  /// (GET /api/doctors — see backend/app/schemas/appointment.py).
  factory Doctor.fromJson(Map<String, dynamic> json) {
    return Doctor(
      id: json['id'].toString(),
      name: json['name'] as String,
      specialty: json['specialty'] as String,
      rating: (json['rating'] as num).toDouble(),
      availableSlots: (json['available_slots'] as List)
          .map((s) => s.toString())
          .toList(),
      bio: (json['bio'] as String?) ?? '',
      isDemo: (json['is_demo'] as bool?) ?? true,
    );
  }
}

class Appointment {
  final String id;
  final Doctor doctor;
  final DateTime dateTime;
  final String status; // Upcoming, Completed, Cancelled

  Appointment({required this.id, required this.doctor, required this.dateTime, required this.status});

  /// Parses the backend's AppointmentOut schema
  /// (GET/POST /api/appointments). AppointmentOut only carries the
  /// doctor's id/name/specialty (no rating/slots/bio), so we build a
  /// minimal Doctor stand-in — good enough for the list/detail cards,
  /// which only read name/specialty from `doctor` here.
  factory Appointment.fromJson(Map<String, dynamic> json) {
    return Appointment(
      id: json['id'].toString(),
      doctor: Doctor(
        id: json['doctor_id'].toString(),
        name: json['doctor_name'] as String,
        specialty: json['doctor_specialty'] as String,
        rating: 0,
        availableSlots: const [],
        bio: '',
      ),
      dateTime: DateTime.parse(json['scheduled_at'] as String),
      status: json['status'] as String,
    );
  }
}

class SymptomAssessment {
  final String id;
  final DateTime date;
  final List<String> symptoms;
  final String predictedCondition;
  final double confidence;
  final String riskLevel;

  SymptomAssessment({
    required this.id,
    required this.date,
    required this.symptoms,
    required this.predictedCondition,
    required this.confidence,
    required this.riskLevel,
  });
}

class ImageAnalysis {
  final String id;
  final DateTime date;
  final String imagePath;
  final String prediction;
  final double confidence;
  final String riskLevel;

  ImageAnalysis({
    required this.id,
    required this.date,
    required this.imagePath,
    required this.prediction,
    required this.confidence,
    required this.riskLevel,
  });
}

class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime time;

  ChatMessage({required this.id, required this.text, required this.isUser, required this.time});
}

class HealthReport {
  final String id;
  final String title;
  final DateTime date;
  final String type; // Symptom / Image / Combined

  HealthReport({required this.id, required this.title, required this.date, required this.type});
}

class Medication {
  final String id;
  final String name;
  final String dose;
  final String time;
  final String frequency;
  final DateTime? startDate;
  final DateTime? endDate;

  Medication({
    required this.id,
    required this.name,
    required this.dose,
    required this.time,
    required this.frequency,
    this.startDate,
    this.endDate,
  });

  /// Parses the backend's MedicationOut schema (GET/POST /api/medications).
  /// dose/time/frequency are nullable on the backend; blank string here
  /// keeps the existing UI (which assumes non-null String fields) working
  /// unchanged.
  factory Medication.fromJson(Map<String, dynamic> json) {
    return Medication(
      id: json['id'].toString(),
      name: json['name'] as String,
      dose: (json['dose'] as String?) ?? '',
      time: (json['time'] as String?) ?? '',
      frequency: (json['frequency'] as String?) ?? '',
      startDate: json['start_date'] != null ? DateTime.tryParse(json['start_date'] as String) : null,
      endDate: json['end_date'] != null ? DateTime.tryParse(json['end_date'] as String) : null,
    );
  }
}

class FamilyProfile {
  final String id;
  final String name;
  final String relation; // Self, Parent, Child, Other

  FamilyProfile({required this.id, required this.name, required this.relation});

  /// Parses the backend's ProfileOut schema (GET/POST /api/profiles).
  factory FamilyProfile.fromJson(Map<String, dynamic> json) {
    return FamilyProfile(
      id: json['id'].toString(),
      name: json['name'] as String,
      relation: json['relation'] as String,
    );
  }
}
