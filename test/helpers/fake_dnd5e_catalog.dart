import 'package:vtt_ruleset_dnd5e/vtt_ruleset_dnd5e.dart';
import 'test_dnd5e_catalog.dart';

/// Small hand-written fake catalog for ruleset unit tests (no SRD prose).
class FakeDnd5eCatalog extends TestDnd5eCatalog {
  final Map<String, CatalogSpecies> speciesBySlug;
  final Map<String, CatalogSubrace> subracesBySlug;
  final Map<String, CatalogBackground> backgroundsBySlug;
  final Map<String, CatalogFeat> featsBySlug;
  final Map<String, CatalogClassDetails> classesBySlug;
  final Map<String, CatalogSubclass> subclassesBySlug;
  final Map<String, CatalogFeatureOption> featureOptionsById;
  final Map<String, CatalogSpell> spellsBySlug;

  const FakeDnd5eCatalog({
    this.speciesBySlug = const {},
    this.subracesBySlug = const {},
    this.backgroundsBySlug = const {},
    this.featsBySlug = const {},
    this.classesBySlug = const {},
    this.subclassesBySlug = const {},
    this.featureOptionsById = const {},
    this.spellsBySlug = const {},
  });

  @override
  CatalogSpecies? findSpecies(String slug) =>
      speciesBySlug[slug.toLowerCase()];

  @override
  CatalogSubrace? findSubrace(String slug) =>
      subracesBySlug[slug.toLowerCase()];

  @override
  CatalogBackground? findBackground(String slug) =>
      backgroundsBySlug[slug.toLowerCase()];

  @override
  CatalogFeat? findFeat(String slug) => featsBySlug[slug.toLowerCase()];

  @override
  CatalogClassDetails? findClassDetails(String slug, {String? displayName}) =>
      classesBySlug[slug.toLowerCase()];

  @override
  CatalogSubclass? findSubclass({
    required String subclassSlug,
    required String classSlug,
    String? displayName,
    required RulesetEdition edition,
  }) =>
      subclassesBySlug[subclassSlug.toLowerCase()];

  @override
  CatalogFeatureOption? findFeatureOption(String idOrName) =>
      featureOptionsById[idOrName.toLowerCase()];

  @override
  CatalogSpell? findSpell(String slug) => spellsBySlug[slug.toLowerCase()];

  @override
  int? getSpellLevel(String slug) => spellsBySlug[slug.toLowerCase()]?.level;
}
