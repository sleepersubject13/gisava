# GISAVA

GISAVA is a non-custodial crypto savings app I'm building with Flutter and Solidity. The idea is to give users a simple way to save digital assets while keeping control of their funds through [embedded wallets](https://www.alchemy.com/dapps/best/embedded-wallets) and smart contracts.

Additionally, it is meant to demonstrate how to interract with deployed Smart Contracts directly from within a Flutter Application

The app uses [Privy](https://www.privy.io/) for authentication and embedded Ethereum wallets, with Base as its initial blockchain network.

This is a personal project and an ongoing experiment. I'm using it to explore smart contract development, wallet infrastructure, and building a complete Web3 application.

> **Disclaimer:** GISAVA is an experimental project built for learning and exploration. It has not been audited and is not intended for production use. Do not use it to store, transfer, or manage real funds or digital assets. Use test networks and test tokens only. The software is provided as-is, without guarantees of security, reliability, or fitness for any particular purpose.

## What's working

- Google sign-in through Privy.
- Embedded Ethereum wallet creation and retrieval.
- Base Sepolia RPC connectivity.
- Fetching and displaying native ETH balances.
- Wallet and authentication state management with Riverpod.

The savings contract and its integration with the app are still being developed.

## Built with

- [Flutter](https://flutter.dev/) for the mobile application.
- [Riverpod](https://riverpod.dev/) for state management.
- [GoRouter](https://pub.dev/packages/go_router) for navigation.
- [Privy](https://www.privy.io/) for authentication and embedded wallets.
- [Solidity](https://www.soliditylang.org/) for the savings smart contract.
- [web3dart](https://pub.dev/packages/web3dart) for Ethereum JSON-RPC interactions.
- [Base](https://www.base.org/) as the blockchain network.

## Getting started

### Requirements

You'll need:

- Flutter SDK and Dart SDK.
- Android Studio with an Android emulator, or a physical Android device.
- A Privy account.
- Git.

### Clone the repository

```bash
git clone https://github.com/sleepersubject13/gisava.git
cd gisava
```

Install the dependencies:

```bash
flutter pub get
```

### Configure Privy

GISAVA uses Privy for authentication and embedded wallet management. You'll need to create your own Privy application before running the app.

1. Sign in to the [Privy Dashboard](https://dashboard.privy.io/).
2. Create a new application.
3. Open the application's settings and locate its API keys.
4. Copy the **App ID** and **App Client ID**.

#### Configure the Android client

In your Privy application, add an Android mobile client.

Use the following configuration:

| Setting | Value |
|---|---|
| Client name | GISAVA Android |
| Environment | Development |
| App identifier | `com.gisava.app` |

The app identifier must match the Android `applicationId` in `android/app/build.gradle.kts`.

#### Enable Google login

1. Open the authentication or login settings in the Privy Dashboard.
2. Find Google under the OAuth login providers.
3. Enable Google.
4. Save your changes.

The current development setup works without custom Google OAuth client credentials. If you choose to use your own credentials, configure them in the dashboard as well.

#### Configure the redirect URL scheme

GISAVA uses `gisava` as its Android OAuth redirect scheme.

Add `gisava` to the allowed URL schemes in your Privy application settings.

The Android project already includes the Privy redirect activity and its corresponding intent filter in the manifest. Keep these in place when changing the redirect configuration.

### Configure environment variables

Create a `.env.local` file in the project root:

```dotenv
PRIVY_APP_ID=your_privy_app_id
PRIVY_APP_CLIENT_ID=your_privy_app_client_id
```

Replace the placeholder values with the credentials from your Privy Dashboard.

The file is excluded from Git, so your credentials won't be committed accidentally. Never commit your actual credentials to the repository.

### Run the app

Once the setup is complete:

```bash
flutter run --verbose
```

The app currently connects to Base Sepolia. You'll need test ETH on Base Sepolia to experiment with blockchain transactions.

## Running tests

Run the test suite:

```bash
flutter test
```

Run static analysis:

```bash
flutter analyze
```

Build a debug APK:

```bash
flutter build apk --debug --verbose
```

## Project structure

The code is organised by feature, with shared application infrastructure kept separate.

```text
lib/
├── app/
│   └── router/
├── core/
│   ├── auth/
│   └── blockchain/
├── features/
│   ├── auth/
│   └── wallet/
└── main.dart
```

- `app/` contains application-level configuration and routing.
- `core/` contains shared infrastructure, including authentication and blockchain clients.
- `features/` contains feature-specific presentation, domain, and data code.

## What's next

- Integrate the GISAVA savings smart contract.
- Support native ETH deposits and withdrawals.
- Add ERC-20 token deposits and withdrawals.
- Display transaction history.
- Add Base Mainnet support.
- Complete and verify the iOS setup.

## Platforms

GISAVA targets Android and iOS. Android is currently the primary development and testing platform.

## License

No license has been added yet.