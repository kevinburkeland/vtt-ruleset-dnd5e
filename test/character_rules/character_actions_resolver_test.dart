import 'dart:convert';

import 'package:test/test.dart';
import 'package:vtt_ruleset_dnd5e/vtt_ruleset_dnd5e.dart';

import '../helpers/fake_dnd5e_catalog.dart';

void main() {
  tearDown(() => Dnd5eRuleset.resetForTesting());

  group('CharacterActionsResolver', () {
    test('resolves spells, agonizing blast via capability flag, dual wield, and magic item', () {
      Dnd5eRuleset.resetForTesting();
      Dnd5eRuleset.install(
        const FakeDnd5eCatalog(
          spellsBySlug: {
            'eldritch-blast': CatalogSpell(
              slug: 'eldritch-blast',
              name: 'Eldritch Blast',
              level: 0,
              schoolDisplayName: 'Evocation',
              rules2014: CatalogSpellRules(
                castingTime: '1 Action',
                rollFormula: '1d10',
                damageOrHealType: 'Force',
                range: '120 ft',
                description: ['Make a ranged spell attack.'],
              ),
              rules2024: CatalogSpellRules(
                castingTime: '1 Action',
                rollFormula: '1d10',
                damageOrHealType: 'Force',
                range: '120 ft',
                description: ['Make a ranged spell attack.'],
              ),
            ),
            'shield': CatalogSpell(
              slug: 'shield',
              name: 'Shield',
              level: 1,
              schoolDisplayName: 'Abjuration',
              rules2014: CatalogSpellRules(
                castingTime: '1 Reaction',
                range: 'Self',
                description: ['+5 AC until start of next turn.'],
              ),
              rules2024: CatalogSpellRules(
                castingTime: '1 Reaction',
                range: 'Self',
                description: ['+5 AC until start of next turn.'],
              ),
            ),
          },
          classesBySlug: {
            'warlock': CatalogClassDetails(
              slug: 'warlock',
              name: 'Warlock',
              featuresMarkdown: '### Eldritch Burst (Level 1)\nAs an action, deal 1d6 fire damage.',
            ),
          },
          subclassesBySlug: {
            'fiend': CatalogSubclass(
              slug: 'fiend',
              name: 'The Fiend',
              featuresMarkdown: '### Dark One Blessing (Level 1)\nWhen you reduce a foe, gain temp HP.',
            ),
          },
          featureOptionsById: {
            'pact_of_the_blade': CatalogFeatureOption(
              id: 'pact_of_the_blade',
              name: 'Pact of the Blade',
              descriptionMarkdown: 'As a bonus action, conjure a pact weapon.',
            ),
          },
        ),
      );

      final character = Character(
        languages: const [],
        baseSpeedFeet: null,
        id: const EntityId(slug: 'vex', ruleset: RulesetVersion.v2024),
        name: 'Vex',
        rulesEdition: RulesetEdition.v2024,
        speciesRef: EntityReference(
          refType: EntityType.species,
          slug: 'human',
          displayName: 'Human',
        ),
        progression: CharacterProgression(
          classes: [
            ClassLevelProgression(
              classRef: EntityReference(
                refType: EntityType.classDefinition,
                slug: 'warlock',
                displayName: 'Warlock',
              ),
              subclassRef: EntityReference(
                refType: EntityType.subclass,
                slug: 'fiend',
                displayName: 'The Fiend',
              ),
              level: 6,
              hitDie: 'd8',
              selectedFeatureOptions: const {
                'invocations': ['pact_of_the_blade'],
              },
            ),
          ],
        ),
        baseScores: const AbilityScores(
          strength: 10,
          dexterity: 14,
          constitution: 14,
          intelligence: 10,
          wisdom: 10,
          charisma: 18,
        ),
        cantrips: [
          EntityReference(
            refType: EntityType.spell,
            slug: 'eldritch-blast',
            displayName: 'Eldritch Blast',
          ),
        ],
        spellsPrepared: [
          EntityReference(
            refType: EntityType.spell,
            slug: 'shield',
            displayName: 'Shield',
          ),
        ],
        inventory: [
          InventoryItemInstance(
            instanceId: 'main',
            itemRef: EntityReference(
              refType: EntityType.equipment,
              slug: 'shortsword',
              displayName: 'Shortsword',
            ),
            isEquipped: true,
            equippedSlot: EquipmentSlot.mainHand,
          ),
          InventoryItemInstance(
            instanceId: 'off',
            itemRef: EntityReference(
              refType: EntityType.equipment,
              slug: 'dagger',
              displayName: 'Dagger',
            ),
            isEquipped: true,
            equippedSlot: EquipmentSlot.offHand,
          ),
          InventoryItemInstance(
            instanceId: 'rod',
            itemRef: EntityReference(
              refType: EntityType.equipment,
              slug: 'rod-of-the-pact-keeper',
              displayName: 'Rod of the Pact Keeper +1',
            ),
            isEquipped: true,
            requiresAttunement: true,
            isAttuned: true,
          ),
        ],
        customProperties: {
          'flags': {'eldritchBlastChaDamage': true},
          'rawJson': [
            {
              'name': 'Custom Bolt',
              'level': 1,
              'entries': ['As an action, deal 2d4 lightning damage.'],
            }
          ],
        },
      );

      final stats = CharacterEvaluationEngine.evaluate(character);
      final resolved = CharacterActionsResolver.resolve(
        character: character,
        stats: stats,
      );

      final eb = resolved.actions.firstWhere((a) => a.id == 'spell-eldritch-blast');
      expect(eb.damageFormula, '1d10 + 4');
      expect(eb.damageType, DamageType.force);
      expect(resolved.reactions.any((a) => a.id == 'spell-shield'), isTrue);
      expect(resolved.reactions.any((a) => a.id == 'opportunity-attack'), isTrue);
      expect(resolved.bonusActions.any((a) => a.id == 'two-weapon-offhand'), isTrue);
      expect(resolved.specialActions.any((a) => a.id == 'item-pact-keeper-regain-slot'), isTrue);
      expect(resolved.actions.any((a) => a.name == 'Eldritch Burst'), isTrue);
      expect(resolved.actions.any((a) => a.name == 'Custom Bolt'), isTrue);
      expect(resolved.standardActions.any((a) => a.id == 'std-hide'), isTrue);
      expect(
        resolved.standardActions
            .firstWhere((a) => a.id == 'std-hide')
            .actionTypeLabel,
        'Action',
      );
      expect(jsonEncode({'ok': true}), isNotEmpty);
    });

    test('resolves class actions across all 12 core classes and action economy labels', () {
      Dnd5eRuleset.resetForTesting();
      Dnd5eRuleset.install(const FakeDnd5eCatalog());

      const classConfigs = [
        ('barbarian', 'Barbarian', 'berserker', 'Path of the Berserker'),
        ('bard', 'Bard', 'lore', 'College of Lore'),
        ('cleric', 'Cleric', 'light', 'Light Domain'),
        ('druid', 'Druid', 'land', 'Circle of the Land'),
        ('fighter', 'Fighter', 'champion', 'Champion'),
        ('monk', 'Monk', 'open-hand', 'Way of the Open Hand'),
        ('paladin', 'Paladin', 'devotion', 'Oath of Devotion'),
        ('ranger', 'Ranger', 'hunter', 'Hunter'),
        ('rogue', 'Rogue', 'assassin', 'Assassin'),
        ('sorcerer', 'Sorcerer', 'draconic', 'Draconic Bloodline'),
        ('warlock', 'Warlock', 'fiend', 'The Fiend'),
        ('wizard', 'Wizard', 'evocation', 'School of Evocation'),
      ];

      for (final edition in [RulesetEdition.v2014, RulesetEdition.v2024]) {
        for (final (slug, name, subSlug, subName) in classConfigs) {
          final ch = Character(
            languages: const [],
            baseSpeedFeet: null,
            id: EntityId(slug: 'hero-$slug', ruleset: RulesetVersion.v2024),
            name: 'Hero $name',
            rulesEdition: edition,
            speciesRef: EntityReference(
              refType: EntityType.species,
              slug: 'dragonborn',
              displayName: 'Dragonborn',
            ),
            progression: CharacterProgression(
              classes: [
                ClassLevelProgression(
                  classRef: EntityReference(
                    refType: EntityType.classDefinition,
                    slug: slug,
                    displayName: name,
                  ),
                  subclassRef: EntityReference(
                    refType: EntityType.subclass,
                    slug: subSlug,
                    displayName: subName,
                  ),
                  level: 20,
                  hitDie: 'd10',
                  selectedFeatureOptions: const {
                    'fighting_style': ['dueling'],
                    'metamagic': ['quickened_spell'],
                  },
                ),
              ],
            ),
            baseScores: const AbilityScores(
              strength: 16,
              dexterity: 16,
              constitution: 14,
              intelligence: 14,
              wisdom: 14,
              charisma: 14,
            ),
            inventory: [
              InventoryItemInstance(
                instanceId: 'bow',
                itemRef: EntityReference(
                  refType: EntityType.equipment,
                  slug: 'longbow',
                  displayName: 'Longbow',
                ),
                isEquipped: true,
                equippedSlot: EquipmentSlot.mainHand,
              ),
            ],
          );

          final stats = CharacterEvaluationEngine.evaluate(ch);
          final resolved = CharacterActionsResolver.resolve(
            character: ch,
            stats: stats,
          );
          expect(resolved.allActions, isNotEmpty);
          for (final a in resolved.allActions) {
            expect(a.actionTypeLabel, isNotEmpty);
          }
        }
      }
    });
  });
}
