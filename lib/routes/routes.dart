import 'package:flutter/material.dart';
import '../screens/auth/login.dart';
import '../screens/auth/splash.dart';
import '../screens/auth/forgot_password.dart';
import '../screens/auth/set_password.dart';
import '../screens/auth/profile.dart';
import '../screens/dashboard/dashboard.dart';
import '../screens/processes/processes.dart';
import '../screens/projects/projects.dart';
import '../screens/tasks/tasks.dart';
import '../screens/reports/reports.dart';
import '../screens/settings/settings.dart';

class Routes {
  static const String splash = '/';
  static const String login = '/login';
  static const String forgotPassword = '/forgot-password';
  static const String setPassword = '/set-password';
  static const String profile = '/profile';
  static const String dashboard = '/dashboard';
  static const String processes = '/processes';
  static const String projects = '/projects';
  static const String tasks = '/tasks';
  static const String reports = '/reports';
  static const String settings = '/settings';

  static Map<String, WidgetBuilder> getRoutes() {
    return {
      splash: (context) => const Splash(),
      login: (context) => const Login(),
      forgotPassword: (context) => const ForgotPassword(),
      setPassword: (context) => const SetPassword(),
      profile: (context) => const Profile(),
      dashboard: (context) => const Dashboard(),
      processes: (context) => const Processes(),
      projects: (context) => const Projects(),
      tasks: (context) => const Tasks(),
      reports: (context) => const Reports(),
      settings: (context) => const Settings(),
    };
  }
}
