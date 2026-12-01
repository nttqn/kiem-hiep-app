/// Compares dotted versions ('1.3.1' < '1.4.0' < '1.10.0'); missing or
/// unreadable parts count as 0.
int compareVersions(String a, String b) {
  List<int> parts(String v) => [for (final p in v.trim().split('.')) int.tryParse(p.split('+').first) ?? 0];
  final x = parts(a), y = parts(b);
  for (var i = 0; i < x.length || i < y.length; i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d.sign;
  }
  return 0;
}

/// The number a save carries for the game that wrote it ('1.30.1' is 130):
/// an older game drops or clips what a newer one added, so it must not
/// replace a newer game's cloud copy (1.30.1, firestore.rules `ver`).
/// Patches share a number: a patch must add nothing an earlier one drops.
int saveVersionOf(String v) {
  final p = v.trim().split('.');
  int part(int i) => i < p.length ? int.tryParse(p[i]) ?? 0 : 0;
  return part(0) * 100 + part(1);
}

/// What to do about a newer build in the store: nothing, offer it (the
/// player may wait a day), or require it (this version is below [min], the
/// oldest the developer still lets play).
enum UpdatePlan { none, offer, force }

UpdatePlan updatePlan({
  required bool available,
  required String current,
  String? min,
  required bool snoozedToday,
}) {
  if (!available) return UpdatePlan.none;
  if (min != null && min.isNotEmpty && compareVersions(current, min) < 0) return UpdatePlan.force;
  return snoozedToday ? UpdatePlan.none : UpdatePlan.offer;
}

/// Bắt buộc cập nhật (1.16.2): [current] is below the developer's [min]
/// (`config/app.min`), whatever Google Play says about a newer build.
bool mustUpdate(String current, String? min) =>
    min != null && min.trim().isNotEmpty && compareVersions(current, min) < 0;
