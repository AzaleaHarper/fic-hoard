import 'package:fic_hoard/core/theme.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The first thing shown: the app's name, while it finds out where to go.
class StartPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    words.appName,
                    style: theme.textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  words.startTagline,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: HoardColors.of(context).muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
