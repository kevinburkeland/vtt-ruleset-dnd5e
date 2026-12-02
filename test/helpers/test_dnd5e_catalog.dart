import 'package:vtt_engine_core/vtt_engine_core.dart';
import 'package:vtt_ruleset_dnd5e/vtt_ruleset_dnd5e.dart';

/// Test fixture catalog that returns what the old null hooks produced:
/// nothing found, empty lists.
class TestDnd5eCatalog implements Dnd5eCatalog {
  final DomainEntity? Function(String slug)? onFindClass;
  final CatalogFeat? Function(String slug)? onFindFeat;
  final CatalogMagicItem? Function(String idOrName)? onFindMagicItem;
  final MonsterStatBlock? Function(String name)? onFindMonsterStatBlockByName;
  final List<String> Function(String classSlug, String? subclassSlug, int classLevel, RulesetEdition edition)? onGetAlwaysPreparedSpells;
  final int? Function(String slug)? onGetSpellLevel;
  final List<CombatEffectRider> Function(String markdown)? onExtractRiders;
  final Map<String, bool> Function(Object? addSpellsData)? onExtractSpellDescriptors;
  final Set<String> Function(Object? addSpellsData)? onExtractSpellNames;
  final List<FeatureGrant> Function(Object? addSpellsData, String ownerPrefix, String ownerSlug)? onExtractBonusSpells;
  final CatalogSpecies? Function(String slug)? onFindSpecies;
  final CatalogSubrace? Function(String slug)? onFindSubrace;
  final CatalogBackground? Function(String slug)? onFindBackground;
  final CatalogClassDetails? Function(String slug, String? displayName)? onFindClassDetails;
  final CatalogSubclass? Function({
    required String subclassSlug,
    required String classSlug,
    String? displayName,
    required RulesetEdition edition,
  })? onFindSubclass;
  final CatalogFeatureOption? Function(String idOrName)? onFindFeatureOption;
  final CatalogSpell? Function(String slug)? onFindSpell;

  const TestDnd5eCatalog({
    this.onFindClass,
    this.onFindFeat,
    this.onFindMagicItem,
    this.onFindMonsterStatBlockByName,
    this.onGetAlwaysPreparedSpells,
    this.onGetSpellLevel,
    this.onExtractRiders,
    this.onExtractSpellDescriptors,
    this.onExtractSpellNames,
    this.onExtractBonusSpells,
    this.onFindSpecies,
    this.onFindSubrace,
    this.onFindBackground,
    this.onFindClassDetails,
    this.onFindSubclass,
    this.onFindFeatureOption,
    this.onFindSpell,
  });

  @override
  DomainEntity? findClass(String slug) => onFindClass != null ? onFindClass!(slug) : null;

  @override
  CatalogFeat? findFeat(String slug) => onFindFeat != null ? onFindFeat!(slug) : null;

  @override
  CatalogMagicItem? findMagicItem(String idOrName) => onFindMagicItem != null ? onFindMagicItem!(idOrName) : null;

  @override
  MonsterStatBlock? findMonsterStatBlockByName(String name) =>
      onFindMonsterStatBlockByName != null ? onFindMonsterStatBlockByName!(name) : null;

  @override
  List<String> getAlwaysPreparedSpells({
    required String classSlug,
    String? subclassSlug,
    required int classLevel,
    required RulesetEdition edition,
  }) => onGetAlwaysPreparedSpells != null
      ? onGetAlwaysPreparedSpells!(classSlug, subclassSlug, classLevel, edition)
      : const [];

  @override
  int? getSpellLevel(String slug) => onGetSpellLevel != null ? onGetSpellLevel!(slug) : null;

  @override
  List<CombatEffectRider> extractRiders(String markdown) =>
      onExtractRiders != null ? onExtractRiders!(markdown) : const [];

  @override
  Map<String, bool> extractSpellDescriptors(Object? addSpellsData) =>
      onExtractSpellDescriptors != null ? onExtractSpellDescriptors!(addSpellsData) : const {};

  @override
  Set<String> extractSpellNames(Object? addSpellsData) =>
      onExtractSpellNames != null ? onExtractSpellNames!(addSpellsData) : const {};

  @override
  List<FeatureGrant> extractBonusSpells(
    Object? addSpellsData,
    String ownerPrefix,
    String ownerSlug,
  ) => onExtractBonusSpells != null
      ? onExtractBonusSpells!(addSpellsData, ownerPrefix, ownerSlug)
      : const [];

  @override
  CatalogSpecies? findSpecies(String slug) =>
      onFindSpecies != null ? onFindSpecies!(slug) : null;

  @override
  CatalogSubrace? findSubrace(String slug) =>
      onFindSubrace != null ? onFindSubrace!(slug) : null;

  @override
  CatalogBackground? findBackground(String slug) =>
      onFindBackground != null ? onFindBackground!(slug) : null;

  @override
  CatalogClassDetails? findClassDetails(String slug, {String? displayName}) =>
      onFindClassDetails != null ? onFindClassDetails!(slug, displayName) : null;

  @override
  CatalogSubclass? findSubclass({
    required String subclassSlug,
    required String classSlug,
    String? displayName,
    required RulesetEdition edition,
  }) =>
      onFindSubclass != null
          ? onFindSubclass!(
              subclassSlug: subclassSlug,
              classSlug: classSlug,
              displayName: displayName,
              edition: edition,
            )
          : null;

  @override
  CatalogFeatureOption? findFeatureOption(String idOrName) =>
      onFindFeatureOption != null ? onFindFeatureOption!(idOrName) : null;

  @override
  CatalogSpell? findSpell(String slug) =>
      onFindSpell != null ? onFindSpell!(slug) : null;
}
