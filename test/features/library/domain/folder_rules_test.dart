// WI-045: the folder rules the library scanner follows (S-24 include /
// exclude, Simple's Music folders sheet).
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/folder_rules.dart';

const _music = 'external_primary/Music';
const _mira = 'external_primary/Music/Mira Solanke';
const _album = 'external_primary/Music/Mira Solanke/Low Tide Radio';

void main() {
  group('allows', () {
    test('no rules: every folder, and tracks without a folder', () {
      expect(FolderRules.none.allows(_album), isTrue);
      expect(FolderRules.none.allows(null), isTrue);
      expect(FolderRules.none.isEmpty, isTrue);
    });

    test('an excluded folder leaves out itself and every folder below', () {
      const rules = FolderRules(excluded: {_mira});
      expect(rules.allows(_mira), isFalse);
      expect(rules.allows(_album), isFalse);
      expect(rules.allows(_music), isTrue);
      // A folder whose name only starts the same is another folder.
      expect(rules.allows('$_mira Live'), isTrue);
      expect(rules.allows(null), isTrue);
    });

    test('included folders: only them and below; a folder in both is out', () {
      const rules = FolderRules(included: {_music}, excluded: {_mira});
      expect(rules.allows('$_music/Demos'), isTrue);
      expect(rules.allows(_album), isFalse);
      expect(rules.allows('external_primary/Download'), isFalse);
      expect(rules.allows(null), isFalse);
    });
  });

  test('excludedBy and excludedChildrenOf name the rules', () {
    const rules = FolderRules(excluded: {_mira, '0b11-1d24'});
    expect(rules.excludedBy(_album), _mira);
    expect(rules.excludedBy(_music), isNull);
    expect(rules.excludedChildrenOf(_music), {_mira});
    expect(rules.excludedChildrenOf(null), {'0b11-1d24'});
    expect(rules.excludedChildrenOf(_mira), isEmpty);
  });

  group('withFolder', () {
    test('leaving a folder out adds it and drops the rules below it', () {
      const rules = FolderRules(excluded: {_album, 'external_primary/Other'});
      expect(
        rules.withFolder(_mira, include: false),
        const FolderRules(excluded: {_mira, 'external_primary/Other'}),
      );
    });

    test('taking a folder back removes the rules on, below and above it', () {
      const rules = FolderRules(
        excluded: {_music, _album, 'external_primary/Other'},
      );
      expect(
        rules.withFolder(_mira, include: true),
        const FolderRules(excluded: {'external_primary/Other'}),
      );
    });

    test('taking a folder back outside the included ones adds it to them', () {
      const rules = FolderRules(included: {'external_primary/Download'});
      expect(rules.withFolder(_mira, include: true).included, {
        'external_primary/Download',
        _mira,
      });
      const inside = FolderRules(included: {_music}, excluded: {_mira});
      expect(inside.withFolder(_mira, include: true).included, {_music});
    });

    test('the same rules again compare equal (nothing to store)', () {
      const rules = FolderRules(excluded: {_mira});
      expect(rules.withFolder(_mira, include: false), rules);
      expect(
        FolderRules.none.withFolder(_mira, include: true),
        rules.withFolder(_mira, include: true),
      );
      expect(rules.hashCode, const FolderRules(excluded: {_mira}).hashCode);
    });
  });
}
