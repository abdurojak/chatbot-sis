import 'package:chatbot/component/app_theme.dart';
import 'package:chatbot/models/krs_models.dart';
import 'package:chatbot/services/krs_service.dart';
import 'package:chatbot/services/session_service.dart';
import 'package:flutter/material.dart';

@visibleForTesting
Widget buildScheduleCourseCodeBadgeForTest(KrsEnrollment course) {
  return _ScheduleCourseCodeBadge(course: course);
}

class JadwalKrsScreen extends StatefulWidget {
  final String idSemester;
  final List<KrsEnrollment>? initialCourses;
  final List<SemesterInfo> initialSemesters;
  final int? initialMaxSks;

  const JadwalKrsScreen({
    super.key,
    required this.idSemester,
    this.initialCourses,
    this.initialSemesters = const [],
    this.initialMaxSks,
  });

  @override
  State<JadwalKrsScreen> createState() => _JadwalKrsScreenState();
}

class _JadwalKrsScreenState extends State<JadwalKrsScreen> {
  static const double _timeColumnWidth = 80;
  static const double _dayColumnWidth = 100;
  static const double _headerHeight = 42;
  static const double _rowHeight = 56;
  static const double _scheduleTableWidth =
      _timeColumnWidth + 6 * _dayColumnWidth;

  Color get primaryBlue => AppThemePalette.primary;

  bool _loading = true;
  String? _error;

  List<KrsEnrollment> kelas = const [];
  List<SemesterInfo> semesters = const [];
  int? maxSks;

  final List<String> days = const [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  final List<String> timeSlots = const [
    '07:00',
    '08:00',
    '09:00',
    '10:00',
    '11:00',
    '12:00',
    '13:00',
    '14:00',
    '15:00',
    '16:00',
    '17:00',
    '18:00',
    '19:00',
  ];

  @override
  void initState() {
    super.initState();
    final courses = widget.initialCourses;
    if (courses == null) {
      _loadData();
    } else {
      kelas = courses;
      semesters = widget.initialSemesters;
      maxSks = widget.initialMaxSks;
      _loading = false;
    }
  }

  Future<(String?, String?)> _getAuth() async {
    final session = await SessionService.loadSession();
    return (session?.token, session?.idLogin);
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final (token, idLogin) = await _getAuth();
      if (token == null || idLogin == null) {
        return;
      }

      final results = await Future.wait([
        KrsService.getKrs(
          idLogin: idLogin,
          token: token,
          idSemester: widget.idSemester,
        ),
        KrsService.getRequirements(idLogin: idLogin, token: token),
        KrsService.getSemesters(idLogin: idLogin, token: token),
      ]);

      final krsList = results[0] as List<KrsEnrollment>;
      final requirement = results[1] as KrsRequirementResponse;
      final semesterList = results[2] as List<SemesterInfo>;

      if (!mounted) return;
      setState(() {
        kelas = krsList;
        maxSks = requirement.maxSks;
        semesters = semesterList;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  int get totalSks {
    return kelas.fold<int>(0, (sum, item) => sum + item.creditsValue);
  }

  KrsEnrollment? getCourseForSlot(String day, String time) {
    final slotStart = _minutesOfDay(time);
    if (slotStart == null) return null;

    for (final mk in kelas) {
      for (final jadwal in mk.schedules) {
        final scheduleDay = jadwal.day.trim().toLowerCase();
        if (scheduleDay != day.toLowerCase() &&
            scheduleDay != _localizedDay(day).toLowerCase()) {
          continue;
        }

        final start = _minutesOfDay(jadwal.startTime);
        final end = _minutesOfDay(jadwal.endTime);

        if (start != null &&
            end != null &&
            start < end &&
            start < slotStart + 60 &&
            end > slotStart) {
          return mk;
        }
      }
    }

    return null;
  }

  int? _minutesOfDay(String value) {
    final parts = value.trim().split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      return null;
    }
    return hour * 60 + minute;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: AppThemePalette.background,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: AppThemePalette.background,
        body: Center(
          child: Text(
            _error!,
            style: TextStyle(color: AppThemePalette.textSecondary),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final semesterLevel = semesters.length;
    final selectedSemester = semesters.where(
      (semester) => semester.idSemesterMaster == widget.idSemester,
    );

    return Scaffold(
      backgroundColor: AppThemePalette.background,
      appBar: AppBar(
        title: const Text('Jadwal KRS'),
        backgroundColor: AppThemePalette.topBar,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppThemePalette.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppThemePalette.divider),
              boxShadow: [
                BoxShadow(
                  color: AppThemePalette.shadow,
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                _infoRow(
                  widget.initialCourses == null
                      ? 'Semester to Register'
                      : 'Semester',
                  selectedSemester.isNotEmpty
                      ? selectedSemester.first.semesterMainName
                      : semesters.isNotEmpty
                      ? semesters.first.semesterMainName
                      : '-',
                ),
                _infoRow('Semester Level', semesterLevel.toString()),
                _infoRow(
                  'Total Credit',
                  maxSks == null ? '$totalSks' : '$totalSks/$maxSks',
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Schedule',
                style: TextStyle(
                  color: AppThemePalette.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (widget.initialCourses != null &&
              kelas.every((course) => course.schedules.isEmpty))
            const Expanded(
              child: Center(
                child: Text('Belum ada jadwal kuliah untuk semester ini.'),
              ),
            )
          else
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: AppThemePalette.divider),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: SizedBox(
                      width: _scheduleTableWidth,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              _headerCell('Time', width: _timeColumnWidth),
                              ...days.map(
                                (day) => _headerCell(
                                  day.substring(0, 3),
                                  width: _dayColumnWidth,
                                ),
                              ),
                            ],
                          ),
                          Expanded(
                            child: ListView.builder(
                              itemCount: timeSlots.length,
                              itemBuilder: (context, index) {
                                final time = timeSlots[index];

                                return Row(
                                  children: [
                                    _timeCell(time),
                                    ...days.map((day) {
                                      final course = getCourseForSlot(
                                        day,
                                        time,
                                      );
                                      return _courseCell(course);
                                    }),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _infoRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(color: AppThemePalette.textPrimary),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppThemePalette.accentAvatar,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              value,
              style: TextStyle(
                color: AppThemePalette.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerCell(String text, {required double width}) {
    return Container(
      width: width,
      height: _headerHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: primaryBlue,
        border: Border(
          right: BorderSide(color: AppThemePalette.background),
          bottom: BorderSide(color: AppThemePalette.background),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: AppThemePalette.onPrimary(primaryBlue),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _timeCell(String text) {
    return Container(
      width: _timeColumnWidth,
      height: _rowHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppThemePalette.surfaceAlt,
        border: Border(
          right: BorderSide(color: AppThemePalette.divider),
          bottom: BorderSide(color: AppThemePalette.divider),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: AppThemePalette.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _courseCell(KrsEnrollment? course) {
    return Container(
      width: _dayColumnWidth,
      height: _rowHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppThemePalette.surface,
        border: Border(
          right: BorderSide(color: AppThemePalette.divider),
          bottom: BorderSide(color: AppThemePalette.divider),
        ),
      ),
      child: course == null
          ? null
          : Padding(
              padding: const EdgeInsets.all(4),
              child: _ScheduleCourseCodeBadge(course: course),
            ),
    );
  }
}

class _ScheduleCourseCodeBadge extends StatelessWidget {
  final KrsEnrollment course;

  const _ScheduleCourseCodeBadge({required this.course});

  @override
  Widget build(BuildContext context) {
    final badgeColor = AppThemePalette.accentAvatar;

    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () => _showCourseDetail(context),
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        decoration: BoxDecoration(
          color: badgeColor,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                course.courseName.isNotEmpty ? course.courseName : course.code,
                style: TextStyle(
                  color: AppThemePalette.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (course.className.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                course.className,
                style: TextStyle(
                  color: AppThemePalette.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showCourseDetail(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppThemePalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.courseName.isNotEmpty
                      ? course.courseName
                      : course.code,
                  style: TextStyle(
                    color: AppThemePalette.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                _CourseDetailRow(label: 'Kode MK', value: course.code),
                _CourseDetailRow(label: 'Kelas', value: course.className),
                _CourseDetailRow(label: 'SKS', value: course.credits),
                ...course.schedules.map(
                  (schedule) => _CourseDetailRow(
                    label: 'Jadwal',
                    value:
                        '${_localizedDay(schedule.day)}, ${schedule.startTimeShort} - ${schedule.endTimeShort}',
                  ),
                ),
                if (course.schedules.any(
                  (schedule) => schedule.room.isNotEmpty,
                ))
                  ...course.schedules
                      .where((schedule) => schedule.room.isNotEmpty)
                      .map(
                        (schedule) => _CourseDetailRow(
                          label: 'Ruang',
                          value: schedule.room,
                        ),
                      ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CourseDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _CourseDetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final displayedValue = value.isEmpty ? '-' : value;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: TextStyle(
                color: AppThemePalette.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              displayedValue,
              style: TextStyle(
                color: AppThemePalette.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _localizedDay(String day) {
  return switch (day) {
    'Monday' => 'Senin',
    'Tuesday' => 'Selasa',
    'Wednesday' => 'Rabu',
    'Thursday' => 'Kamis',
    'Friday' => 'Jumat',
    'Saturday' => 'Sabtu',
    'Sunday' => 'Minggu',
    _ => day,
  };
}
