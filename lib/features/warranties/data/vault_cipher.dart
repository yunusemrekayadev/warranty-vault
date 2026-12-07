import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

class VaultCipher {
  VaultCipher(this.key);

  final SecretKey key;
  final AesGcm _algorithm = AesGcm.with256bits();

  Future<Uint8List> seal(List<int> plaintext, List<int> context) async {
    final box = await _algorithm.encrypt(
      plaintext,
      secretKey: key,
      aad: context,
    );
    return box.concatenation();
  }

  Future<Uint8List> open(Uint8List ciphertext, List<int> context) async {
    final box = SecretBox.fromConcatenation(
      ciphertext,
      nonceLength: _algorithm.nonceLength,
      macLength: _algorithm.macAlgorithm.macLength,
    );
    return Uint8List.fromList(
      await _algorithm.decrypt(box, secretKey: key, aad: context),
    );
  }
}
