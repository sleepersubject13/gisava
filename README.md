# GISAVA

GISAVA is a non-custodial savings application built with Flutter and Solidity. Its goal is to make setting digital assets aside feel calm, clear, and approachable, while keeping users in control through embedded wallets and an open savings smart contract.

> **Disclaimer:** GISAVA is an experimental V1 project. Neither the mobile application nor the smart contract has undergone a third-party security audit. Do not use it to store, transfer, or manage real funds. Use Base Sepolia test network and test tokens only.

## Features in V1

- **Authentication & Embedded Wallets:** Google sign-in and embedded Ethereum wallet creation through Privy (`privy_flutter`), preserving a single application-wide `Privy` instance.
- **Home Dashboard:** Separate visibility into funds inside the GISAVA smart contract versus funds in the user's embedded wallet, paired with an accumulation mosaic visual and quick actions.
- **Savings & Personal Goals:** Per-asset savings breakdown (ETH and configured ERC-20 tokens such as USDC) plus optional local personal targets stored on the device.
- **Deposits & Withdrawals:** Custom numeric keypad with `BigInt` precision, gas-aware max calculation for native ETH, scoped ERC-20 approvals (exact deposit amount, never unlimited), fee estimates, and an explicit review step.
- **Transaction Lifecycle & Activity:** Distinct tracking across preparation, approval, wallet authorization, submission, confirmation polling, reverts, and uncertain timeouts, with receipt reconciliation on refresh and Base Sepolia explorer links.
- **Wallet Screen:** Address display, copy action, scannable QR code, network safety reminder, and Base Sepolia balances.
- **Settings & Accessibility:** Light and dark themes, balance hiding, reduced-motion toggle, contextual help sheets, and an opt-in Development Preview mode for UI inspection without live contract data.

## Built With

- [Flutter](https://flutter.dev/) (Material 3)
- [Riverpod](https://riverpod.dev/) (manually declared providers, no code generation)
- [GoRouter](https://pub.dev/packages/go_router) (`StatefulShellRoute` + auth-aware redirects)
- [Privy](https://www.privy.io/) (`privy_flutter` 0.11.0)
- [web3dart](https://pub.dev/packages/web3dart) & `wallet` for Ethereum JSON-RPC and ABI encoding
- [Solidity / Foundry](https://getfoundry.sh/) (`Gisava.sol`)
- [Base Sepolia](https://www.base.org/) (chain ID `84532`)

## Architecture

GISAVA follows a feature-first Clean Architecture layout:

```text
lib/
├── app/
│   ├── app.dart                  # Root MaterialApp.router, themes, reduced-motion wrapper
│   └── router/                   # GoRouter routes, auth redirects, refresh notifier
├── core/
│   ├── auth/                     # Single Privy instance and auth state stream provider
│   ├── blockchain/               # NetworkConfig, GisavaContractAbi, error mapping, tx executor
│   ├── formatting/               # BigInt-only TokenAmount parser & formatter
│   ├── persistence/              # SharedPreferences provider (optional in tests)
│   ├── theme/                    # GisavaColors, GisavaTypography, GisavaTheme, appearance state
│   └── widgets/                  # GisavaMark, AccumulationMosaic, AmountKeypad, StatusBadge
├── features/
│   ├── auth/                     # Google login, logout cleanup, splash & login screens
│   ├── home/                     # AppShell (4 tabs) and HomeScreen dashboard
│   ├── onboarding/               # Concise single-screen product introduction
│   ├── savings/                  # Savings overview, deposits, withdrawals, local goals, preview repo
│   ├── settings/                 # Preferences, network info, dev preview switcher, help screen
│   ├── transactions/             # Local activity persistence, receipt reconciliation, ActivityScreen
│   └── wallet/                   # Embedded wallet retrieval, balances, WalletScreen + QR
└── main.dart
```

### Riverpod Conventions

- Providers are declared manually (`Provider`, `NotifierProvider`, `AsyncNotifierProvider`, `StreamProvider`, `FutureProvider`) without `riverpod_generator`.
- External SDKs (`Privy`, `Web3Client`, `SharedPreferences`) are isolated behind repository interfaces and providers.
- Account-scoped state (`walletControllerProvider`, `savingsOverviewProvider`, `goalsControllerProvider`, `activityControllerProvider`) is invalidated and preview mode is reset on logout.

### Navigation Structure

- `/splash`: Initialization and recoverable startup error screen.
- `/onboarding`: Single-screen product overview (accessible from login and settings).
- `/login`: Google sign-in via Privy.
- Main shell (`StatefulShellRoute.indexedStack`): `/` (Home), `/savings` (Savings), `/activity` (Activity), `/settings` (Settings).
- Detail/action routes: `/wallet`, `/deposit`, `/withdraw`, `/help`.

### Theme & Typography

- Warm Paper & Deep Forest light palette (`#F8F7F1`, `#183C32`, `#BCE58C`) and intentionally designed Night Forest dark palette (`#0E1814`, `#15231E`, `#BCE58C`) defined in `lib/core/theme/gisava_colors.dart`.
- Bundled OFL fonts in `assets/fonts/`: `PlusJakartaSans` (UI & headings) and `JetBrainsMono` (addresses & hashes), with tabular numerals enabled on financial figures.

## Smart Contract & Blockchain Integration

### Network Configuration

- Development network: **Base Sepolia** (`chainId: 84532`, RPC `https://sepolia.base.org`, Explorer `https://sepolia-explorer.base.org`).
- Base Mainnet metadata is defined in `NetworkConfig`, with `mainnetEnabled: false` enforced during development.

### ABI Location & Updating After Recompilation

The compiled ABI lives at:

```text
assets/contracts/gisava.json
```

If `Gisava.sol` is modified and recompiled in the Foundry project (`forge build`), extract the updated `"abi"` array from `out/Gisava.sol/Gisava.json` into `assets/contracts/gisava.json` using the wrapper format:

```json
{
  "contractName": "Gisava",
  "abi": [ ... ]
}
```

### Transaction Signing, Preparation, and Confirmation

1. **Preparation (`BlockchainTransactionExecutor.prepareTransaction`):** Verifies the RPC chain ID (`84532`), fetches the pending nonce, estimates gas (with a 20% safety buffer), queries gas price, and checks that native ETH covers `value + estimatedMaxFee`.
2. **ERC-20 Approval:** For token deposits where `allowance < amount`, `Web3SavingsRepository` first prepares and submits `approve(gisavaContract, amount)` scoped strictly to the deposit amount, awaits its receipt, and then proceeds to `depositToken`.
3. **Signing (`PrivyEthereumTransactionSigner`):** Uses `EmbeddedEthereumWallet.provider.request(EthereumRpcRequest.ethSignTransaction(...))` via Privy. Private keys are never exported or stored locally.
4. **Broadcasting & Confirmation:** Broadcasts the signed raw transaction through `Web3Client.sendRawTransaction` and polls `getTransactionReceipt` until confirmed, reverted, or timed out (recording every submitted transaction locally for later reconciliation).

## Getting Started (WSL & Android)

### Prerequisites

- Flutter SDK (`3.50.1` / Dart `3.14.0` tested in WSL)
- Android SDK / Emulator (on Windows or WSL)
- A Privy application configured for Android (`com.gisava.app`, allowed redirect scheme `gisava`, Google OAuth enabled)

### Environment Configuration

Keep `.env` committed with empty keys and configure your local values in `.env.local` (git-ignored):

```dotenv
PRIVY_APP_ID=your_privy_app_id
PRIVY_APP_CLIENT_ID=your_privy_app_client_id
GISAVA_CONTRACT_ADDRESS=
GISAVA_USDC_ADDRESS=
GISAVA_USDC_DECIMALS=6
```

Leave `GISAVA_CONTRACT_ADDRESS` and `GISAVA_USDC_ADDRESS` empty until you deploy `Gisava.sol` (and any test token) to Base Sepolia. When unset, the app still connects to Base Sepolia for native wallet ETH balances and clearly indicates that the savings contract is not yet configured.

### Running & Testing

```bash
flutter pub get
flutter analyze
flutter test
dart format --output=none --set-exit-if-changed lib test
flutter build apk --debug
```

### Using Development Preview Fixtures

Open **Settings -> Development preview** to switch between simulated states (`New saver (0 balance)`, `Active saver (ETH + USDC)`, `Pending & failed activity`, `Network error state`) or `Live Base Sepolia`. Active preview scenarios display an unmistakable banner and never masquerade as live on-chain data.

## Known Limitations

- **Contract deployment pending:** `Gisava.sol` is compiled and integrated via `assets/contracts/gisava.json`, while `.env.local` does not yet specify a deployed Base Sepolia contract address.
- **Activity history scope:** Because standard JSON-RPC nodes do not provide full indexed account history, the Activity tab displays transactions initiated from GISAVA on the local device and reconciles their on-chain receipts.
- **Platform focus:** Android (`minSdk 28`, `compileSdk 35`) is the active build and test target for V1.
- **Experimental status:** Requires external smart contract audit, deployed testnet/mainnet contracts, legal/privacy URLs, and Privy production review before real funds can be supported.
