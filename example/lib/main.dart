import 'package:flutter/material.dart';
import 'package:progress_dialog_null_safe/progress_dialog_null_safe.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatefulWidget {
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  // Starts with the phone's setting; the app bar button switches it.
  ThemeMode _themeMode = ThemeMode.system;

  void _setDark(bool dark) {
    setState(() => _themeMode = dark ? ThemeMode.dark : ThemeMode.light);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Progress dialog example',
      themeMode: _themeMode,
      // The dialog takes its colours from these themes, so it matches light
      // and dark mode without any styling.
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
      ),
      home: DemoScreen(onSetDark: _setDark),
    );
  }
}

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key, required this.onSetDark});

  /// Switches the app between dark (true) and light (false) mode.
  final ValueChanged<bool> onSetDark;

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  // Create each dialog once, not in build().
  late final ProgressDialog _loading;
  late final ProgressDialog _download;
  late final ProgressDialog _custom;

  @override
  void initState() {
    super.initState();

    // A normal dialog: a spinner and a message.
    _loading = ProgressDialog(context, isDismissible: false)
      ..style(message: 'Signing in...');

    // A download dialog also shows progress, e.g. "40/100".
    _download = ProgressDialog(
      context,
      type: ProgressDialogType.download,
      isDismissible: false,
    );

    // A custom body replaces the whole content of the dialog.
    _custom = ProgressDialog(
      context,
      isDismissible: false,
      customBody: const Padding(
        padding: EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Uploading photos...'),
            SizedBox(height: 16.0),
            LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }

  Future<void> _showLoading() async {
    // show() returns false if this dialog is already showing.
    if (!await _loading.show()) return;

    await Future.delayed(const Duration(seconds: 2));
    _loading.update(message: 'Almost done...');

    await Future.delayed(const Duration(seconds: 2));
    await _loading.hide();
  }

  Future<void> _showDownload() async {
    // style() only works while the dialog is hidden, so reset it here.
    _download.style(message: 'Downloading...', progress: 0, maxProgress: 100);
    if (!await _download.show()) return;

    for (var progress = 10; progress <= 100; progress += 10) {
      await Future.delayed(const Duration(milliseconds: 400));
      _download.update(progress: progress.toDouble());
    }
    _download.update(message: 'Done!');

    await Future.delayed(const Duration(seconds: 1));
    await _download.hide();
  }

  Future<void> _showCustom() async {
    if (!await _custom.show()) return;

    await Future.delayed(const Duration(seconds: 3));
    await _custom.hide();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Progress dialog'),
        actions: [
          IconButton(
            tooltip: isDark ? 'Light mode' : 'Dark mode',
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => widget.onSetDark(!isDark),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16.0,
          children: [
            FilledButton(
              onPressed: _showLoading,
              child: const Text('Normal dialog'),
            ),
            FilledButton(
              onPressed: _showDownload,
              child: const Text('Download dialog'),
            ),
            FilledButton(
              onPressed: _showCustom,
              child: const Text('Custom body'),
            ),
          ],
        ),
      ),
    );
  }
}
