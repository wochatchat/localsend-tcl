import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/util/tv_input_diagnostic_log.dart';
import 'package:localsend_app/util/ui/snackbar.dart';

class TvInputDiagnosticLogCard extends StatefulWidget {
  const TvInputDiagnosticLogCard({super.key});

  @override
  State<TvInputDiagnosticLogCard> createState() => _TvInputDiagnosticLogCardState();
}

class _TvInputDiagnosticLogCardState extends State<TvInputDiagnosticLogCard> {
  String _path = 'Download/LocalSend/tv-keyboard-diagnostic.log';

  @override
  void initState() {
    super.initState();
    _loadPath();
  }

  Future<void> _loadPath() async {
    final path = await tvInputDiagnosticLogPathAndroid();
    if (mounted && path != null && path.isNotEmpty) setState(() => _path = path);
  }

  Future<void> _copyPath() async {
    await Clipboard.setData(ClipboardData(text: _path));
    if (mounted) context.showSnackBar(t.troubleshootPage.tvInputLog.copied);
  }

  @override
  Widget build(BuildContext context) {
    final strings = t.troubleshootPage.tvInputLog;
    return Padding(
      padding: const EdgeInsets.only(top: 15),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(strings.title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              Text(strings.body),
              const SizedBox(height: 10),
              SelectableText(strings.path(path: _path), style: const TextStyle(fontFamily: 'RobotoMono')),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: _copyPath,
                icon: const Icon(Icons.copy),
                label: Text(strings.copyPath),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
