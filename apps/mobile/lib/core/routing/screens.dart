/// Every screen of the design set, with the UI phase that builds it
/// (`docs/ui_implementation_phases.md` §1). A link to a screen whose phase has not landed
/// opens the `NotBuiltYetScreen` stub, which exists in debug and profile builds only.
abstract final class ScreenIds {
  static const phaseOf = <String, int>{
    // UI Phase 1
    '01': 1, '01.1': 1, '02': 1, '03': 1, '03A': 1, '04': 1, '05': 1, '06': 1, '06A': 1, '06.1': 1,
    '12': 1, '56': 1, '57': 1, '64': 1, '68': 1,
    // UI Phase 2
    '00': 2, '00.1': 2, '13': 2, '13.1': 2, '14': 2, '15': 2, '16': 2, '07': 2, '08': 2, '09A': 2,
    '10': 2, '11': 2, '11A': 2,
    // UI Phase 3
    '17': 3, '18': 3, '19': 3, '20': 3, '22': 3, '23': 3, '38': 3, '30': 3, '31': 3, '48': 3, '24': 3,
    '25': 3, '26': 3,
    // UI Phase 4
    '27': 4, '28': 4, '39': 4, '41': 4, '59': 4, '32': 4, '33': 4, '34': 4, '34.1': 4, '35': 4, '51': 4,
    '40': 4, '40.1': 4, '42': 4, '60': 4, '63': 4, '65': 4,
  };
}
