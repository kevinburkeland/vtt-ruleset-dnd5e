import 'dart:convert';

import '../evaluation/character_evaluation_engine.dart';
import '../models/action_economy_models.dart';
import '../models/character_models.dart';
import '../models/core_types.dart';
import '../catalog/dnd5e_catalog.dart';
import '../rules/ruleset_edition.dart';
import 'character_feature_action_parser.dart';

/// Resolves class features, fighting style reactions, and dynamic catalog/homebrew actions.
class CharacterClassActions {
  CharacterClassActions._();

  static void resolveClassAndFeatureActions({
    required Character character,
    required EvaluatedCharacterStats stats,
    required RulesetEdition edition,
    required void Function(CharacterCombatAction action) registerAction,
  }) {
    for (final cls in character.progression.classes) {
      final classSlug = cls.classRef.slug.toLowerCase();
      final lvl = cls.level;

      // --- BARBARIAN ---
      if (classSlug.contains('barbarian')) {
        if (lvl >= 1) {
          final rageDmg = lvl >= 16 ? 4 : (lvl >= 9 ? 3 : 2);
          registerAction(
            CharacterCombatAction(
              id: 'barbarian-rage',
              name: 'Rage',
              actionType: ActionType.bonusAction,
              category: CombatActionCategory.feature,
              subtitle: 'Barbarian Level $lvl • Combat Buff',
              description:
                  'Enter a rage as a bonus action. Gain advantage on STR checks/saves, +$rageDmg melee weapon damage, and resistance to bludgeoning, piercing, and slashing damage.',
              resourceCost: 'Charges based on level',
            ),
          );
        }
        if (lvl >= 2) {
          registerAction(
            const CharacterCombatAction(
              id: 'reckless-attack',
              name: 'Reckless Attack',
              actionType: ActionType.special,
              category: CombatActionCategory.feature,
              subtitle: 'Barbarian Level 2 • Attack Buff',
              description:
                  'When making your first attack on your turn, gain advantage on melee weapon attack rolls using STR, but attack rolls against you have advantage until your next turn.',
            ),
          );
        }
      }

      // --- BARD ---
      if (classSlug.contains('bard')) {
        if (lvl >= 1) {
          final die = lvl >= 15
              ? '1d12'
              : (lvl >= 10 ? '1d10' : (lvl >= 5 ? '1d8' : '1d6'));
          registerAction(
            CharacterCombatAction(
              id: 'bardic-inspiration',
              name: 'Bardic Inspiration',
              actionType: ActionType.bonusAction,
              category: CombatActionCategory.feature,
              subtitle: 'Bard Level $lvl • Grant $die to Ally',
              description:
                  'Use a bonus action to inspire one creature within 60 feet. Once within the next 10 minutes, the creature can roll $die and add it to one d20 test.',
              range: '60 ft',
              resourceCost: 'Charisma Mod / Long Rest',
              use: RollOnUse(ActionRoll(
                label: 'Bardic Inspiration Die',
                formula: die,
              )),
            ),
          );
        }
        if (lvl >= 6) {
          registerAction(
            const CharacterCombatAction(
              id: 'countercharm',
              name: 'Countercharm',
              actionType: ActionType.action,
              category: CombatActionCategory.feature,
              subtitle: 'Bard Level 6 • 30 ft Friendly Aura',
              description:
                  'Start a performance that lasts until the end of your next turn. You and friendly creatures within 30 feet have advantage on saving throws against being frightened or charmed.',
              range: '30 ft',
            ),
          );
        }
        if (lvl >= 3 &&
            (cls.subclassRef?.slug.toLowerCase().contains('lore') ?? false)) {
          registerAction(
            const CharacterCombatAction(
              id: 'cutting-words',
              name: 'Cutting Words',
              actionType: ActionType.reaction,
              category: CombatActionCategory.feature,
              subtitle: 'College of Lore • Disruption',
              description:
                  'When a creature within 60 feet rolls an attack roll, ability check, or damage roll, use your reaction and expend one Bardic Inspiration die to subtract the roll from the creature\'s total.',
              range: '60 ft',
              resourceCost: '1 Bardic Inspiration',
            ),
          );
        }
      }

      // --- CLERIC ---
      if (classSlug.contains('cleric')) {
        if (lvl >= 2) {
          registerAction(
            CharacterCombatAction(
              id: 'channel-divinity-turn-undead',
              name: 'Channel Divinity: Turn Undead',
              actionType: ActionType.action,
              category: CombatActionCategory.feature,
              subtitle: 'Cleric Level $lvl • 30 ft Aura',
              description:
                  'Present your holy symbol and speak a prayer. Each undead that can see or hear you within 30 feet must make a Wisdom saving throw or be turned for 1 minute or until it takes damage.',
              range: '30 ft',
              resourceCost: '1 Channel Divinity',
            ),
          );
          registerAction(
            CharacterCombatAction(
              id: 'channel-divinity-harness-divine-power',
              name: 'Channel Divinity: Harness Divine Power',
              actionType: ActionType.bonusAction,
              category: CombatActionCategory.feature,
              subtitle: 'Cleric Level $lvl • Regain Spell Slot',
              description:
                  'Touch your holy symbol and expend a use of Channel Divinity to regain one expended spell slot (up to half your proficiency bonus rounded up).',
              resourceCost: '1 Channel Divinity',
            ),
          );
        }

        final subSlug = cls.subclassRef?.slug.toLowerCase() ?? '';
        if (lvl >= 2 && subSlug.contains('life')) {
          final preserveHp = lvl * 5;
          registerAction(
            CharacterCombatAction(
              id: 'channel-divinity-preserve-life',
              name: 'Channel Divinity: Preserve Life',
              actionType: ActionType.action,
              category: CombatActionCategory.feature,
              subtitle: 'Life Domain • Heal up to $preserveHp HP',
              description:
                  'Present your holy symbol and evoke healing energy that can restore up to $preserveHp hit points divided among bloodied creatures within 30 feet (cannot heal above half max HP).',
              range: '30 ft',
              resourceCost: '1 Channel Divinity',
            ),
          );
        }

        if (lvl >= 2 && subSlug.contains('light')) {
          registerAction(
            CharacterCombatAction(
              id: 'channel-divinity-radiance-of-the-dawn',
              name: 'Channel Divinity: Radiance of the Dawn',
              actionType: ActionType.action,
              category: CombatActionCategory.feature,
              subtitle: 'Light Domain • 30 ft Sunlight Burst',
              description:
                  'Present your holy symbol and evoke sunlight. Magical darkness within 30 feet is dispelled, and hostile creatures must make a Constitution saving throw or take 2d10 + $lvl radiant damage (half on success).',
              range: '30 ft',
              dealsDamage: true,
              damageFormula: '2d10+$lvl',
              damageType: DamageType.radiant,
              resourceCost: '1 Channel Divinity',
              use: RollOnUse(ActionRoll(
                label: 'Radiance of the Dawn Damage',
                formula: '2d10+$lvl',
              )),
            ),
          );
        }
        if (subSlug.contains('light')) {
          registerAction(
            const CharacterCombatAction(
              id: 'warding-flare',
              name: 'Warding Flare',
              actionType: ActionType.reaction,
              category: CombatActionCategory.feature,
              subtitle: 'Light Domain • Impose Disadvantage',
              description:
                  'When you are attacked by a creature within 30 feet that you can see, you can use your reaction to impose disadvantage on the attack roll.',
              range: '30 ft',
              resourceCost: '1 Use (WIS mod/Long Rest)',
            ),
          );
        }

        if (lvl >= 10) {
          registerAction(
            CharacterCombatAction(
              id: 'divine-intervention',
              name: 'Divine Intervention',
              actionType: ActionType.action,
              category: CombatActionCategory.feature,
              subtitle: 'Cleric Level $lvl • Roll d100 <= $lvl',
              description:
                  'Implore your deity for aid. Roll percentile dice (d100); if you roll a number equal to or lower than your cleric level ($lvl), your deity intervenes.',
              resourceCost: '1/7 Days if successful',
              use: const RollOnUse(ActionRoll(
                label: 'Divine Intervention Check',
                formula: '1d100',
              )),
            ),
          );
        }
      }

      // --- DRUID ---
      if (classSlug.contains('druid')) {
        if (lvl >= 2) {
          final isBonusAction = edition == RulesetEdition.v2024 ||
              character.customProperties['bonusActionWildShape'] == true;
          registerAction(
            CharacterCombatAction(
              id: 'wild-shape',
              name: 'Wild Shape',
              actionType:
                  isBonusAction ? ActionType.bonusAction : ActionType.action,
              category: CombatActionCategory.feature,
              subtitle: 'Druid Level $lvl • Beast Transformation',
              description: isBonusAction
                  ? 'As a bonus action, magically assume the shape of a beast that you have seen before.'
                  : 'As an action, magically assume the shape of a beast that you have seen before.',
              resourceCost: '2/Short Rest',
            ),
          );
          registerAction(
            CharacterCombatAction(
              id: 'wild-companion',
              name: 'Wild Companion',
              actionType: ActionType.action,
              category: CombatActionCategory.feature,
              subtitle: 'Druid Level $lvl • Summon Familiar',
              description:
                  'As an action, expend a use of Wild Shape to cast the find familiar spell without material components.',
              resourceCost: '1 Wild Shape Use',
            ),
          );

          final subSlug = cls.subclassRef?.slug.toLowerCase() ?? '';
          if (subSlug.contains('moon')) {
            registerAction(
              const CharacterCombatAction(
                id: 'combat-wild-shape',
                name: 'Combat Wild Shape',
                actionType: ActionType.bonusAction,
                category: CombatActionCategory.feature,
                subtitle: 'Circle of the Moon • Bonus Action Transformation',
                description:
                    'You gain the ability to use Wild Shape on your turn as a bonus action, rather than an action.',
                resourceCost: '1 Wild Shape Use',
              ),
            );
            registerAction(
              const CharacterCombatAction(
                id: 'combat-wild-shape-healing',
                name: 'Combat Wild Shape: Spell Slot Healing',
                actionType: ActionType.bonusAction,
                category: CombatActionCategory.feature,
                subtitle: 'Circle of the Moon • Heal 1d8/Slot Level',
                description:
                    'While you are transformed by Wild Shape, you can use a bonus action to expend one spell slot to regain 1d8 hit points per level of the spell slot expended.',
                dealsDamage: false,
                resourceCost: '1 Spell Slot',
              ),
            );
          }
        }
      }

      // --- FIGHTER ---
      if (classSlug.contains('fighter')) {
        if (lvl >= 1) {
          registerAction(
            CharacterCombatAction(
              id: 'second-wind',
              name: 'Second Wind',
              actionType: ActionType.bonusAction,
              category: CombatActionCategory.feature,
              subtitle: 'Fighter Level $lvl • 1/Short or Long Rest',
              description:
                  'On your turn, you can use a bonus action to regain hit points equal to 1d10 + your fighter level ($lvl).',
              resourceCost: '1/Short Rest',
              dealsDamage: false,
              use: RollOnUse(ActionRoll(
                label: 'Second Wind Healing',
                formula: '1d10+$lvl',
              )),
            ),
          );
        }
        if (lvl >= 2) {
          registerAction(
            const CharacterCombatAction(
              id: 'action-surge',
              name: 'Action Surge',
              actionType: ActionType.special,
              category: CombatActionCategory.feature,
              subtitle: 'Fighter Level 2 • 1/Short or Long Rest',
              description:
                  'On your turn, you can take one additional action on top of your regular action and a possible bonus action.',
              resourceCost: '1/Short Rest',
            ),
          );
        }
        if (lvl >= 9) {
          registerAction(
            CharacterCombatAction(
              id: 'indomitable',
              name: 'Indomitable',
              actionType: ActionType.special,
              category: CombatActionCategory.feature,
              subtitle: 'Fighter Level $lvl • Save Reroll',
              description:
                  'Reroll a saving throw that you fail. You must use the new roll.',
              resourceCost: '1/Long Rest',
            ),
          );
        }
      }

      // --- MONK ---
      if (classSlug.contains('monk')) {
        if (lvl >= 1) {
          registerAction(
            const CharacterCombatAction(
              id: 'monk-martial-arts-ba',
              name: 'Martial Arts Strike',
              actionType: ActionType.bonusAction,
              category: CombatActionCategory.feature,
              subtitle: 'Monk Bonus Action • Unarmed Strike',
              description:
                  'When you take the Attack action with an unarmed strike or monk weapon, you can make one unarmed strike as a bonus action.',
            ),
          );
        }
        if (lvl >= 2) {
          registerAction(
            const CharacterCombatAction(
              id: 'flurry-of-blows',
              name: 'Flurry of Blows',
              actionType: ActionType.bonusAction,
              category: CombatActionCategory.feature,
              subtitle: '1 Ki / Focus Point • Two Unarmed Strikes',
              description:
                  'Immediately after you take the Attack action, spend 1 Ki point to make two unarmed strikes as a bonus action.',
              resourceCost: '1 Ki',
            ),
          );
          registerAction(
            const CharacterCombatAction(
              id: 'patient-defense',
              name: 'Patient Defense',
              actionType: ActionType.bonusAction,
              category: CombatActionCategory.feature,
              subtitle: '1 Ki / Focus Point • Dodge Action',
              description:
                  'Spend 1 Ki point to take the Dodge action as a bonus action on your turn.',
              resourceCost: '1 Ki',
            ),
          );
          registerAction(
            const CharacterCombatAction(
              id: 'step-of-the-wind',
              name: 'Step of the Wind',
              actionType: ActionType.bonusAction,
              category: CombatActionCategory.feature,
              subtitle: '1 Ki / Focus Point • Disengage or Dash',
              description:
                  'Spend 1 Ki point to take the Disengage or Dash action as a bonus action on your turn, doubling your jump distance for the turn.',
              resourceCost: '1 Ki',
            ),
          );
        }
        if (lvl >= 3) {
          final dexMod = stats.abilityModifiers[AbilityType.dexterity] ?? 0;
          registerAction(
            CharacterCombatAction(
              id: 'deflect-missiles',
              name: 'Deflect Missiles',
              actionType: ActionType.reaction,
              category: CombatActionCategory.feature,
              subtitle: 'Monk Level $lvl • Ranged Defense',
              description:
                  'You can use your reaction to deflect or catch a missile when you are hit by a ranged weapon attack. Damage is reduced by 1d10 + $dexMod + $lvl. If reduced to 0, spend 1 Ki to make a ranged attack with it.',
              resourceCost: 'Reaction (1 Ki to throw)',
              use: RollOnUse(ActionRoll(
                label: 'Deflect Missiles Reduction',
                formula: '1d10+$dexMod+$lvl',
              )),
            ),
          );
        }
        if (lvl >= 5) {
          registerAction(
            const CharacterCombatAction(
              id: 'stunning-strike',
              name: 'Stunning Strike',
              actionType: ActionType.special,
              category: CombatActionCategory.feature,
              subtitle: 'Monk Level 5 • 1 Ki Point',
              description:
                  'When you hit another creature with a melee weapon attack, spend 1 Ki point to attempt to stun the target. It must make a Constitution saving throw or be stunned until the end of your next turn.',
              resourceCost: '1 Ki',
            ),
          );
        }
      }

      // --- PALADIN ---
      if (classSlug.contains('paladin')) {
        if (lvl >= 1) {
          final pool = lvl * 5;
          registerAction(
            CharacterCombatAction(
              id: 'lay-on-hands',
              name: 'Lay on Hands',
              actionType: ActionType.action,
              category: CombatActionCategory.feature,
              subtitle: 'Paladin Level $lvl • Healing Pool ($pool HP)',
              description:
                  'As an action, touch a creature and draw power from your pool to restore up to $pool hit points, or expend 5 hit points to cure one disease or neutralize one poison.',
              range: 'Touch',
              resourceCost: '$pool HP / Long Rest',
            ),
          );
          final chaMod = character.effectiveAbilityScores
              .getModifier(AbilityType.charisma);
          final senseUses = (1 + chaMod).clamp(1, 10);
          registerAction(
            CharacterCombatAction(
              id: 'divine-sense',
              name: 'Divine Sense',
              actionType: ActionType.action,
              category: CombatActionCategory.feature,
              subtitle: 'Paladin Level $lvl • 60 ft Detection',
              description:
                  'As an action, detect the location of any celestial, fiend, or undead within 60 feet that is not behind total cover, and sense consecrated or desecrated ground.',
              range: '60 ft',
              resourceCost: '$senseUses / Long Rest',
            ),
          );
        }
        if (lvl >= 2) {
          final is2024Smite = character.id.ruleset == RulesetVersion.v2024;
          registerAction(
            CharacterCombatAction(
              id: 'divine-smite',
              name: 'Divine Smite',
              actionType:
                  is2024Smite ? ActionType.bonusAction : ActionType.special,
              category: CombatActionCategory.feature,
              subtitle: is2024Smite
                  ? 'Paladin Level $lvl • Bonus Action'
                  : 'Paladin Level $lvl • On-Hit Special',
              description: is2024Smite
                  ? 'Immediately after hitting a target with a melee weapon or unarmed strike, use a bonus action and expend a spell slot to deal extra radiant damage (2d8 for 1st level slot + 1d8 per higher slot, max 5d8).'
                  : 'When you hit a creature with a melee weapon attack, you can expend one spell slot to deal radiant damage to the target in addition to weapon damage (2d8 for 1st level + 1d8 per higher slot, +1d8 vs fiends/undead).',
              damageFormula: '2d8',
              damageType: DamageType.radiant,
              dealsDamage: true,
              damageRoll: const ActionRoll(
                label: 'Divine Smite (1st Level Slot)',
                formula: '2d8',
              ),
            ),
          );
        }
        if (lvl >= 3) {
          registerAction(
            CharacterCombatAction(
              id: 'paladin-channel-divinity-sacred-weapon',
              name: 'Channel Divinity: Sacred Weapon',
              actionType: ActionType.action,
              category: CombatActionCategory.feature,
              subtitle: 'Paladin Level $lvl • Weapon Buff',
              description:
                  'As an action, imbue one weapon that you are holding with positive energy for 1 minute. Add your Charisma modifier to attack rolls made with that weapon, and it emits bright light in a 20-foot radius.',
              resourceCost: '1 Channel Divinity',
            ),
          );
          registerAction(
            CharacterCombatAction(
              id: 'paladin-channel-divinity-turn-the-unholy',
              name: 'Channel Divinity: Turn the Unholy',
              actionType: ActionType.action,
              category: CombatActionCategory.feature,
              subtitle: 'Paladin Level $lvl • 30 ft Radiance',
              description:
                  'As an action, present your holy symbol. Each fiend or undead within 30 feet of you that can see or hear you must make a Wisdom saving throw or be turned for 1 minute or until it takes damage.',
              range: '30 ft',
              resourceCost: '1 Channel Divinity',
            ),
          );
        }
        if (lvl >= 14) {
          registerAction(
            const CharacterCombatAction(
              id: 'cleansing-touch',
              name: 'Cleansing Touch',
              actionType: ActionType.action,
              category: CombatActionCategory.feature,
              subtitle: 'Paladin Level 14 • End 1 Spell',
              description:
                  'As an action, end one spell on yourself or on one willing creature that you touch.',
              range: 'Touch',
              resourceCost: 'Charisma Mod / Long Rest',
            ),
          );
        }
      }

      // --- RANGER ---
      if (classSlug.contains('ranger')) {
        if (lvl >= 1) {
          registerAction(
            CharacterCombatAction(
              id: 'hunters-mark',
              name: "Hunter's Mark",
              actionType: ActionType.bonusAction,
              category: CombatActionCategory.feature,
              subtitle: 'Ranger Level $lvl • 90 ft Range',
              description:
                  'Choose a creature you can see within 90 feet and mark it as your quarry. Deal an extra 1d6 damage to the target whenever you hit it with a weapon attack.',
              range: '90 ft',
              damageFormula: '1d6',
              dealsDamage: true,
              damageRoll: const ActionRoll(
                label: "Hunter's Mark Extra Damage",
                formula: '1d6',
              ),
            ),
          );
        }
        if (lvl >= 3) {
          registerAction(
            CharacterCombatAction(
              id: 'primeval-awareness',
              name: 'Primeval Awareness',
              actionType: ActionType.action,
              category: CombatActionCategory.feature,
              subtitle: 'Ranger Level $lvl • Sense Creatures',
              description:
                  'As an action, expend one ranger spell slot to sense whether aberrations, celestials, dragons, elementals, fey, fiends, or undead are present within 1 mile (or 6 miles in favored terrain).',
              resourceCost: '1 Ranger Spell Slot',
            ),
          );
        }
      }

      // --- ROGUE ---
      if (classSlug.contains('rogue')) {
        if (lvl >= 1) {
          final sneakD6 = (lvl + 1) ~/ 2;
          registerAction(
            CharacterCombatAction(
              id: 'sneak-attack',
              name: 'Sneak Attack',
              actionType: ActionType.special,
              category: CombatActionCategory.feature,
              subtitle: 'Rogue Level $lvl • ${sneakD6}d6 Extra Damage',
              description:
                  'Once per turn, you can deal an extra ${sneakD6}d6 damage to one creature you hit with an attack if you have advantage on the attack roll, or if an ally is within 5 feet of the target.',
              damageFormula: '${sneakD6}d6',
              dealsDamage: true,
              damageRoll: ActionRoll(
                label: 'Sneak Attack Damage',
                formula: '${sneakD6}d6',
              ),
            ),
          );
        }
        if (lvl >= 2) {
          registerAction(
            const CharacterCombatAction(
              id: 'cunning-action',
              name: 'Cunning Action',
              actionType: ActionType.bonusAction,
              category: CombatActionCategory.feature,
              subtitle: 'Rogue Level 2 • Mobility & Stealth',
              description:
                  'You can take a bonus action on each of your turns to take the Dash, Disengage, or Hide action.',
            ),
          );
        }
        if (lvl >= 3) {
          registerAction(
            CharacterCombatAction(
              id: 'steady-aim',
              name: 'Steady Aim',
              actionType: ActionType.bonusAction,
              category: CombatActionCategory.feature,
              subtitle: 'Rogue Level $lvl • Advantage on Next Attack',
              description:
                  'As a bonus action, give yourself advantage on your next attack roll on the current turn. Usable only if you haven\'t moved this turn, and your speed becomes 0 until the end of the turn.',
            ),
          );
        }
        if (lvl >= 5) {
          registerAction(
            const CharacterCombatAction(
              id: 'uncanny-dodge',
              name: 'Uncanny Dodge',
              actionType: ActionType.reaction,
              category: CombatActionCategory.feature,
              subtitle: 'Rogue Level 5 • Defensive Reaction',
              description:
                  'When an attacker that you can see hits you with an attack, you can use your reaction to halve the attack’s damage against you.',
            ),
          );
        }
      }

      // --- SORCERER ---
      if (classSlug.contains('sorcerer')) {
        if (edition == RulesetEdition.v2024 && lvl >= 1) {
          registerAction(
            CharacterCombatAction(
              id: 'innate-sorcery',
              name: 'Innate Sorcery',
              actionType: ActionType.bonusAction,
              category: CombatActionCategory.feature,
              subtitle: 'Sorcerer Level $lvl • 1 Minute Surge',
              description:
                  'As a bonus action, unleash an aura of sorcery for 1 minute. Your spell save DC increases by 1 and you have advantage on sorcerer spell attack rolls.',
              resourceCost: '2/Long Rest',
            ),
          );
        }
        if (lvl >= 2) {
          registerAction(
            CharacterCombatAction(
              id: 'font-of-magic-flexible-casting',
              name: 'Font of Magic: Flexible Casting',
              actionType: ActionType.bonusAction,
              category: CombatActionCategory.feature,
              subtitle: 'Sorcerer Level $lvl • Convert Points/Slots',
              description:
                  'As a bonus action, transform unexpended sorcery points into one spell slot, or expend a spell slot to gain sorcery points equal to the slot level.',
            ),
          );
        }
        if (lvl >= 3) {
          registerAction(
            const CharacterCombatAction(
              id: 'metamagic-quickened-spell',
              name: 'Metamagic: Quickened Spell',
              actionType: ActionType.bonusAction,
              category: CombatActionCategory.feature,
              subtitle: 'Metamagic • 2 Sorcery Points',
              description:
                  'When you cast a spell that has a casting time of 1 action, you can spend 2 sorcery points to change the casting time to 1 bonus action for this casting.',
              resourceCost: '2 Sorcery Points',
            ),
          );
        }
      }

      // --- WARLOCK ---
      if (classSlug.contains('warlock')) {
        final subSlug = cls.subclassRef?.slug.toLowerCase() ?? '';
        if (subSlug.contains('fiend')) {
          if (lvl >= 6) {
            registerAction(
              const CharacterCombatAction(
                id: 'dark-ones-own-luck',
                name: "Dark One's Own Luck",
                actionType: ActionType.reaction,
                category: CombatActionCategory.feature,
                subtitle: "The Fiend • Ability Check or Saving Throw",
                description:
                    'When you make an ability check or saving throw, you can add 1d10 to your roll. You can do so after seeing the initial roll but before any of the roll’s effects occur.',
                resourceCost: '1/Short Rest',
              ),
            );
          }
        }
        final hasPactBlade = character
                .hasCapabilityFlag('pact_of_the_blade') ||
            character.progression.getAllSelectedFeatureOptions().values.any(
                (opts) => opts.any((o) => o.toLowerCase().contains('blade')));
        if (hasPactBlade) {
          registerAction(
            const CharacterCombatAction(
              id: 'pact-of-the-blade',
              name: 'Pact of the Blade: Create Pact Weapon',
              actionType: ActionType.action,
              category: CombatActionCategory.feature,
              subtitle: 'Pact Boon • Magic Weapon',
              description:
                  'You can use your action to create a pact weapon in your empty hand. You are proficient with it while you wield it, and it counts as magical for overcoming resistance.',
            ),
          );
        }
      }

      // --- WIZARD ---
      if (classSlug.contains('wizard')) {
        if (lvl >= 1) {
          final recoveryMax = (lvl / 2).ceil();
          registerAction(
            CharacterCombatAction(
              id: 'arcane-recovery',
              name: 'Arcane Recovery',
              actionType: ActionType.action,
              category: CombatActionCategory.feature,
              subtitle: 'Wizard Level $lvl • 1/Day During Short Rest',
              description:
                  'Once per day when you finish a short rest, you can choose expended spell slots to recover with a combined level equal to or less than $recoveryMax (no slot can be 6th level or higher).',
              resourceCost: '1/Day (Short Rest)',
            ),
          );
        }
        final subSlug = cls.subclassRef?.slug.toLowerCase() ?? '';
        if (lvl >= 2 && subSlug.contains('abjuration')) {
          final intMod = stats.abilityModifiers[AbilityType.intelligence] ?? 0;
          final wardHp = (lvl * 2) + intMod;
          registerAction(
            CharacterCombatAction(
              id: 'arcane-ward',
              name: 'Arcane Ward',
              actionType: ActionType.special,
              category: CombatActionCategory.feature,
              subtitle: 'School of Abjuration • $wardHp HP Barrier',
              description:
                  'When you cast an abjuration spell of 1st level or higher, you can create a magical ward on yourself that has hit points equal to twice your wizard level + your Intelligence modifier ($wardHp HP).',
            ),
          );
        }
      }
    }

    // ==========================================
    // 4. FIGHTING STYLE REACTIONS
    // ==========================================
    final hasProtection =
        character.hasCapabilityFlag('hasProtectionReaction') ||
            character.progression.classes.any((cls) {
              final classSlug = cls.classRef.slug.toLowerCase();
              final isFightingStyleClass = classSlug == 'fighter' ||
                  classSlug == 'paladin' ||
                  classSlug == 'ranger';
              if (!isFightingStyleClass) return false;
              return cls.selectedFeatureOptions.entries.any((entry) =>
                  (entry.key.toLowerCase().contains('fighting-style') ||
                      entry.key.toLowerCase().contains('fighting_style')) &&
                  entry.value.any((v) =>
                      v.toLowerCase() == 'protection' ||
                      v.toLowerCase() == 'fighting_style_protection'));
            }) ||
            character.feats.any((f) {
              final slug = f.slug.toLowerCase();
              final name = f.displayName.toLowerCase();
              return slug == 'fighting-style-protection' ||
                  slug == 'fighting_style_protection' ||
                  name == 'fighting style: protection' ||
                  name == 'fighting style (protection)';
            });

    if (hasProtection) {
      registerAction(
        const CharacterCombatAction(
          id: 'fighting-style-protection',
          name: 'Fighting Style: Protection',
          actionType: ActionType.reaction,
          category: CombatActionCategory.feature,
          subtitle: 'Fighting Style • Reaction (Requires Shield)',
          description:
              'When a creature you can see attacks a target other than you that is within 5 feet of you, you can use your reaction to impose disadvantage on the attack roll.',
        ),
      );
    }

    final hasInterception =
        character.hasCapabilityFlag('hasInterceptionReaction') ||
            character.progression.classes.any((cls) {
              final classSlug = cls.classRef.slug.toLowerCase();
              final isFightingStyleClass = classSlug == 'fighter' ||
                  classSlug == 'paladin' ||
                  classSlug == 'ranger';
              if (!isFightingStyleClass) return false;
              return cls.selectedFeatureOptions.entries.any((entry) =>
                  (entry.key.toLowerCase().contains('fighting-style') ||
                      entry.key.toLowerCase().contains('fighting_style')) &&
                  entry.value.any((v) =>
                      v.toLowerCase() == 'interception' ||
                      v.toLowerCase() == 'fighting_style_interception'));
            }) ||
            character.feats.any((f) {
              final slug = f.slug.toLowerCase();
              final name = f.displayName.toLowerCase();
              return slug == 'fighting-style-interception' ||
                  slug == 'fighting_style_interception' ||
                  name == 'fighting style: interception' ||
                  name == 'fighting style (interception)';
            });

    if (hasInterception) {
      registerAction(
        CharacterCombatAction(
          id: 'fighting-style-interception',
          name: 'Fighting Style: Interception',
          actionType: ActionType.reaction,
          category: CombatActionCategory.feature,
          subtitle: 'Fighting Style • Reaction (Requires Shield or Weapon)',
          description:
              'When a creature you can see hits a target within 5 feet of you with an attack, you can use your reaction to reduce the damage by 1d10 + ${stats.proficiencyBonus}.',
          damageFormula: '1d10+${stats.proficiencyBonus}',
          use: RollOnUse(ActionRoll(
            label: 'Interception Damage Reduction',
            formula: '1d10+${stats.proficiencyBonus}',
          )),
        ),
      );
    }


    // ==========================================
    // 5. DYNAMIC HOMEBREW, SUBCLASS & CUSTOM FEATURE EXTRACTION
    // ==========================================
    for (final cls in character.progression.classes) {
      final srdClass = Dnd5eRuleset.catalog.findClassDetails(
        cls.classRef.slug,
        displayName: cls.classRef.displayName,
      );

      if (srdClass != null && srdClass.featuresMarkdown.isNotEmpty) {
        CharacterFeatureActionParser.extractActionsFromMarkdown(
          markdown: srdClass.featuresMarkdown,
          classLevel: cls.level,
          sourceName: cls.classRef.displayName,
          registerAction: registerAction,
        );
      }

      if (srdClass?.rawJsonEncoded != null) {
        CharacterFeatureActionParser.extractActionsFromJson(
          rawJson: jsonDecode(srdClass!.rawJsonEncoded!),
          classLevel: cls.level,
          sourceName: cls.classRef.displayName,
          registerAction: registerAction,
        );
      }

      if (cls.subclassRef != null) {
        final subSlug = cls.subclassRef!.slug.toLowerCase().trim();
        final subDisplayName = cls.subclassRef!.displayName.trim();

        final resolvedSubclass = Dnd5eRuleset.catalog.findSubclass(
          subclassSlug: subSlug,
          classSlug: cls.classRef.slug,
          displayName: subDisplayName,
          edition: edition,
        );

        final subName = resolvedSubclass?.name ??
            (subDisplayName.isNotEmpty ? subDisplayName : 'Subclass');
        final subFeaturesMarkdown = (resolvedSubclass != null &&
                resolvedSubclass.featuresMarkdown.isNotEmpty)
            ? resolvedSubclass.featuresMarkdown
            : (cls.subclassRef?.customProperties['featuresMarkdown']
                    ?.toString() ??
                '');
        if (subFeaturesMarkdown.isNotEmpty) {
          CharacterFeatureActionParser.extractActionsFromMarkdown(
            markdown: subFeaturesMarkdown,
            classLevel: cls.level,
            sourceName: subName,
            registerAction: registerAction,
          );
        }

        if (resolvedSubclass?.rawJsonEncoded != null) {
          CharacterFeatureActionParser.extractActionsFromJson(
            rawJson: jsonDecode(resolvedSubclass!.rawJsonEncoded!),
            classLevel: cls.level,
            sourceName: subName,
            registerAction: registerAction,
          );
        }
      }

      for (final optionIdList in cls.selectedFeatureOptions.values) {
        for (final optId in optionIdList) {
          final opt = Dnd5eRuleset.catalog.findFeatureOption(optId);
          if (opt != null && opt.descriptionMarkdown.isNotEmpty) {
            CharacterFeatureActionParser.extractActionsFromMarkdown(
              markdown: '**${opt.name}.** ${opt.descriptionMarkdown}',
              classLevel: cls.level,
              sourceName: opt.name,
              registerAction: registerAction,
            );
          }
        }
      }
    }

    if (character.customProperties['rawJson'] != null) {
      CharacterFeatureActionParser.extractActionsFromJson(
        rawJson: character.customProperties['rawJson'],
        classLevel: character.totalLevel,
        sourceName: 'Custom Feature',
        registerAction: registerAction,
      );
    }
  }
}
