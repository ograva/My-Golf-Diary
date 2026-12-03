import 'dart:typed_data';

/// One H.264 access unit (length-prefixed NALs). No audio samples exist.
class AvcMp4Sample {
  const AvcMp4Sample({
    required this.bytes,
    required this.keyframe,
    required this.durationTicks,
  });

  final Uint8List bytes;
  final bool keyframe;

  /// Ticks of [kAvcMp4Timescale] (microseconds).
  final int durationTicks;
}

/// 1 tick = 1 microsecond.
const int kAvcMp4Timescale = 1000000;

/// Video-only MP4. The file has one `vide` track and no audio handler.
Uint8List muxAvcMp4({
  required int width,
  required int height,
  required Uint8List avcC,
  required List<AvcMp4Sample> samples,
}) {
  if (samples.isEmpty) {
    throw ArgumentError('An MP4 needs at least one video sample');
  }
  if (width < 2 || height < 2) {
    throw ArgumentError('Frame size must be at least 2×2');
  }
  final record = _avcCRecord(avcC);
  final payload = BytesBuilder(copy: false);
  final sizes = <int>[];
  for (final sample in samples) {
    if (sample.bytes.isEmpty || sample.durationTicks <= 0) {
      throw ArgumentError('Each sample needs bytes and a positive duration');
    }
    payload.add(sample.bytes);
    sizes.add(sample.bytes.length);
  }
  final mdatBody = payload.toBytes();
  final ftyp = _box('ftyp', _ftyp());
  final dataOffset = ftyp.length + 8;
  final mdat = _box('mdat', mdatBody);
  final moov = _moov(
    width: width,
    height: height,
    avcC: record,
    samples: samples,
    sizes: sizes,
    dataOffset: dataOffset,
  );
  final out = BytesBuilder(copy: false)
    ..add(ftyp)
    ..add(mdat)
    ..add(moov);
  return out.toBytes();
}

/// Builds an AVCDecoderConfigurationRecord from SPS and PPS NAL units.
Uint8List avcDecoderConfigurationRecord({
  required Uint8List sps,
  required Uint8List pps,
}) {
  if (sps.length < 4 || pps.isEmpty) {
    throw ArgumentError('SPS and PPS are required');
  }
  final body = BytesBuilder(copy: false)
    ..addByte(1)
    ..addByte(sps[1])
    ..addByte(sps[2])
    ..addByte(sps[3])
    ..addByte(0xFF)
    ..addByte(0xE1)
    ..add(_u16(sps.length))
    ..add(sps)
    ..addByte(1)
    ..add(_u16(pps.length))
    ..add(pps);
  return body.toBytes();
}

/// SPS (type 7) and PPS (type 8) from a length-prefixed access unit.
Uint8List? avcDecoderConfigFromAccessUnit(Uint8List unit) {
  Uint8List? sps;
  Uint8List? pps;
  var i = 0;
  while (i + 4 <= unit.length) {
    final length = (unit[i] << 24) |
        (unit[i + 1] << 16) |
        (unit[i + 2] << 8) |
        unit[i + 3];
    i += 4;
    if (length <= 0 || i + length > unit.length) break;
    final nal = Uint8List.sublistView(unit, i, i + length);
    final type = nal[0] & 0x1F;
    if (type == 7) sps = Uint8List.fromList(nal);
    if (type == 8) pps = Uint8List.fromList(nal);
    i += length;
  }
  if (sps == null || pps == null || sps.length < 4) return null;
  return avcDecoderConfigurationRecord(sps: sps, pps: pps);
}

Uint8List _avcCRecord(Uint8List bytes) {
  if (bytes.length >= 8 &&
      bytes[4] == 0x61 &&
      bytes[5] == 0x76 &&
      bytes[6] == 0x63 &&
      bytes[7] == 0x43) {
    return Uint8List.sublistView(bytes, 8);
  }
  return bytes;
}

Uint8List _ftyp() {
  final body = BytesBuilder(copy: false)
    ..add('isom'.codeUnits)
    ..add(_u32(0x200))
    ..add('isom'.codeUnits)
    ..add('iso2'.codeUnits)
    ..add('avc1'.codeUnits)
    ..add('mp41'.codeUnits);
  return body.toBytes();
}

Uint8List _moov({
  required int width,
  required int height,
  required Uint8List avcC,
  required List<AvcMp4Sample> samples,
  required List<int> sizes,
  required int dataOffset,
}) {
  final duration = samples.fold<int>(0, (sum, sample) => sum + sample.durationTicks);
  return _box('moov', [
    ..._mvhd(duration),
    ..._trak(
      width: width,
      height: height,
      duration: duration,
      avcC: avcC,
      samples: samples,
      sizes: sizes,
      dataOffset: dataOffset,
    ),
  ]);
}

Uint8List _mvhd(int duration) {
  final body = BytesBuilder(copy: false)
    ..add(_u32(0))
    ..add(_u32(0))
    ..add(_u32(kAvcMp4Timescale))
    ..add(_u32(duration))
    ..add(_u32(0x00010000))
    ..add(_u16(0x0100))
    ..add(_u16(0))
    ..add(_u32(0))
    ..add(_u32(0))
    ..add(_matrix())
    ..add(Uint8List(24))
    ..add(_u32(2));
  return _fullBox('mvhd', 0, 0, body.toBytes());
}

Uint8List _trak({
  required int width,
  required int height,
  required int duration,
  required Uint8List avcC,
  required List<AvcMp4Sample> samples,
  required List<int> sizes,
  required int dataOffset,
}) {
  final body = BytesBuilder(copy: false)
    ..add(_tkhd(width: width, height: height, duration: duration))
    ..add(_mdia(
      width: width,
      height: height,
      duration: duration,
      avcC: avcC,
      samples: samples,
      sizes: sizes,
      dataOffset: dataOffset,
    ));
  return _box('trak', body.toBytes());
}

Uint8List _tkhd({
  required int width,
  required int height,
  required int duration,
}) {
  final body = BytesBuilder(copy: false)
    ..add(_u32(0))
    ..add(_u32(0))
    ..add(_u32(1))
    ..add(_u32(0))
    ..add(_u32(duration))
    ..add(_u32(0))
    ..add(_u32(0))
    ..add(_u16(0))
    ..add(_u16(0))
    ..add(_u16(0))
    ..add(_u16(0))
    ..add(_matrix())
    ..add(_u32(width << 16))
    ..add(_u32(height << 16));
  return _fullBox('tkhd', 0, 7, body.toBytes());
}

Uint8List _mdia({
  required int width,
  required int height,
  required int duration,
  required Uint8List avcC,
  required List<AvcMp4Sample> samples,
  required List<int> sizes,
  required int dataOffset,
}) {
  final body = BytesBuilder(copy: false)
    ..add(_mdhd(duration))
    ..add(_hdlr())
    ..add(_minf(
      width: width,
      height: height,
      avcC: avcC,
      samples: samples,
      sizes: sizes,
      dataOffset: dataOffset,
    ));
  return _box('mdia', body.toBytes());
}

Uint8List _mdhd(int duration) {
  final body = BytesBuilder(copy: false)
    ..add(_u32(0))
    ..add(_u32(0))
    ..add(_u32(kAvcMp4Timescale))
    ..add(_u32(duration))
    ..add(_u16(0x55C4))
    ..add(_u16(0));
  return _fullBox('mdhd', 0, 0, body.toBytes());
}

Uint8List _hdlr() {
  final name = 'VideoHandler'.codeUnits;
  final body = BytesBuilder(copy: false)
    ..add(_u32(0))
    ..add('vide'.codeUnits)
    ..add(Uint8List(12))
    ..add(name)
    ..addByte(0);
  return _fullBox('hdlr', 0, 0, body.toBytes());
}

Uint8List _minf({
  required int width,
  required int height,
  required Uint8List avcC,
  required List<AvcMp4Sample> samples,
  required List<int> sizes,
  required int dataOffset,
}) {
  final body = BytesBuilder(copy: false)
    ..add(_vmhd())
    ..add(_dinf())
    ..add(_stbl(
      width: width,
      height: height,
      avcC: avcC,
      samples: samples,
      sizes: sizes,
      dataOffset: dataOffset,
    ));
  return _box('minf', body.toBytes());
}

Uint8List _vmhd() {
  final body = BytesBuilder(copy: false)
    ..add(_u16(0))
    ..add(_u16(0))
    ..add(_u16(0))
    ..add(_u16(0));
  return _fullBox('vmhd', 0, 1, body.toBytes());
}

Uint8List _dinf() {
  final url = _fullBox('url ', 0, 1, Uint8List(0));
  final drefBody = BytesBuilder(copy: false)
    ..add(_u32(1))
    ..add(url);
  final dref = _fullBox('dref', 0, 0, drefBody.toBytes());
  return _box('dinf', dref);
}

Uint8List _stbl({
  required int width,
  required int height,
  required Uint8List avcC,
  required List<AvcMp4Sample> samples,
  required List<int> sizes,
  required int dataOffset,
}) {
  final body = BytesBuilder(copy: false)
    ..add(_stsd(width: width, height: height, avcC: avcC))
    ..add(_stts(samples))
    ..add(_stss(samples))
    ..add(_stsc(samples.length))
    ..add(_stsz(sizes))
    ..add(_stco(dataOffset));
  return _box('stbl', body.toBytes());
}

Uint8List _stsd({
  required int width,
  required int height,
  required Uint8List avcC,
}) {
  final entry = _avc1(width: width, height: height, avcC: avcC);
  final body = BytesBuilder(copy: false)
    ..add(_u32(1))
    ..add(entry);
  return _fullBox('stsd', 0, 0, body.toBytes());
}

Uint8List _avc1({
  required int width,
  required int height,
  required Uint8List avcC,
}) {
  final name = Uint8List(32);
  const label = 'GolfDiary';
  name[0] = label.length;
  name.setRange(1, 1 + label.length, label.codeUnits);
  final body = BytesBuilder(copy: false)
    ..add(Uint8List(6))
    ..add(_u16(1))
    ..add(_u16(0))
    ..add(_u16(0))
    ..add(Uint8List(12))
    ..add(_u16(width))
    ..add(_u16(height))
    ..add(_u32(0x00480000))
    ..add(_u32(0x00480000))
    ..add(_u32(0))
    ..add(_u16(1))
    ..add(name)
    ..add(_u16(0x0018))
    ..add(_u16(0xFFFF))
    ..add(_box('avcC', avcC));
  return _box('avc1', body.toBytes());
}

Uint8List _stts(List<AvcMp4Sample> samples) {
  final runs = <(int, int)>[];
  for (final sample in samples) {
    if (runs.isNotEmpty && runs.last.$2 == sample.durationTicks) {
      final last = runs.removeLast();
      runs.add((last.$1 + 1, last.$2));
    } else {
      runs.add((1, sample.durationTicks));
    }
  }
  final body = BytesBuilder(copy: false)..add(_u32(runs.length));
  for (final run in runs) {
    body
      ..add(_u32(run.$1))
      ..add(_u32(run.$2));
  }
  return _fullBox('stts', 0, 0, body.toBytes());
}

Uint8List _stss(List<AvcMp4Sample> samples) {
  final keys = <int>[];
  for (var i = 0; i < samples.length; i++) {
    if (samples[i].keyframe) keys.add(i + 1);
  }
  if (keys.isEmpty) keys.add(1);
  final body = BytesBuilder(copy: false)..add(_u32(keys.length));
  for (final key in keys) {
    body.add(_u32(key));
  }
  return _fullBox('stss', 0, 0, body.toBytes());
}

Uint8List _stsc(int sampleCount) {
  final body = BytesBuilder(copy: false)
    ..add(_u32(1))
    ..add(_u32(1))
    ..add(_u32(sampleCount))
    ..add(_u32(1));
  return _fullBox('stsc', 0, 0, body.toBytes());
}

Uint8List _stsz(List<int> sizes) {
  final body = BytesBuilder(copy: false)
    ..add(_u32(0))
    ..add(_u32(sizes.length));
  for (final size in sizes) {
    body.add(_u32(size));
  }
  return _fullBox('stsz', 0, 0, body.toBytes());
}

Uint8List _stco(int offset) {
  final body = BytesBuilder(copy: false)
    ..add(_u32(1))
    ..add(_u32(offset));
  return _fullBox('stco', 0, 0, body.toBytes());
}

Uint8List _matrix() {
  final body = BytesBuilder(copy: false)
    ..add(_u32(0x00010000))
    ..add(_u32(0))
    ..add(_u32(0))
    ..add(_u32(0))
    ..add(_u32(0x00010000))
    ..add(_u32(0))
    ..add(_u32(0))
    ..add(_u32(0))
    ..add(_u32(0x40000000));
  return body.toBytes();
}

Uint8List _fullBox(String type, int version, int flags, List<int> body) {
  final head = Uint8List(4);
  head[0] = version & 0xFF;
  head[1] = (flags >> 16) & 0xFF;
  head[2] = (flags >> 8) & 0xFF;
  head[3] = flags & 0xFF;
  return _box(type, [...head, ...body]);
}

Uint8List _box(String type, List<int> body) {
  final size = 8 + body.length;
  final out = Uint8List(size);
  out.setRange(0, 4, _u32(size));
  out.setRange(4, 8, type.codeUnits);
  out.setRange(8, size, body);
  return out;
}

Uint8List _u32(int value) => Uint8List(4)
  ..[0] = (value >> 24) & 0xFF
  ..[1] = (value >> 16) & 0xFF
  ..[2] = (value >> 8) & 0xFF
  ..[3] = value & 0xFF;

Uint8List _u16(int value) => Uint8List(2)
  ..[0] = (value >> 8) & 0xFF
  ..[1] = value & 0xFF;
