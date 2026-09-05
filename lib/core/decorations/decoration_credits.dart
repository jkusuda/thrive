/// Author/source attribution for decoration assets.
///
/// Keyed by a stable artist id referenced from [DecorationSpecies.creditId].
/// The value is the display string exactly as supplied by the artist (a name
/// or a source URL). Kept name-only for now — when an acknowledgements screen
/// or stricter license needs land, widen the value to a struct here without
/// touching the call sites that go through [decorationCreditName].
///
/// Ids are stable: a `DecorationSpecies` references one by string, so renaming
/// a key orphans every species that points at it. Add new artists, don't
/// rename existing ones.
const Map<String, String> kDecorationCredits = {
  'egg_n_cheese': 'https://twitter.com/EggnCheesePls',
  'vedia_games': 'Vedia Games',
  'max_parata': 'Max Parata',
  'tangledhub': 'https://tangledhub.itch.io/free-tangled-voxel-game-assets',
};

/// Resolves a credit id to its display string. Returns null for unknown ids
/// (including null input) so unattributed decorations fall back gracefully.
String? decorationCreditName(String? creditId) =>
    creditId == null ? null : kDecorationCredits[creditId];
