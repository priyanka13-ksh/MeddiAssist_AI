import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_states.dart';
import '../../core/widgets/domain_widgets.dart';
import '../../providers/profile_provider.dart';
import '../../services/appointment_api_service.dart';
import '../../services/notification_service.dart';
import 'doctor_detail_screen.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final AppointmentApiService _apiService = AppointmentApiService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openDoctor(Doctor d) async {
    final booked = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => DoctorDetailScreen(doctor: d)),
    );

    // Booking a slot happens on the doctor/booking screen; if it
    // succeeded, refresh "My Appointments" so the new booking shows up.
    if (booked == true) {
      setState(() {}); // rebuilds _MyAppointments, which reloads on init
      _tabController.animateTo(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Appointments'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.lightTextMuted,
          indicatorColor: AppColors.primary,
          tabs: const [Tab(text: 'Find Doctors'), Tab(text: 'My Appointments')],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _DoctorList(apiService: _apiService, onOpen: _openDoctor),
          _MyAppointments(apiService: _apiService),
        ],
      ),
    );
  }
}

class _DoctorList extends StatefulWidget {
  final AppointmentApiService apiService;
  final ValueChanged<Doctor> onOpen;
  const _DoctorList({required this.apiService, required this.onOpen});

  @override
  State<_DoctorList> createState() => _DoctorListState();
}

class _DoctorListState extends State<_DoctorList> {
  late Future<List<Doctor>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.apiService.getDoctors();
  }

  void _retry() {
    setState(() => _future = widget.apiService.getDoctors());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Doctor>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingState();
        }

        if (snapshot.hasError) {
          return Center(
            child: ErrorState(
              message: snapshot.error.toString().replaceFirst('Exception: ', ''),
              onRetry: _retry,
            ),
          );
        }

        final doctors = snapshot.data ?? [];

        if (doctors.isEmpty) {
          return const Center(
            child: EmptyState(
              icon: Icons.medical_services_outlined,
              title: 'No doctors found',
              message: 'Try again later.',
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                'assets/images/appointments_banner.jpg',
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ...doctors.map(
              (d) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: DoctorCard(
                  name: d.name,
                  specialty: d.specialty,
                  rating: d.rating,
                  nextSlot: d.availableSlots.isNotEmpty ? d.availableSlots.first : '—',
                  onTap: () => widget.onOpen(d),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MyAppointments extends StatefulWidget {
  final AppointmentApiService apiService;
  const _MyAppointments({required this.apiService});

  @override
  State<_MyAppointments> createState() => _MyAppointmentsState();
}

class _MyAppointmentsState extends State<_MyAppointments> {
  late Future<List<Appointment>> _future;

  int? get _profileId => int.tryParse(context.read<ProfileProvider>().activeProfileId ?? '');

  @override
  void initState() {
    super.initState();
    _future = widget.apiService.getAppointments(profileId: _profileId);
  }

  void _retry() {
    setState(() => _future = widget.apiService.getAppointments(profileId: _profileId));
  }

  String _formatDate(DateTime dt) =>
      '${dt.day}/${dt.month}/${dt.year} • ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  Future<void> _cancelAppointment(Appointment appt) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Appointment?'),
        content: Text('Are you sure you want to cancel your appointment with ${appt.doctor.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('No, Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Yes, Cancel', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await widget.apiService.cancelAppointment(appt.id);
      final id = int.tryParse(appt.id);
      if (id != null) {
        await NotificationService().cancelAppointmentReminder(id);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Appointment with ${appt.doctor.name} cancelled.')),
      );
      _retry();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Appointment>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingState();
        }

        if (snapshot.hasError) {
          return Center(
            child: ErrorState(
              message: snapshot.error.toString().replaceFirst('Exception: ', ''),
              onRetry: _retry,
            ),
          );
        }

        final appointments = snapshot.data ?? [];

        // Schedule 30-minute reminders for all upcoming appointments
        for (var a in appointments) {
          if (a.status.toLowerCase() == 'upcoming') {
            final id = int.tryParse(a.id);
            if (id != null) {
              NotificationService().scheduleAppointmentReminder(
                appointmentId: id,
                doctorName: a.doctor.name,
                scheduledAt: a.dateTime,
                context: context,
              );
            }
          }
        }

        if (appointments.isEmpty) {
          return const Center(
            child: EmptyState(
              icon: Icons.event_busy_outlined,
              title: 'No appointments yet',
              message: 'Book a doctor to see it here.',
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: appointments.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, i) {
            final a = appointments[i];
            return AppointmentCard(
              doctorName: a.doctor.name,
              specialty: a.doctor.specialty,
              dateTime: _formatDate(a.dateTime),
              status: a.status,
              onTap: () {},
              onCancel: () => _cancelAppointment(a),
            );
          },
        );
      },
    );
  }
}
