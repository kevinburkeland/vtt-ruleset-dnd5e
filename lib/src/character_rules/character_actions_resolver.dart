import '../evaluation/character_evaluation_engine.dart';
import '../models/action_economy_models.dart';
import '../models/character_models.dart';
import '../models/core_types.dart';
import '../rules/ruleset_edition.dart';
import 'character_class_actions.dart';
import 'character_weapon_and_spell_actions.dart';

/// Bucketed combat actions resolved for a [Character].
class ResolvedCharacterActions {
  final List<CharacterCombatAction> allActions;
  final List<CharacterCombatAction> actions;
  final List<CharacterCombatAction> bonusActions;
  final List<CharacterCombatAction> reactions;
  final List<CharacterCombatAction> specialActions;
  final List<CharacterCombatAction> standardActions;

  const ResolvedCharacterActions({
    required this.allActions,
    required this.actions,
    required this.bonusActions,
    required this.reactions,
    required this.specialActions,
    required this.standardActions,
  });
}

/// Resolves all standard, class, spell, and magic item combat actions available to a character.
class CharacterActionsResolver {
  CharacterActionsResolver._();

  static ResolvedCharacterActions resolve({
    required Character character,
    required EvaluatedCharacterStats stats,
  }) {
    final edition = character.id.ruleset == RulesetVersion.v2024
        ? RulesetEdition.v2024
        : RulesetEdition.v2014;

    final actionList = <CharacterCombatAction>[];
    final bonusActionList = <CharacterCombatAction>[];
    final reactionList = <CharacterCombatAction>[];
    final specialList = <CharacterCombatAction>[];
    final standardList = <CharacterCombatAction>[];

    CharacterWeaponAndSpellActions.resolveWeaponsAndUnarmed(
      stats: stats,
      actionList: actionList,
    );

    CharacterWeaponAndSpellActions.resolveSpells(
      character: character,
      stats: stats,
      edition: edition,
      actionList: actionList,
      bonusActionList: bonusActionList,
      reactionList: reactionList,
    );

    CharacterWeaponAndSpellActions.resolveDualWieldAndMagicItems(
      character: character,
      stats: stats,
      bonusActionList: bonusActionList,
      specialList: specialList,
    );

    final registeredActionKeys = <String>{
      for (final a in actionList) a.name.toLowerCase().trim(),
      for (final a in bonusActionList) a.name.toLowerCase().trim(),
      for (final a in reactionList) a.name.toLowerCase().trim(),
    };

    void registerAction(CharacterCombatAction action) {
      final key = action.name.toLowerCase().trim();
      if (registeredActionKeys.contains(key)) return;
      registeredActionKeys.add(key);

      switch (action.actionType) {
        case ActionType.action:
          actionList.add(action);
        case ActionType.bonusAction:
          bonusActionList.add(action);
        case ActionType.reaction:
          reactionList.add(action);
        case ActionType.special:
        default:
          specialList.add(action);
      }
    }

    CharacterClassActions.resolveClassAndFeatureActions(
      character: character,
      stats: stats,
      edition: edition,
      registerAction: registerAction,
    );

    final strMod = stats.abilityModifiers[AbilityType.strength] ?? 0;
    final unarmedAtk = stats.proficiencyBonus + strMod;
    final unarmedAtkStr = unarmedAtk >= 0 ? '+$unarmedAtk' : '$unarmedAtk';

    registerAction(
      CharacterCombatAction(
        id: 'opportunity-attack',
        name: 'Opportunity Attack',
        actionType: ActionType.reaction,
        category: CombatActionCategory.standard,
        subtitle: 'Standard Reaction • Melee Attack',
        description:
            'You can make an opportunity attack when a hostile creature that you can see moves out of your reach. To make the opportunity attack, you use your reaction to make one melee attack against the provoking creature.',
        isAttack: true,
        attackRoll: stats.attackProfiles.isNotEmpty
            ? ActionRoll(
                label:
                    'Opportunity Attack (${stats.attackProfiles.first.weaponName})',
                formula:
                    '1d20${stats.attackProfiles.first.attackBonus >= 0 ? "+${stats.attackProfiles.first.attackBonus}" : "${stats.attackProfiles.first.attackBonus}"}',
              )
            : ActionRoll(
                label: 'Opportunity Attack (Unarmed)',
                formula: '1d20$unarmedAtkStr',
              ),
      ),
    );

    standardList.addAll([
      const CharacterCombatAction(
        id: 'std-attack',
        name: 'Attack',
        actionType: ActionType.action,
        category: CombatActionCategory.standard,
        subtitle: '1 Action • Weapon / Unarmed Attack',
        description:
            'Make one melee or ranged attack with an equipped weapon or unarmed strike. If you have the Extra Attack feature, you can make additional attacks with this action.',
      ),
      CharacterCombatAction(
        id: 'std-dash',
        name: 'Dash',
        actionType: ActionType.action,
        category: CombatActionCategory.standard,
        subtitle: '1 Action • Gain +${stats.speedFeet} ft Movement',
        description:
            'You gain extra movement for the current turn equal to your speed (${stats.speedFeet} feet) after applying any modifiers.',
      ),
      const CharacterCombatAction(
        id: 'std-disengage',
        name: 'Disengage',
        actionType: ActionType.action,
        category: CombatActionCategory.standard,
        subtitle: '1 Action • Prevent Opportunity Attacks',
        description:
            'Your movement doesn’t provoke opportunity attacks for the rest of the turn.',
      ),
      const CharacterCombatAction(
        id: 'std-dodge',
        name: 'Dodge',
        actionType: ActionType.action,
        category: CombatActionCategory.standard,
        subtitle: '1 Action • Disadvantage on Attacks Against You',
        description:
            'Until the start of your next turn, any attack roll made against you has disadvantage if you can see the attacker, and you make Dexterity saving throws with advantage. You lose this benefit if you are incapacitated.',
      ),
      const CharacterCombatAction(
        id: 'std-help',
        name: 'Help',
        actionType: ActionType.action,
        category: CombatActionCategory.standard,
        subtitle: '1 Action • Grant Advantage to an Ally',
        description:
            'You lend your aid to another creature in the completion of a task. When you use the Help action, the creature you aid gains advantage on the next ability check it makes, or advantage on the next attack roll against a creature within 5 ft of you.',
      ),
      CharacterCombatAction(
        id: 'std-hide',
        name: 'Hide',
        actionType: ActionType.action,
        category: CombatActionCategory.standard,
        subtitle: '1 Action • Roll Stealth Check',
        description:
            'You make a Dexterity (Stealth) check in an attempt to become hidden, provided you are unseen and have cover.',
        use: () {
          final stealthMod = stats.skillModifiers[SkillType.stealth] ??
              stats.abilityModifiers[AbilityType.dexterity] ??
              0;
          final strMod = stealthMod >= 0 ? '+$stealthMod' : '$stealthMod';
          return RollOnUse(ActionRoll(
            label: 'Dexterity (Stealth) Check',
            formula: '1d20$strMod',
          ));
        }(),
      ),
      const CharacterCombatAction(
        id: 'std-ready',
        name: 'Ready',
        actionType: ActionType.action,
        category: CombatActionCategory.standard,
        subtitle: '1 Action • Prepare a Triggered Reaction',
        description:
            'You wait for a particular circumstance before you act. Decide what perceivable circumstance will trigger your reaction and the action you will take in response.',
      ),
      CharacterCombatAction(
        id: 'std-search',
        name: 'Search',
        actionType: ActionType.action,
        category: CombatActionCategory.standard,
        subtitle: '1 Action • Roll Perception / Investigation',
        description:
            'You devote your attention to finding something. Make a Wisdom (Perception) check or an Intelligence (Investigation) check.',
        use: () {
          final percMod = stats.skillModifiers[SkillType.perception] ??
              stats.abilityModifiers[AbilityType.wisdom] ??
              0;
          final strMod = percMod >= 0 ? '+$percMod' : '$percMod';
          return RollOnUse(ActionRoll(
            label: 'Wisdom (Perception) Check',
            formula: '1d20$strMod',
          ));
        }(),
      ),
      const CharacterCombatAction(
        id: 'std-use-object',
        name: 'Use an Object',
        actionType: ActionType.action,
        category: CombatActionCategory.standard,
        subtitle: '1 Action • Interact with Complex Item',
        description:
            'You normally interact with an object while doing something else. When an object requires your action for its use, you take the Use an Object action.',
      ),
    ]);

    final all = <CharacterCombatAction>[
      ...actionList,
      ...bonusActionList,
      ...reactionList,
      ...specialList,
      ...standardList,
    ];

    return ResolvedCharacterActions(
      allActions: const [],
      actions: actionList,
      bonusActions: bonusActionList,
      reactions: reactionList,
      specialActions: specialList,
      standardActions: standardList,
    );
  }
}
