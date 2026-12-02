import 'package:test/test.dart';
import 'package:vtt_ruleset_dnd5e/vtt_ruleset_dnd5e.dart';

import '../helpers/fake_dnd5e_catalog.dart';

void main() {
  late FakeDnd5eCatalog catalog;

  setUp(() {
    Dnd5eRuleset.resetForTesting();
    catalog = const FakeDnd5eCatalog(
      speciesBySlug: {
        'elf': CatalogSpecies(
          slug: 'elf',
          name: 'Elf',
          speed: '30 ft.',
          hasDarkvision: true,
          darkvisionFeet: 60,
          grants: [
            FeatureGrant(
              grantId: 'g-elf-perc',
              type: GrantType.bonusSkill,
              label: 'Keen Senses',
              payload: {'skill': 'perception'},
            ),
          ],
          innateSpellGrants: [
            CatalogInnateSpellGrant(
              spellSlug: 'fire-bolt',
              spellName: 'Fire Bolt',
              minCharacterLevel: 1,
              isCantrip: true,
            ),
          ],
          subraces: [
            CatalogSubrace(
              slug: 'wood-elf',
              name: 'Wood Elf',
              speed: '35 ft.',
              grants: [
                FeatureGrant(
                  grantId: 'g-wood-elf-bow',
                  type: GrantType.proficiency,
                  label: 'Longbow',
                  payload: {'proficiency': 'Longbow'},
                ),
              ],
            ),
          ],
        ),
        'dwarf': CatalogSpecies(
          slug: 'dwarf',
          name: 'Dwarf',
          speed: '25 ft.',
          hasDarkvision: true,
          traitsMarkdown: 'Dwarven Toughness: hit point maximum increases by 1.',
          subraces: [
            CatalogSubrace(
              slug: 'hill-dwarf',
              name: 'Hill Dwarf',
              traitsMarkdown: 'Dwarven Toughness',
              grants: [
                FeatureGrant(
                  grantId: 'g-hill-dwarf-brew',
                  type: GrantType.proficiency,
                  label: 'Brewer',
                  payload: {'proficiency': "Brewer's Supplies"},
                ),
              ],
            ),
          ],
        ),
      },
      subracesBySlug: {
        'wood-elf': CatalogSubrace(
          slug: 'wood-elf',
          name: 'Wood Elf',
          speed: '35 ft.',
          grants: [
            FeatureGrant(
              grantId: 'g-wood-elf-bow-2',
              type: GrantType.proficiency,
              label: 'Longbow',
              payload: {'proficiency': 'Longbow'},
            ),
          ],
        ),
        'hill-dwarf': CatalogSubrace(
          slug: 'hill-dwarf',
          name: 'Hill Dwarf',
          traitsMarkdown: 'Dwarven Toughness',
          grants: [
            FeatureGrant(
              grantId: 'g-hill-dwarf-brew-2',
              type: GrantType.proficiency,
              label: 'Brewer',
              payload: {'proficiency': "Brewer's Supplies"},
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
        ),
      },
      classesBySlug: {
        'fighter': CatalogClassDetails(
          slug: 'fighter',
          name: 'Fighter',
          armorProficiencies: ['Light', 'Medium', 'Heavy', 'Shields'],
          weaponProficiencies: ['Simple', 'Martial'],
        ),
      },
      subclassesBySlug: {
        'champion': CatalogSubclass(
          slug: 'champion',
          name: 'Champion',
          featuresMarkdown: 'Improved Critical',
        ),
      },
      featureOptionsById: {
        'archery': CatalogFeatureOption(
          id: 'archery',
          name: 'Archery',
          descriptionMarkdown: '+2 to ranged attacks',
        ),
      },
      featsBySlug: {
        'skilled-crafter': CatalogFeat(
          grants: [
            FeatureGrant(
              grantId: 'g-feat-smith',
              type: GrantType.bonusTool,
              label: 'Smith',
              payload: {'tool': "Smith's Tools"},
            ),
          ],
          armorProficiencies: ['Light Armor'],
          weaponProficiencies: ['Shortsword'],
        ),
      },
      spellsBySlug: {
        'fire-bolt': CatalogSpell(
          slug: 'fire-bolt',
          name: 'Fire Bolt',
          level: 0,
          schoolDisplayName: 'Evocation',
          rules2014: CatalogSpellRules(),
          rules2024: CatalogSpellRules(),
        ),
      },
    );
    Dnd5eRuleset.install(catalog);
  });

  tearDown(() {
    Dnd5eRuleset.resetForTesting();
  });

  test('resolveSkills detects collisions and grants compensatory picks', () {
    final report = SkillTraitResolver.resolveSkills(
      speciesSlug: 'elf',
      backgroundSlug: 'acolyte',
      classSlug: 'fighter',
      requestedClassSkills: const {SkillType.perception, SkillType.athletics},
      compensatoryPicks: const {SkillType.stealth},
    );
    expect(report.collidingSkills, contains(SkillType.perception));
    expect(report.compensatoryPicksEarned, 1);
    expect(report.resolvedProficiencies[SkillType.insight],
        SkillProficiencyLevel.proficient);
    expect(report.resolvedProficiencies[SkillType.stealth],
        SkillProficiencyLevel.proficient);
  });

  test('getSpeciesBonusSkillCount handles 2024 human and 2014 half-elf', () {
    expect(
      SkillTraitResolver.getSpeciesBonusSkillCount('human', RulesetEdition.v2024),
      1,
    );
    expect(
      SkillTraitResolver.getSpeciesBonusSkillCount(
          'half-elf', RulesetEdition.v2014),
      2,
    );
    expect(
      SkillTraitResolver.getSpeciesBonusSkillCount(null, RulesetEdition.v2024),
      0,
    );
  });

  test('getInnateSpeciesSpellsWithDiagnostics skips malformed grant and reports it once', () {
    final result = SkillTraitResolver.getInnateSpeciesSpellsWithDiagnostics(
      speciesSlug: 'tiefling',
      subraceSlug: null,
      totalCharacterLevel: 5,
      edition: RulesetEdition.v2024,
      subraceRef: EntityReference<DomainEntity>(
        refType: EntityType.species,
        slug: 'custom',
        displayName: 'Custom',
        customProperties: const {
          'grants': [
            {'type': 'bonusSpell', 'payload': 'not-a-map'},
          ],
        },
      ),
    );
    expect(result.skippedGrants, hasLength(1));
    expect(result.skippedGrants.first.rawGrant['payload'], 'not-a-map');
    expect(result.skippedGrants.first.error, isNotEmpty);
    expect(
      result.spells.map((s) => s.spellRef.slug),
      containsAll(['thaumaturgy', 'hellish-rebuke', 'darkness']),
    );

    final plain = SkillTraitResolver.getInnateSpeciesSpells(
      speciesSlug: 'tiefling',
      subraceSlug: null,
      totalCharacterLevel: 5,
      edition: RulesetEdition.v2024,
    );
    expect(plain.map((s) => s.spellRef.slug),
        result.spells.map((s) => s.spellRef.slug));
  });

  test('resolveTools, resolveArmorProficiencies, resolveWeaponProficiencies, getSpeciesTraits', () {
    final tools = SkillTraitResolver.resolveTools(
      draftTools: const ['Dice Set'],
      classSlug: 'rogue',
      backgroundSlug: 'acolyte',
      subraceSlug: 'hill-dwarf',
      featSlugs: const ['skilled-crafter'],
    );
    expect(tools, containsAll(['Dice Set', "Thieves' Tools", "Calligrapher's Supplies", "Brewer's Supplies", "Smith's Tools"]));

    final armors = SkillTraitResolver.resolveArmorProficiencies(
      classSlug: 'fighter',
      featSlugs: const ['skilled-crafter'],
    );
    expect(armors, ['Light Armor', 'Medium Armor', 'Heavy Armor', 'Shields']);

    final weapons = SkillTraitResolver.resolveWeaponProficiencies(
      classSlug: 'fighter',
      subraceSlug: 'wood-elf',
      featSlugs: const ['skilled-crafter'],
    );
    expect(weapons, containsAll(['Simple Weapons', 'Martial Weapons', 'Longbow', 'Shortsword']));

    final traits = SkillTraitResolver.getSpeciesTraits(
      speciesSlug: 'elf',
      subraceSlug: 'wood-elf',
    );
    expect(traits.baseSpeedFeet, 35);
    expect(traits.darkvisionFeet, 60);

    final dwarfTraits = SkillTraitResolver.getSpeciesTraits(
      speciesSlug: 'dwarf',
      subraceSlug: 'hill-dwarf',
      edition: RulesetEdition.v2014,
    );
    expect(dwarfTraits.hpPerLevelBonus, 1);

    final spell = catalog.findSpell('fire-bolt')!;
    expect(spell.getRules(RulesetEdition.v2014).castingTime, '1 Action');
    expect(spell.getRules(RulesetEdition.v2024).range, '30 ft');
    expect(catalog.findSubclass(
      subclassSlug: 'champion',
      classSlug: 'fighter',
      edition: RulesetEdition.v2024,
    )?.name, 'Champion');
    expect(catalog.findFeatureOption('archery')?.name, 'Archery');
  });

  test('covers fallback backgrounds, innate species spells, and customProperties', () {
    for (final bg in const [
      'criminal',
      'entertainer',
      'folk-hero',
      'guild-artisan',
      'noble',
      'sage',
      'sailor',
      'soldier',
      'urchin',
    ]) {
      final rep = SkillTraitResolver.resolveSkills(
        speciesSlug: 'half-orc',
        backgroundSlug: bg,
        classSlug: 'rogue',
        requestedClassSkills: const {SkillType.stealth},
        compensatoryPicks: const {SkillType.perception},
      );
      expect(rep.resolvedProficiencies, isNotEmpty);
    }

    final drow = SkillTraitResolver.getInnateSpeciesSpells(
      speciesSlug: 'elf',
      subraceSlug: 'drow',
      totalCharacterLevel: 5,
      customProperties: const {
        'additionalSpells': [
          {
            'innate': {
              '_': ['Fire Bolt#c'],
              '3': ['Misty Step'],
            },
            'expanded': {
              's1': ['Bless'],
              's2': ['Aid'],
              's3': ['Revivify'],
              's4': ['Banishment'],
              's5': ['Flame Strike'],
            },
          }
        ],
      },
    );
    expect(drow.map((s) => s.spellRef.slug),
        containsAll(['fire-bolt', 'dancing-lights', 'faerie-fire', 'darkness']));

    final gnome = SkillTraitResolver.getInnateSpeciesSpells(
      speciesSlug: 'gnome',
      subraceSlug: 'forest-gnome',
      totalCharacterLevel: 1,
    );
    expect(gnome.map((s) => s.spellRef.slug), contains('minor-illusion'));

    final customTools = SkillTraitResolver.resolveTools(
      classSlug: 'druid',
      customProperties: const {
        'tools': ['Herbalism Kit', 'Alchemist Supplies'],
      },
    );
    expect(customTools, contains('Alchemist Supplies'));

    final customArmor = SkillTraitResolver.resolveArmorProficiencies(
      customProperties: const {
        'armorProficiencies': ['Medium Armor'],
      },
    );
    expect(customArmor, ['Medium Armor']);

    final customWeapons = SkillTraitResolver.resolveWeaponProficiencies(
      customProperties: const {
        'weaponProficiencies': ['Longsword'],
      },
    );
    expect(customWeapons, ['Longsword']);

    final goliath2024 = SkillTraitResolver.getSpeciesTraits(
      speciesSlug: 'goliath',
      subraceSlug: null,
      edition: RulesetEdition.v2024,
    );
    expect(goliath2024.baseSpeedFeet, 35);
    expect(goliath2024.powerfulBuild, isTrue);

    final woodElfFallback = SkillTraitResolver.getSpeciesTraits(
      speciesSlug: 'unknown-elf',
      subraceSlug: 'wood-elf-unknown',
      edition: RulesetEdition.v2014,
    );
    expect(woodElfFallback.baseSpeedFeet, 35);
  });
}
