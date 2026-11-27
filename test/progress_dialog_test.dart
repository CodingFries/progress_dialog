import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:progress_dialog_null_safe/progress_dialog_null_safe.dart';

/// Pumps a bare app and returns a context that can show dialogs.
Future<BuildContext> pumpHost(WidgetTester tester) async {
  late BuildContext context;
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (ctx) {
          context = ctx;
          return const Scaffold(body: Text('home'));
        },
      ),
    ),
  );
  return context;
}

/// Pumps an app with two separate widgets (think: two screens) and returns
/// the context of each.
Future<(BuildContext, BuildContext)> pumpTwoHosts(WidgetTester tester) async {
  late BuildContext first, second;
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            Builder(
              builder: (ctx) {
                first = ctx;
                return const Text('home');
              },
            ),
            Builder(
              builder: (ctx) {
                second = ctx;
                return const SizedBox();
              },
            ),
          ],
        ),
      ),
    ),
  );
  return (first, second);
}

/// Pumps an app with the given theme and returns a context that can show
/// dialogs.
Future<BuildContext> pumpThemed(WidgetTester tester, ThemeData theme) async {
  late BuildContext context;
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Builder(
        builder: (ctx) {
          context = ctx;
          return const Scaffold();
        },
      ),
    ),
  );
  return context;
}

/// The colour the dialog's surface is actually painted in.
Color? dialogColour(WidgetTester tester) => tester
    .widget<Material>(
      find
          .descendant(of: find.byType(Dialog), matching: find.byType(Material))
          .first,
    )
    .color;

/// The colour a piece of text is actually painted in.
Color? textColour(WidgetTester tester, String text) =>
    tester.renderObject<RenderParagraph>(find.text(text)).text.style?.color;

/// The README pattern: a screen that creates its ProgressDialog in build().
class RebuildingScreen extends StatefulWidget {
  const RebuildingScreen({super.key});

  @override
  State<RebuildingScreen> createState() => RebuildingScreenState();
}

class RebuildingScreenState extends State<RebuildingScreen> {
  late ProgressDialog pr;
  int builds = 0;

  void rebuild() => setState(() {});

  @override
  Widget build(BuildContext context) {
    builds++;
    pr = ProgressDialog(context);
    pr.style(progressWidget: const SizedBox(), message: 'Working...');
    return Scaffold(body: Text('builds: $builds'));
  }
}

/// A dialog with a plain progress widget, so tests don't depend on the GIF.
ProgressDialog dialog(
  BuildContext context, {
  ProgressDialogType? type,
  bool? isDismissible,
}) {
  final d = ProgressDialog(context, type: type, isDismissible: isDismissible);
  d.style(progressWidget: const SizedBox());
  return d;
}

void main() {
  group('default progress widget', () {
    // A spinning indicator never settles, so these pump a fixed time
    // instead of pumpAndSettle.
    testWidgets('is a CircularProgressIndicator', (tester) async {
      final pr = ProgressDialog(await pumpHost(tester));
      await pr.show();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a custom progressWidget still replaces it', (tester) async {
      final pr = ProgressDialog(await pumpHost(tester))
        ..style(progressWidget: const Icon(Icons.downloading));
      await pr.show();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byIcon(Icons.downloading), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('follows the app theme colour', (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
          ),
          home: Builder(
            builder: (ctx) {
              context = ctx;
              return const Scaffold();
            },
          ),
        ),
      );
      final primary = Theme.of(context).colorScheme.primary;
      await ProgressDialog(context).show();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final indicator = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      // No hard-coded colour, so it resolves to the theme's primary.
      expect(indicator.color, isNull);
      expect(indicator.valueColor, isNull);
      expect(
        Theme.of(
          tester.element(find.byType(CircularProgressIndicator)),
        ).colorScheme.primary,
        primary,
      );
    });
  });

  group('colours', () {
    for (final brightness in Brightness.values) {
      testWidgets('follow a ${brightness.name} theme by default', (
        tester,
      ) async {
        final theme = ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.teal,
            brightness: brightness,
          ),
        );
        final pr = dialog(
          await pumpThemed(tester, theme),
          type: ProgressDialogType.download,
        );
        await pr.show();
        await tester.pumpAndSettle();

        // Material 3 dialogs use surfaceContainerHigh, with onSurface text.
        expect(dialogColour(tester), theme.colorScheme.surfaceContainerHigh);
        expect(textColour(tester, 'Loading...'), theme.colorScheme.onSurface);
        expect(textColour(tester, '0/100'), theme.colorScheme.onSurface);
      });
    }

    testWidgets('follow the app dialog theme', (tester) async {
      final theme = ThemeData(
        dialogTheme: const DialogThemeData(backgroundColor: Colors.amber),
      );
      final pr = dialog(await pumpThemed(tester, theme));
      await pr.show();
      await tester.pumpAndSettle();
      expect(dialogColour(tester), Colors.amber);
    });

    testWidgets('set with style() win over the theme', (tester) async {
      final theme = ThemeData(brightness: Brightness.dark);
      final pr = dialog(
        await pumpThemed(tester, theme),
        type: ProgressDialogType.download,
      );
      pr.style(
        backgroundColor: Colors.white,
        messageTextStyle: const TextStyle(color: Colors.black),
        progressTextStyle: const TextStyle(color: Colors.red),
      );
      await pr.show();
      await tester.pumpAndSettle();
      expect(dialogColour(tester), Colors.white);
      expect(textColour(tester, 'Loading...'), Colors.black);
      expect(textColour(tester, '0/100'), Colors.red);
    });
  });

  group('a single dialog', () {
    testWidgets('show displays the default message, hide removes it', (
      tester,
    ) async {
      final pr = dialog(await pumpHost(tester));

      expect(await pr.show(), isTrue);
      await tester.pumpAndSettle();
      expect(find.text('Loading...'), findsOneWidget);
      expect(pr.isShowing(), isTrue);

      expect(await pr.hide(), isFalse);
      await tester.pumpAndSettle();
      expect(find.text('Loading...'), findsNothing);
      expect(pr.isShowing(), isFalse);
    });

    testWidgets('style sets the message before showing', (tester) async {
      final pr = dialog(await pumpHost(tester));
      pr.style(message: 'Signing in...');

      await pr.show();
      await tester.pumpAndSettle();
      expect(find.text('Signing in...'), findsOneWidget);
    });

    testWidgets('update changes the message while shown', (tester) async {
      final pr = dialog(await pumpHost(tester));
      await pr.show();
      await tester.pumpAndSettle();

      pr.update(message: 'Almost done...');
      await tester.pump();
      expect(find.text('Almost done...'), findsOneWidget);
      expect(find.text('Loading...'), findsNothing);
    });

    testWidgets('download type shows progress out of max', (tester) async {
      final pr = dialog(
        await pumpHost(tester),
        type: ProgressDialogType.download,
      );
      pr.style(progress: 10, maxProgress: 100);
      await pr.show();
      await tester.pumpAndSettle();
      expect(find.text('10/100'), findsOneWidget);

      pr.update(progress: 55);
      await tester.pump();
      expect(find.text('55/100'), findsOneWidget);
    });

    testWidgets('download type defaults to a maximum of 100', (tester) async {
      final pr = dialog(
        await pumpHost(tester),
        type: ProgressDialogType.download,
      );
      await pr.show();
      await tester.pumpAndSettle();
      expect(find.text('0/100'), findsOneWidget);
    });

    testWidgets('download type keeps decimals when there are some', (
      tester,
    ) async {
      final pr = dialog(
        await pumpHost(tester),
        type: ProgressDialogType.download,
      );
      pr.style(progress: 12.5, maxProgress: 100);
      await pr.show();
      await tester.pumpAndSettle();
      expect(find.text('12.5/100'), findsOneWidget);
    });

    testWidgets('showing twice keeps a single dialog', (tester) async {
      final pr = dialog(await pumpHost(tester));
      expect(await pr.show(), isTrue);
      expect(await pr.show(), isFalse);
      await tester.pumpAndSettle();
      expect(find.text('Loading...'), findsOneWidget);
    });

    testWidgets('isShowing is true straight after show (issue #7)', (
      tester,
    ) async {
      // The reporter's helper, called from several async methods. show() is
      // not awaited, so isShowing() must already be true for the second call.
      final pr = dialog(await pumpHost(tester));
      void showProgress(String msg) {
        if (!pr.isShowing()) pr.show();
        pr.update(message: msg);
      }

      showProgress('Fetching...');
      expect(pr.isShowing(), isTrue);
      showProgress('Saving...');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Saving...'), findsOneWidget);
    });

    testWidgets('hide straight after show leaves nothing behind', (
      tester,
    ) async {
      final pr = dialog(await pumpHost(tester));
      await pr.show();
      await pr.hide();
      await tester.pumpAndSettle();
      expect(find.text('Loading...'), findsNothing);
      expect(find.text('home'), findsOneWidget);
      expect(pr.isShowing(), isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping the barrier dismisses and resets isShowing', (
      tester,
    ) async {
      final pr = dialog(await pumpHost(tester), isDismissible: true);
      await pr.show();
      await tester.pumpAndSettle();

      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('Loading...'), findsNothing);
      expect(pr.isShowing(), isFalse);
    });

    testWidgets(
      'show, hide, show again while the first is closing (issue #7)',
      (tester) async {
        final pr = dialog(await pumpHost(tester));
        await pr.show();
        await tester.pumpAndSettle();

        await pr.hide();
        await tester.pump(); // first dialog is mid exit animation
        await pr.show();
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Loading...'), findsOneWidget);
        expect(pr.isShowing(), isTrue);
      },
    );
  });

  group('two dialogs from different screens', () {
    testWidgets('do not share their message (issue #2)', (tester) async {
      final (registerScreen, loginScreen) = await pumpTwoHosts(tester);
      final register = dialog(registerScreen)
        ..style(message: 'Creating account...');
      final login = dialog(loginScreen)..style(message: 'Signing in...');

      await login.show();
      await tester.pumpAndSettle();
      expect(find.text('Signing in...'), findsOneWidget);
      expect(find.text('Creating account...'), findsNothing);
      expect(register.isShowing(), isFalse);
    });

    testWidgets('can be shown at the same time (issue #7)', (tester) async {
      final (first, second) = await pumpTwoHosts(tester);
      final a = dialog(first)..style(message: 'First');
      final b = dialog(second)..style(message: 'Second');

      await a.show();
      await tester.pumpAndSettle();
      await b.show();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('First'), findsOneWidget);
      expect(find.text('Second'), findsOneWidget);
    });

    testWidgets('hiding one leaves the other open', (tester) async {
      final (first, second) = await pumpTwoHosts(tester);
      final a = dialog(first)..style(message: 'First');
      final b = dialog(second)..style(message: 'Second');
      await a.show();
      await tester.pumpAndSettle();
      await b.show();
      await tester.pumpAndSettle();

      await a.hide();
      await tester.pumpAndSettle();
      expect(find.text('First'), findsNothing);
      expect(find.text('Second'), findsOneWidget);
      expect(b.isShowing(), isTrue);
    });
  });

  group('one screen', () {
    testWidgets('shows one dialog at a time, as before', (tester) async {
      final context = await pumpHost(tester);
      final a = dialog(context)..style(message: 'First');
      final b = dialog(context)..style(message: 'Second');

      expect(await a.show(), isTrue);
      expect(b.isShowing(), isTrue);
      expect(await b.show(), isFalse);
      await tester.pumpAndSettle();
      expect(find.text('First'), findsOneWidget);
      expect(find.text('Second'), findsNothing);
    });

    testWidgets('a ProgressDialog re-created in build() can still hide it', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: RebuildingScreen()));
      final screen = tester.state<RebuildingScreenState>(
        find.byType(RebuildingScreen),
      );
      await screen.pr.show();
      await tester.pumpAndSettle();

      screen.rebuild(); // e.g. the keyboard closed
      await tester.pump();
      expect(screen.pr.isShowing(), isTrue);

      await screen.pr.hide();
      await tester.pumpAndSettle();
      expect(find.text('Working...'), findsNothing);
      expect(screen.pr.isShowing(), isFalse);
    });

    testWidgets('a ProgressDialog re-created in build() can still update it', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: RebuildingScreen()));
      final screen = tester.state<RebuildingScreenState>(
        find.byType(RebuildingScreen),
      );
      await screen.pr.show();
      await tester.pumpAndSettle();

      screen.rebuild();
      await tester.pump();
      screen.pr.update(message: 'Nearly there...');
      await tester.pump();
      expect(find.text('Nearly there...'), findsOneWidget);
    });
  });
}
