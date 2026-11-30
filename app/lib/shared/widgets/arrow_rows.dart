import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import 'icon_square.dart';

/// Lista de linhas com seta num card `surface` (design-system.md, 7.13;
/// profile.png), com divisor recuado entre elas.
class ArrowRowGroup extends StatelessWidget {
  const ArrowRowGroup({required this.rows, super.key});

  final List<ArrowRow> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(height: 1, indent: 68, color: theme.dividerColor),
            rows[i],
          ],
        ],
      ),
    );
  }
}

/// Uma linha: quadrado de ícone, título, subtítulo opcional e a seta.
class ArrowRow extends StatelessWidget {
  const ArrowRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  /// Tom destrutivo, como Excluir conta (profile.png da fatia 6): ícone,
  /// título e seta em `errorText`, sobre o quadrado tingido.
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final error = theme.colorScheme.error;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              destructive
                  ? IconSquare(
                      icon: icon,
                      background: error.withValues(alpha: 0.2),
                      foreground: error,
                    )
                  : IconSquare(icon: icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Título de linha de lista: Roboto 700 16, e não
                    // Montserrat (design-system.md, seção 5).
                    Text(
                      title,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: destructive ? error : null,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Symbols.chevron_right,
                color: destructive ? error : theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
