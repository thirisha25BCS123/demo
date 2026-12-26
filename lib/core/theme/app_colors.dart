import 'package:material_ui/material_ui.dart';

import '../../features/milestones/domain/models.dart';

/// PlayPath's gentle lavender, mint, peach, sky, and cream color system.
final class AppColors {
  const AppColors._();

  static const Color lavender = Color(0xFF6D5B93);
  static const Color mint = Color(0xFF4D8A70);
  static const Color peach = Color(0xFFC87961);
  static const Color sky = Color(0xFF4B829E);
  static const Color rose = Color(0xFFA95778);
  static const Color primary = lavender;
  static const Color primaryDark = Color(0xFFC3B7E2);
  static const Color secondary = mint;
  static const Color tertiary = peach;

  static const Color lightBackground = Color(0xFFFAF8F3);
  static const Color lightSurface = Color(0xFFFFFEFC);
  static const Color lightSurfaceVariant = Color(0xFFF2EFF6);
  static const Color lightBorder = Color(0xFFEAE5DC);

  static const Color darkBackground = Color(0xFF191821);
  static const Color darkSurface = Color(0xFF23222D);
  static const Color darkSurfaceVariant = Color(0xFF302E3B);
  static const Color darkBorder = Color(0xFF45414F);

  static const Color achieved = Color(0xFF438B6F);
  static const Color emerging = Color(0xFFC47B4F);
  static const Color upcoming = Color(0xFF858291);

  static const List<Color> avatarPalette = [
    lavender,
    mint,
    peach,
    sky,
    Color(0xFF8A78BC),
    Color(0xFF5F9BB7),
  ];

  static Color avatarColor(int index) =>
      avatarPalette[index.abs() % avatarPalette.length];

  static Color domainColor(DevelopmentalDomain domain, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return switch (domain) {
      DevelopmentalDomain.physical => isDark ? const Color(0xFF8BCBAF) : mint,
      DevelopmentalDomain.cognitive => isDark ? const Color(0xFFE8B49F) : peach,
      DevelopmentalDomain.language => isDark ? const Color(0xFF9CCBE2) : sky,
      DevelopmentalDomain.social => isDark ? const Color(0xFFC2B6EE) : lavender,
      DevelopmentalDomain.emotional => isDark ? const Color(0xFFE7A2BB) : rose,
    };
  }

  static IconData domainIcon(DevelopmentalDomain domain) {
    return switch (domain) {
      DevelopmentalDomain.physical => Icons.directions_run_rounded,
      DevelopmentalDomain.cognitive => Icons.lightbulb_rounded,
      DevelopmentalDomain.language => Icons.forum_rounded,
      DevelopmentalDomain.social => Icons.groups_rounded,
      DevelopmentalDomain.emotional => Icons.mood_rounded,
    };
  }

  static Color statusColor(MilestoneStatus status, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return switch (status) {
      MilestoneStatus.achieved => isDark ? const Color(0xFF8BCBAF) : achieved,
      MilestoneStatus.emerging => isDark ? const Color(0xFFE8B49F) : emerging,
      MilestoneStatus.notStarted => isDark ? const Color(0xFFA8A4B3) : upcoming,
    };
  }

  static IconData statusIcon(MilestoneStatus status) {
    return switch (status) {
      MilestoneStatus.achieved => Icons.check_circle_rounded,
      MilestoneStatus.emerging => Icons.timelapse_rounded,
      MilestoneStatus.notStarted => Icons.radio_button_unchecked_rounded,
    };
  }
}
