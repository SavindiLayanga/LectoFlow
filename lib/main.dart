import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'views/main_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:provider/provider.dart';
import 'viewmodels/class_viewmodel.dart';
import 'viewmodels/student_viewmodel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  //web database setup
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }

  runApp(const LectoFlowApp());
}

class LectoFlowApp extends StatelessWidget {
  const LectoFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) => ClassViewModel(),
        ),
        ChangeNotifierProvider(
          create: (context) => StudentViewModel(),
        ),
      ],
      child: MaterialApp(
        title: 'LectoFlow',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const MainScreen(),
      ),
    );
  }
}
