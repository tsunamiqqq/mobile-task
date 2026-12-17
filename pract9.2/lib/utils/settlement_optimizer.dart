class SettlementTransfer {
  final String fromMemberId;
  final String toMemberId;
  final double amount;

  SettlementTransfer({
    required this.fromMemberId,
    required this.toMemberId,
    required this.amount,
  });
}

class SettlementOptimizer {
  static List<SettlementTransfer> minimizeTransactions(
    Map<String, double> netBalances,
  ) {
    final debtors = <MapEntry<String, double>>[];
    final creditors = <MapEntry<String, double>>[];

    netBalances.forEach((memberId, balance) {
      final rounded = double.parse(balance.toStringAsFixed(2));
      if (rounded < -0.01) {
        debtors.add(MapEntry(memberId, -rounded));
      } else if (rounded > 0.01) {
        creditors.add(MapEntry(memberId, rounded));
      }
    });

    debtors.sort((a, b) => b.value.compareTo(a.value));
    creditors.sort((a, b) => b.value.compareTo(a.value));

    final transfers = <SettlementTransfer>[];
    int i = 0;
    int j = 0;

    while (i < debtors.length && j < creditors.length) {
      final debtorId = debtors[i].key;
      final creditorId = creditors[j].key;
      final debtAmount = debtors[i].value;
      final creditAmount = creditors[j].value;

      final settleAmount = debtAmount < creditAmount ? debtAmount : creditAmount;
      final roundedAmount = double.parse(settleAmount.toStringAsFixed(2));

      if (roundedAmount > 0) {
        transfers.add(
          SettlementTransfer(
            fromMemberId: debtorId,
            toMemberId: creditorId,
            amount: roundedAmount,
          ),
        );
      }

      final remainingDebt = debtAmount - settleAmount;
      final remainingCredit = creditAmount - settleAmount;

      if (remainingDebt <= 0.01) {
        i++;
      } else {
        debtors[i] = MapEntry(debtorId, remainingDebt);
      }

      if (remainingCredit <= 0.01) {
        j++;
      } else {
        creditors[j] = MapEntry(creditorId, remainingCredit);
      }
    }

    return transfers;
  }
}