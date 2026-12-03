import 'package:test/test.dart';
import 'package:vtt_ruleset_dnd5e/vtt_ruleset_dnd5e.dart';

import '../helpers/fake_dnd5e_catalog.dart';
import '../helpers/in_memory_entity_resolver.dart';

void main() {
  tearDown(() => Dnd5eRuleset.resetForTesting());

  group('Dnd5eCharacterFactory', () {
    test('point buy validation and cost calculation', () {
      const standard = AbilityScores.standardArray();
      expect(Dnd5eCharacterFactory.calculatePointBuyCost(standard), 27);
      expect(Dnd5eCharacterFactory.validatePointBuy(standard), isTrue);

      const invalidLow = AbilityScores(
        strength: 7,
        dexterity: 10,
        constitution: 10,
        intelligence: 10,
        wisdom: 10,
        charisma: 10,
      );
      expect(Dnd5eCharacterFactory.validatePointBuy(invalidLow), isFalse);

      const overBudget = AbilityScores(
        strength: 15,
        dexterity: 15,
        constitution: 15,
        intelligence: 10,
        wisdom: 10,
        charisma: 10,
      );
      expect(Dnd5eCharacterFactory.validatePointBuy(overBudget), isFalse);
    });

    test('creates 2014 character with catalog background, tools, and innate spells', () {
      Dnd5eRuleset.resetForTesting();
      Dnd5eRuleset.install(
        const FakeDnd5eCatalog(
          speciesBySlug: {
            'elf': CatalogSpecies(
              slug: 'elf',
              name: 'Elf',
              speed: '30 ft.',
              innateSpellGrants: [
                CatalogInnateSpellGrant(
                  spellSlug: 'light',
                  spellName: 'Light',
                  minCharacterLevel: 1,
                  isCantrip: true,
                ),
              ],
            ),
          },
          backgroundsBySlug: {
            'acolyte': CatalogBackground(
              slug: 'acolyte',
              name: 'Acolyte',
              skillProficiencies: ['Insight', 'Religion'],
              toolProficiencies: ["Calligrapher's Supplies"],
              startingEquipment: ['Holy Symbol', 'Prayer Book'],
              feature2014Name: 'Shelter of the Faithful',
              feature2014Description: 'Temples provide aid.',
            ),
          },
          classesBySlug: {
            'cleric': CatalogClassDetails(
              slug: 'cleric',
              name: 'Cleric',
              armorProficiencies: ['Light Armor', 'Medium Armor', 'Shields'],
              weaponProficiencies: ['Simple Weapons'],
            ),
          },
        ),
      );

      final result = Dnd5eCharacterFactory.createWithDiagnostics(
        CharacterCreationRequest(
          languages: const [],
          baseSpeedFeet: null,
          characterName: 'Alden Star',
          ruleset: RulesetVersion.v2014,
          rulesEdition: RulesetEdition.v2014,
          speciesRef: EntityReference(
            refType: EntityType.species,
            slug: 'elf',
            displayName: 'Elf',
          ),
          backgroundRef: EntityReference(
            refType: EntityType.background,
            slug: 'acolyte',
            displayName: 'Acolyte',
          ),
          startingClassSlug: 'cleric',
          startingClassDisplayName: 'Cleric',
          startingClassHitDie: 'd8',
          baseScores: const AbilityScores.standardArray(),
          bonusScores: const AbilityScores.zero(),
          speciesBonusScores: const AbilityScores(
            strength: 0,
            dexterity: 2,
            constitution: 0,
            intelligence: 0,
            wisdom: 1,
            charisma: 0,
          ),
          startingEquipment: [
            StartingEquipmentItemRequest(
              itemRef: EntityReference(
                refType: EntityType.equipment,
                slug: 'mace',
                displayName: 'Mace',
              ),
              equipImmediately: true,
              defaultSlot: EquipmentSlot.mainHand,
            ),
          ],
        ),
      );

      final ch = result.character;
      expect(ch.id.slug, 'alden-star');
      expect(ch.rulesEdition, RulesetEdition.v2014);
      expect(ch.bonusScores.dexterity, 2);
      expect(ch.bonusScores.wisdom, 1);
      expect(ch.inventory.map((e) => e.itemRef.slug),
          containsAll(['mace', 'holy-symbol', 'prayer-book']));
      expect(ch.traitProficiencies['insight'], 1);
      expect(ch.traitProficiencies['religion'], 1);
      expect(ch.toolProficiencies, contains("Calligrapher's Supplies"));
      expect(ch.customProperties['backgroundFeature'], 'Shelter of the Faithful');
      expect(ch.customProperties['armorProficiencies'], contains('Shields'));
      expect(ch.customProperties['weaponProficiencies'], contains('Simple Weapons'));
      expect(ch.cantrips.map((c) => c.slug), contains('light'));
      expect(result.skippedSubraceGrants, isEmpty);
    });

    test('creates 2024 character and reports malformed subrace grants', () {
      Dnd5eRuleset.resetForTesting();
      Dnd5eRuleset.install(
        const FakeDnd5eCatalog(
          speciesBySlug: {
            'gnome': CatalogSpecies(
              slug: 'gnome',
              name: 'Gnome',
              speed: '30 ft.',
            ),
          },
        ),
      );

      final result = Dnd5eCharacterFactory.createWithDiagnostics(
        CharacterCreationRequest(
          languages: const [],
          baseSpeedFeet: null,
          characterName: 'Bryn',
          ruleset: RulesetVersion.v2024,
          rulesEdition: RulesetEdition.v2024,
          speciesRef: EntityReference(
            refType: EntityType.species,
            slug: 'gnome',
            displayName: 'Gnome',
          ),
          subraceRef: EntityReference(
            refType: EntityType.species,
            slug: 'forest-gnome',
            displayName: 'Forest Gnome',
            customProperties: {
              'grants': [
                {'payload': 'not-a-map'},
              ],
            },
          ),
          backgroundRef: EntityReference(
            refType: EntityType.background,
            slug: 'sage',
            displayName: 'Sage',
            customProperties: {
              'abilities': {'int': 2, 'wis': 1},
            },
          ),
          startingClassSlug: 'wizard',
          startingClassDisplayName: 'Wizard',
          startingClassHitDie: 'd6',
          baseScores: const AbilityScores.standardArray(),
          bonusScores: const AbilityScores.zero(),
          takesStartingWealth: true,
        ),
      );

      expect(result.character.bonusScores.intelligence, 2);
      expect(result.character.bonusScores.wisdom, 1);
      expect(result.skippedSubraceGrants, isNotEmpty);
    });

    test('Fix 6.2: missing languages and speed stay unknown (no Common or 30 ft default)', () {
      Dnd5eRuleset.resetForTesting();
      Dnd5eRuleset.install(const FakeDnd5eCatalog());

      final ch = Dnd5eCharacterFactory.create(
        CharacterCreationRequest(
          languages: const [],
          baseSpeedFeet: null,
          characterName: 'Nameless',
          speciesRef: EntityReference(
            refType: EntityType.species,
            slug: 'unknown-species',
            displayName: 'Unknown',
          ),
          startingClassSlug: 'fighter',
          startingClassDisplayName: 'Fighter',
          startingClassHitDie: 'd10',
          baseScores: const AbilityScores.standardArray(),
          bonusScores: const AbilityScores.zero(),
        ),
      );

      expect(ch.languages, isEmpty);
      expect(ch.baseSpeedFeet, isNull);
      final stats = CharacterEvaluationEngine.evaluate(ch);
      expect(stats.speedFeet, isNull);
    });

    test('Fix 6.2: explicit baseSpeedFeet applies item speedBonus and exhaustion in both engines', () {
      Dnd5eRuleset.resetForTesting();
      Dnd5eRuleset.install(const FakeDnd5eCatalog());

      final ch = Character(
        languages: const [],
        id: const EntityId(slug: 'runner', ruleset: RulesetVersion.v2014),
        name: 'Runner',
        rulesEdition: RulesetEdition.v2014,
        speciesRef: EntityReference(
          refType: EntityType.species,
          slug: 'human',
          displayName: 'Human',
        ),
        baseSpeedFeet: 30,
        resources: const CharacterResourcePool(exhaustionLevel: 2),
        inventory: [
          InventoryItemInstance(
            instanceId: 'boots',
            itemRef: EntityReference(
              refType: EntityType.equipment,
              slug: 'boots-of-speed',
              displayName: 'Boots',
              customProperties: const {'speedBonus': 10},
            ),
            isEquipped: true,
          ),
        ],
      );

      final evalStats = CharacterEvaluationEngine.evaluate(ch);
      expect(evalStats.speedFeet, 30);
      final calcStats = CharacterStatCalculator.compute(
        ch,
        InMemoryEntityResolver(),
      );
      expect(calcStats.speedFeet, 30);
    });
  });
}
