import 'package:test/test.dart';
import 'package:vtt_ruleset_dnd5e/vtt_ruleset_dnd5e.dart';

void main() {
  group('SRD Citation Compliance (Fix 3.3)', () {
    test('Dnd5eRulesetModule legalCitation and srdCitation delegate to edition.srdCitation', () {
      for (final edition in RulesetEdition.values) {
        final module = Dnd5eRulesetModule(edition: edition);
        expect(module.srdCitation, equals(edition.srdCitation));
        expect(module.legalCitation, equals(edition.srdCitation));
      }
    });

    test('SRD citation exact text is CC-BY-4.0 only for every edition', () {
      expect(
        RulesetEdition.v2014.srdCitation,
        equals('System Reference Document 5.1 (CC-BY-4.0)'),
      );
      expect(
        RulesetEdition.v2024.srdCitation,
        equals('System Reference Document 5.2.1 (CC-BY-4.0)'),
      );
      for (final edition in RulesetEdition.values) {
        final citation = edition.srdCitation;
        expect(citation, isNot(contains('OGL')));
        expect(citation, isNot(contains('Systems')));
      }
    });
  });
}
