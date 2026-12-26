# Changelog

One line per slice, newest first. Each line: date, slice name, what changed for a user or a developer.
Work before Map slice 1.1 (hardening passes 0 to 12) is in the git history.

## 2026-12-26
- Network slice 8: Step 1 verify zero net7 mutation branches, update shared scripts/check_dependencies.py and scripts/test_check_dependencies.sh (DC1-DC87) to report new transitive packages with current: null clearly, update target CI Dart SDK (3.14.4) and dart-lang/setup-dart (v1.9.0) for the 14-day dependency look-ahead, and advance the fixture commit check baseline to the Network slice 8 start head (--slice net8) (Fixes 1.1, 1.2, 1.4, 1.5).

## 2026-12-15
- Network slice 7: Step 1 verify zero rfix2 mutation branches, update target CI Dart SDK from 3.14.2 to 3.14.3 for the 14-day dependency look-ahead, and advance the fixture commit check baseline to the Network slice 7 start head (--slice net7) (Fixes 1.1-1.3).

## 2026-12-10
- Review fix slice 2: Step 1 retire 1 rfix1 mutation branch (rfix1-c1), confirm 14-day dependency look-ahead passes after local pub upgrade (http_parser 4.1.3), and advance the fixture commit check baseline to the Review fix slice 2 start head (--slice rfix2) (Fixes 1.1-1.3).
- Review fix slice 1: Step 3 unify SRD citation text in RulesetEdition.srdCitation as CC-BY-4.0 only (delegating Dnd5eRulesetModule.srdCitation and legalCitation to it) and add the two newly removed non-SRD terms to compliance/srd_denylist.txt (Fixes 3.3, 3.6).
- Review fix slice 1: Step 2 verify zero net6 mutation branches, confirm 14-day dependency look-ahead passes, advance the fixture commit check baseline to the Review fix slice 1 start head (--slice rfix1), and enforce the strict gate OK-line check in CI (Fixes 2.1-2.4).
- Network slice 6: Step 2 verify zero net5 mutation branches, confirm 14-day dependency look-ahead passes, and advance the fixture commit check baseline to the Network slice 6 start head (--slice net6) (Fixes 2.1-2.3).

## 2026-12-09
- Network slice 5: Step 1 verify zero net4 mutation branches, update dev_dependency test floor to ^1.34.0 for the 14-day dependency look-ahead, and advance the fixture commit check baseline to the Network slice 5 start head (--slice net5) (Fixes 1.1-1.3).

## 2026-12-07
- Network slice 4: Step 3 re-pin vtt_engine_core to ae3aed4124edddbfce22e5d2d642b57451444535 for CampaignProfile.partyLoot and bounded changeLog (Fix 3.2).
- Network slice 4: Step 1 verify zero net3 mutation branches, confirm 14-day dependency look-ahead passes, and advance the fixture commit check baseline to the Network slice 4 start head (--slice net4) (Fixes 1.1-1.3).

## 2026-12-06
- Network slice 3: Step 3 re-pin vtt_engine_core to 38660fb4a33c09df4a37c7437f885fd82ab33586 for CampaignProfile.partyStatus (Fix 3.2).
- Network slice 3: Step 1 verify zero net2 mutation branches, update target CI Dart SDK from 3.14.0 to 3.14.2 for the 14-day dependency look-ahead, and advance the fixture commit check baseline to the Network slice 3 start head (--slice net3) (Fixes 1.1-1.3).

## 2026-12-04
- Network slice 2: Step 5 re-pin vtt_engine_core to 07a3d4db0bef763b059453d79ae3d8d69e66f4ce for DiceRollHistorySyncMessage (Fix 5.2).
- Network slice 2: Step 2 require --slice and single-use allowlist rows in check_fixture_commits.py (FC1-FC17), update fixture_change_allowlist.tsv header, and advance CI baseline to Network slice 2 start head (Fixes 2.1-2.3).
- Network slice 2: Step 1 retire 4 net1 mutation branches and confirm 14-day dependency look-ahead passes after local pub upgrade (shelf_packages_handler 3.0.3, shelf_static 1.2.1) (Fixes 1.1, 1.2).

## 2026-12-03
- Network slice 1: Step 4 make Character and CharacterCreationRequest languages and baseSpeedFeet required constructor parameters and add 200-seed Character.fromMap law with faulty-reader control (Fixes 4.1, 4.2).
- Network slice 1: Step 2 add scripts/check_fixture_commits.py, FC1-FC12 self-tests, fixture_change_allowlist.tsv, and CI verification (Fix 2.1).
- Network slice 1: Step 1 retire 6 cs20 mutation branches and confirm 14-day dependency look-ahead passes (Fixes 1.1, 1.2).

## 2026-12-01
- Cleanup slice 20: Step 4 add typed catalog views (CatalogSpecies, CatalogSubrace, CatalogBackground, CatalogClassDetails, CatalogSubclass, CatalogFeatureOption, CatalogSpell, extended CatalogFeat) to Dnd5eCatalog and move SkillTraitResolver to lib/src/character_rules/skill_trait_resolver.dart with malformed-grant diagnostics and FakeDnd5eCatalog (Fixes 4.1, 4.2).
- Cleanup slice 20: Verify zero cs19 mutation branches and confirm 14-day dependency look-ahead passes (cli_util 0.6.2 verified) (Fixes 1.1, 1.3).

## 2026-11-27
- Cleanup slice 19: Add rule D7 (every declared dependency must be used) to check_dependencies.py with DC77-DC85 self-tests (Step 5, Fix 5.4).
- Cleanup slice 19: Retire 4 cs18 mutation branches and confirm 14-day dependency look-ahead passes (Fixes 1.1, 1.3).
- Cleanup slice 18: Make the seven F-16 monster facts (size, type, alignment, AC, HP, hit dice, CR) nullable with zero invented defaults in Monster, MonsterStatBlock, hydrateLegacyMonsterStatBlock, and fromMap (keeping unreadable CR text as written without a forced CR prefix), backed by 200-seed subset-removal unknown-facts laws (Step 7, Fixes 7.1-7.2).
- Cleanup slice 18: Unify Monster into lib/src/models/monster.dart holding dual-edition MonsterStatBlock fields (statBlock2014/statBlock2024), deriving shared combat facts from statBlock2024 while emitting legacy keys in toMap, adding Monster.singleEdition and pre-Cleanup slice 18 legacy fromMap hydration (backed by 500-seed round-trip and 200-seed legacy parity laws), and adding findMonsterStatBlockByName to Dnd5eCatalog (Step 6, Fixes 6.1-6.2).
- Cleanup slice 18: Add pure-Dart MonsterStatBlock, CreatureTrait, CreatureAction, and SummonCategory models with toMap/fromMap/copyWith/equality/hashCode and 500-seed round-trip laws (Step 5, Fix 5.1).
- Cleanup slice 18: Remove silent constructor defaults for EquipmentItem (category, rarityTier, rules2014, rules2024) and Spell (rules2014, rules2024), add Spell.singleEdition and EquipmentItem.singleEdition sharing single-edition hydration with legacy fromMap, backed by 300-seed parity laws (Step 2, Fix 2.2).
- Cleanup slice 18: Retire 5 cs17 mutation branches, add recursive map_diff_helper.dart to Spell and EquipmentItem round-trip laws (test/ only), and confirm 14-day dependency look-ahead passes (Fixes 1.1, 1.4, 1.5).

## 2026-11-26
- Cleanup slice 17: Move Spell into lib/src/models/spell.dart with SpellEditionDetails, typed schoolEnum (preserving unknown homebrew schools), edition fields, and pre-slice-17 fromMap compatibility, plus toMap/fromMap/equality on SpellMaterialComponent and SpellScalingFormula, backed by 500-seed round-trip and 200-seed legacy compatibility laws (Fixes 6.1, 6.2).
- Cleanup slice 17: Move EquipmentItem into lib/src/models/equipment_item.dart with pure-Dart ItemCategory, ItemRarity, ItemEditionDetails, edition fields, and pre-slice-17 fromMap compatibility, backed by 500-seed round-trip and 200-seed legacy compatibility laws (Fixes 5.1, 5.3).
- Cleanup slice 17: Align 2024 SpellAllocationValidator.getLimitsForClass with SRD 5.2.1 class tables (and 2024 table message), add CasterProgression enum and homebrew caster support to resolveClassSpellcasterProfile with exhaustive laws (Fixes 3.1, 3.2).
- Cleanup slice 17: Retire 7 cs16 mutation branches and confirm 14-day dependency look-ahead passes (Fixes 1.1, 1.4).

## 2026-11-25
- Cleanup slice 16: Fix getMaxSpellTierForClass clamping for full casters (L19-20 -> 9) and half casters (L3-4 -> 1, L7-8 -> 2, L11-12 -> 3, L15-16 -> 4, L19-20 -> 5) caught by Fix 7.1 app law (Fix 7.1).
- Cleanup slice 16: Add ClassSpellcasterProfile/resolveClassSpellcasterProfile, computeEffectiveAsiBonusDelta/applyAbilityScoreIncreases, computeOriginAbilityBonuses, and computeLevelUpHpGain with exhaustive laws and wire into CharacterProgressionEngine (Fixes 7.1-7.3).
- Cleanup slice 16: Replace all dynamic types in Dnd5eCatalog with CatalogFeat, CatalogMagicItem, and Object?, remove dynamic casts in CharacterEvaluationEngine, and add catalog_no_dynamic_bar_test.dart (Fix 5.1).
- Cleanup slice 16: Add computeAttackOddsWithBuffDie, computeVexConditionalOdds, and computeFirstHitSneakAttackExpectedDamage with exact grid laws and 60-turn x 200k-trial Monte Carlo cross-check (Fix 4.3).
- Cleanup slice 16: Add parseChallengeRating(String) with 600-seed laws to vtt_ruleset_dnd5e (Fix 2.1).
- Cleanup slice 16: Retire cs15 mutation branches and run 14-day dependency look-ahead (upgraded local coverage to 1.16.2) (Fixes 1.1, 1.5).

## 2026-11-24
- Cleanup slice 15: Add DamageDefenses stat-block parser, classifyAttackRoll, doesShieldBlockAttack, computeSaveDc, and SRD proficiencyBonusForChallengeRating (CR 0-30, +2 to +9) with exhaustive/seeded laws, and delegate Dnd5eCombatResolver.resolveAttack to classifyAttackRoll (Fixes 5.1-5.4).

## 2026-11-23
- Cleanup slice 15: Retire cs14 mutation branches and sync coverage floor barrel self-test cases 21-24 (Fixes 1.1, 1.2).

## 2026-11-21
- Cleanup slice 14: Re-pin vtt_engine_core to ec9f155cbdce8315b0d84213842ddf8a22e46a66, add 1500-line big-file bar with character_models.dart allowlisted at 1742 lines, sync check_coverage_floor.py, and remove duplicate test files test/attributes/dnd_5e_rules_engine_test.dart and test/combat/dnd_5e_combat_resolver_test.dart (Fixes 7.3, 7.4).

## 2026-11-19
- Cleanup slice 14: Wrap Character.inventory in List.unmodifiable once in the constructor with a 120-seed read-only law, make parse_semver fail closed in check_dependencies.py (DC75-DC76), and upgrade no_super_conversion_bar_test to catch closures and report line numbers (Fixes 4.1-4.3).
- Cleanup slice 14: Add EvaluatedCharacterStats.spellcastingModifiers keyed identically to spellAttackBonuses (empty for non-spellcasters) with a 360-seed law test and updated coverage floors (Fix 3.1).
- Cleanup slice 14: Retire cs13 mutation branches, allow renamed-test reasons in check_srd_terms.py, and enforce append-only history on test/removed_test_names.txt in check_test_names.py (Fixes 1.1-1.3).

## 2026-11-18
- Cleanup slice 13: Re-pin vtt_engine_core to 87011633eb26d170a67b7992132cae9866cd297b, declare moved D&D fields and typed model fields directly on Character/InventoryItemInstance (zero super.* conversions), implement IRulesetModule<Character>, add Dnd5eRulesetModule.forEdition, route Character.queryStat through edition module with ArgumentError on unknown keys, align customProperties['armorClass'/'ac'] override with CharacterEvaluationEngine, and add typed contract laws, no-super-conversion bar, and Step 8 golden diff-guard (Fixes 8.1-8.5).
- Cleanup slice 13: Re-pin vtt_engine_core to db2e90c5e657a6c6ccba631764e999816d2e14fd, extend TabletopCharacter/TabletopResourcePool/TabletopItemInstance/TabletopEntityType, delete RulesetVersion alias, remove all hide combinators on core/ruleset URIs, and add unique-type-names and no-package-hide compliance bars (Fixes 7.1, 7.2).
- Cleanup slice 13: Enforce full schema paths in check_dependencies.py, upgrade check_coverage_floor.py to full git history with fetch-depth: 0 and 0.5 max floor lag, add SpellAllocationValidator tests (97.1% coverage), and raise coverage floors (Fixes 5.1-5.3).
- Cleanup slice 13: Add DiceExpression.singleDieGroup read-only helper and law test (Fix 3.3).
- Cleanup slice 13: Retire cs12 mutation branches and strengthen SRD denylist guard test to plant a real denylist term in a temp directory (Fixes 2.1, 2.2).
- Cleanup slice 13: Expand shared SRD compliance denylist and tighten check_srd_terms.py to scan test/removed_test_names.txt except rows with the slice 13 SRD removal reason (Fix 1.3).
- Cleanup slice 12: Add exact computeAttackOdds, computeSaveFailureProbability, and computeSaveDamage (with Evasion) and oracle law tests (Fixes 7.1, 7.2, 7.3).

## 2026-11-17
- Cleanup slice 12: Move pure ruleset tests home with InMemoryEntityResolver (Fix 6.1), and add monotonic coverage floor script check_coverage_floor.py, coverage_floors.tsv, and CI enforcement (Fix 6.2).
- Cleanup slice 12: Scan lib/ against compliance/srd_denylist.txt in srd_legal_compliance_test and add meta-test guarding against existsSync-only test bodies (Fix 5.2).

## 2026-11-13
- Cleanup slice 11: Add DiceExpression.tryParse, DiceExpression.findAll with DiceMatch, and read-only helpers (Fix 7.1).
- Cleanup slice 11: Add shared SRD denylist and scanner check_srd_terms.py (Fix 5.1), remove non-SRD species check (Fix 5.2), and massive damage at 0 HP kills (Fix 5.4).
- Cleanup slice 11: Enforce fail-closed input validation by schema table in check_dependencies.py (Fix 3.1) and generate dynamic table-driven damage and valid tests in test_check_dependencies.sh (Fix 3.2).
- Cleanup slice 11: Retire bs2 mutation branches, and teach check_test_names to refuse live and invented test names in test/removed_test_names.txt.
- Cleanup slice 11: Update dart-lang/setup-dart workflow action pins to v1.8.2 (2286a0c042b44434fe26d292bbce8d34f7ec662b).

## 2026-11-12
- Bonus slice 2: Move environment SDK to ^3.14.0, pin vtt_engine_core to 0617617e954e0add7898a00cf5f9b4ec3334525e, move workflows setup-dart to 3.14.0, and update DC36 in test_check_dependencies.sh.

## 2026-11-11
- Bonus slice 1.1: Enforce mutation branch commit rules (single commit, Signed-off-by trailer, and MUTATION subject format with matching id), validate remote branch subjects and active branch limit in check_mutation_branches.sh, support dated exact-SHA exceptions in mutation_subject_exceptions.tsv, and add MB1-MB17 and RM1-RM20 self-tests.
- Bonus slice 1.1: Add npm override declaration rule N4, per-advisory vulnerability checking with GHSA verification rule N2, and add DC60-DC69 self-tests.
- Bonus slice 1.1: Calculate wait counts from first newer release date, enforce declared floor currency (rule D6), tighten direct dependency floors, refine D4 exception reasons, pin vtt_engine_core to a570912f39a03889a1c76b03482ed9c680e2df3a, and add DC50-DC59 self-tests.
- Bonus slice 1.1: Enforce fail-closed validation for missing or unreadable inputs, validate pub and npm JSON shapes, fail on npm audit/outdated error objects, and add DC42-DC49 self-tests.
- Bonus slice 1.1: Fix workflow parsing in check_dependencies to follow jobs layout, check exact min-sdk job id, require single min-sdk job with single setup-dart step in pure Dart packages, print setup-dart summary, and add DC36-DC41 self-tests.

## 2026-11-10
- Bonus slice 1: Bring dependencies, Dart SDK, and CI actions up to date, pin vtt_engine_core to a2b85747cd5b3d0157a41a7a48a1833fa9e01fcf, and wire dependency currency checks in CI.

## 2026-11-05
- Cleanup slice 9: Retire script pushes archive tags atomically with leased branch deletions.

## 2026-11-04
- Cleanup slice 8: Enforce single root analysis_options.yaml in check_strict_analysis.sh.

## 2026-11-03
- Cleanup slice 6: Ratchet sees renamed and moved test files with --no-renames and self-tests TN9-TN11.

## 2026-10-28
- Cleanup slice 5: Test-name ratchet script, self-test suite, CI workflow integration, documentation truth compliance test suite, adjustDamageForDefenses, and unified DiceExpression parser with laws and regex source bar.

## 2026-10-27
- Cleanup slice 4.1: Enable strict-casts, strict-raw-types, and strict-inference with canary verification script, map-flavour round-trip law, and pin vtt_engine_core to 59d7178dea6527a18a2cac3b7fe0f110fb93717a.

## 2026-10-26
- Cleanup slice 3: Automated mutation branch retirement script, self-test suite, CI workflow integration, and mutation archive folder.
- Mutation slice-id prefixes: ms111 = Map slice 1.1.1, ms12 = 1.2, ms121 = 1.2.1, ms13 = 1.3, ms14 = 1.4, ms141 = 1.4.1, ms15 = 1.5, ms16 = 1.6, cs1 = Cleanup slice 1, cs2 = Cleanup slice 2, cs3 = Cleanup slice 3, cs41 = Cleanup slice 4.1.
- Cleanup slice 2: Relative documentation link fixes and markdown link compliance test.
- Cleanup slice 1: Add CONTRIBUTING, CODE_OF_CONDUCT, mutation branch CI check, and repository hygiene rules.
- Map slice 1.6: Pin vtt_engine_core to cf0cff8506cc51a9d903c1bca566c059736cd4e7 (pin bump only).

## 2026-10-25
- Map slice 1.5: Pin vtt_engine_core to 1807882 (pin bump only).
- Map slice 1.4.1: Pin vtt_engine_core to 662547d (pin bump only).
- Map slice 1.4: Pin vtt_engine_core to b2a88d6 (pin bump only).

## 2026-10-24
- Map slice 1.1.1: Pin vtt_engine_core to a80ed6a (pin bump only).
- Map slice 1.1: Pin vtt_engine_core to 926e7b2 (pin bump only).
