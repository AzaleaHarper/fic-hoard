import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/not_filled_in.dart';
import 'package:fic_hoard/presentation/shared/said_as_it_changes.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// First start on a phone: which Fic Hoard server is the reader's?
class ServerPage extends StatefulWidget {
  const new({super.key});

  @override
  State<ServerPage> createState() => _ServerPageState();
}

class _ServerPageState extends State<ServerPage> {
  final _address = TextEditingController();
  String? _problem;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final words = AppLocalizations.of(context);
    final session = context.read<Session>();
    if (session.busy) return;
    setState(() => _problem = null);
    try {
      await session.chooseServer(_address.text);
    } on FormatException {
      if (mounted) setState(() => _problem = words.serverEmpty);
    } on ApiFailure {
      if (mounted) setState(() => _problem = words.serverNoAnswer);
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final busy = context.select<Session, bool>((s) => s.busy);
    final problem = _problem;
    return FrontPage(
      page: words.serverPage,
      children: [
        const SizedBox(height: 24),
        Text(words.serverIntro),
        const SizedBox(height: 16),
        TextField(
          autofillHints: notFilledIn,
          key: const Key('server-address'),
          controller: _address,
          keyboardType: TextInputType.url,
          autocorrect: false,
          textInputAction: TextInputAction.go,
          onSubmitted: (_) => _connect(),
          decoration: InputDecoration(
            labelText: words.serverLabel,
            hintText: 'https://',
          ),
        ),
        // Beside the button that was pressed, under the box it is about.
        if (problem != null) ...[
          const SizedBox(height: 12),
          Problem(problem),
        ] else if (busy) ...[
          const SizedBox(height: 12),
          SaidAsItChanges(child: Quiet(words.serverChecking)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: busy ? null : _connect,
          child: Text(words.serverConnect),
        ),
      ],
    );
  }
}
