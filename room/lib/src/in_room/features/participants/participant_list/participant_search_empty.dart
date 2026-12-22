import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

class ParticipantSearchEmpty extends StatelessWidget {
  const ParticipantSearchEmpty({
    super.key,
    required this.query,
    required this.onClear,
    required this.onInvite,
  });

  final String query;
  final VoidCallback onClear;
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final titleSize = tokens.fontSizes.medium + (tokens.isMobile ? 1 : 0);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 180),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 120,
                height: 96,
                child: RoomKitIcon(
                  name: RoomKitIconName.searchEmpty,
                  size: 120,
                  color: tokens.colors.accent,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                AppLocalizations.of(context).participantsSearchEmpty,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: titleSize,
                  fontWeight: FontWeight.w400,
                  height: (titleSize + 6) / titleSize,
                  color: tokens.colors.foregroundSecondary,
                ),
              ),
              const SizedBox(height: 6),
              _SearchDescription(query: query),
              const SizedBox(height: 16),
              _SearchActions(onClear: onClear, onInvite: onInvite),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchDescription extends StatelessWidget {
  const _SearchDescription({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    const marker = '\u0000';
    final parts = AppLocalizations.of(
      context,
    ).participantsSearchEmptyDesc(marker).split(marker);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 260),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: parts.first),
            TextSpan(
              text: query,
              style: TextStyle(
                fontWeight: FontWeight.w400,
                color: tokens.colors.accent,
              ),
            ),
            TextSpan(text: parts.length > 1 ? parts[1] : ''),
          ],
        ),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: tokens.fontSizes.small,
          fontWeight: FontWeight.w400,
          height:
              (tokens.fontSizes.small + (tokens.isMobile ? 5 : 6)) /
              tokens.fontSizes.small,
          color: tokens.colors.foregroundTertiary,
        ),
      ),
    );
  }
}

class _SearchActions extends StatelessWidget {
  const _SearchActions({required this.onClear, required this.onInvite});

  final VoidCallback onClear;
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final textStyle = TextStyle(
      fontSize: tokens.isMobile
          ? tokens.fontSizes.medium
          : tokens.fontSizes.small,
      fontWeight: FontWeight.w500,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        RoomKitButton(
          size: RoomKitButtonSize.sm,
          pill: true,
          onPressed: onClear,
          child: Text(l10n.participantsClearSearch, style: textStyle),
        ),
        RoomKitButton(
          variant: RoomKitButtonVariant.primarySoft,
          size: RoomKitButtonSize.sm,
          pill: true,
          onPressed: onInvite,
          child: Text(l10n.participantsInvite, style: textStyle),
        ),
      ],
    );
  }
}
