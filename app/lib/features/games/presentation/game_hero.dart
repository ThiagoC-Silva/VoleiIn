import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/format/date_time.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/hero_parts.dart';
import '../domain/game_models.dart';
import 'game_badges.dart';

/// Topo colorido do jogo (design-system.md, 7.8), do detalhe (docs/ui/telas.md,
/// 7.3) e da prévia do convite (11.3): `game` com o jogo Aberto, `wait` com o
/// Confirmado, `split` com o Concluído (8.1) e `surfaceHigh` com o Cancelado.
/// [title] fica ao lado do voltar, só na prévia (inviteGame.png), e
/// [trailing] recebe as cores dos botões circulares.
class GameHero extends StatelessWidget {
  const GameHero({
    required this.status,
    required this.groupName,
    required this.startsAt,
    required this.endsAt,
    required this.locationName,
    required this.occupiedSlots,
    required this.slotLimit,
    required this.now,
    required this.onBack,
    required this.trailing,
    this.title,
    super.key,
  });

  final GameStatus status;

  /// Nulo no avulso.
  final String? groupName;
  final DateTime startsAt;
  final DateTime endsAt;
  final String locationName;
  final int occupiedSlots;
  final int slotLimit;
  final DateTime now;
  final VoidCallback onBack;
  final List<Widget> Function(Color background, Color foreground) trailing;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = VoleiColors.of(context);
    final cancelled = status == GameStatus.cancelled;
    final background = switch (status) {
      GameStatus.open => colors.game,
      GameStatus.confirmed => colors.wait,
      GameStatus.completed => colors.split,
      GameStatus.cancelled => theme.colorScheme.surfaceContainerHigh,
    };
    final foreground = cancelled ? theme.colorScheme.onSurface : colors.onBlock;
    final buttonBackground = cancelled
        ? theme.colorScheme.surface
        : colors.onBlock;
    final buttonForeground = cancelled
        ? theme.colorScheme.onSurface
        : background;
    final timeBadge = gameTimeBadge(
      context,
      status: status,
      startsAt: startsAt,
      endsAt: endsAt,
      now: now,
    );
    final heading = title;

    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.paddingOf(context).top + 12,
        24,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              HeroCircleButton(
                icon: Symbols.arrow_back,
                tooltip: l10n.commonBack,
                background: buttonBackground,
                foreground: buttonForeground,
                onPressed: onBack,
              ),
              if (heading != null) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    heading,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: foreground,
                    ),
                  ),
                ),
              ] else
                const Spacer(),
              ...trailing(buttonBackground, buttonForeground),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              GroupPill(
                label: groupName ?? l10n.gameStandalone,
                standalone: groupName == null,
                background: buttonBackground,
                foreground: theme.colorScheme.onSurface,
              ),
              GameStatusPill(status: status, outlined: true),
              ?timeBadge,
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatShortDate(startsAt),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: foreground,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        l10n.gameTimeRange(
                          formatTime(startsAt),
                          formatTime(endsAt),
                        ),
                        style: theme.textTheme.displayMedium?.copyWith(
                          color: foreground,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Symbols.location_on, color: foreground, size: 22),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            locationName,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: foreground,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _SlotRing(
                occupied: occupiedSlots,
                limit: slotLimit,
                color: foreground,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Anel segmentado das vagas (design-system.md, 7.11): um gomo por vaga, cheio
/// nas ocupadas.
class _SlotRing extends StatelessWidget {
  const _SlotRing({
    required this.occupied,
    required this.limit,
    required this.color,
  });

  final int occupied;
  final int limit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SizedBox(
      width: 112,
      height: 112,
      child: CustomPaint(
        painter: _RingPainter(
          occupied: occupied,
          limit: limit,
          filled: color,
          empty: color.withValues(alpha: .18),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.gameSlotsCount('$occupied', '$limit'),
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontSize: 30,
                      color: color,
                    ),
                  ),
                  Text(
                    l10n.gameSlotsUnit,
                    style: theme.textTheme.bodySmall?.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.occupied,
    required this.limit,
    required this.filled,
    required this.empty,
  });

  final int occupied;
  final int limit;
  final Color filled;
  final Color empty;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final segments = limit < 1 ? 1 : limit;
    final sweep = 2 * math.pi / segments;
    // Com muitas vagas, o vão some para os gomos não virarem pontos.
    final gap = segments > 40 ? 0.0 : 0.06;
    for (var i = 0; i < segments; i++) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = i < occupied ? filled : empty;
      canvas.drawArc(
        rect,
        -math.pi / 2 + i * sweep + gap / 2,
        sweep - gap,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.occupied != occupied ||
      old.limit != limit ||
      old.filled != filled ||
      old.empty != empty;
}
