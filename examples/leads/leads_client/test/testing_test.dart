import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:leads_client/leads_client.dart';
import 'package:leads_client/testing.dart';

void main() {
  test('a row holds the objects of its JSON columns', () {
    final lead = fakeLead(
      messengers: Option.of([fakeLeadContact(value: '@ann')]),
      settings: Option.of(
        fakeLeadSettings(address: Option.of(fakeLeadAddress())),
      ),
    );

    expect(LeadDocument.fromMap(lead.toMap()), lead);
  });
}
