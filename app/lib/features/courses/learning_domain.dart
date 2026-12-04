import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/gen/app_localizations.dart';

/// The seven learning domains (plan section 3).
enum LearningDomain {
  math(Icons.calculate_rounded),
  language(Icons.translate_rounded),
  science(Icons.science_rounded),
  social(Icons.public_rounded),
  it(Icons.computer_rounded),
  arts(Icons.palette_rounded),
  professional(Icons.work_rounded);

  const LearningDomain(this.icon);
  final IconData icon;

  Color get color => AppColors.domain[index];

  String label(AppLocalizations l) => switch (this) {
    math => l.domainMath,
    language => l.domainLanguage,
    science => l.domainScience,
    social => l.domainSocial,
    it => l.domainIT,
    arts => l.domainArts,
    professional => l.domainProfessional,
  };
}
