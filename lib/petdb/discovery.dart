import 'dart:async';
import 'dart:convert';
import 'dart:io';

class DiscoveredServer {
  const DiscoveredServer({
    required this.url,
    required this.hostname,
    required this.address,
    required this.port,
  });

  final String url;
  final String hostname;
  final String address;
  final int port;
}

const petDbDiscoverPort = 37421;
const petDbHotspotUrl = 'http://10.42.0.1:8080';
const _discoverPayload = 'PETDB_DISCOVER';

Future<List<DiscoveredServer>> discoverPetDb({
  int port = petDbDiscoverPort,
  Duration timeout = const Duration(seconds: 2),
}) async {
  final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
  socket.broadcastEnabled = true;

  final found = <String, DiscoveredServer>{};
  final sub = socket.listen(
    (event) {
      if (event != RawSocketEvent.read) return;
      Datagram? datagram;
      try {
        datagram = socket.receive();
      } catch (_) {
        // Windows can report an earlier unreachable send as a receive error.
        return;
      }
      if (datagram == null) return;
      try {
        final decoded = jsonDecode(utf8.decode(datagram.data));
        if (decoded is! Map) return;
        if (decoded['service'] != 'petdb') return;
        final url = decoded['url']?.toString();
        if (url == null || url.isEmpty) return;
        found[url] = DiscoveredServer(
          url: url,
          hostname: decoded['hostname']?.toString() ?? '',
          address: decoded['address']?.toString() ?? datagram.address.address,
          port: decoded['port'] is int
              ? decoded['port'] as int
              : int.tryParse('${decoded['port']}') ?? 8080,
        );
      } catch (_) {
        // Ignore packets that are not PetDB discovery replies.
      }
    },
    onError: (_) {
      // One unreachable adapter must not stop discovery on the others.
    },
    cancelOnError: false,
  );

  final payload = utf8.encode(_discoverPayload);
  for (final target in await broadcastTargets()) {
    try {
      socket.send(payload, target, port);
    } on SocketException {
      // This adapter has no route; try the rest.
    } catch (_) {
      // Keep scanning even if a send fails for another reason.
    }
  }

  await Future<void>.delayed(timeout);
  await sub.cancel();
  socket.close();
  final servers = found.values.toList()
    ..sort((a, b) => a.url.compareTo(b.url));
  return servers;
}

Future<List<InternetAddress>> broadcastTargets() async {
  final targets = <String>{'255.255.255.255', '127.0.0.1'};
  try {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLinkLocal: false,
    );
    for (final iface in interfaces) {
      for (final addr in iface.addresses) {
        final broadcast = ipv4BroadcastGuess(addr);
        if (broadcast != null) targets.add(broadcast);
      }
    }
  } catch (_) {
    // Fall back to the global broadcast and loopback addresses.
  }
  return targets.map(InternetAddress.new).toList();
}

/// Dart does not expose the netmask, so assume /24, the common LAN size.
String? ipv4BroadcastGuess(InternetAddress addr) {
  if (addr.type != InternetAddressType.IPv4) return null;
  if (addr.isLoopback) return null;
  final bytes = addr.rawAddress;
  if (bytes.length != 4) return null;
  if (bytes[0] == 169 && bytes[1] == 254) return null;
  return '${bytes[0]}.${bytes[1]}.${bytes[2]}.255';
}
