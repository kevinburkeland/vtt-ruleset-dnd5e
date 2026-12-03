import 'package:meta/meta.dart';
import 'package:vtt_engine_core/vtt_engine_core.dart';

import '../attributes/dnd_5e_rules_engine.dart';
import '../catalog/dnd5e_catalog.dart';
import '../models/character_models.dart';
import '../models/core_types.dart';
import '../models/spell_monster_equipment.dart';
import '../progression/character_progression_engine.dart';
import '../rules/ruleset_edition.dart';
import 'skill_trait_resolver.dart';

/// Request bundle for creating a new D&D 5e character.
@immutable
class CharacterCreationRequest {
  final String characterName;
  final RulesetVersion ruleset;
  final RulesetEdition? rulesEdition;
  final EntityReference<DomainEntity> speciesRef; // 2014 Race or 2024 Species
  final EntityReference<DomainEntity>? subraceRef;
  final EntityReference<DomainEntity>? backgroundRef;
  final EntityReference<DomainEntity>? startingClassRef;
  final String startingClassSlug;
  final String startingClassDisplayName;
  final String startingClassHitDie; // e.g. "d8", "d10"
  final AbilityScores baseScores;
  final AbilityScores bonusScores; // From 2014 Race or 2024 Background
  final AbilityScores speciesBonusScores;
  final AbilityScores backgroundBonusScores;
  final Map<SkillType, SkillProficiencyLevel> skillProficiencies;
  final Set<AbilityType> savingThrowProficiencies;
  final List<String> toolProficiencies;
  final List<String> languages;
  final List<StartingEquipmentItemRequest> startingEquipment;
  final bool takesStartingWealth;
  final PartyPurse startingPurse;
  final List<EntityReference<Spell>> cantrips;
  final List<EntityReference<Spell>> spellsKnown;
  final List<EntityReference<Spell>> spellsPrepared;
  final List<EntityReference<DomainEntity>> originFeats;
  final int? baseSpeedFeet;
  final EntityReference<DomainEntity>? startingSubclassRef;
  final Map<String, List<String>> selectedFeatureOptions;

  const CharacterCreationRequest({
    required this.characterName,
    this.ruleset = RulesetVersion.v2024,
    this.rulesEdition,
    required this.speciesRef,
    this.subraceRef,
    this.backgroundRef,
    this.startingClassRef,
    required this.startingClassSlug,
    required this.startingClassDisplayName,
    required this.startingClassHitDie,
    required this.baseScores,
    required this.bonusScores,
    this.speciesBonusScores = const AbilityScores.zero(),
    this.backgroundBonusScores = const AbilityScores.zero(),
    this.skillProficiencies = const {},
    this.savingThrowProficiencies = const {},
    this.toolProficiencies = const [],
    required this.languages,
    this.startingEquipment = const [],
    this.takesStartingWealth = false,
    this.startingPurse = const PartyPurse.empty(),
    this.cantrips = const [],
    this.spellsKnown = const [],
    this.spellsPrepared = const [],
    this.originFeats = const [],
    required this.baseSpeedFeet,
    this.startingSubclassRef,
    this.selectedFeatureOptions = const {},
  });

  RulesetEdition get effectiveEdition =>
      rulesEdition ??
      (ruleset == RulesetVersion.v2014
          ? RulesetEdition.v2014
          : RulesetEdition.v2024);
}

/// Result of [Dnd5eCharacterFactory.createWithDiagnostics], pairing the
/// compiled [Character] with any non-fatal skipped subrace grants.
@immutable
class CharacterCreationResult {
  final Character character;
  final List<SkippedSubraceGrant> skippedSubraceGrants;

  const CharacterCreationResult({
    required this.character,
    this.skippedSubraceGrants = const [],
  });
}

/// Factory producing validated [Character] entities conforming to SRD 2014 / 2024 specifications.
class Dnd5eCharacterFactory {
  Dnd5eCharacterFactory._();

  /// Compiles a fully validated [Character] from [request].
  static Character create(CharacterCreationRequest request) =>
      createWithDiagnostics(request).character;

  /// Compiles a [Character] and returns any skipped subrace grant diagnostics.
  static CharacterCreationResult createWithDiagnostics(
    CharacterCreationRequest request,
  ) {
    final edition = request.effectiveEdition;
    final cleanHitDie = request.startingClassHitDie.replaceAll('d', '').trim();
    final hitDieSides = int.tryParse(cleanHitDie) ?? 8;

    final resolvedBg = request.backgroundRef != null
        ? Dnd5eRuleset.catalog.findBackground(request.backgroundRef!.slug)
        : null;

    // Resolve 2014 / 2024 Background ASIs if bonusScores not already populated.
    AbilityScores finalBonusScores = request.bonusScores;
    if (edition == RulesetEdition.v2014) {
      if (finalBonusScores == const AbilityScores.zero() &&
          request.speciesBonusScores != const AbilityScores.zero()) {
        finalBonusScores = request.speciesBonusScores;
      }
    } else if (edition == RulesetEdition.v2024) {
      if (finalBonusScores == const AbilityScores.zero() &&
          request.backgroundBonusScores != const AbilityScores.zero()) {
        finalBonusScores = request.backgroundBonusScores;
      }
      if (finalBonusScores == const AbilityScores.zero() &&
          request.backgroundRef != null) {
        final bgAbilities = request.backgroundRef!.customProperties['abilities'];
        if (bgAbilities is Map) {
          finalBonusScores = AbilityScores(
            strength: (bgAbilities['str'] as num?)?.toInt() ?? 0,
            dexterity: (bgAbilities['dex'] as num?)?.toInt() ?? 0,
            constitution: (bgAbilities['con'] as num?)?.toInt() ?? 0,
            intelligence: (bgAbilities['int'] as num?)?.toInt() ?? 0,
            wisdom: (bgAbilities['wis'] as num?)?.toInt() ?? 0,
            charisma: (bgAbilities['cha'] as num?)?.toInt() ?? 0,
          );
        }
      }
    }

    final totalCon =
        request.baseScores.constitution + finalBonusScores.constitution;
    final conMod = totalCon.dndModifier;
    final startingHp = hitDieSides + conMod;

    // Convert starting equipment requests into InventoryItemInstances.
    final inventory = <InventoryItemInstance>[];
    int instanceCounter = 1;
    for (final equipReq in request.startingEquipment) {
      final instanceId = 'item-inst-$instanceCounter-${equipReq.itemRef.slug}';
      instanceCounter++;

      inventory.add(InventoryItemInstance(
        instanceId: instanceId,
        itemRef: equipReq.itemRef,
        quantity: equipReq.quantity,
        isEquipped: equipReq.equipImmediately,
        equippedSlot: equipReq.equipImmediately ? equipReq.defaultSlot : null,
        isAttuned: false,
        requiresAttunement: equipReq.requiresAttunement,
      ));
    }

    // Ingest background starting equipment if present (unless taking wealth).
    final bgEquip = !request.takesStartingWealth
        ? (request.backgroundRef?.customProperties['startingEquipment'] ??
            (edition == RulesetEdition.v2014
                ? (resolvedBg?.startingEquipment.isNotEmpty == true
                    ? resolvedBg!.startingEquipment
                    : null)
                : null))
        : null;
    if (bgEquip is List) {
      for (final item in bgEquip) {
        String itemName = '';
        if (item is String) {
          itemName = item;
        } else if (item is Map) {
          itemName =
              (item['item'] ?? item['name'] ?? item['slug'] ?? '').toString();
        }
        if (itemName.isNotEmpty) {
          final slug = _slugify(itemName);
          final alreadyPresent =
              inventory.any((inv) => inv.itemRef.slug == slug);
          if (!alreadyPresent) {
            final instanceId = 'item-inst-$instanceCounter-$slug';
            instanceCounter++;
            inventory.add(InventoryItemInstance(
              instanceId: instanceId,
              itemRef: EntityReference<DomainEntity>(
                refType: EntityType.equipment,
                slug: slug,
                displayName: itemName,
              ),
              quantity: 1,
              isEquipped: false,
              requiresAttunement: false,
            ));
          }
        }
      }
    }

    // Merge skills: request.skillProficiencies + background skills.
    final compiledSkills =
        Map<SkillType, SkillProficiencyLevel>.from(request.skillProficiencies);
    if (request.backgroundRef != null) {
      for (final skill in request.backgroundRef!.grantedSkills) {
        if (skill is SkillType &&
            (!compiledSkills.containsKey(skill) ||
                compiledSkills[skill] == SkillProficiencyLevel.none)) {
          compiledSkills[skill] = SkillProficiencyLevel.proficient;
        }
      }
      final bgSkillsRaw =
          request.backgroundRef!.customProperties['skillProficiencies'] ??
              request.backgroundRef!.customProperties['skills'] ??
              resolvedBg?.skillProficiencies;
      if (bgSkillsRaw is List) {
        for (final s in bgSkillsRaw) {
          final sName = s
              .toString()
              .toLowerCase()
              .trim()
              .replaceAll(' ', '')
              .replaceAll('-', '');
          for (final st in SkillType.values) {
            if (st.name.toLowerCase() == sName) {
              if (!compiledSkills.containsKey(st) ||
                  compiledSkills[st] == SkillProficiencyLevel.none) {
                compiledSkills[st] = SkillProficiencyLevel.proficient;
              }
            }
          }
        }
      }
    }

    final classRef = request.startingClassRef ??
        EntityReference<DomainEntity>(
          refType: EntityType.classDefinition,
          slug: request.startingClassSlug,
          displayName: request.startingClassDisplayName,
        );

    final startingClassProgression = ClassLevelProgression(
      classRef: classRef,
      subclassRef: request.startingSubclassRef,
      level: 1,
      hitDie: request.startingClassHitDie,
      hitPointsRolled: const [],
      isStartingClass: true,
      selectedFeatureOptions: request.selectedFeatureOptions,
    );

    final progression = CharacterProgression(
      classes: [startingClassProgression],
      experiencePoints: 0,
    );

    final currentHitDice = <String, int>{
      request.startingClassHitDie: 1,
    };

    final startingSpellSlots = CharacterProgressionEngine.computeSpellSlots(
      progression.classes,
      edition: edition,
    );

    final speciesTraits = SkillTraitResolver.getSpeciesTraits(
      speciesSlug: request.speciesRef.slug,
      subraceSlug: request.subraceRef?.slug,
      edition: edition,
    );

    final feats = List<EntityReference<DomainEntity>>.from(request.originFeats);
    final customProps = <String, dynamic>{
      if (request.subraceRef != null) 'subrace': request.subraceRef!.toMap(),
      if (request.subraceRef != null)
        'subspecies': request.subraceRef!.displayName,
    };

    if (edition == RulesetEdition.v2014 && request.backgroundRef != null) {
      final featureName = resolvedBg?.feature2014Name ??
          request.backgroundRef!.customProperties['backgroundFeature']
              ?.toString();
      final featureDesc = resolvedBg?.feature2014Description ??
          request.backgroundRef!.customProperties['backgroundFeatureDescription']
              ?.toString() ??
          '';
      if (featureName != null) {
        customProps['backgroundFeature'] = featureName;
        customProps['backgroundFeatureDescription'] = featureDesc;
      }
    }

    final featSlugs = request.originFeats.map((f) => f.slug).toList();
    final compiledTools = SkillTraitResolver.resolveTools(
      draftTools: request.toolProficiencies,
      classSlug: classRef.slug,
      speciesSlug: request.speciesRef.slug,
      subraceSlug: request.subraceRef?.slug,
      backgroundSlug: request.backgroundRef?.slug,
      featSlugs: featSlugs,
      customProperties: request.speciesRef.customProperties,
    );

    final compiledArmor = SkillTraitResolver.resolveArmorProficiencies(
      classSlug: classRef.slug,
      speciesSlug: request.speciesRef.slug,
      subraceSlug: request.subraceRef?.slug,
      featSlugs: featSlugs,
    );
    if (compiledArmor.isNotEmpty) {
      customProps['armorProficiencies'] = compiledArmor;
    }

    final compiledWeapons = SkillTraitResolver.resolveWeaponProficiencies(
      classSlug: classRef.slug,
      speciesSlug: request.speciesRef.slug,
      subraceSlug: request.subraceRef?.slug,
      featSlugs: featSlugs,
    );
    if (compiledWeapons.isNotEmpty) {
      customProps['weaponProficiencies'] = compiledWeapons;
    }

    final compiledCantrips = List<EntityReference<Spell>>.from(request.cantrips);
    final compiledSpellsKnown =
        List<EntityReference<Spell>>.from(request.spellsKnown);

    final innateResult =
        SkillTraitResolver.getInnateSpeciesSpellsWithDiagnostics(
      speciesSlug: request.speciesRef.slug,
      subraceSlug: request.subraceRef?.slug,
      totalCharacterLevel: 1,
      edition: edition,
      subraceRef: request.subraceRef,
      customProperties: request.speciesRef.customProperties,
    );
    for (final isp in innateResult.spells) {
      if (isp.isCantrip) {
        if (!compiledCantrips.any((c) => c.slug == isp.spellRef.slug)) {
          compiledCantrips.add(isp.spellRef);
        }
      } else {
        if (!compiledSpellsKnown.any((s) => s.slug == isp.spellRef.slug)) {
          compiledSpellsKnown.add(isp.spellRef);
        }
      }
    }

    final character = Character(
      id: EntityId(
        slug: _slugify(request.characterName),
        ruleset: request.ruleset,
      ),
      name: request.characterName,
      speciesRef: request.speciesRef,
      backgroundRef: request.backgroundRef,
      progression: progression,
      baseScores: request.baseScores,
      bonusScores: finalBonusScores,
      traitProficiencies:
          compiledSkills.map((k, v) => MapEntry(k.name, v.multiplier)),
      savingThrowProficiencies:
          AttributeKeySet.from(request.savingThrowProficiencies),
      toolProficiencies: compiledTools,
      languages: request.languages,
      inventory: inventory,
      purse: request.startingPurse,
      cantrips: compiledCantrips,
      spellsKnown: compiledSpellsKnown,
      spellsPrepared: request.spellsPrepared,
      feats: feats,
      resources: CharacterResourcePool(
        currentHp: startingHp + speciesTraits.hpPerLevelBonus,
        tempHp: 0,
        currentHitDice: currentHitDice,
        spellSlots: startingSpellSlots,
      ),
      maxAttunementSlots: 3,
      // Null request speed falls back to the species base speed.
      baseSpeedFeet: request.baseSpeedFeet ?? speciesTraits.baseSpeedFeet,
      rulesEdition: edition,
      customProperties: customProps,
    );

    return CharacterCreationResult(
      character: character,
      skippedSubraceGrants: innateResult.skippedGrants,
    );
  }

  /// Standard 5e Point Buy costs for attributes between 8 and 15.
  static const Map<int, int> pointBuyCostTable = {
    8: 0,
    9: 1,
    10: 2,
    11: 3,
    12: 4,
    13: 5,
    14: 7,
    15: 9,
  };

  /// Validates point buy allocation within standard 27 points budget.
  static bool validatePointBuy(AbilityScores scores, {int maxPoints = 27}) {
    int totalCost = 0;
    for (final ability in AbilityType.values) {
      final score = scores.getScore(ability);
      if (score < 8 || score > 15) return false;
      totalCost += pointBuyCostTable[score] ?? 999;
    }
    return totalCost <= maxPoints;
  }

  /// Calculates total point buy points consumed by an ability array.
  static int calculatePointBuyCost(AbilityScores scores) {
    int totalCost = 0;
    for (final ability in AbilityType.values) {
      final score = scores.getScore(ability);
      totalCost += pointBuyCostTable[score] ?? 0;
    }
    return totalCost;
  }

  static String _slugify(String name) {
    return name
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
  }
}
