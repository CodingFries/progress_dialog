## 3.2.0
* The default progress widget is now a `CircularProgressIndicator` in your app's primary colour, instead of an 88 KB GIF. To keep the old look, pass `progressWidget: Image.asset('assets/double_ring_loading_io.gif', package: 'progress_dialog_null_safe')` to `style()`. The GIF and `assetPath` are deprecated and will be removed in 4.0.0
* The dialog follows your app's theme: unless you set them with `style()`, the background uses your dialog theme colour and the text uses your theme's text colour, so it looks right in dark mode. Previously it was always white with black text. To keep that look, pass `backgroundColor: Colors.white` and text styles with `color: Colors.black` to `style()`
* Each `ProgressDialog` now keeps its own message, progress and styling. Dialogs no longer leak messages into each other ([#2](https://github.com/CodingFries/progress_dialog/issues/2))
* Fixed "Multiple widgets used the same GlobalKey" when showing more than one dialog, or showing again while the last one is closing ([#7](https://github.com/CodingFries/progress_dialog/issues/7))
* `isShowing()` is `true` as soon as `show()` is called, so guarding `show()` with it works from several async calls
* Download progress shows whole numbers without ".0", e.g. "50/100" instead of "50.0/100.0". Values with decimals still show them, e.g. "50.5/100"
* The default `maxProgress` is back to 100, as in the original package (it was 96 from 2.0.0). If you never set `maxProgress`, the dialog now shows "0/100" instead of "0/96"
* `show()` now returns `true` on success, as documented
* `hide()` closes only its own dialog, and calling it straight after `show()` no longer throws
* Added widget tests
* Rewrote the example app: it shows a normal dialog, a download dialog and a custom body, in light and dark mode. It builds on Flutter 3.50 (Android project regenerated for Gradle 9)
* Bumped `flutter_lints` to 6
* README: fixed the import path, enum names and other snippets that did not compile; demo images now live in this repo
* pubspec: correct minimum Flutter version (3.32), added repository, issue tracker, topics and screenshots

## 3.1.0
* Updated Dependencies and SDK Constraints
* Merge [PR#6](https://github.com/CodingFries/progress_dialog/pull/6) by [Tiwari Ramakant](https://github.com/tech-ramakant)
* Add documentation for widgets

## 3.0.0
* Updated Dependencies and SDK Constraints
* Updated example project

## 2.0.0
* Updated Dependencies and bug fixes

## 1.0.7
* Fixed Image asset package name

## 1.0.6
* Fixed broken widget above

## 1.0.5
* Fixed some changes

## 1.0.4
* Now you can add something above the dialog

## 1.0.3
* Updated Changelog

## 1.0.2
* Updated Readme

## 1.0.1
* Fixed asset issue

## 1.0.0
* Initial Commit