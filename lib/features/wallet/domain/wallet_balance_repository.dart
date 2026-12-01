abstract interface class WalletBalanceRepository {
  Future<BigInt> getNativeBalance(String walletAddress);
}
