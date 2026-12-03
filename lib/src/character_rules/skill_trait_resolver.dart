import 'package:meta/meta.dart';
import 'package:vtt_engine_core/vtt_engine_core.dart';

import '../attributes/dnd5e_attributes.dart';
import '../catalog/dnd5e_catalog.dart';
import '../models/character_models.dart';
import '../models/core_types.dart';
import '../models/feature_grant.dart';
import '../models/spell_monster_equipment.dart';
import '../rules/ruleset_edition.dart';

/// Innate/Racial native spell model for spells granted by species or racial heritage.
@immutable
class InnateSpeciesSpell {
  final EntityReference<Spell> spellRef;
  final int minCharacterLevel;
  final String castingAbility;
  final bool isCantrip;
  final int chargesPerLongRest; // 1 = once per long rest, 0 = at will (cantrip)

  const InnateSpeciesSpell({
    required this.spellRef,
    required this.minCharacterLevel,
    this.castingAbility = 'Charisma',
    this.isCantrip = false,
    this.chargesPerLongRest = 1,
  });
}

/// Diagnostic record for a malformed grant entry skipped during
/// [SkillTraitResolver.getInnateSpeciesSpellsWithDiagnostics].
@immutable
class SkippedSubraceGrant {
  final Map<Object?, Object?> rawGrant;
  final String error;

  const SkippedSubraceGrant({
    required this.rawGrant,
    required this.error,
  });
}

/// Structured collision and allocation report for skills.
@immutable
class SkillCollisionReport {
  final Map<SkillType, String> grantedSkills; // Skill -> Source description
  final List<SkillType> collidingSkills; // Collisions detected
  final int
      compensatoryPicksEarned; // Count of free compensatory selections granted
  final Set<SkillType>
      availableSkillPool; // Unassigned skills eligible for compensatory pick
  final Map<SkillType, SkillProficiencyLevel> resolvedProficiencies;

  const SkillCollisionReport({
    required this.grantedSkills,
    required this.collidingSkills,
    required this.compensatoryPicksEarned,
    required this.availableSkillPool,
    required this.resolvedProficiencies,
  });
}

/// Pure rules engine for resolving skill collisions, compensatory picks, and racial traits.
class SkillTraitResolver {
  SkillTraitResolver._();

  /// Resolves background fixed skills, species fixed skills, and class selections.
  /// When a class skill selection collides with a background/species grant, a compensatory pick is granted.
  static SkillCollisionReport resolveSkills({
    String? speciesSlug,
    String? subraceSlug,
    required String? backgroundSlug,
    required String classSlug,
    required Set<SkillType> requestedClassSkills,
    required Set<SkillType> compensatoryPicks,
    Set<SkillType> speciesBonusSkills = const {},
    RulesetEdition edition = RulesetEdition.v2024,
  }) {
    final catalog = Dnd5eRuleset.catalog;
    final granted = <SkillType, String>{};
    final collisions = <SkillType>[];
    final resolved = <SkillType, SkillProficiencyLevel>{};

    // 1. Ingest Species Fixed & Bonus Skills
    if (speciesSlug != null) {
      final race = catalog.findSpecies(speciesSlug);
      if (race != null) {
        for (final grant in race.grants) {
          if (grant.type == GrantType.bonusSkill) {
            final skillName =
                grant.payload['skill']?.toString() ?? grant.label ?? '';
            final skill = SkillType.tryParse(skillName);
            if (skill != null) {
              granted[skill] = 'Species: ${race.name} ($skillName)';
            }
          }
        }
        for (final k in race.skillProficiencies) {
          final skill = SkillType.tryParse(k);
          if (skill != null) {
            granted[skill] = 'Species: ${race.name}';
          }
        }
      }

      final sSlug = speciesSlug.toLowerCase();
      if (sSlug.contains('elf') && !sSlug.contains('half-elf')) {
        granted[SkillType.perception] = 'Species: Elf (Keen Senses)';
      } else if (sSlug.contains('half-orc') || sSlug.contains('orc')) {
        granted[SkillType.intimidation] = 'Species: Half-Orc (Menacing)';
      }
    }

    // 1b. Ingest Subrace Fixed Skills
    if (subraceSlug != null && subraceSlug.isNotEmpty) {
      final subrace = catalog.findSubrace(subraceSlug);
      if (subrace != null) {
        for (final grant in subrace.grants) {
          if (grant.type == GrantType.bonusSkill) {
            final skillName =
                grant.payload['skill']?.toString() ?? grant.label ?? '';
            final skill = SkillType.tryParse(skillName);
            if (skill != null) {
              _addOrCollide(granted, collisions, skill,
                  'Subrace: ${subrace.name} ($skillName)');
            }
          }
        }
        for (final k in subrace.skillProficiencies) {
          final skill = SkillType.tryParse(k);
          if (skill != null) {
            _addOrCollide(
                granted, collisions, skill, 'Subrace: ${subrace.name}');
          }
        }
      }
    }

    for (final sk in speciesBonusSkills) {
      _addOrCollide(granted, collisions, sk, 'Species: Bonus Skill Choice');
    }

    // 2. Ingest Background Fixed Skills dynamically from library or legacy fallback
    if (backgroundSlug != null) {
      final bg = backgroundSlug.toLowerCase();
      final bgEntity = catalog.findBackground(bg);
      bool resolvedFromLibrary = false;
      if (bgEntity != null && bgEntity.skillProficiencies.isNotEmpty) {
        for (final s in bgEntity.skillProficiencies) {
          final clean = s
              .toLowerCase()
              .replaceAll(' ', '')
              .replaceAll('_', '')
              .replaceAll('-', '');
          for (final st in SkillType.values) {
            if (st.name.toLowerCase() == clean ||
                st.displayName.toLowerCase().replaceAll(' ', '') == clean) {
              _addOrCollide(
                  granted, collisions, st, 'Background: ${bgEntity.name}');
              resolvedFromLibrary = true;
              break;
            }
          }
        }
      }
      if (!resolvedFromLibrary) {
        switch (bg) {
          case 'acolyte':
            _addOrCollide(
                granted, collisions, SkillType.insight, 'Background: Acolyte');
            _addOrCollide(
                granted, collisions, SkillType.religion, 'Background: Acolyte');
          case 'criminal':
          case 'spy':
            _addOrCollide(granted, collisions, SkillType.deception,
                'Background: Criminal');
            _addOrCollide(
                granted, collisions, SkillType.stealth, 'Background: Criminal');
          case 'entertainer':
            _addOrCollide(granted, collisions, SkillType.acrobatics,
                'Background: Entertainer');
            _addOrCollide(granted, collisions, SkillType.performance,
                'Background: Entertainer');
          case 'folk-hero':
          case 'folk_hero':
          case 'guide':
            _addOrCollide(granted, collisions, SkillType.animalHandling,
                'Background: Folk Hero');
            _addOrCollide(granted, collisions, SkillType.survival,
                'Background: Folk Hero');
          case 'guild-artisan':
          case 'guild_artisan':
          case 'merchant':
            _addOrCollide(granted, collisions, SkillType.insight,
                'Background: Guild Artisan');
            _addOrCollide(granted, collisions, SkillType.persuasion,
                'Background: Guild Artisan');
          case 'noble':
            _addOrCollide(
                granted, collisions, SkillType.history, 'Background: Noble');
            _addOrCollide(
                granted, collisions, SkillType.persuasion, 'Background: Noble');
          case 'sage':
            _addOrCollide(
                granted, collisions, SkillType.arcana, 'Background: Sage');
            _addOrCollide(
                granted, collisions, SkillType.history, 'Background: Sage');
          case 'sailor':
            _addOrCollide(
                granted, collisions, SkillType.athletics, 'Background: Sailor');
            _addOrCollide(granted, collisions, SkillType.perception,
                'Background: Sailor');
          case 'soldier':
            _addOrCollide(granted, collisions, SkillType.athletics,
                'Background: Soldier');
            _addOrCollide(granted, collisions, SkillType.intimidation,
                'Background: Soldier');
          case 'urchin':
            _addOrCollide(granted, collisions, SkillType.sleightOfHand,
                'Background: Urchin');
            _addOrCollide(
                granted, collisions, SkillType.stealth, 'Background: Urchin');
        }
      }
    }

    // 3. Process Requested Class Skills & Detect Overlaps
    for (final skill in requestedClassSkills) {
      if (granted.containsKey(skill)) {
        collisions.add(skill);
      } else {
        granted[skill] = 'Class: ${classSlug.toUpperCase()}';
      }
    }

    // 4. Ingest Compensatory Picks
    for (final compSkill in compensatoryPicks) {
      if (!granted.containsKey(compSkill)) {
        granted[compSkill] = 'Compensatory Choice (RAW Fallback)';
      }
    }

    // 5. Populate resolved map
    for (final skill in granted.keys) {
      resolved[skill] = SkillProficiencyLevel.proficient;
    }

    // 6. Compute unassigned available skill pool
    final available =
        SkillType.values.where((s) => !granted.containsKey(s)).toSet();

    return SkillCollisionReport(
      grantedSkills: granted,
      collidingSkills: collisions,
      compensatoryPicksEarned: collisions.length,
      availableSkillPool: available,
      resolvedProficiencies: resolved,
    );
  }

  static void _addOrCollide(
    Map<SkillType, String> granted,
    List<SkillType> collisions,
    SkillType skill,
    String source,
  ) {
    if (granted.containsKey(skill)) {
      collisions.add(skill);
    } else {
      granted[skill] = source;
    }
  }

  /// Calculates dynamic flexible skill bonus count granted by species
  static int getSpeciesBonusSkillCount(
      String? speciesSlug, RulesetEdition edition) {
    if (speciesSlug == null) return 0;
    final slug = speciesSlug.toLowerCase();
    if (slug == 'human' && edition == RulesetEdition.v2024) {
      return 1; // 2024 Human Skillful
    } else if (slug == 'human-variant' || slug == 'human_variant') {
      return 1; // 2014 Variant Human
    } else if (slug == 'half-elf' || slug == 'half_elf') {
      return 2; // Half-Elf Skill Versatility
    } else if (slug == 'custom-lineage' || slug == 'custom_lineage') {
      return 1;
    }
    return 0;
  }

  /// Returns native innate species spells based on character level scaling.
  static List<InnateSpeciesSpell> getInnateSpeciesSpells({
    required String speciesSlug,
    required String? subraceSlug,
    required int totalCharacterLevel,
    RulesetEdition edition = RulesetEdition.v2024,
    EntityReference<DomainEntity>? subraceRef,
    Map<String, dynamic>? customProperties,
  }) {
    return getInnateSpeciesSpellsWithDiagnostics(
      speciesSlug: speciesSlug,
      subraceSlug: subraceSlug,
      totalCharacterLevel: totalCharacterLevel,
      edition: edition,
      subraceRef: subraceRef,
      customProperties: customProperties,
    ).spells;
  }

  /// Returns native innate species spells along with any malformed `subraceRef`
  /// grants that were skipped during deserialization.
  static ({
    List<InnateSpeciesSpell> spells,
    List<SkippedSubraceGrant> skippedGrants,
  }) getInnateSpeciesSpellsWithDiagnostics({
    required String speciesSlug,
    required String? subraceSlug,
    required int totalCharacterLevel,
    RulesetEdition edition = RulesetEdition.v2024,
    EntityReference<DomainEntity>? subraceRef,
    Map<String, dynamic>? customProperties,
  }) {
    final catalog = Dnd5eRuleset.catalog;
    final List<InnateSpeciesSpell> spells = [];
    final List<SkippedSubraceGrant> skippedGrants = [];
    final slug = speciesSlug.toLowerCase();
    final subSlug = subraceSlug?.toLowerCase() ?? '';

    final race = catalog.findSpecies(speciesSlug);
    final subrace = (subraceSlug != null && subraceSlug.isNotEmpty)
        ? (catalog.findSubrace(subraceSlug) ??
            race?.subraces
                .where((s) =>
                    s.slug.toLowerCase() == subSlug ||
                    s.name.toLowerCase() == subSlug)
                .firstOrNull)
        : null;

    void processGrants(
      List<FeatureGrant> grants,
      List<CatalogInnateSpellGrant> catalogGrants,
    ) {
      for (final g in grants) {
        if (g.type == GrantType.bonusSpell) {
          final spellSlug = g.payload['slug']?.toString() ?? '';
          final spellName =
              g.payload['displayName']?.toString() ?? g.label ?? spellSlug;
          final spellFromLib = catalog.findSpell(spellSlug);
          final isCantrip =
              g.payload['isCantrip'] == true || spellFromLib?.level == 0;
          if (spellSlug.isNotEmpty &&
              !spells.any((s) => s.spellRef.slug == spellSlug)) {
            spells.add(InnateSpeciesSpell(
              spellRef: EntityReference<Spell>(
                refType: EntityType.spell,
                slug: spellSlug,
                displayName: spellName,
              ),
              minCharacterLevel: 1,
              isCantrip: isCantrip,
              chargesPerLongRest: isCantrip ? 0 : 1,
            ));
          }
        }
      }

      for (final cg in catalogGrants) {
        final spellFromLib = catalog.findSpell(cg.spellSlug);
        final isCantrip = cg.isCantrip || spellFromLib?.level == 0;
        final finalMinLevel = isCantrip ? 1 : cg.minCharacterLevel;
        if (totalCharacterLevel >= finalMinLevel &&
            !spells.any((s) => s.spellRef.slug == cg.spellSlug)) {
          spells.add(InnateSpeciesSpell(
            spellRef: EntityReference<Spell>(
              refType: EntityType.spell,
              slug: cg.spellSlug,
              displayName: cg.spellName,
            ),
            minCharacterLevel: finalMinLevel,
            isCantrip: isCantrip,
            chargesPerLongRest: isCantrip ? 0 : 1,
          ));
        }
      }
    }

    void processCustomPropsSpells(
      List<FeatureGrant> grants,
      Map<String, dynamic> customProps,
    ) {
      processGrants(grants, const []);

      final rawAddSpells =
          customProps['additionalSpells'] ?? customProps['spells'];
      if (rawAddSpells is List) {
        for (final entry in rawAddSpells) {
          if (entry is Map) {
            for (final sectionKey in [
              'innate',
              'known',
              'prepared',
              'expanded'
            ]) {
              final section = entry[sectionKey];
              if (section is Map) {
                section.forEach((lvlKey, spellList) {
                  int reqLevel = 1;
                  final lvlStr = lvlKey.toString().toLowerCase().trim();
                  if (sectionKey == 'expanded') {
                    if (lvlStr == 's1' || lvlStr == '1' || lvlStr == '_') {
                      reqLevel = 1;
                    } else if (lvlStr == 's2' || lvlStr == '2') {
                      reqLevel = 3;
                    } else if (lvlStr == 's3' || lvlStr == '3') {
                      reqLevel = 5;
                    } else if (lvlStr == 's4' || lvlStr == '4') {
                      reqLevel = 7;
                    } else if (lvlStr == 's5' || lvlStr == '5') {
                      reqLevel = 9;
                    } else {
                      reqLevel = int.tryParse(
                              lvlStr.replaceAll(RegExp(r'[^0-9]'), '')) ??
                          1;
                    }
                  } else {
                    if (lvlStr == '_') {
                      reqLevel = 1;
                    } else {
                      reqLevel = int.tryParse(
                              lvlStr.replaceAll(RegExp(r'[^0-9]'), '')) ??
                          1;
                    }
                  }

                  void addSpellItems(dynamic listOrMap) {
                    if (listOrMap is List) {
                      for (final item in listOrMap) {
                        final str = item.toString().trim();
                        final isCantripRaw = str.contains('#c') ||
                            lvlStr == '_' ||
                            lvlStr == '0' ||
                            lvlStr == 's0';
                        final cleanName =
                            str.replaceAll('#c', '').split('|').first.trim();
                        final cleanSlug = cleanName
                            .toLowerCase()
                            .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
                            .replaceAll(RegExp(r'^-+|-+$'), '');
                        if (cleanSlug.isEmpty) continue;
                        final spellFromLib = catalog.findSpell(cleanSlug);
                        final isCantrip =
                            isCantripRaw || spellFromLib?.level == 0;
                        final finalMinLevel = isCantrip ? 1 : reqLevel;
                        if (totalCharacterLevel >= finalMinLevel &&
                            !spells.any((s) => s.spellRef.slug == cleanSlug)) {
                          spells.add(InnateSpeciesSpell(
                            spellRef: EntityReference<Spell>(
                              refType: EntityType.spell,
                              slug: cleanSlug,
                              displayName: cleanName,
                            ),
                            minCharacterLevel: finalMinLevel,
                            isCantrip: isCantrip,
                            chargesPerLongRest: isCantrip ? 0 : 1,
                          ));
                        }
                      }
                    } else if (listOrMap is Map) {
                      for (final val in listOrMap.values) {
                        addSpellItems(val);
                      }
                    }
                  }

                  addSpellItems(spellList);
                });
              }
            }
          }
        }
      }
    }

    if (race != null) {
      processGrants(race.grants, race.innateSpellGrants);
    }
    if (subrace != null) {
      processGrants(subrace.grants, subrace.innateSpellGrants);
    }
    if (subraceRef != null && subraceRef.customProperties.isNotEmpty) {
      final refGrants = <FeatureGrant>[];
      if (subraceRef.customProperties['grants'] is List) {
        for (final g in subraceRef.customProperties['grants'] as List) {
          if (g is Map) {
            try {
              refGrants.add(FeatureGrant.fromMap(Map<String, dynamic>.from(g)));
            } catch (e) {
              skippedGrants.add(SkippedSubraceGrant(
                rawGrant: Map<Object?, Object?>.from(g),
                error: e.toString(),
              ));
            }
          }
        }
      }
      processCustomPropsSpells(refGrants, subraceRef.customProperties);
    }
    if (customProperties != null && customProperties.isNotEmpty) {
      processCustomPropsSpells(const [], customProperties);
    }

    // Baseline SRD species fallbacks
    // Tiefling
    if (slug.contains('tiefling')) {
      if (!spells.any((s) => s.spellRef.slug == 'thaumaturgy')) {
        spells.add(const InnateSpeciesSpell(
          spellRef: EntityReference<Spell>.empty(
              refType: EntityType.spell,
              slug: 'thaumaturgy',
              displayName: 'Thaumaturgy'),
          minCharacterLevel: 1,
          isCantrip: true,
          chargesPerLongRest: 0,
        ));
      }
      if (totalCharacterLevel >= 3 &&
          !spells.any((s) => s.spellRef.slug == 'hellish-rebuke')) {
        spells.add(const InnateSpeciesSpell(
          spellRef: EntityReference<Spell>.empty(
              refType: EntityType.spell,
              slug: 'hellish-rebuke',
              displayName: 'Hellish Rebuke'),
          minCharacterLevel: 3,
          chargesPerLongRest: 1,
        ));
      }
      if (totalCharacterLevel >= 5 &&
          !spells.any((s) => s.spellRef.slug == 'darkness')) {
        spells.add(const InnateSpeciesSpell(
          spellRef: EntityReference<Spell>.empty(
              refType: EntityType.spell,
              slug: 'darkness',
              displayName: 'Darkness'),
          minCharacterLevel: 5,
          chargesPerLongRest: 1,
        ));
      }
    }

    // Drow / Dark Elf
    if (subSlug.contains('drow') || slug.contains('drow')) {
      if (!spells.any((s) => s.spellRef.slug == 'dancing-lights')) {
        spells.add(const InnateSpeciesSpell(
          spellRef: EntityReference<Spell>.empty(
              refType: EntityType.spell,
              slug: 'dancing-lights',
              displayName: 'Dancing Lights'),
          minCharacterLevel: 1,
          isCantrip: true,
          chargesPerLongRest: 0,
        ));
      }
      if (totalCharacterLevel >= 3 &&
          !spells.any((s) => s.spellRef.slug == 'faerie-fire')) {
        spells.add(const InnateSpeciesSpell(
          spellRef: EntityReference<Spell>.empty(
              refType: EntityType.spell,
              slug: 'faerie-fire',
              displayName: 'Faerie Fire'),
          minCharacterLevel: 3,
          chargesPerLongRest: 1,
        ));
      }
      if (totalCharacterLevel >= 5 &&
          !spells.any((s) => s.spellRef.slug == 'darkness')) {
        spells.add(const InnateSpeciesSpell(
          spellRef: EntityReference<Spell>.empty(
              refType: EntityType.spell,
              slug: 'darkness',
              displayName: 'Darkness'),
          minCharacterLevel: 5,
          chargesPerLongRest: 1,
        ));
      }
    }

    // Forest Gnome
    if (subSlug.contains('forest') && slug.contains('gnome')) {
      if (!spells.any((s) => s.spellRef.slug == 'minor-illusion')) {
        spells.add(const InnateSpeciesSpell(
          spellRef: EntityReference<Spell>.empty(
              refType: EntityType.spell,
              slug: 'minor-illusion',
              displayName: 'Minor Illusion'),
          minCharacterLevel: 1,
          isCantrip: true,
          chargesPerLongRest: 0,
        ));
      }
    }

    return (spells: spells, skippedGrants: skippedGrants);
  }

  /// Resolves and aggregates tool proficiencies across class, species/subrace, background, and feats.
  static List<String> resolveTools({
    List<String> draftTools = const [],
    String? classSlug,
    String? speciesSlug,
    String? subraceSlug,
    String? backgroundSlug,
    List<String> featSlugs = const [],
    Map<String, dynamic>? customProperties,
  }) {
    final catalog = Dnd5eRuleset.catalog;
    final tools = <String>{};
    for (final t in draftTools) {
      if (t.trim().isNotEmpty) tools.add(t.trim());
    }

    final cl = classSlug?.toLowerCase().trim();
    if (cl == 'rogue') {
      if (!tools.any((t) => t.toLowerCase().contains('thieves'))) {
        tools.add('Thieves\' Tools');
      }
    } else if (cl == 'druid') {
      if (!tools.any((t) => t.toLowerCase().contains('herbalism'))) {
        tools.add('Herbalism Kit');
      }
    }

    if (customProperties != null) {
      final dynamicTools = customProperties['tools'] ??
          customProperties['startingTools'] ??
          (customProperties['startingProficiencies'] is Map
              ? customProperties['startingProficiencies']['tools']
              : null);
      if (dynamicTools is List) {
        for (final t in dynamicTools) {
          final tStr = t.toString().trim();
          if (tStr.isNotEmpty &&
              !tools.any((x) => x.toLowerCase() == tStr.toLowerCase())) {
            tools.add(tStr);
          }
        }
      }
    }

    if (backgroundSlug != null && backgroundSlug.isNotEmpty) {
      final bg = catalog.findBackground(backgroundSlug);
      if (bg != null) {
        for (final bt in bg.toolProficiencies) {
          if (!tools.any((t) => t.toLowerCase() == bt.toLowerCase())) {
            tools.add(bt);
          }
        }
      }
    }

    if (speciesSlug != null && speciesSlug.isNotEmpty) {
      final sp = catalog.findSpecies(speciesSlug);
      if (sp != null) {
        for (final g in sp.grants) {
          if (g.type == GrantType.proficiency &&
              g.payload['proficiency'] != null) {
            final prof = g.payload['proficiency'].toString();
            if (_isToolProficiency(prof) &&
                !tools.any((t) => t.toLowerCase() == prof.toLowerCase())) {
              tools.add(prof);
            }
          }
        }
      }
    }

    if (subraceSlug != null && subraceSlug.isNotEmpty) {
      final sub = catalog.findSubrace(subraceSlug);
      if (sub != null) {
        for (final g in sub.grants) {
          if (g.type == GrantType.proficiency &&
              g.payload['proficiency'] != null) {
            final prof = g.payload['proficiency'].toString();
            if (_isToolProficiency(prof) &&
                !tools.any((t) => t.toLowerCase() == prof.toLowerCase())) {
              tools.add(prof);
            }
          }
        }
      }
    }

    // Feat Tool Proficiencies
    for (final fSlug in featSlugs) {
      final feat = catalog.findFeat(fSlug);
      if (feat != null) {
        for (final g in feat.grants) {
          if (g.type == GrantType.bonusTool && g.payload['tool'] != null) {
            final tName = g.payload['tool'].toString().trim();
            if (tName.isNotEmpty &&
                !tools.any((t) => t.toLowerCase() == tName.toLowerCase())) {
              tools.add(tName);
            }
          } else if (g.type == GrantType.proficiency &&
              g.payload['proficiency'] != null) {
            final pName = g.payload['proficiency'].toString().trim();
            if (_isToolProficiency(pName) &&
                !tools.any((t) => t.toLowerCase() == pName.toLowerCase())) {
              tools.add(pName);
            }
          }
        }
        for (final tStr in feat.toolProficiencies) {
          if (tStr.trim().isNotEmpty &&
              !tools.any(
                  (existing) => existing.toLowerCase() == tStr.trim().toLowerCase())) {
            tools.add(tStr.trim());
          }
        }
      }
    }

    return tools.toList();
  }

  static bool _isToolProficiency(String name) {
    final lower = name.toLowerCase().trim();
    return lower.contains('tool') ||
        lower.contains('kit') ||
        lower.contains('supplies') ||
        lower.contains('utensil') ||
        lower.contains('instrument') ||
        lower.contains('set') ||
        lower.contains('vehicle');
  }

  /// Resolves and aggregates armor proficiencies across class, species/subrace, feats, and custom properties.
  static List<String> resolveArmorProficiencies({
    String? classSlug,
    String? speciesSlug,
    String? subraceSlug,
    List<String> featSlugs = const [],
    Map<String, dynamic>? customProperties,
  }) {
    final catalog = Dnd5eRuleset.catalog;
    final armors = <String>{};

    // 1. Class
    if (classSlug != null && classSlug.isNotEmpty) {
      final cls = catalog.findClassDetails(classSlug);
      if (cls != null) {
        for (final a in cls.armorProficiencies) {
          armors.add(_normalizeArmor(a));
        }
      }
    }

    // 2. Species / Subrace
    void extractFromGrants(List<FeatureGrant> grants) {
      for (final g in grants) {
        if (g.type == GrantType.proficiency &&
            g.payload['proficiency'] != null) {
          final p = g.payload['proficiency'].toString();
          if (_isArmorProficiency(p)) {
            armors.add(_normalizeArmor(p));
          }
        }
      }
    }

    if (speciesSlug != null && speciesSlug.isNotEmpty) {
      final sp = catalog.findSpecies(speciesSlug);
      if (sp != null) extractFromGrants(sp.grants);
    }
    if (subraceSlug != null && subraceSlug.isNotEmpty) {
      final sub = catalog.findSubrace(subraceSlug);
      if (sub != null) extractFromGrants(sub.grants);
    }

    // 3. Feats
    for (final fSlug in featSlugs) {
      final feat = catalog.findFeat(fSlug);
      if (feat != null) {
        extractFromGrants(feat.grants);
        for (final a in feat.armorProficiencies) {
          if (a.trim().isNotEmpty) {
            armors.add(_normalizeArmor(a.trim()));
          }
        }
      }
    }

    // 4. Custom Properties
    if (customProperties != null &&
        customProperties['armorProficiencies'] is List) {
      for (final a in customProperties['armorProficiencies'] as List) {
        armors.add(_normalizeArmor(a.toString()));
      }
    }

    // Canonical ordering: Light Armor, Medium Armor, Heavy Armor, Shields, then others
    const order = ['Light Armor', 'Medium Armor', 'Heavy Armor', 'Shields'];
    final sorted = armors.toList()
      ..sort((a, b) {
        final idxA = order.indexOf(a);
        final idxB = order.indexOf(b);
        if (idxA != -1 && idxB != -1) return idxA.compareTo(idxB);
        if (idxA != -1) return -1;
        if (idxB != -1) return 1;
        return a.compareTo(b);
      });

    return sorted;
  }

  static bool _isArmorProficiency(String name) {
    final lower = name.toLowerCase().trim();
    return lower.contains('armor') || lower.contains('shield');
  }

  static String _normalizeArmor(String name) {
    final lower = name.toLowerCase().trim();
    return switch (lower) {
      'light' || 'light armor' => 'Light Armor',
      'medium' || 'medium armor' => 'Medium Armor',
      'heavy' || 'heavy armor' => 'Heavy Armor',
      'shield' || 'shields' => 'Shields',
      _ => name.trim(),
    };
  }

  /// Resolves and aggregates weapon proficiencies across class, species/subrace, feats, and custom properties.
  static List<String> resolveWeaponProficiencies({
    String? classSlug,
    String? speciesSlug,
    String? subraceSlug,
    List<String> featSlugs = const [],
    Map<String, dynamic>? customProperties,
  }) {
    final catalog = Dnd5eRuleset.catalog;
    final weapons = <String>{};

    // 1. Class
    if (classSlug != null && classSlug.isNotEmpty) {
      final cls = catalog.findClassDetails(classSlug);
      if (cls != null) {
        for (final w in cls.weaponProficiencies) {
          weapons.add(_normalizeWeapon(w));
        }
      }
    }

    // 2. Species / Subrace
    void extractFromGrants(List<FeatureGrant> grants) {
      for (final g in grants) {
        if (g.type == GrantType.proficiency &&
            g.payload['proficiency'] != null) {
          final p = g.payload['proficiency'].toString();
          if (!_isArmorProficiency(p) && !_isToolProficiency(p)) {
            weapons.add(_normalizeWeapon(p));
          }
        }
      }
    }

    if (speciesSlug != null && speciesSlug.isNotEmpty) {
      final sp = catalog.findSpecies(speciesSlug);
      if (sp != null) extractFromGrants(sp.grants);
    }
    if (subraceSlug != null && subraceSlug.isNotEmpty) {
      final sub = catalog.findSubrace(subraceSlug);
      if (sub != null) extractFromGrants(sub.grants);
    }

    // 3. Feats
    for (final fSlug in featSlugs) {
      final feat = catalog.findFeat(fSlug);
      if (feat != null) {
        extractFromGrants(feat.grants);
        for (final w in feat.weaponProficiencies) {
          if (w.trim().isNotEmpty) {
            weapons.add(_normalizeWeapon(w.trim()));
          }
        }
      }
    }

    // 4. Custom Properties
    if (customProperties != null &&
        customProperties['weaponProficiencies'] is List) {
      for (final w in customProperties['weaponProficiencies'] as List) {
        weapons.add(_normalizeWeapon(w.toString()));
      }
    }

    return weapons.toList()..sort();
  }

  static String _normalizeWeapon(String name) {
    final lower = name.toLowerCase().trim();
    return switch (lower) {
      'simple' || 'simple weapon' || 'simple weapons' => 'Simple Weapons',
      'martial' || 'martial weapon' || 'martial weapons' => 'Martial Weapons',
      _ => name.trim(),
    };
  }

  /// Derives native physical and sensory traits from species
  static ({
    int? baseSpeedFeet,
    int darkvisionFeet,
    int hpPerLevelBonus,
    bool powerfulBuild
  }) getSpeciesTraits({
    required String speciesSlug,
    required String? subraceSlug,
    RulesetEdition edition = RulesetEdition.v2024,
  }) {
    final catalog = Dnd5eRuleset.catalog;
    final slug = speciesSlug.toLowerCase();
    final subSlug = subraceSlug?.toLowerCase() ?? '';

    final race = catalog.findSpecies(speciesSlug);
    final subrace = subraceSlug != null && subraceSlug.isNotEmpty
        ? catalog.findSubrace(subraceSlug)
        : null;

    int? speed = 30;
    int darkvision = 0;
    int hpBonus = 0;
    bool powerfulBuild = false;

    // Speed calculation: subrace overrides or fallback to race
    if (subrace?.speed != null && subrace!.speed!.isNotEmpty) {
      final parsedSubSpeed = int.tryParse(
          RegExp(r'\d+').firstMatch(subrace.speed!)?.group(0) ?? '');
      if (parsedSubSpeed != null && parsedSubSpeed > 0) {
        speed = parsedSubSpeed;
      }
    } else if (race != null) {
      final parsedSpeed =
          int.tryParse(RegExp(r'\d+').firstMatch(race.speed)?.group(0) ?? '');
      if (parsedSpeed != null && parsedSpeed > 0) {
        speed = parsedSpeed;
      }
    } else if (subSlug.contains('wood') || subSlug.contains('wood-elf')) {
      speed = 35;
    } else if (slug == 'goliath') {
      speed = edition == RulesetEdition.v2024 ? 35 : 30;
    } else if (edition == RulesetEdition.v2014 &&
        (slug == 'dwarf' || slug == 'gnome' || slug == 'halfling')) {
      speed = 25;
    }

    // Darkvision: subrace overrides or race setting
    if (subrace?.darkvision != null && subrace!.darkvision! > 0) {
      darkvision = subrace.darkvision!;
    } else if (race != null && race.hasDarkvision) {
      darkvision = race.darkvisionFeet ?? 60;
    } else if (slug.contains('elf') ||
        slug.contains('dwarf') ||
        slug.contains('gnome') ||
        slug.contains('half-orc') ||
        slug.contains('tiefling')) {
      darkvision =
          (subSlug.contains('drow') || slug.contains('drow')) ? 120 : 60;
    }

    // Powerful build
    if (race?.traitsMarkdown.toLowerCase().contains('powerful build') == true ||
        subrace?.traitsMarkdown.toLowerCase().contains('powerful build') ==
            true ||
        slug == 'goliath') {
      powerfulBuild = true;
    }

    // Dwarven Toughness / HP bonus
    if (subrace?.traitsMarkdown.toLowerCase().contains('dwarven toughness') ==
            true ||
        subrace?.traitsMarkdown
                .toLowerCase()
                .contains('hit point maximum increases by 1') ==
            true ||
        (slug.contains('dwarf') &&
            (edition == RulesetEdition.v2024 || subSlug.contains('hill')))) {
      hpBonus = 1;
    }

    return (
      baseSpeedFeet: speed,
      darkvisionFeet: darkvision,
      hpPerLevelBonus: hpBonus,
      powerfulBuild: powerfulBuild,
    );
  }
}
