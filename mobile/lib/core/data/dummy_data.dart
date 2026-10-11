import '../models/models.dart';

/// Static dummy data for Phase 1 UI development. This will be replaced by
/// live FastAPI + SQLite data starting Phase 3/4.
class DummyData {
  DummyData._();

  static final AppUser currentUser = AppUser(id: 'u1', name: 'Aarav Shah', email: 'aarav.shah@example.com');

  static final List<String> commonSymptoms = [
    'Fever',
    'Cough',
    'Headache',
    'Fatigue',
    'Nausea',
    'Vomiting',
    'Chest Pain',
    'Breathing Difficulty',
    'Abdominal Pain',
    'Sore Throat',
    'Body Pain',
    'Dizziness',
  ];

  static final List<Doctor> doctors = [
    Doctor(
      id: 'd1',
      name: 'Dr. Neha Kapoor',
      specialty: 'General Physician',
      rating: 4.8,
      availableSlots: ['10:00 AM', '11:30 AM', '4:00 PM'],
      bio: 'Demo profile — General Physician with 10+ years of simulated experience for this college project.',
    ),
    Doctor(
      id: 'd2',
      name: 'Dr. Rajesh Mehta',
      specialty: 'Pulmonologist',
      rating: 4.6,
      availableSlots: ['9:00 AM', '1:00 PM'],
      bio: 'Demo profile — Pulmonologist specializing in respiratory conditions (for demonstration only).',
    ),
    Doctor(
      id: 'd3',
      name: 'Dr. Priya Nair',
      specialty: 'Cardiologist',
      rating: 4.9,
      availableSlots: ['12:00 PM', '3:30 PM', '5:00 PM'],
      bio: 'Demo profile — Cardiologist for the MedVision AI demo appointment module.',
    ),
    Doctor(
      id: 'd4',
      name: 'Dr. Sameer Iyer',
      specialty: 'Dermatologist',
      rating: 4.5,
      availableSlots: ['10:30 AM', '2:00 PM'],
      bio: 'Demo profile — Dermatologist used only to illustrate the booking flow.',
    ),
  ];

  static List<Appointment> get appointments => [
        Appointment(
          id: 'a1',
          doctor: doctors[0],
          dateTime: DateTime.now().add(const Duration(days: 2, hours: 3)),
          status: 'Upcoming',
        ),
        Appointment(
          id: 'a2',
          doctor: doctors[2],
          dateTime: DateTime.now().subtract(const Duration(days: 10)),
          status: 'Completed',
        ),
        Appointment(
          id: 'a3',
          doctor: doctors[1],
          dateTime: DateTime.now().subtract(const Duration(days: 20)),
          status: 'Cancelled',
        ),
      ];

  static List<SymptomAssessment> get symptomAssessments => [
        SymptomAssessment(
          id: 's1',
          date: DateTime.now().subtract(const Duration(days: 1)),
          symptoms: ['Fever', 'Cough', 'Fatigue'],
          predictedCondition: 'Possible Viral Infection',
          confidence: 0.78,
          riskLevel: 'MODERATE',
        ),
        SymptomAssessment(
          id: 's2',
          date: DateTime.now().subtract(const Duration(days: 6)),
          symptoms: ['Headache', 'Dizziness'],
          predictedCondition: 'Possible Tension Headache',
          confidence: 0.64,
          riskLevel: 'LOW',
        ),
      ];

  static List<ImageAnalysis> get imageAnalyses => [
        ImageAnalysis(
          id: 'i1',
          date: DateTime.now().subtract(const Duration(days: 3)),
          imagePath: 'assets/images/sample_xray.png',
          prediction: 'Possible Pneumonia Pattern',
          confidence: 0.82,
          riskLevel: 'HIGH',
        ),
      ];

  static List<HealthReport> get reports => [
        HealthReport(id: 'r1', title: 'Symptom Assessment Report', date: DateTime.now().subtract(const Duration(days: 1)), type: 'Symptom'),
        HealthReport(id: 'r2', title: 'Chest X-Ray Analysis Report', date: DateTime.now().subtract(const Duration(days: 3)), type: 'Image'),
      ];

  static List<Medication> get medications => [
        Medication(id: 'm1', name: 'Paracetamol', dose: '500mg', time: '8:00 AM, 8:00 PM', frequency: 'Twice daily'),
        Medication(id: 'm2', name: 'Vitamin D3', dose: '1 tablet', time: '9:00 AM', frequency: 'Once daily'),
      ];

  static List<FamilyProfile> get familyProfiles => [
        FamilyProfile(id: 'p1', name: 'Aarav Shah', relation: 'Self'),
        FamilyProfile(id: 'p2', name: 'Meera Shah', relation: 'Parent'),
        FamilyProfile(id: 'p3', name: 'Kabir Shah', relation: 'Child'),
      ];

  static List<ChatMessage> get initialChatMessages => [
        ChatMessage(
          id: 'c1',
          text: "Hi Aarav, I'm the MedVision AI Assistant. I can help explain your symptoms, "
              "results, and answer general health questions. How can I help today?",
          isUser: false,
          time: DateTime.now().subtract(const Duration(minutes: 5)),
        ),
      ];
}
