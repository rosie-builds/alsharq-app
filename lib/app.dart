import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme.dart';
import 'data/repository.dart';
import 'screens/splash_screen.dart';
import 'state/app_scope.dart';
import 'state/app_state.dart';

class AlsharqApp extends StatelessWidget {
  const AlsharqApp({super.key, required this.repository, required this.state});

  final Repository repository;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      repository: repository,
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (BuildContext context, Widget? _) {
          return MaterialApp(
            title: 'مطعم الشرق',
            debugShowCheckedModeBanner: false,
            locale: state.locale,
            supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.build(arabic: state.isArabic),
            builder: (BuildContext context, Widget? child) {
              final MediaQueryData data = MediaQuery.of(context);
              return MediaQuery(
                data: data.copyWith(
                  textScaler: data.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.2),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
