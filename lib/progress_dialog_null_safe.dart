/// A lightweight Flutter package for showing customizable progress dialogs.
///
/// This library provides a simple way to display progress dialogs with two main types:
/// - Normal: Shows a simple loading message with a progress indicator
/// - Download: Shows progress percentage along with the loading message
///
/// The dialog is highly customizable and supports dynamic updates while being shown.
library;

import 'dart:async';

import 'package:flutter/material.dart';

/// Defines the type of progress dialog to be displayed.
///
/// - [normal]: A simple dialog showing a loading message with progress indicator
/// - [download]: A dialog that displays progress percentage (e.g., "50/100")
enum ProgressDialogType { normal, download }

/// Path to the loading GIF that was the default progress widget before 3.2.0.
///
/// The default is now a [CircularProgressIndicator]. To get the GIF back:
/// ```dart
/// pr.style(
///   progressWidget: Image.asset(
///     'assets/double_ring_loading_io.gif',
///     package: 'progress_dialog_null_safe',
///   ),
/// );
/// ```
@Deprecated(
  'The GIF is no longer the default progress widget and will be removed in '
  '4.0.0. Pass your own progressWidget to style() instead.',
)
String assetPath = 'assets/double_ring_loading_io.gif';

/// The main class for creating and managing progress dialogs.
///
/// This class provides a simple interface to show customizable progress dialogs
/// with support for two types: normal loading dialogs and download progress dialogs.
///
/// Each instance keeps its own message, progress and styling, so several
/// dialogs (for example one per screen) never affect each other.
///
/// Example usage:
/// ```dart
/// final ProgressDialog pr = ProgressDialog(context);
/// pr.style(message: 'Loading...');
/// await pr.show();
/// // Update the dialog
/// pr.update(message: 'Almost done...');
/// await pr.hide();
/// ```
class ProgressDialog {
  /// Creates a new ProgressDialog instance.
  ///
  /// [context] is required and should be the build context where the dialog will be shown.
  ///
  /// Optional parameters:
  /// - [type]: The type of dialog (normal or download). Defaults to normal.
  /// - [isDismissible]: Whether the dialog can be dismissed by tapping outside or back button. Defaults to true.
  /// - [showLogs]: Whether to print debug logs. Defaults to false.
  /// - [textDirection]: Text direction for RTL/LTR support. Defaults to LTR.
  /// - [customBody]: Custom widget to replace the entire dialog body. Defaults to null.
  ProgressDialog(
    BuildContext context, {
    ProgressDialogType? type,
    bool? isDismissible,
    bool? showLogs,
    TextDirection? textDirection,
    Widget? customBody,
  }) : _context = context,
       _progressDialogType = type ?? ProgressDialogType.normal,
       _barrierDismissible = isDismissible ?? true,
       _showLogs = showLogs ?? false,
       _direction = textDirection ?? TextDirection.ltr,
       _customBody = customBody;

  // ===== Configuration =====

  /// The context the dialog is shown from
  final BuildContext _context;

  /// The type of progress dialog (normal or download)
  final ProgressDialogType _progressDialogType;

  /// Whether the dialog can be dismissed by tapping outside or pressing back button
  final bool _barrierDismissible;

  /// Whether to show debug logs
  final bool _showLogs;

  /// Text direction for RTL/LTR language support
  final TextDirection _direction;

  /// Custom widget to replace the entire dialog body
  final Widget? _customBody;

  // ===== Content and styling =====

  /// The message text displayed in the dialog
  String _dialogMessage = "Loading...";

  /// Current progress value and maximum progress value for download type dialogs
  double _progress = 0.0, _maxProgress = 100.0;

  /// Optional widget to display above the main dialog content
  Widget? _widgetAboveTheDialog;

  /// Text alignment for the message text
  TextAlign _textAlign = TextAlign.start;

  /// Alignment for the progress indicator widget
  Alignment _progressWidgetAlignment = Alignment.centerLeft;

  /// Text style for progress percentage text (used in download type).
  /// No colour by default, so the text follows the app theme.
  TextStyle _progressTextStyle = const TextStyle(
    fontSize: 12.0,
    fontWeight: FontWeight.w400,
  );

  /// Text style for the main message text.
  /// No colour by default, so the text follows the app theme.
  TextStyle _messageStyle = const TextStyle(
    fontSize: 18.0,
    fontWeight: FontWeight.w600,
  );

  /// Dialog elevation and border radius values
  double _dialogElevation = 8.0, _borderRadius = 8.0;

  /// Background color of the dialog. Null uses the app's dialog theme.
  Color? _backgroundColor;

  /// Animation curve for dialog appearance
  Curve _insetAnimCurve = Curves.easeInOut;

  /// Internal padding of the dialog content
  EdgeInsets _dialogPadding = const EdgeInsets.all(8.0);

  /// Progress indicator widget. Defaults to a spinner in the app's
  /// primary colour, inset so it sits at about 40px in the 64px slot.
  Widget _progressWidget = const Padding(
    padding: EdgeInsets.all(12.0),
    child: CircularProgressIndicator(),
  );

  // ===== Dialog state =====

  /// The dialog currently open (or about to open) from each BuildContext.
  ///
  /// It is tracked per context, not per instance, so a ProgressDialog that is
  /// re-created in `build()` can still update and hide the dialog an earlier
  /// instance opened. Dialogs shown from different contexts are independent.
  static final Expando<_Showing> _openDialogs = Expando<_Showing>(
    'ProgressDialog',
  );

  /// The dialog open from this instance's context, or null.
  _Showing? get _showing => _openDialogs[_context];
  set _showing(_Showing? showing) => _openDialogs[_context] = showing;

  /// Tells the open dialog body to rebuild after [update].
  final _Refresh _refresh = _Refresh();

  /// Configures the styling and appearance of the progress dialog.
  ///
  /// This method allows you to customize various aspects of the dialog appearance.
  /// All parameters are optional and will use default values if not provided.
  ///
  /// **Note:** This method has no effect if the dialog is already showing.
  ///
  /// Parameters:
  /// - [child]: Alternative progress widget (same as progressWidget)
  /// - [widgetAboveTheDialog]: Widget to display above the main dialog content
  /// - [progress]: Current progress value (only used for download type dialogs)
  /// - [maxProgress]: Maximum progress value, 100 by default (only used for download type dialogs)
  /// - [message]: Text message to display in the dialog
  /// - [progressWidget]: Custom widget to use as the progress indicator
  /// - [backgroundColor]: Background color of the dialog (defaults to the app's dialog theme)
  /// - [progressTextStyle]: Text style for progress percentage text
  /// - [messageTextStyle]: Text style for the main message
  /// - [elevation]: Dialog elevation (shadow depth)
  /// - [textAlign]: Text alignment for the message
  /// - [borderRadius]: Corner radius of the dialog
  /// - [insetAnimCurve]: Animation curve for dialog appearance
  /// - [padding]: Internal padding of the dialog content
  /// - [progressWidgetAlignment]: Alignment of the progress indicator
  void style({
    Widget? child,
    Widget? widgetAboveTheDialog,
    double? progress,
    double? maxProgress,
    String? message,
    Widget? progressWidget,
    Color? backgroundColor,
    TextStyle? progressTextStyle,
    TextStyle? messageTextStyle,
    double? elevation,
    TextAlign? textAlign,
    double? borderRadius,
    Curve? insetAnimCurve,
    EdgeInsets? padding,
    Alignment? progressWidgetAlignment,
  }) {
    // Don't allow styling changes while dialog is visible
    if (isShowing()) return;

    // Update progress only for download type dialogs
    if (_progressDialogType == ProgressDialogType.download) {
      _progress = progress ?? _progress;
    }

    // Apply all styling configurations
    _widgetAboveTheDialog = widgetAboveTheDialog;
    _dialogMessage = message ?? _dialogMessage;
    _maxProgress = maxProgress ?? _maxProgress;
    _progressWidget = progressWidget ?? _progressWidget;
    _backgroundColor = backgroundColor ?? _backgroundColor;
    _messageStyle = messageTextStyle ?? _messageStyle;
    _progressTextStyle = progressTextStyle ?? _progressTextStyle;
    _dialogElevation = elevation ?? _dialogElevation;
    _borderRadius = borderRadius ?? _borderRadius;
    _insetAnimCurve = insetAnimCurve ?? _insetAnimCurve;
    _textAlign = textAlign ?? _textAlign;
    _progressWidget = child ?? _progressWidget;
    _dialogPadding = padding ?? _dialogPadding;
    _progressWidgetAlignment =
        progressWidgetAlignment ?? _progressWidgetAlignment;
  }

  /// Updates the dialog content while it's being displayed.
  ///
  /// This method allows you to dynamically change the dialog's appearance
  /// and content while it's visible to the user. Unlike [style()], this method
  /// works even when the dialog is already shown.
  ///
  /// Parameters:
  /// - [progress]: New progress value (only applies to download type dialogs)
  /// - [maxProgress]: New maximum progress value
  /// - [message]: New message text to display
  /// - [progressWidget]: New progress indicator widget
  /// - [progressTextStyle]: New text style for progress percentage
  /// - [messageTextStyle]: New text style for the main message
  ///
  /// If the dialog is not currently showing, the values will be updated
  /// but no visual changes will occur until the dialog is shown.
  void update({
    double? progress,
    double? maxProgress,
    String? message,
    Widget? progressWidget,
    TextStyle? progressTextStyle,
    TextStyle? messageTextStyle,
  }) {
    // Update progress only for download type dialogs
    if (_progressDialogType == ProgressDialogType.download) {
      _progress = progress ?? _progress;
    }

    // Update all provided values
    _dialogMessage = message ?? _dialogMessage;
    _maxProgress = maxProgress ?? _maxProgress;
    _progressWidget = progressWidget ?? _progressWidget;
    _messageStyle = messageTextStyle ?? _messageStyle;
    _progressTextStyle = progressTextStyle ?? _progressTextStyle;

    // Rebuild the dialog body if it is on screen
    _refresh.ping();

    // The open dialog may belong to an earlier instance from the same
    // context (re-created in build()); pass the update on to it.
    final owner = _showing?.owner;
    if (owner != null && !identical(owner, this)) {
      owner.update(
        progress: progress,
        maxProgress: maxProgress,
        message: message,
        progressWidget: progressWidget,
        progressTextStyle: progressTextStyle,
        messageTextStyle: messageTextStyle,
      );
    }
  }

  /// Checks whether the progress dialog is currently visible.
  ///
  /// Returns `true` from the moment [show] is called until the dialog is
  /// hidden or dismissed, even before the dialog has finished appearing.
  /// This can be useful for preventing multiple dialogs from being shown
  /// simultaneously or for conditional logic based on dialog state.
  bool isShowing() => _showing != null;

  /// Hides the progress dialog if it's currently visible.
  ///
  /// This method dismisses the dialog and updates the internal state.
  /// Only this instance's dialog is removed, even if other routes or dialogs
  /// have been pushed on top of it.
  ///
  /// Returns a [Future<bool>] that completes with:
  /// - `false` if the dialog was successfully hidden
  /// - `false` if there was an error (dialog state will be reset)
  ///
  /// Throws [ProgressDialogException] if the dialog is already dismissed,
  /// but catches it internally and returns `false`.
  ///
  /// **Note:** Always await this method before navigating to other screens
  /// to ensure proper cleanup.
  Future<bool> hide() async {
    try {
      final showing = _showing;

      // Check if dialog is already dismissed
      if (showing == null) {
        throw ProgressDialogException(
          ProgressDialogExceptionType.alreadyDismissed,
        );
      }
      _showing = null;

      // Schedule dialog dismissal on the next microtask to avoid
      // potential issues with the current build cycle. If show()'s own
      // microtask has not run yet, it sees the dialog was hidden and skips.
      scheduleMicrotask(showing.close);

      // Log dismissal if logging is enabled
      if (_showLogs) debugPrint('ProgressDialog dismissed');

      return false;
    } on ProgressDialogException catch (err) {
      // Handle known dialog exceptions
      debugPrint(err.type.message);
      debugPrint(err.toString());
      return false;
    } catch (err) {
      // Handle any other unexpected errors
      _showing = null;
      debugPrint('Seems there is an issue hiding dialog');
      debugPrint(err.toString());
      return false;
    }
  }

  /// Displays the progress dialog with the current configuration.
  ///
  /// This method creates and shows the dialog using Flutter's [showDialog] function.
  /// The dialog appearance and behavior are determined by the current configuration
  /// set through the constructor and [style] method.
  ///
  /// Returns a [Future<bool>] that completes with:
  /// - `true` if the dialog was successfully shown
  /// - `false` if there was an error or the dialog was already visible
  ///
  /// Throws [ProgressDialogException] if the dialog is already shown,
  /// but catches it internally and returns `false`.
  ///
  /// The dialog is pushed on the next microtask, so [show] can be called
  /// from `initState`. [isShowing] is `true` straight away.
  Future<bool> show() async {
    try {
      // Prevent showing multiple dialogs simultaneously
      if (isShowing()) {
        throw ProgressDialogException(ProgressDialogExceptionType.alreadyShown);
      }

      final showing = _Showing(this);
      _showing = showing;

      // Schedule dialog display on the next microtask to avoid
      // potential issues with the current build cycle
      scheduleMicrotask(() {
        // hide() was called before the dialog got a chance to appear
        if (!identical(_showing, showing)) return;

        try {
          showing.navigator = Navigator.of(_context, rootNavigator: true);
          showDialog<dynamic>(
            context: _context,
            barrierDismissible: _barrierDismissible,
            builder: (BuildContext buildContext) {
              // Remember this dialog's own route so hide() closes exactly it
              showing.route ??= ModalRoute.of(buildContext);
              return PopScope(
                canPop: _barrierDismissible,
                child: Dialog(
                  backgroundColor: _backgroundColor,
                  insetAnimationCurve: _insetAnimCurve,
                  insetAnimationDuration: const Duration(milliseconds: 100),
                  elevation: _dialogElevation,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(
                      Radius.circular(_borderRadius),
                    ),
                  ),
                  child: _DialogBody(dialog: this),
                ),
              );
            },
          ).whenComplete(() {
            // Dismissed by barrier tap or back button
            if (identical(_showing, showing)) {
              _showing = null;
              if (_showLogs) {
                debugPrint('ProgressDialog dismissed by back button');
              }
            }
          });
        } catch (err) {
          if (identical(_showing, showing)) _showing = null;
          debugPrint('Exception while showing the dialog');
          debugPrint(err.toString());
        }
      });

      // Log dialog display if logging is enabled
      if (_showLogs) debugPrint('ProgressDialog shown');

      return true;
    } on ProgressDialogException catch (err) {
      // Handle known dialog exceptions
      debugPrint(err.type.message);
      debugPrint(err.toString());
      return false;
    } catch (err) {
      // Handle any other unexpected errors
      _showing = null;
      debugPrint('Exception while showing the dialog');
      debugPrint(err.toString());
      return false;
    }
  }
}

/// One open dialog: who opened it, the navigator it was pushed on and, once
/// built, its route.
class _Showing {
  _Showing(this.owner);

  final ProgressDialog owner;
  NavigatorState? navigator;
  Route<dynamic>? route;

  /// Removes this dialog, and only this dialog, from the navigator.
  void close() {
    final route = this.route;
    if (route == null) {
      // Pushed but not built yet: it is still the top route.
      navigator?.pop();
    } else if (route.isCurrent) {
      route.navigator?.pop();
    } else if (route.isActive) {
      route.navigator?.removeRoute(route);
    }
  }
}

/// Lets [ProgressDialog.update] rebuild the dialog body.
/// Formats a progress value for display: whole numbers drop the ".0"
/// ("50" instead of "50.0"), other values keep their decimals ("50.5").
String _formatProgress(double value) =>
    value.isFinite && value == value.truncateToDouble()
    ? value.toInt().toString()
    : value.toString();

class _Refresh extends ChangeNotifier {
  void ping() => notifyListeners();
}

// Internal widget that renders the dialog content of one ProgressDialog.
// It rebuilds whenever that dialog's update() is called.
class _DialogBody extends StatelessWidget {
  const _DialogBody({required this.dialog});

  final ProgressDialog dialog;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: dialog._refresh,
      builder: (BuildContext context, _) => _buildContent(dialog),
    );
  }

  Widget _buildContent(ProgressDialog d) {
    // Create the progress indicator widget with fixed size and alignment
    final loader = Align(
      alignment: d._progressWidgetAlignment,
      child: SizedBox(width: 64.0, height: 64.0, child: d._progressWidget),
    );

    // Create the text content widget based on dialog type
    final Widget text;
    if (d._progressDialogType == ProgressDialogType.normal) {
      // Normal dialog: just display the message text
      text = Text(
        d._dialogMessage,
        textAlign: d._textAlign,
        style: d._messageStyle,
        textDirection: d._direction,
      );
    } else {
      // Download dialog: display message with progress percentage
      text = Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(height: 8.0),
            // Message text row
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    d._dialogMessage,
                    style: d._messageStyle,
                    textDirection: d._direction,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4.0),
            // Progress percentage display (e.g., "50/100")
            Align(
              alignment: Alignment.bottomRight,
              child: Text(
                "${_formatProgress(d._progress)}/${_formatProgress(d._maxProgress)}",
                style: d._progressTextStyle,
                textDirection: d._direction,
              ),
            ),
          ],
        ),
      );
    }

    // Return custom body if provided, otherwise use default layout
    if (d._customBody != null) {
      return Directionality(textDirection: d._direction, child: d._customBody);
    }

    // Default dialog layout with progress indicator and text
    return Directionality(
      textDirection: d._direction,
      child: Container(
        padding: d._dialogPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            // Optional widget above the main content
            if (d._widgetAboveTheDialog != null) d._widgetAboveTheDialog!,
            // Main content row with loader and text
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const SizedBox(width: 8.0),
                loader,
                const SizedBox(width: 8.0),
                Expanded(child: text),
                const SizedBox(width: 8.0),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Defines the types of exceptions that can occur during dialog operations.
///
/// These exception types help identify specific error conditions:
/// - [alreadyShown]: Attempted to show a dialog that is already visible
/// - [alreadyDismissed]: Attempted to hide a dialog that is already dismissed
enum ProgressDialogExceptionType { alreadyShown, alreadyDismissed }

/// Extension on [ProgressDialogExceptionType] to provide human-readable error messages.
///
/// This extension converts exception types into descriptive error messages
/// that can be displayed to users or logged for debugging purposes.
extension ProgressDialogExceptionTypeExtension on ProgressDialogExceptionType {
  /// Returns a descriptive error message for each exception type.
  String get message {
    switch (this) {
      case ProgressDialogExceptionType.alreadyShown:
        return "ProgressDialog already shown";
      case ProgressDialogExceptionType.alreadyDismissed:
        return "ProgressDialog already dismissed";
    }
  }
}

/// Custom exception class for progress dialog related errors.
///
/// This exception is thrown when invalid operations are attempted on the dialog,
/// such as trying to show a dialog that's already visible or hide one that's
/// already dismissed. The exception includes both a type identifier and an
/// optional custom message.
///
/// Example:
/// ```dart
/// throw ProgressDialogException(
///   ProgressDialogExceptionType.alreadyShown,
///   "Custom error message"
/// );
/// ```
class ProgressDialogException implements Exception {
  /// The type of exception that occurred
  ProgressDialogExceptionType type;

  /// Optional custom message providing additional context
  String? message;

  /// Creates a new ProgressDialogException with the specified type and optional message.
  ///
  /// [type] specifies the category of error that occurred
  /// [message] provides additional context (optional)
  ProgressDialogException(this.type, [this.message]);

  @override
  String toString() {
    if (message == null) return "DialogException";
    return "DialogException: $message";
  }
}
