import 'package:meta/meta.dart';
import 'package:vtt_engine_core/vtt_engine_core.dart';
import '../models/feature_grant.dart';
import '../models/monster_stat_block.dart';
import '../rules/ruleset_edition.dart';

/// Typed view of a feat returned by [Dnd5eCatalog.findFeat], holding only the
/// fields read by the ruleset evaluation and trait resolution engines.
@immutable
class CatalogFeat {
  final List<FeatureGrant> grants;
  final List<String> toolProficiencies;
  final List<String> armorProficiencies;
  final List<String> weaponProficiencies;

  const CatalogFeat({
    this.grants = const [],
    this.toolProficiencies = const [],
    this.armorProficiencies = const [],
    this.weaponProficiencies = const [],
  });
}

/// Typed view of an innate spell entry extracted from species/subrace
/// `additionalSpells` / `spells` structures.
@immutable
class CatalogInnateSpellGrant {
  final String spellSlug;
  final String spellName;
  final int minCharacterLevel;
  final bool isCantrip;

  const CatalogInnateSpellGrant({
    required this.spellSlug,
    required this.spellName,
    required this.minCharacterLevel,
    required this.isCantrip,
  });
}

/// Typed view of a subrace returned by [Dnd5eCatalog.findSubrace].
@immutable
class CatalogSubrace {
  final String slug;
  final String name;
  final String? speed;
  final int? darkvision;
  final String traitsMarkdown;
  final List<FeatureGrant> grants;
  final List<String> skillProficiencies;
  final List<CatalogInnateSpellGrant> innateSpellGrants;

  const CatalogSubrace({
    required this.slug,
    required this.name,
    this.speed,
    this.darkvision,
    this.traitsMarkdown = '',
    this.grants = const [],
    this.skillProficiencies = const [],
    this.innateSpellGrants = const [],
  });
}

/// Typed view of a species returned by [Dnd5eCatalog.findSpecies].
@immutable
class CatalogSpecies {
  final String slug;
  final String name;
  final String speed;
  final String traitsMarkdown;
  final bool hasDarkvision;
  final int? darkvisionFeet;
  final List<FeatureGrant> grants;
  final List<String> skillProficiencies;
  final List<CatalogInnateSpellGrant> innateSpellGrants;
  final List<CatalogSubrace> subraces;

  const CatalogSpecies({
    required this.slug,
    required this.name,
    required this.speed,
    this.traitsMarkdown = '',
    this.hasDarkvision = false,
    this.darkvisionFeet,
    this.grants = const [],
    this.skillProficiencies = const [],
    this.innateSpellGrants = const [],
    this.subraces = const [],
  });
}

/// Typed view of a background returned by [Dnd5eCatalog.findBackground].
@immutable
class CatalogBackground {
  final String slug;
  final String name;
  final List<String> skillProficiencies;
  final List<String> toolProficiencies;
  final List<String> startingEquipment;
  final String? feature2014Name;
  final String? feature2014Description;

  const CatalogBackground({
    required this.slug,
    required this.name,
    this.skillProficiencies = const [],
    this.toolProficiencies = const [],
    this.startingEquipment = const [],
    this.feature2014Name,
    this.feature2014Description,
  });
}

/// Typed view of a class returned by [Dnd5eCatalog.findClassDetails].
@immutable
class CatalogClassDetails {
  final String slug;
  final String name;
  final List<String> armorProficiencies;
  final List<String> weaponProficiencies;
  final String featuresMarkdown;
  final String? rawJsonEncoded;

  const CatalogClassDetails({
    required this.slug,
    required this.name,
    this.armorProficiencies = const [],
    this.weaponProficiencies = const [],
    this.featuresMarkdown = '',
    this.rawJsonEncoded,
  });
}

/// Typed view of a subclass returned by [Dnd5eCatalog.findSubclass].
@immutable
class CatalogSubclass {
  final String slug;
  final String name;
  final String featuresMarkdown;
  final String? rawJsonEncoded;

  const CatalogSubclass({
    required this.slug,
    required this.name,
    this.featuresMarkdown = '',
    this.rawJsonEncoded,
  });
}

/// Typed view of a feature option returned by [Dnd5eCatalog.findFeatureOption].
@immutable
class CatalogFeatureOption {
  final String id;
  final String name;
  final String descriptionMarkdown;

  const CatalogFeatureOption({
    required this.id,
    required this.name,
    this.descriptionMarkdown = '',
  });
}

/// Typed edition rules view for [CatalogSpell].
@immutable
class CatalogSpellRules {
  final String castingTime;
  final String? rollFormula;
  final String? damageOrHealType;
  final String range;
  final List<String> description;
  final String? saveAbility;
  final String? saveEffect;

  const CatalogSpellRules({
    this.castingTime = '1 Action',
    this.rollFormula,
    this.damageOrHealType,
    this.range = '30 ft',
    this.description = const [],
    this.saveAbility,
    this.saveEffect,
  });
}

/// Typed view of a spell returned by [Dnd5eCatalog.findSpell].
@immutable
class CatalogSpell {
  final String slug;
  final String name;
  final int level;
  final String schoolDisplayName;
  final CatalogSpellRules rules2014;
  final CatalogSpellRules rules2024;

  const CatalogSpell({
    required this.slug,
    required this.name,
    required this.level,
    required this.schoolDisplayName,
    required this.rules2014,
    required this.rules2024,
  });

  CatalogSpellRules getRules(RulesetEdition edition) =>
      edition == RulesetEdition.v2024 ? rules2024 : rules2014;
}

/// Typed view of a magic item returned by [Dnd5eCatalog.findMagicItem], holding
/// only the fields read by the ruleset evaluation engine.
@immutable
class CatalogMagicItem {
  final String categoryName;
  final List<String> tags;
  final String summary2024;
  final String summary2014;

  const CatalogMagicItem({
    required this.categoryName,
    this.tags = const [],
    this.summary2024 = '',
    this.summary2014 = '',
  });
}

/// Abstract collaborator contract supplying external entity lookups, spell information,
/// and compendium token parsing required by the D&D 5e rules engine.
abstract interface class Dnd5eCatalog {
  /// Looks up a class definition by its slug.
  DomainEntity? findClass(String slug);

  /// Looks up a feat view by its slug.
  // CatalogFeat? findFeat(String slug);

  /// Looks up a magic item view by its ID or name.
  CatalogMagicItem? findMagicItem(String idOrName);

  /// Looks up a bundled monster stat block by creature name (used for legacy `_copy` hydration).
  MonsterStatBlock? findMonsterStatBlockByName(String name);

  /// Retrieves always-prepared spell names for a class/subclass at the given level and edition.
  List<String> getAlwaysPreparedSpells({
    required String classSlug,
    String? subclassSlug,
    required int classLevel,
    required RulesetEdition edition,
  });

  /// Resolves the spell level (0 for cantrips, 1-9 for leveled spells) for the given spell slug.
  int? getSpellLevel(String slug);

  /// Extracts combat effect riders from a spell or ability markdown description.
  List<CombatEffectRider> extractRiders(String markdown);

  /// Extracts spell names and cantrip flags from compendium additionalSpells / subclassSpells structures.
  Map<String, bool> extractSpellDescriptors(Object? addSpellsData);

  /// Extracts clean spell names from compendium additionalSpells / subclassSpells structures.
  Set<String> extractSpellNames(Object? addSpellsData);

  /// Extracts bonus spell feature grants from compendium additionalSpells / subclassSpells structures.
  List<FeatureGrant> extractBonusSpells(
    Object? addSpellsData,
    String ownerPrefix,
    String ownerSlug,
  );

  /// Looks up a species view by its slug.
  CatalogSpecies? findSpecies(String slug);

  /// Looks up a subrace view by its slug.
  CatalogSubrace? findSubrace(String slug);

  /// Looks up a background view by its slug.
  CatalogBackground? findBackground(String slug);

  /// Looks up typed class details (proficiencies & features) by slug or display name.
  CatalogClassDetails? findClassDetails(String slug, {String? displayName});

  /// Looks up a subclass view by slug/displayName and class/edition.
  CatalogSubclass? findSubclass({
    required String subclassSlug,
    required String classSlug,
    String? displayName,
    required RulesetEdition edition,
  });

  /// Looks up a feature option view by id or name.
  CatalogFeatureOption? findFeatureOption(String idOrName);

  /// Looks up a spell view by its slug.
  CatalogSpell? findSpell(String slug);
}

/// Singleton gateway managing the installation and retrieval of the active [Dnd5eCatalog].
/// Error thrown when [Dnd5eRuleset.catalog] is accessed before any catalog has been installed.
class CatalogNotInstalledError extends StateError {
  CatalogNotInstalledError([
    super.message = 'Dnd5eCatalog has not been installed. Call Dnd5eRuleset.install(catalog) '
        'during application or test startup before accessing ruleset capabilities.',
  ]);
}

/// Singleton gateway managing the installation and retrieval of the active [Dnd5eCatalog].
class Dnd5eRuleset {
  Dnd5eRuleset._();

  static Dnd5eCatalog? _catalog;

  /// Whether a [Dnd5eCatalog] has been installed.
  static bool get isInstalled => _catalog != null;

  /// Retrieves the installed [Dnd5eCatalog].
  ///
  /// Throws [CatalogNotInstalledError] if no catalog has been installed yet.
  static Dnd5eCatalog get catalog {
    final cat = _catalog;
    if (cat == null) {
      throw CatalogNotInstalledError();
    }
    return cat;
  }

  /// Installs the active [Dnd5eCatalog].
  ///
  /// Throws [StateError] if a different catalog is already installed unless
  /// [resetForTesting] is called first.
  static void install(Dnd5eCatalog catalog) {
    if (_catalog != null && !identical(_catalog, catalog)) {
      throw StateError(
        'A Dnd5eCatalog is already installed. Call Dnd5eRuleset.resetForTesting() '
        'before installing a new catalog.',
      );
    }
    _catalog = catalog;
  }

  /// Clears the installed catalog. For use in test tearDown / setup only.
  @visibleForTesting
  static void resetForTesting() {
    _catalog = null;
  }
}
