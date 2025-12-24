import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Platform detection utilities for adaptive UI.
class PlatformDetector {
  /// Check if current platform is iOS.
  static bool get isIOS => !kIsWeb && Platform.isIOS;

  /// Check if current platform is Android.
  static bool get isAndroid => !kIsWeb && Platform.isAndroid;

  /// Check if current platform is Material Design (Android + Web + others).
  static bool get isMaterial => !isIOS;

  /// Check if current platform is Cupertino (iOS).
  static bool get isCupertino => isIOS;
}

/// Adaptive widget that switches between Material and Cupertino based on platform.
///
/// Example:
/// ```dart
/// AdaptiveWidget(
///   material: (context) => CircularProgressIndicator(),
///   cupertino: (context) => CupertinoActivityIndicator(),
/// )
/// ```
class AdaptiveWidget extends StatelessWidget {
  final WidgetBuilder material;
  final WidgetBuilder cupertino;

  const AdaptiveWidget({
    super.key,
    required this.material,
    required this.cupertino,
  });

  @override
  Widget build(BuildContext context) {
    if (PlatformDetector.isCupertino) {
      return cupertino(context);
    }
    return material(context);
  }
}

/// Adaptive button that uses Material or Cupertino style.
class AdaptiveButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry? padding;

  const AdaptiveButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.color,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return AdaptiveWidget(
      material: (context) => TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: color,
          padding: padding,
        ),
        child: child,
      ),
      cupertino: (context) => CupertinoButton(
        onPressed: onPressed,
        color: color,
        padding: padding ?? const EdgeInsets.all(8),
        child: child,
      ),
    );
  }
}

/// Adaptive loading indicator.
class AdaptiveLoadingIndicator extends StatelessWidget {
  final Color? color;
  final double? size;

  const AdaptiveLoadingIndicator({
    super.key,
    this.color,
    this.size,
  });

  @override
  Widget build(BuildContext context) {
    return AdaptiveWidget(
      material: (context) => SizedBox(
        width: size ?? 24,
        height: size ?? 24,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: color != null ? AlwaysStoppedAnimation(color) : null,
        ),
      ),
      cupertino: (context) => CupertinoActivityIndicator(
        color: color,
        radius: (size ?? 24) / 2,
      ),
    );
  }
}

/// Adaptive icon button.
class AdaptiveIconButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final IconData icon;
  final Color? color;
  final double? size;
  final String? tooltip;

  const AdaptiveIconButton({
    super.key,
    required this.onPressed,
    required this.icon,
    this.color,
    this.size,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return AdaptiveWidget(
      material: (context) => IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: size),
        color: color,
        tooltip: tooltip,
      ),
      cupertino: (context) => CupertinoButton(
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        child: Icon(icon, color: color, size: size ?? 24),
      ),
    );
  }
}

/// Adaptive alert dialog.
class AdaptiveAlertDialog {
  /// Show an adaptive alert dialog.
  static Future<bool?> show({
    required BuildContext context,
    required String title,
    required String content,
    String? cancelText,
    String? confirmText,
    bool isDestructive = false,
  }) {
    if (PlatformDetector.isCupertino) {
      return showCupertinoDialog<bool>(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: Text(title),
          content: Text(content),
          actions: [
            if (cancelText != null)
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(context, false),
                child: Text(cancelText),
              ),
            if (confirmText != null)
              CupertinoDialogAction(
                isDestructiveAction: isDestructive,
                onPressed: () => Navigator.pop(context, true),
                child: Text(confirmText),
              ),
          ],
        ),
      );
    }

    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          if (cancelText != null)
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(cancelText),
            ),
          if (confirmText != null)
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: isDestructive
                  ? TextButton.styleFrom(foregroundColor: Colors.red)
                  : null,
              child: Text(confirmText),
            ),
        ],
      ),
    );
  }
}

/// Adaptive bottom sheet.
class AdaptiveBottomSheet {
  /// Show an adaptive bottom sheet (modal sheet for Cupertino, bottom sheet for Material).
  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool isDismissible = true,
  }) {
    if (PlatformDetector.isCupertino) {
      return showCupertinoModalPopup<T>(
        context: context,
        builder: builder,
      );
    }

    return showModalBottomSheet<T>(
      context: context,
      isDismissible: isDismissible,
      builder: builder,
    );
  }
}

/// Platform-specific constants for UI design.
class PlatformConstants {
  /// Standard padding for iOS (from safe area).
  static const double iosPadding = 16.0;

  /// Standard padding for Android.
  static const double androidPadding = 16.0;

  /// Current platform padding.
  static double get padding =>
      PlatformDetector.isCupertino ? iosPadding : androidPadding;

  /// App bar height (iOS navigation bar is taller).
  static double get appBarHeight =>
      PlatformDetector.isCupertino ? 44.0 : 56.0;

  /// Bottom navigation bar height.
  static double get bottomNavHeight =>
      PlatformDetector.isCupertino ? 50.0 : 56.0;
}
