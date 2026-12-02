import '../dice/dice_expression.dart';
import '../models/action_economy_models.dart';
import '../models/core_types.dart';

/// Parses combat actions out of class/subclass/homebrew markdown and raw JSON.
class CharacterFeatureActionParser {
  CharacterFeatureActionParser._();

  static final Map<String, (ActionType, String)> wellKnownFeatureFallbacks = {
    'helpful': (
      ActionType.bonusAction,
      'You can take the Help action as a bonus action.',
    ),
    'cunning action': (
      ActionType.bonusAction,
      'You can take a bonus action on each of your turns in combat to take the Dash, Disengage, or Hide action.',
    ),
    'second wind': (
      ActionType.bonusAction,
      'You have a limited well of stamina that you can draw on to protect yourself from harm. On your turn, you can use a bonus action to regain hit points equal to 1d10 + your fighter level.',
    ),
    'action surge': (
      ActionType.special,
      'On your turn, you can take one additional action on top of your regular action and a possible bonus action.',
    ),
    'bardic inspiration': (
      ActionType.bonusAction,
      'You can inspire others through stirring words or music. Use a bonus action on your turn to choose one creature within 60 feet.',
    ),
    'rage': (
      ActionType.bonusAction,
      'In battle, you fight with primal ferocity. On your turn, you can enter a rage as a bonus action.',
    ),
    'flurry of blows': (
      ActionType.bonusAction,
      'Immediately after you take the Attack action on your turn, you can spend 1 ki point to make two unarmed strikes as a bonus action.',
    ),
    'patient defense': (
      ActionType.bonusAction,
      'You can spend 1 ki point to take the Dodge action as a bonus action on your turn.',
    ),
    'step of the wind': (
      ActionType.bonusAction,
      'You can spend 1 ki point to take the Disengage or Dash action as a bonus action on your turn.',
    ),
    'uncanny dodge': (
      ActionType.reaction,
      'When an attacker that you can see hits you with an attack, you can use your reaction to halve the attack\'s damage against you.',
    ),
    'deflect missiles': (
      ActionType.reaction,
      'You can use your reaction to deflect or catch the missile when you are hit by a ranged weapon attack.',
    ),
  };

  static const Set<String> _nonActionTitles = {
    'action',
    'bonus action',
    'reaction',
    'special',
    'at higher levels',
    'hit',
    'miss',
    'note',
    'saving throw',
    'damage',
  };

  static const Set<String> _passiveFilter = {
    'hit points',
    'proficiencies',
    'equipment',
    'ability score improvement',
    'spellcasting',
    'pact magic',
    'jack of all trades',
    'unarmored defense',
    'danger sense',
    'extra attack',
    'aura of protection',
    'aura of courage',
    'fast movement',
    'feral instinct',
    'brutal critical',
    'indomitable might',
    'primal champion',
    'song of rest',
    'magical secrets',
    'destroy undead',
    'timeless body',
    'purity of body',
    'diamond soul',
    'reliable talent',
    'blindsense',
    'slippery mind',
    'stroke of luck',
    'feral senses',
    'foe slayer',
  };

  static ActionType? detectActionType(String title, String body) {
    final cleanTitle = title.toLowerCase().trim();
    final wellKnown = wellKnownFeatureFallbacks[cleanTitle];
    if (wellKnown != null) {
      return wellKnown.$1;
    }

    final combined = '$title\n$body'.toLowerCase();

    final baRegex = RegExp(
      r'\b(?:as\s+a|takes?\s+a|use\s+(?:your\s+)?a?|using\s+(?:a|your)?)\s*bonus\s*action\b|'
      r'\bbonus\s*action\s*(?::|\.|\b|to\b|—|-)|'
      r'\ba\s*bonus\s*action\s*on\s*each\s*of\s*your\s*turns\b|'
      r'\b(?:casting\s*time|activation|cost):\s*(?:1\s*)?bonus\s*action\b',
      caseSensitive: false,
    );
    if (baRegex.hasMatch(combined) ||
        title.toLowerCase().contains('(bonus action)')) {
      return ActionType.bonusAction;
    }

    final rxRegex = RegExp(
      r'\b(?:as\s+a|takes?\s+a|use\s+(?:your\s+)?a?|using\s+(?:a|your)?)\s*reaction\b|'
      r'\breaction\s*(?::|\.|\b|when\b|to\b|—|-)|'
      r'\bin\s*response\s*to\b|'
      r'\bwhen\s+a\s+creature\b.*\breaction\b|'
      r'\bwhen\s+you\s+(?:are\s+hit|take\s+damage)\b|'
      r'\b(?:casting\s*time|activation|cost):\s*(?:1\s*)?reaction\b',
      caseSensitive: false,
    );
    if (rxRegex.hasMatch(combined) ||
        title.toLowerCase().contains('(reaction)')) {
      return ActionType.reaction;
    }

    final actRegex = RegExp(
      r'\b(?:as\s+an|takes?\s+an|use\s+(?:your\s+)?an?|using\s+(?:an|your)?)\s*action\b|'
      r'\baction\s*(?::|\.|\b|to\b|—|-)|'
      r'\b1\s*action\b|'
      r'\byou\s*can\s*use\s*your\s*action\b|'
      r'\byou\s+can\s+cast\b|'
      r'\b(?:casting\s*time|activation|cost):\s*(?:1\s*)?action\b',
      caseSensitive: false,
    );
    if (actRegex.hasMatch(combined) ||
        title.toLowerCase().contains('(action)')) {
      return ActionType.action;
    }

    final spRegex = RegExp(
      r'\bonce\s+(?:per|on\s+each\s+of\s+your)\s+turn\b|'
      r'\bwhen\s+you\s+hit\b|'
      r'\bfree\s+action\b|'
      r'\bno\s+action\s+required\b|'
      r'\bteleport\s*(?:up\s+to)?\b|'
      r'\bmagically\s+manifest\b',
      caseSensitive: false,
    );
    if (spRegex.hasMatch(combined)) {
      return ActionType.special;
    }

    return null;
  }

  static void extractActionsFromMarkdown({
    required String markdown,
    required int classLevel,
    required String sourceName,
    required void Function(CharacterCombatAction action) registerAction,
  }) {
    if (markdown.trim().isEmpty) return;

    final processedNames = <String>{};

    void recordAction(CharacterCombatAction action) {
      processedNames.add(action.name.toLowerCase().trim());
      registerAction(action);
    }

    if (markdown.contains(RegExp(r'(?:^|\n)#{1,4}\s+'))) {
      final blocks = markdown.split(RegExp(r'(?=(?:^|\n)#{1,4}\s+)'));
      for (final block in blocks) {
        final trimmed = block.trim();
        if (trimmed.isEmpty) continue;
        final lines = trimmed.split('\n');
        final headerLine = lines.first.replaceAll(RegExp(r'^#+\s*'), '').trim();

        final levelMatch = RegExp(
                r'^(.*?)(?:\s*\((?:Level|Lvl)?\s*(\d+)(?:st|nd|rd|th)?(?:\s*Level)?\))?(?:\s*:\s*)?$',
                caseSensitive: false)
            .firstMatch(headerLine);
        final name = levelMatch?.group(1)?.trim() ?? headerLine;
        final headerLevel = levelMatch?.group(2) != null
            ? int.tryParse(levelMatch!.group(2)!)
            : null;
        final body = lines.length > 1 ? lines.sublist(1).join('\n').trim() : '';

        final boldSubRegex = RegExp(
            r'(?:^|\n)\s*(?:[-*]\s*)?\*\*([^*]+?)(?:\.|\:)?\*\*\s*([\s\S]*?)(?=(?:\n\s*(?:[-*]\s*)?\*\*[^*]+?(?:\.|\:)?\*\*)|$)');
        final subMatches = boldSubRegex.allMatches(body).where((m) {
          final t = m.group(1)?.trim() ?? '';
          return t.isNotEmpty && !_nonActionTitles.contains(t.toLowerCase());
        }).toList();

        if (subMatches.length >= 2 ||
            (subMatches.length == 1 &&
                subMatches.first.group(1)?.trim().toLowerCase() !=
                    name.toLowerCase())) {
          for (final subM in subMatches) {
            final subTitle = subM.group(1)?.trim() ?? '';
            final subBody = subM.group(2)?.trim() ?? '';
            processExtractedBlock(
              rawName: subTitle,
              body: subBody,
              explicitLevel: headerLevel,
              classLevel: classLevel,
              sourceName: sourceName,
              registerAction: recordAction,
            );
          }
        } else {
          processExtractedBlock(
            rawName: name,
            body: body.isNotEmpty ? body : trimmed,
            explicitLevel: headerLevel,
            classLevel: classLevel,
            sourceName: sourceName,
            registerAction: recordAction,
          );
        }
      }
    }

    final boldRegex = RegExp(
        r'(?:^|\n)\s*(?:[-*]\s*)?\*\*([^*]+?)(?:\.|\:)?\*\*\s*([\s\S]*?)(?=(?:\n\s*(?:[-*]\s*)?\*\*[^*]+?(?:\.|\:)?\*\*)|$)');
    for (final match in boldRegex.allMatches(markdown)) {
      final rawTitle = match.group(1)?.trim() ?? '';
      final body = match.group(2)?.trim() ?? '';
      if (rawTitle.isEmpty ||
          _nonActionTitles.contains(rawTitle.toLowerCase())) {
        continue;
      }
      if (processedNames.contains(rawTitle.toLowerCase())) continue;
      processExtractedBlock(
        rawName: rawTitle,
        body: body,
        explicitLevel: null,
        classLevel: classLevel,
        sourceName: sourceName,
        registerAction: recordAction,
      );
    }

    final listRegex = RegExp(
        r"""(?:^|\n)\s*(?:[-*]\s*)?([A-Z][A-Za-z0-9\s\(\)'-]+?):\s*([^\n]+(?:\n(?!\s*(?:[-*]\s*)?[A-Z][A-Za-z0-9\s\(\)'-]+?:)[^\n]+)*)""");
    for (final match in listRegex.allMatches(markdown)) {
      final rawTitle = match.group(1)?.trim() ?? '';
      final body = match.group(2)?.trim() ?? '';
      if (rawTitle.isEmpty ||
          _nonActionTitles.contains(rawTitle.toLowerCase())) {
        continue;
      }
      if (processedNames.contains(rawTitle.toLowerCase())) continue;
      processExtractedBlock(
        rawName: rawTitle,
        body: body,
        explicitLevel: null,
        classLevel: classLevel,
        sourceName: sourceName,
        registerAction: recordAction,
      );
    }

    final pipeRegex6 = RegExp(
      r"(?:^|\n)\s*([A-Za-z0-9\s\(\)'-]+?)\|([A-Za-z0-9\s\(\)'-]*)\|([A-Za-z0-9\s\(\)'-]*)\|([A-Za-z0-9\s\(\)'-]*)\|([A-Za-z0-9\s\(\)'-]*)\|(\d+)",
      multiLine: true,
    );
    for (final match in pipeRegex6.allMatches(markdown)) {
      final featName = match.group(1)?.trim() ?? '';
      final lvl = int.tryParse(match.group(6) ?? '1') ?? 1;
      if (featName.isNotEmpty &&
          !processedNames.contains(featName.toLowerCase())) {
        final fallback = wellKnownFeatureFallbacks[featName.toLowerCase()];
        final body = fallback?.$2 ?? 'Feature from $sourceName (Level $lvl)';
        processExtractedBlock(
          rawName: featName,
          body: body,
          explicitLevel: lvl,
          classLevel: classLevel,
          sourceName: sourceName,
          registerAction: recordAction,
        );
      }
    }

    final pipeRegex4 = RegExp(
      r"(?:^|\n)\s*([A-Za-z0-9\s\(\)'-]+?)\|([A-Za-z0-9\s\(\)'-]*)\|([A-Za-z0-9\s\(\)'-]*)\|(\d+)",
      multiLine: true,
    );
    for (final match in pipeRegex4.allMatches(markdown)) {
      final featName = match.group(1)?.trim() ?? '';
      final lvl = int.tryParse(match.group(4) ?? '1') ?? 1;
      if (featName.isNotEmpty &&
          !processedNames.contains(featName.toLowerCase())) {
        final fallback = wellKnownFeatureFallbacks[featName.toLowerCase()];
        final body = fallback?.$2 ?? 'Feature from $sourceName (Level $lvl)';
        processExtractedBlock(
          rawName: featName,
          body: body,
          explicitLevel: lvl,
          classLevel: classLevel,
          sourceName: sourceName,
          registerAction: recordAction,
        );
      }
    }
  }

  static void processExtractedBlock({
    required String rawName,
    required String body,
    int? explicitLevel,
    required int classLevel,
    required String sourceName,
    required void Function(CharacterCombatAction action) registerAction,
  }) {
    if (rawName.isEmpty || body.isEmpty) return;

    var cleanName = rawName.replaceAll(RegExp(r'[:#*]'), '').trim();
    if (_nonActionTitles.contains(cleanName.toLowerCase())) return;
    int? detectedLevel = explicitLevel;

    final nameLvlMatch = RegExp(
            r'(.*?)(?:\s*\((?:Level|Lvl)?\s*(\d+)(?:st|nd|rd|th)?(?:\s*Level)?\))',
            caseSensitive: false)
        .firstMatch(cleanName);
    if (nameLvlMatch != null) {
      cleanName = nameLvlMatch.group(1)?.trim() ?? cleanName;
      detectedLevel ??= int.tryParse(nameLvlMatch.group(2) ?? '');
    }

    if (detectedLevel == null) {
      final bodyLvlMatch = RegExp(
              r'(?:starting at|beginning at|at|when you reach)\s+(\d+)(?:st|nd|rd|th)\s+level',
              caseSensitive: false)
          .firstMatch(body);
      if (bodyLvlMatch != null) {
        detectedLevel = int.tryParse(bodyLvlMatch.group(1) ?? '');
      }
    }

    if (detectedLevel != null && detectedLevel > classLevel) {
      return;
    }

    final lowerName = cleanName.toLowerCase();
    if (_passiveFilter.contains(lowerName)) return;

    final actionType = detectActionType(cleanName, body);
    if (actionType == null) return;

    final diceMatch = DiceExpression.findAll(body).firstOrNull;
    final formula = diceMatch?.expression.format();

    DamageType dmgType = DamageType.untyped;
    final lowerBody = body.toLowerCase();
    for (final dt in DamageType.values) {
      if (dt == DamageType.untyped) continue;
      if (RegExp('\\b${dt.name}\\s+damage\\b', caseSensitive: false)
          .hasMatch(lowerBody)) {
        dmgType = dt;
        break;
      }
    }
    if (dmgType == DamageType.untyped) {
      for (final dt in DamageType.values) {
        if (dt == DamageType.untyped) continue;
        if (RegExp('\\b${dt.name}\\b', caseSensitive: false)
            .hasMatch(lowerBody)) {
          dmgType = dt;
          break;
        }
      }
    }

    String? resourceCost;
    final resMatch = RegExp(
            r'\b(1\/(?:short\s+or\s+long\s+rest|short\s+rest|long\s+rest|day))\b',
            caseSensitive: false)
        .firstMatch(body);
    if (resMatch != null) {
      resourceCost = resMatch.group(1);
    }

    final slug = cleanName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final lvlSubtitle =
        detectedLevel != null ? 'Level $detectedLevel' : 'Level $classLevel';
    final typeLabel = actionType == ActionType.bonusAction
        ? 'Bonus Action'
        : (actionType == ActionType.reaction
            ? 'Reaction'
            : (actionType == ActionType.special ? 'Special' : 'Action'));

    var finalBody = body;
    final fallback = wellKnownFeatureFallbacks[cleanName.toLowerCase()];
    if (fallback != null &&
        (body.startsWith('Feature from ') ||
            body.startsWith('Class Feature from ') ||
            body.trim().length < 30)) {
      finalBody = fallback.$2;
    }

    registerAction(
      CharacterCombatAction(
        id: 'feature-$slug',
        name: cleanName,
        actionType: actionType,
        category: CombatActionCategory.feature,
        subtitle: '$sourceName • $typeLabel • $lvlSubtitle',
        description: finalBody.trim(),
        damageFormula: formula,
        damageType: formula != null ? dmgType : null,
        dealsDamage: formula != null,
        resourceCost: resourceCost,
        damageRoll: formula != null
            ? ActionRoll(label: '$cleanName Damage', formula: formula)
            : null,
      ),
    );
  }

  static void extractActionsFromJson({
    required Object? rawJson,
    required int classLevel,
    required String sourceName,
    required void Function(CharacterCombatAction action) registerAction,
  }) {
    if (rawJson == null) return;

    List<Object?> entriesList = const [];
    if (rawJson is Map) {
      final cf = rawJson['classFeatures'] ??
          rawJson['subclassFeatures'] ??
          rawJson['entries'];
      if (cf is List) entriesList = cf.cast<Object?>();
    } else if (rawJson is List) {
      entriesList = rawJson.cast<Object?>();
    }

    for (final entry in entriesList) {
      if (entry is String) {
        final pipeMatch6 = RegExp(
                r"^([A-Za-z0-9\s\(\)'-]+?)\|([A-Za-z0-9\s\(\)'-]*)\|([A-Za-z0-9\s\(\)'-]*)\|([A-Za-z0-9\s\(\)'-]*)\|([A-Za-z0-9\s\(\)'-]*)\|(\d+)")
            .firstMatch(entry.trim());
        final pipeMatch4 = RegExp(
                r"^([A-Za-z0-9\s\(\)'-]+?)\|([A-Za-z0-9\s\(\)'-]*)\|([A-Za-z0-9\s\(\)'-]*)\|(\d+)")
            .firstMatch(entry.trim());
        final match = pipeMatch6 ?? pipeMatch4;
        if (match != null) {
          final featName = match.group(1)?.trim() ?? '';
          final lvlStr = match.groupCount >= 6 && pipeMatch6 != null
              ? match.group(6)
              : match.group(4);
          final lvl = int.tryParse(lvlStr ?? '1') ?? 1;
          final fallback = wellKnownFeatureFallbacks[featName.toLowerCase()];
          final bodyText =
              fallback?.$2 ?? 'Class Feature from $sourceName (Level $lvl)';
          processExtractedBlock(
            rawName: featName,
            body: bodyText,
            explicitLevel: lvl,
            classLevel: classLevel,
            sourceName: sourceName,
            registerAction: registerAction,
          );
        }
      } else if (entry is Map) {
        final name = entry['name']?.toString() ?? '';
        final level = (entry['level'] as num?)?.toInt() ??
            (entry['subclassLevel'] as num?)?.toInt();
        final rawBody = entry['entries'];
        String bodyText = '';
        if (rawBody is List) {
          bodyText = rawBody
              .map((e) => e is Map
                  ? (e['name'] != null
                      ? '${e['name']}: ${e['entries'] ?? ''}'
                      : e.toString())
                  : e.toString())
              .join('\n');
        } else if (rawBody != null) {
          bodyText = rawBody.toString();
        }

        if (name.isNotEmpty && bodyText.isNotEmpty) {
          processExtractedBlock(
            rawName: name,
            body: bodyText,
            explicitLevel: level,
            classLevel: classLevel,
            sourceName: sourceName,
            registerAction: registerAction,
          );
        }
      }
    }
  }
}
