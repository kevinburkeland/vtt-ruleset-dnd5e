import 'package:vtt_engine_core/vtt_engine_core.dart';

import '../catalog/dnd5e_catalog.dart';
import '../evaluation/character_evaluation_engine.dart';
import '../mechanics/weapon_mastery.dart';
import '../models/action_economy_models.dart';
import '../models/character_models.dart';
import '../models/core_types.dart';
import '../models/spell_monster_equipment.dart';
import '../rules/ruleset_edition.dart';

/// Resolves equipped weapon attacks, unarmed strikes, off-hand dual-wield,
/// combat spells/cantrips, and magic item actions.
class CharacterWeaponAndSpellActions {
  CharacterWeaponAndSpellActions._();

  static void resolveWeaponsAndUnarmed({
    required EvaluatedCharacterStats stats,
    required List<CharacterCombatAction> actionList,
  }) {
    for (final atk in stats.attackProfiles) {
      final bonusStr =
          atk.attackBonus >= 0 ? '+${atk.attackBonus}' : '${atk.attackBonus}';
      final isRanged = atk.range.contains('/');
      actionList.add(
        CharacterCombatAction(
          id: 'weapon-${atk.weaponName}',
          name: atk.weaponName,
          actionType: ActionType.action,
          category: CombatActionCategory.weapon,
          subtitle:
              '${isRanged ? "Ranged" : "Melee"} Weapon • ${atk.damageType.name.toUpperCase()}',
          description: atk.activeMastery != null
              ? 'Weapon Mastery: ${atk.activeMastery!.displayName}. Standard weapon attack using equipped ${atk.weaponName}.'
              : 'Standard weapon attack using equipped ${atk.weaponName}.',
          range: atk.range,
          toHitBonus: atk.attackBonus,
          damageFormula: atk.damageFormula,
          damageType: atk.damageType,
          isAttack: true,
          dealsDamage: true,
          attackRoll: ActionRoll(
            label: '${atk.weaponName} Attack',
            formula: '1d20$bonusStr',
          ),
          damageRoll: ActionRoll(
            label: '${atk.weaponName} Damage',
            formula: atk.damageFormula,
          ),
        ),
      );
    }

    final strMod = stats.abilityModifiers[AbilityType.strength] ?? 0;
    final unarmedAtk = stats.proficiencyBonus + strMod;
    final unarmedAtkStr = unarmedAtk >= 0 ? '+$unarmedAtk' : '$unarmedAtk';
    final unarmedDmg = 1 + strMod;
    actionList.add(
      CharacterCombatAction(
        id: 'unarmed-strike',
        name: 'Unarmed Strike',
        actionType: ActionType.action,
        category: CombatActionCategory.weapon,
        subtitle: 'Melee Strike • BLUDGEONING',
        description:
            'Instead of using a weapon, you punch, kick, or headbutt a target within 5 feet.',
        range: 'Reach 5 ft',
        toHitBonus: unarmedAtk,
        damageFormula: '$unarmedDmg',
        damageType: DamageType.bludgeoning,
        isAttack: true,
        dealsDamage: true,
        attackRoll: ActionRoll(
          label: 'Unarmed Strike Attack',
          formula: '1d20$unarmedAtkStr',
        ),
        damageRoll: ActionRoll(
          label: 'Unarmed Strike Damage',
          formula: '$unarmedDmg',
        ),
      ),
    );
  }

  static void resolveSpells({
    required Character character,
    required EvaluatedCharacterStats stats,
    required RulesetEdition edition,
    required List<CharacterCombatAction> actionList,
    required List<CharacterCombatAction> bonusActionList,
    required List<CharacterCombatAction> reactionList,
  }) {
    final allSpells = <EntityReference<Spell>>[
      ...character.cantrips,
      ...character.spellsPrepared,
      ...character.spellsKnown,
    ];
    final seenSpellSlugs = <String>{};

    for (final s in allSpells) {
      if (seenSpellSlugs.contains(s.slug)) continue;
      seenSpellSlugs.add(s.slug);

      final item = Dnd5eRuleset.catalog.findSpell(s.slug);
      final rules = item?.getRules(edition);
      final castingTime =
          (rules?.castingTime ?? item?.rules2014.castingTime ?? '1 Action')
              .toLowerCase();

      final isBonusAction = castingTime.contains('bonus');
      final isReaction = castingTime.contains('reaction');

      final slug = s.slug.toLowerCase().replaceAll('_', '-');
      final cleanSlug = slug.startsWith('spell-') ? slug.substring(6) : slug;
      final isEB = cleanSlug == 'eldritch-blast' ||
          s.displayName.toLowerCase() == 'eldritch blast';

      String? dmgFormula = rules?.rollFormula;
      DamageType? dmgType;
      if (rules?.damageOrHealType != null) {
        dmgType = DamageType.values.firstWhere(
          (d) => d.name.toLowerCase() == rules!.damageOrHealType!.toLowerCase(),
          orElse: () => DamageType.untyped,
        );
      }

      if (isEB &&
          (character.hasCapabilityFlag('eldritchBlastChaDamage') ||
              character.hasCapabilityFlag('agonizing_blast'))) {
        final chaMod =
            character.effectiveAbilityScores.getModifier(AbilityType.charisma);
        final chaStr = chaMod >= 0 ? '+ $chaMod' : '- ${chaMod.abs()}';
        dmgFormula = dmgFormula != null && dmgFormula.isNotEmpty
            ? '$dmgFormula $chaStr'
            : '1d10 $chaStr';
        dmgType = DamageType.force;
      }

      final hasAtk = isEB ||
          castingTime.contains('attack') ||
          (rules?.description
                  .any((String d) => d.toLowerCase().contains('spell attack')) ??
              false);
      final dealsDmg = dmgFormula != null &&
          dmgFormula.isNotEmpty &&
          dmgFormula.toLowerCase() != 'none';

      final spellAtk = stats.spellAttackBonus;
      final spellAtkStr = spellAtk >= 0 ? '+$spellAtk' : '$spellAtk';

      final combatAction = CharacterCombatAction(
        id: 'spell-${s.slug}',
        name: s.displayName,
        actionType: isBonusAction
            ? ActionType.bonusAction
            : (isReaction ? ActionType.reaction : ActionType.action),
        category: CombatActionCategory.spell,
        subtitle:
            '${item?.level == 0 ? "Cantrip" : "Level ${item?.level ?? 1}"} • ${item?.schoolDisplayName ?? "Magic"}',
        description: rules != null && rules.description.isNotEmpty
            ? rules.description.first
            : s.displayName,
        range: rules?.range ?? '30 ft',
        toHitBonus: hasAtk ? spellAtk : null,
        damageFormula: dealsDmg ? dmgFormula : null,
        damageType: dmgType,
        isAttack: hasAtk,
        dealsDamage: dealsDmg,
        attackRoll: hasAtk
            ? ActionRoll(
                label: '${s.displayName} Spell Attack',
                formula: '1d20$spellAtkStr',
              )
            : null,
        damageRoll: dealsDmg
            ? ActionRoll(
                label: '${s.displayName} Damage',
                formula: dmgFormula,
              )
            : null,
      );

      if (isBonusAction) {
        bonusActionList.add(combatAction);
      } else if (isReaction) {
        reactionList.add(combatAction);
      } else if (hasAtk || dealsDmg) {
        actionList.add(combatAction);
      }
    }
  }

  static void resolveDualWieldAndMagicItems({
    required Character character,
    required EvaluatedCharacterStats stats,
    required List<CharacterCombatAction> bonusActionList,
    required List<CharacterCombatAction> specialList,
  }) {
    final weapons = character.equippedItems
        .where((i) =>
            i.equippedSlot == EquipmentSlot.mainHand ||
            i.equippedSlot == EquipmentSlot.offHand)
        .toList();
    if (weapons.length >= 2) {
      final offWeapon = weapons.last;
      bonusActionList.add(
        CharacterCombatAction(
          id: 'two-weapon-offhand',
          name: 'Off-Hand Two-Weapon Attack',
          actionType: ActionType.bonusAction,
          category: CombatActionCategory.weapon,
          subtitle: 'Bonus Action • Dual-Wielding',
          description:
              'When you take the Attack action with a light melee weapon, use a bonus action to attack with your other light weapon (${offWeapon.displayName}).',
          range: 'Reach 5 ft',
          isAttack: true,
          dealsDamage: true,
          attackRoll: ActionRoll(
            label: 'Off-Hand Attack',
            formula: '1d20+${stats.proficiencyBonus}',
          ),
          damageRoll: const ActionRoll(
            label: 'Off-Hand Damage',
            formula: '1d6',
          ),
        ),
      );
    }

    for (final instance in character.equippedItems) {
      if (instance.requiresAttunement && !instance.isAttuned) continue;
      final nameLower = instance.displayName.toLowerCase();

      if (nameLower.contains('rod of the pact keeper')) {
        specialList.add(
          CharacterCombatAction(
            id: 'item-pact-keeper-regain-slot',
            name: 'Pact Keeper: Regain Spell Slot',
            actionType: ActionType.action,
            category: CombatActionCategory.magicItem,
            subtitle: '${instance.displayName} • 1/Long Rest',
            description:
                'While holding this rod, you can regain one warlock spell slot as an action. You can’t use this property again until you finish a long rest.',
            resourceCost: '1/Long Rest',
            use: const RestorePactSlotOnUse(),
          ),
        );
      }
    }
  }
}
