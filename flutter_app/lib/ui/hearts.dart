/// Web-parity heart slots: one heart per 25 max HP (Ube = 5).
int heartSlotsFor(double maxHp) {
  if (maxHp <= 0) return 0;
  return (maxHp / 25).round().clamp(1, 8);
}

/// Empty when HP does not cover this slot (web `hp <= i * 25`).
bool heartSlotEmpty(double hp, int slotIndex) => hp <= slotIndex * 25;

/// Filled heart count for HUD equality / desktop chips.
int filledHearts(double hp, double maxHp) {
  final slots = heartSlotsFor(maxHp);
  var n = 0;
  for (var i = 0; i < slots; i++) {
    if (!heartSlotEmpty(hp, i)) n++;
  }
  return n;
}
