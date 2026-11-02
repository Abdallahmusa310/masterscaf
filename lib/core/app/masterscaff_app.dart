import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/routing/go_router.dart';
import 'package:masterscaf/core/version/version_gate.dart';

class MasterscaffApp extends StatelessWidget {
  const MasterscaffApp({super.key});

  @override
  Widget build(BuildContext context) {
    Intl.defaultLocale = context.locale.languageCode;

    return ScreenUtilInit(
      designSize: const Size(
        375,
        812,
      ), // assumed: change to your prototype size
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp.router(
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          builder: (context, child) =>
              VersionGate(child: child ?? const SizedBox.shrink()),
          title: 'MasterScaff Attendance',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Inter'),
          routerConfig: router,
        );
      },
    );
  }
}
