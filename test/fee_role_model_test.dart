import 'package:flutter_test/flutter_test.dart';
import 'package:school_app_admin/core/models.dart';

void main() {
  test('Only Admin, Teacher and Student are supported', () {
    UserSession user(List<String> roles) => UserSession(
      token: '',
      userId: '1',
      email: '',
      fullName: null,
      roles: roles,
    );
    for (final role in ['Admin', 'Teacher', 'Student']) {
      expect(user([role]).hasSupportedRoles, isTrue);
    }
    expect(user(['Accountant']).hasSupportedRoles, isFalse);
    expect(user(['Admin', 'Accountant']).hasSupportedRoles, isFalse);
    expect(user([]).hasSupportedRoles, isFalse);
  });

  test('Fee total and server payment window are respected', () {
    final json = <String, dynamic>{
      'id': 1,
      'amount': 1000000,
      'lateFee': 20000,
      'totalAmount': 1020000,
      'status': 'Unpaid',
      'fundsStatus': 'NotReceived',
      'paymentStartDate': '2026-12-01T00:00:00',
      'dueDate': '2026-12-08T00:00:00',
      'isPaymentWindowOpen': true,
      'isOverdue': false,
    };
    final f = FeeItem.fromJson(json);
    expect(f.totalAmount, 1020000);
    expect(f.canPay, isTrue);
    expect(f.overdue, isFalse);
    final cancelled = FeeItem.fromJson({...json, 'status': 'Cancelled'});
    expect(cancelled.canPay, isFalse);
    expect(cancelled.isOutstanding, isFalse);
    final refund = FeeItem.fromJson({
      ...json,
      'status': 'Paid',
      'fundsStatus': 'RefundPending',
    });
    expect(refund.isReceivable, isFalse);
    expect(refund.statusLabel, 'Chờ hoàn tiền');
  });
}
