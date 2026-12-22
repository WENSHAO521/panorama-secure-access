import 'dart:io';
import 'dart:typed_data';

import 'package:native/netcfg.dart' as native;

/// The addresses of [include] that [exclude] leaves, as the fewest CIDR
/// blocks that cover them, IPv4 first. With [wholeWhenEmpty], a family
/// [include] names no block of counts as its whole address space. Entries that
/// do not parse are ignored.
Future<List<String>> subtractCidrs(
  List<String> include,
  List<String> exclude, {
  bool wholeWhenEmpty = false,
}) => native.subtractCidrs(
  include: include,
  exclude: exclude,
  wholeWhenEmpty: wholeWhenEmpty,
);

/// As strict as Go's netip.ParsePrefix, since the core fails a whole config or
/// update on one CIDR that parser refuses.
bool isCidr(String value) => native.isCidr(value: value);

BigInt _number(Uint8List bytes) => bytes.fold<BigInt>(
  BigInt.zero,
  (value, byte) => (value << 8) | BigInt.from(byte),
);

enum VpnAddressError { invalid, noRoom }

VpnAddressError? vpnAddressError(String value, {required bool ipv6}) {
  if (value.isEmpty) return null;
  if (!isCidr(value)) return VpnAddressError.invalid;
  final [host, prefixText] = value.split('/');
  final ip = InternetAddress(host);
  final raw = ip.rawAddress;
  final bits = raw.length * 8;
  final number = _number(raw);
  if ((ip.type == InternetAddressType.IPv6) != ipv6 ||
      ip.isLoopback ||
      ip.isMulticast ||
      number == BigInt.zero ||
      (ipv6 && number >> 32 == BigInt.from(0xffff))) {
    return VpnAddressError.invalid;
  }
  final size = BigInt.one << (bits - int.parse(prefixText));
  final start = number ~/ size * size;
  final end = start + size - BigInt.one;
  final next = number + BigInt.one;
  if (next > end || (!ipv6 && (number == start || next == end))) {
    return VpnAddressError.noRoom;
  }
  final dns = InternetAddress.fromRawAddress(_bytes(bits, next));
  if (dns.isLoopback || dns.isMulticast) return VpnAddressError.invalid;
  return null;
}

Uint8List _bytes(int bits, BigInt value) {
  final bytes = Uint8List(bits ~/ 8);
  for (var index = bytes.length - 1; index >= 0; index--) {
    bytes[index] = (value & BigInt.from(0xFF)).toInt();
    value >>= 8;
  }
  return bytes;
}

/// The sniffer's address lists also take mihomo's geoip: and rule-set: items.
bool isIpMatcher(String value) => native.isIpMatcher(value: value);
