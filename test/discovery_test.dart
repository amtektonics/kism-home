import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kism_home/petdb/discovery.dart';

void main() {
  test('skips loopback and link-local addresses when guessing broadcasts', () {
    expect(ipv4BroadcastGuess(InternetAddress('127.0.0.1')), isNull);
    expect(ipv4BroadcastGuess(InternetAddress('169.254.12.34')), isNull);
    expect(ipv4BroadcastGuess(InternetAddress('192.168.0.5')), '192.168.0.255');
    expect(ipv4BroadcastGuess(InternetAddress('10.0.0.8')), '10.0.0.255');
  });

  test('broadcast targets include LAN broadcast and localhost', () async {
    final targets = await broadcastTargets();
    final addresses = targets.map((item) => item.address).toSet();
    expect(addresses, contains('255.255.255.255'));
    expect(addresses, contains('127.0.0.1'));
    expect(addresses.any((item) => item.startsWith('169.254.')), isFalse);
    expect(addresses.any((item) => item.startsWith('127.') && item != '127.0.0.1'), isFalse);
  });

  test('discovery completes even when some adapters are unreachable', () async {
    final servers = await discoverPetDb(timeout: const Duration(milliseconds: 400));
    expect(servers, isA<List<DiscoveredServer>>());
  });
}
