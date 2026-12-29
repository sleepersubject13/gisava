import 'package:flutter_test/flutter_test.dart';
import 'package:gisava/core/blockchain/gisava_abi.dart';
import 'package:wallet/wallet.dart';
import 'package:web3dart/web3dart.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('GisavaContractAbi', () {
    test(
      'loads compiled ABI asset and encodes contract selectors accurately',
      () async {
        final abi = await GisavaContractAbi.loadFromBundle();
        final contract = abi.bindGisava(
          EthereumAddress.fromHex('0x1111111111111111111111111111111111111111'),
        );
        final token = EthereumAddress.fromHex(
          '0x2222222222222222222222222222222222222222',
        );

        final depositNativeHex = bytesToHex(
          abi.encodeDepositNative(contract),
          include0x: true,
        );
        final withdrawNativeHex = bytesToHex(
          abi.encodeWithdrawNative(contract, BigInt.from(1000)),
          include0x: true,
        );
        final depositTokenHex = bytesToHex(
          abi.encodeDepositToken(contract, token, BigInt.from(5000000)),
          include0x: true,
        );
        final withdrawTokenHex = bytesToHex(
          abi.encodeWithdrawToken(contract, token, BigInt.from(5000000)),
          include0x: true,
        );

        // Selectors verified directly against Foundry Gisava.json methodIdentifiers
        expect(depositNativeHex, startsWith('0xdb6b5246'));
        expect(withdrawNativeHex, startsWith('0x84276d81'));
        expect(depositTokenHex, startsWith('0x338b5dea'));
        expect(withdrawTokenHex, startsWith('0x9e281a98'));
      },
    );
  });
}
