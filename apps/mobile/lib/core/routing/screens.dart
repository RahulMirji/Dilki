/// Every screen of the design set by design ID (`docs/planning/ui_implementation_phases.md` §1).
/// test/unit/navigation_test.dart checks each one is reachable.
abstract final class ScreenIds {
  static const all = <String>{
    // UI Phase 1
    '01', '01.1', '02', '03', '03A', '04', '05', '06', '06A', '06.1', '12', '56', '57', '64', '68',
    // UI Phase 2
    '00', '00.1', '13', '13.1', '14', '15', '16', '07', '08', '09A', '10', '11', '11A',
    // UI Phase 3
    '17', '18', '19', '20', '22', '23', '38', '30', '31', '48', '24', '25', '26',
    // UI Phase 4
    '27', '28', '39', '41', '59', '32', '33', '34', '34.1', '35', '51', '40', '40.1', '42', '60', '63', '65',
    // Host Leaderboard (the Leaderboard tab of the host bar)
    '69',
  };
}
