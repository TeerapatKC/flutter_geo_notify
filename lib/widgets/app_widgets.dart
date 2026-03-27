import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// shadcn-style Badge
class AppBadge extends StatelessWidget {
  final String label;
  final Color? color;
  final Color? textColor;

  const AppBadge({
    super.key,
    required this.label,
    this.color,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color ?? AppTheme.muted,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: textColor ?? AppTheme.mutedForeground,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

/// shadcn-style separator
class AppSeparator extends StatelessWidget {
  final EdgeInsets? padding;
  const AppSeparator({super.key, this.padding});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? EdgeInsets.zero,
      child: Divider(
        height: 1,
        thickness: 1,
        color: Theme.of(context).colorScheme.outline,
      ),
    );
  }
}

/// shadcn-style card
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final VoidCallback? onTap;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 1,
          ),
        ),
        child: child,
      ),
    );
  }
}

/// shadcn-style button variants
enum ButtonVariant { filled, outlined, ghost, destructive }

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final Widget? leadingIcon;
  final bool isLoading;
  final bool fullWidth;
  final EdgeInsets? padding;

  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = ButtonVariant.filled,
    this.leadingIcon,
    this.isLoading = false,
    this.fullWidth = false,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bg = switch (variant) {
      ButtonVariant.filled => isDark ? AppTheme.darkPrimary : AppTheme.primary,
      ButtonVariant.destructive => AppTheme.destructive,
      _ => Colors.transparent,
    };

    final fg = switch (variant) {
      ButtonVariant.filled =>
        isDark ? AppTheme.darkPrimaryForeground : AppTheme.primaryForeground,
      ButtonVariant.destructive => Colors.white,
      _ => isDark ? AppTheme.darkForeground : AppTheme.foreground,
    };

    final border = switch (variant) {
      ButtonVariant.outlined => Border.all(
          color: isDark ? AppTheme.darkBorder : AppTheme.border, width: 1),
      _ => null,
    };

    Widget child = isLoading
        ? SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              color: fg,
            ),
          )
        : Row(
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (leadingIcon != null) ...[
                leadingIcon!,
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          );

    return GestureDetector(
      onTap: onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        padding: padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: border,
        ),
        child: child,
      ),
    );
  }
}

/// Status indicator dot
class StatusDot extends StatelessWidget {
  final bool active;
  final double size;

  const StatusDot({super.key, required this.active, this.size = 8});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? AppTheme.success : AppTheme.mutedForeground,
      ),
    );
  }
}

/// Empty state
class EmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? icon;

  const EmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              icon!,
              const SizedBox(height: 16),
            ],
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
