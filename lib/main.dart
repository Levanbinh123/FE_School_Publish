import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_ma/data/repositories/class_session_repository.dart';
import 'package:school_ma/data/repositories/major_subject_repository.dart';
import 'package:school_ma/data/repositories/schedule_repository.dart';
import 'package:school_ma/data/repositories/student_repository.dart';
import 'package:school_ma/data/repositories/study_period_repository.dart';
import 'package:school_ma/data/repositories/subject_repository.dart';
import 'package:school_ma/data/repositories/teacher_repository.dart';
import 'package:school_ma/data/services/class_session_service.dart';
import 'package:school_ma/data/services/major_subject_service.dart';
import 'package:school_ma/data/services/schedule_api_service.dart';
import 'package:school_ma/data/services/study_period_api_service.dart';
import 'package:school_ma/data/services/subject_service.dart';
import 'package:school_ma/data/services/teacher_service.dart';
import 'package:school_ma/screens/auth/login_screen.dart';
import 'package:school_ma/screens/home/home_screen.dart';
import 'package:school_ma/viewmodels/class/class_cubit.dart';
import 'package:school_ma/viewmodels/class/class_session_cubit.dart';
import 'package:school_ma/viewmodels/grade/grade_cubit.dart';
import 'package:school_ma/viewmodels/major/major_cubit.dart';
import 'package:school_ma/viewmodels/major/major_subject_cubit.dart';
import 'package:school_ma/viewmodels/session/session_cubit.dart';
import 'package:school_ma/viewmodels/session/tuition_rate_cubit.dart';
import 'package:school_ma/viewmodels/student/student_cubit.dart';
import 'package:school_ma/data/repositories/tuition_rate_repository.dart';
import 'package:school_ma/data/services/tuition_rate_api_service.dart';
import 'package:school_ma/viewmodels/session/tuition_rate_cubit.dart';
import 'package:school_ma/viewmodels/study_period/schedule_cubit.dart';
import 'package:school_ma/viewmodels/study_period/study_period_cubit.dart';
import 'package:school_ma/viewmodels/subject/subject_cubit.dart';
import 'package:school_ma/viewmodels/teacher/teacher_cubit.dart';

import 'data/repositories/auth_repository.dart';
import 'data/repositories/class_repository.dart';
import 'data/repositories/grade_repository.dart';
import 'data/repositories/major_repository.dart';
import 'data/repositories/session_repository.dart';
import 'data/services/auth_api_service.dart';
import 'data/services/class_service.dart';
import 'data/services/grade_service.dart';
import 'data/services/major_service.dart';
import 'data/services/session_service.dart';
import 'viewmodels/auth/auth_cubit.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('vi_VN', null);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        // =========================
        // AUTH
        // =========================

        BlocProvider<AuthCubit>(
          create: (_) => AuthCubit(
            authRepository: AuthRepository(authApiService: AuthApiService()),
          ),
        ),

        BlocProvider<StudentCubit>(
          create: (_) =>
              StudentCubit(repository: StudentRepository())..loadStudents(),
        ),

        // Grade
        BlocProvider(
          create: (_) =>
              GradeCubit(repository: GradeRepository(service: GradeService())),
        ),
        //class
        BlocProvider(
          create: (_) => ClassCubit(
            classRepository: ClassRepository(classService: ClassService()),
          ),
        ),
        //session
        BlocProvider(
          create: (_) => SessionCubit(
            repository: SessionRepository(service: SessionService()),
          ),
        ),
        // TUITION RATE
        BlocProvider<TuitionRateCubit>(
          create: (_) =>
              TuitionRateCubit(TuitionRateRepository(TuitionRateApiService())),
        ),
        BlocProvider<MajorCubit>(
          create: (_) =>
              MajorCubit(repository: MajorRepository(service: MajorService())),
        ),
        // SUBJECT
        BlocProvider<SubjectCubit>(
          create: (_) =>
              SubjectCubit(SubjectRepository(SubjectService()))..loadSubjects(),
        ),
        BlocProvider<TeacherCubit>(
          create: (context) => TeacherCubit(
            teacherRepository: TeacherRepository(
              teacherService: TeacherService(),
            ),
          )..loadTeachers(),
        ),
        BlocProvider<MajorSubjectCubit>(
          create: (_) => MajorSubjectCubit(
            repository: MajorSubjectRepository(service: MajorSubjectService()),
          )..loadAll(),
        ),
        BlocProvider<ClassSessionCubit>(
          create: (_) => ClassSessionCubit(
            ClassSessionRepository(
              ClassSessionService(baseUrl: 'http://192.168.10.7:5000'),
            ),
          ),
        ),
        BlocProvider(
          create: (_) => StudyPeriodCubit(
            repository: StudyPeriodRepository(
              apiService: StudyPeriodApiService(),
            ),
          ),
        ),
        BlocProvider(
          create: (_) => ScheduleCubit(
            repository: ScheduleRepository(apiService: ScheduleApiService()),
          ),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'School Project',

        // Ngôn ngữ mặc định
        locale: const Locale('vi', 'VN'),

        // Các ngôn ngữ hỗ trợ
        supportedLocales: const [Locale('vi', 'VN'), Locale('en', 'US')],

        // Cấu hình localization cho Material, Widgets và Cupertino
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],

        home: const LoginScreen(),
      ),
    );
  }
}
