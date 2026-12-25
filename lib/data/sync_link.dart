import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:sodium/sodium.dart';

/// Why a Sync stopped. Unless it stopped at the very last word (ADR 0064),
/// nothing changed on either phone.
enum SyncProblem {
  /// What was scanned is not a code this Qirsh knows.
  notACode,

  /// The phones can't reach each other: another network, or one that keeps
  /// its devices apart.
  cannotConnect,

  /// The connection was cut, or the other phone stopped or went silent.
  lost,

  /// As [lost], but on the phone that scanned, after it said that it is ready:
  /// nothing changed here, and the other phone may already have saved.
  lostLate,

  /// The user stopped it on this phone.
  cancelled,
  updateThisPhone,
  updateOtherPhone,

  /// Neither phone has a Passphrase yet.
  noPassphrase,

  /// Too many wrong Passphrases or Recovery Codes.
  wrongSecret,

  /// What arrived is changed, too large, or not from one of the user's phones.
  damaged,
}

class SyncException implements Exception {
  const SyncException(this.problem);

  final SyncProblem problem;

  @override
  String toString() => 'SyncException: ${problem.name}';
}

/// What the QR code says: where to connect, and a one-time public key. Nothing
/// in it opens the data.
class Invite {
  const Invite(this.addresses, this.port, this.key);

  factory Invite.parse(String text) {
    try {
      final json = jsonDecode(text) as Map<String, dynamic>;
      final addresses = (json['a'] as List).cast<String>().toList();
      final port = json['p'] as int;
      final key = base64Url.decode(json['k'] as String);
      if (json['v'] == 1 &&
          addresses.isNotEmpty &&
          addresses.length <= 16 &&
          // Addresses only: a code must not make the phone look up a name.
          addresses.every((a) => InternetAddress.tryParse(a) != null) &&
          port > 0 &&
          port < 65536 &&
          key.length == 32) {
        return Invite(addresses, port, key);
      }
    } on Object {
      // Not one of ours.
    }
    throw const SyncException(SyncProblem.notACode);
  }

  final List<String> addresses;
  final int port;
  final Uint8List key;

  @override
  String toString() => jsonEncode({
    'v': 1,
    'a': addresses,
    'p': port,
    'k': base64Url.encode(key),
  });
}

/// How long the other phone may say nothing.
const syncPatience = Duration(minutes: 1);

/// The encrypted connection between two phones: libsodium's key exchange with
/// the public key from the QR code, then its secret stream each way. Any
/// message that was changed, dropped or repeated ends it.
class SyncLink {
  SyncLink._(
    Sodium sodium,
    Socket socket,
    _Input input,
    SessionKeys keys,
    this._transcript, {
    required this._host,
    required this._patience,
  }) : _sodium = sodium,
       _socket = socket,
       _keys = keys,
       _in = StreamIterator(
         sodium.crypto.secretStream.pullEx(
           cipherStream: _frames(input).map(SecretStreamCipherMessage.new),
           key: keys.rx,
         ),
       ) {
    _sent = socket
        .addStream(
          sodium.crypto.secretStream
              .pushEx(
                messageStream: _out.stream.map(SecretStreamPlainMessage.new),
                key: keys.tx,
              )
              .map((m) {
                _taken++;
                return _frame(m.message);
              }),
        )
        .then((_) => socket.close())
        // A cut line shows when reading.
        .then((_) {}, onError: (_) {});
  }

  /// Connects to the phone that shows [invite], on every address at once: the
  /// first to answer wins. A refusal may pass (an iPhone refuses while it still
  /// asks for the local network), so each is tried again until [reach] is up.
  static Future<SyncLink> connect(
    Sodium sodium,
    Invite invite, {
    Duration patience = syncPatience,
    Duration reach = const Duration(seconds: 15),
  }) async {
    final won = Completer<Socket>();
    final time = Stopwatch()..start();
    Future<void> reachAt(String address) async {
      while (!won.isCompleted && time.elapsed < reach) {
        try {
          final socket = await Socket.connect(
            address,
            invite.port,
            timeout: reach - time.elapsed,
          );
          return won.isCompleted ? socket.destroy() : won.complete(socket);
        } on IOException {
          await Future<void>.delayed(const Duration(seconds: 1));
        }
      }
    }

    unawaited(
      Future.wait(invite.addresses.map(reachAt)).then((_) {
        if (!won.isCompleted) {
          won.completeError(const SyncException(SyncProblem.cannotConnect));
        }
      }),
    );
    final socket = await won.future;
    socket.done.ignore();
    final mine = sodium.crypto.kx.keyPair();
    try {
      final keys = sodium.crypto.kx.clientSessionKeys(
        clientPublicKey: mine.publicKey,
        clientSecretKey: mine.secretKey,
        serverPublicKey: invite.key,
      );
      socket.add(mine.publicKey);
      return SyncLink._(
        sodium,
        socket,
        _Input(socket),
        keys,
        [...invite.key, ...mine.publicKey],
        host: false,
        patience: patience,
      );
    } on Object {
      // A public key that can't be one.
      socket.destroy();
      throw const SyncException(SyncProblem.notACode);
    } finally {
      mine.secretKey.dispose();
    }
  }

  static const _part = 64 * 1024;

  /// No message is longer, with room for what the encryption adds.
  static const _maxFrame = _part + 64;

  final Sodium _sodium;
  final Socket _socket;
  final SessionKeys _keys;
  final StreamIterator<SecretStreamPlainMessage> _in;
  final _out = StreamController<Uint8List>();
  late final Future<void> _sent;

  /// Both public keys: these two phones, this once.
  final List<int> _transcript;
  final bool _host;
  final Duration _patience;

  /// How many messages the network has taken so far.
  var _taken = 0;
  var _cancelled = false, _final = false;
  bool get cancelled => _cancelled;

  /// [last]: from here on the other phone may merge, so it is too late to
  /// [cancel].
  void send(Map<String, Object?> message, {bool last = false}) {
    if (_cancelled) throw const SyncException(SyncProblem.cancelled);
    _final = last;
    _out.add(utf8.encode(jsonEncode(message)));
  }

  /// The user stops it: whatever this phone waits for ends as cancelled.
  void cancel() {
    if (_final) return;
    _cancelled = true;
    _socket.destroy();
  }

  Future<Map<String, dynamic>> message({Duration? patience}) async =>
      jsonDecode(utf8.decode(await _next(patience ?? _patience)))
          as Map<String, dynamic>;

  void sendFile(Uint8List file) {
    send({'size': file.length});
    for (var i = 0; i < file.length; i += _part) {
      _out.add(
        Uint8List.sublistView(
          file,
          i,
          i + _part < file.length ? i + _part : file.length,
        ),
      );
    }
  }

  Future<Uint8List> file({required int maxBytes}) async {
    final size = (await message())['size'] as int;
    if (size < 0 || size > maxBytes) {
      throw const SyncException(SyncProblem.damaged);
    }
    final file = BytesBuilder(copy: false);
    while (file.length < size) {
      final part = await _next(_patience);
      if (part.isEmpty || file.length + part.length > size) {
        throw const SyncException(SyncProblem.damaged);
      }
      file.add(part);
    }
    return file.takeBytes();
  }

  /// Shows the other phone that this one holds [dataKey], without giving it
  /// away. Worth nothing on another connection, or sent back.
  Uint8List proof(Uint8List dataKey) => _withProofKey(
    dataKey,
    (key) => _sodium.crypto.auth(
      message: _claim(host: _host),
      key: key,
    ),
  );

  bool proves(Uint8List tag, Uint8List dataKey) =>
      tag.length == _sodium.crypto.auth.bytes &&
      _withProofKey(
        dataKey,
        (key) => _sodium.crypto.auth.verify(
          tag: tag,
          message: _claim(host: !_host),
          key: key,
        ),
      );

  Uint8List _claim({required bool host}) =>
      Uint8List.fromList([host ? 1 : 0, ..._transcript]);

  /// The data key itself only ever encrypts: proofs get a key made from it.
  T _withProofKey<T>(Uint8List dataKey, T Function(SecureKey key) use) {
    final master = _sodium.secureCopy(dataKey);
    SecureKey? key;
    try {
      key = _sodium.crypto.kdf.deriveFromKey(
        masterKey: master,
        context: 'syncauth',
        subkeyId: BigInt.one,
        subkeyLen: _sodium.crypto.auth.keyBytes,
      );
      return use(key);
    } finally {
      key?.dispose();
      master.dispose();
    }
  }

  /// Waits for the next message, for as long as this phone's own are still
  /// being taken: a slow line is not a silent phone.
  Future<bool> _arrives(Duration patience) async {
    final next = _in.moveNext();
    while (true) {
      final before = _taken;
      try {
        return await next.timeout(patience);
      } on TimeoutException {
        if (_taken == before) rethrow;
      }
    }
  }

  Future<Uint8List> _next(Duration patience) async {
    try {
      // The last, empty message says that the other phone hung up.
      if (await _arrives(patience) &&
          _in.current.tag != SecretStreamMessageTag.finalPush) {
        return _in.current.message;
      }
    } on SyncException {
      rethrow;
    } on TimeoutException {
      throw const SyncException(SyncProblem.lost);
    } on IOException {
      throw const SyncException(SyncProblem.lost);
    } on StreamClosedEarlyException {
      throw const SyncException(SyncProblem.lost);
    } on Object {
      throw const SyncException(SyncProblem.damaged);
    }
    throw const SyncException(SyncProblem.lost);
  }

  /// Lets what was sent arrive, then hangs up. Closing a socket with something
  /// unread in it can throw away what the other phone hasn't read yet.
  Future<void> close() async {
    unawaited(_out.close());
    try {
      await () async {
        await _sent;
        while (await _in.moveNext()) {}
      }().timeout(const Duration(seconds: 3));
    } on Object {
      // Gone already.
    }
    _socket.destroy();
    _keys.dispose();
  }

  static Uint8List _frame(Uint8List message) => Uint8List(4 + message.length)
    ..buffer.asByteData().setUint32(0, message.length)
    ..setAll(4, message);

  static Stream<Uint8List> _frames(_Input input) async* {
    while (true) {
      final head = await input.take(4);
      if (head == null) return;
      final length = ByteData.sublistView(head).getUint32(0);
      if (length > _maxFrame) throw const SyncException(SyncProblem.damaged);
      final message = await input.take(length);
      if (message == null) return;
      yield message;
    }
  }
}

/// The phone that shows the code.
class SyncListener {
  SyncListener._(
    this._sodium,
    this._server,
    this._keys,
    this.invite,
    this._patience,
  );

  /// Listens on [bind] and invites to [addresses], by default all of this
  /// phone's.
  static Future<SyncListener> open(
    Sodium sodium, {
    List<String>? addresses,
    InternetAddress? bind,
    Duration patience = syncPatience,
  }) async {
    final mine =
        addresses ??
        [
          for (final i in await NetworkInterface.list(
            type: InternetAddressType.IPv4,
          ))
            for (final a in i.addresses) a.address,
        ].take(16).toList();
    // On no network at all.
    if (mine.isEmpty) throw const SyncException(SyncProblem.cannotConnect);
    final server = await ServerSocket.bind(bind ?? InternetAddress.anyIPv4, 0);
    final keys = sodium.crypto.kx.keyPair();
    return SyncListener._(
      sodium,
      server,
      keys,
      Invite(mine, server.port, keys.publicKey),
      patience,
    );
  }

  final Sodium _sodium;
  final ServerSocket _server;
  final KeyPair _keys;
  final Invite invite;
  final Duration _patience;

  /// Waits for the phone that scanned the code, and gives its first message.
  /// Then the code is used up. A connection that says nothing, or doesn't know
  /// the public key, is passed over: the scanning phone tries every address at
  /// once and drops the ones it doesn't need.
  Future<(SyncLink, Map<String, dynamic>)> accept() {
    final won = Completer<(SyncLink, Map<String, dynamic>)>();
    _server.listen(
      (socket) async {
        // Connections that say nothing must not fill the memory, nor keep the
        // real phone out: it speaks at once, so the oldest makes room.
        if (_waiting.length >= 16) _waiting.first.destroy();
        _waiting.add(socket);
        final greeted = await _greet(socket);
        _waiting.remove(socket);
        if (greeted == null) return;
        if (_closed || won.isCompleted) return greeted.$1.close();
        _accepted = greeted.$1;
        won.complete(greeted);
        await close();
      },
      onDone: () {
        if (!won.isCompleted) {
          won.completeError(const SyncException(SyncProblem.cancelled));
        }
      },
    );
    return won.future;
  }

  Future<(SyncLink, Map<String, dynamic>)?> _greet(Socket socket) async {
    socket.done.ignore();
    const wait = Duration(seconds: 10);
    SyncLink? link;
    try {
      final input = _Input(socket);
      final theirs = (await input.take(32).timeout(wait))!;
      // The secret key is gone, and using it would crash the app.
      if (_closed) throw const SyncException(SyncProblem.cancelled);
      link = SyncLink._(
        _sodium,
        socket,
        input,
        _sodium.crypto.kx.serverSessionKeys(
          serverPublicKey: _keys.publicKey,
          serverSecretKey: _keys.secretKey,
          clientPublicKey: theirs,
        ),
        [...invite.key, ...theirs],
        host: true,
        patience: _patience,
      );
      return (link, await link.message(patience: wait));
    } on Object {
      socket.destroy();
      await link?.close();
      return null;
    }
  }

  SyncLink? _accepted;
  final _waiting = <Socket>{};
  var _closed = false;

  /// The code no longer works.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _keys.secretKey.dispose();
    await _server.close();
  }

  /// Also stops the Sync that began with it.
  Future<void> cancel() async {
    _accepted?.cancel();
    await close();
  }
}

/// A socket read a number of bytes at a time.
class _Input {
  _Input(Stream<Uint8List> socket) : _parts = StreamIterator(socket);

  final StreamIterator<Uint8List> _parts;
  var _over = Uint8List(0);

  /// Null when the socket ends before [count] bytes came.
  Future<Uint8List?> take(int count) async {
    final got = BytesBuilder(copy: false)..add(_over);
    while (got.length < count) {
      if (!await _parts.moveNext()) return null;
      got.add(_parts.current);
    }
    final all = got.takeBytes();
    _over = Uint8List.sublistView(all, count);
    return Uint8List.sublistView(all, 0, count);
  }
}
