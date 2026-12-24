import 'package:gisava/core/theme/gisava_colors.dart';
import 'package:gisava/core/theme/gisava_theme.dart';
import 'package:material_ui/material_ui.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final topics = [
      const _HelpTopic(
        title: 'Wallet balance vs. savings balance',
        body:
            'Your embedded wallet holds assets ready to spend or pay network fees. '
            'Your GISAVA savings balance shows assets deposited into the GISAVA '
            'smart contract under your wallet address.',
      ),
      const _HelpTopic(
        title: 'Why network fees are required',
        body:
            'Every on-chain action (approving a token, adding savings, or withdrawing) '
            'requires a small amount of ETH on Base Sepolia to pay network validators. '
            'GISAVA does not charge a separate fee on top of network gas.',
      ),
      const _HelpTopic(
        title: 'Why ERC-20 approval comes first',
        body:
            'Tokens like USDC require you to grant permission before the savings '
            'contract can move them. GISAVA asks to approve only the exact amount '
            'you choose to deposit, rather than an unlimited allowance.',
      ),
      const _HelpTopic(
        title: 'What pending confirmation means',
        body:
            'Submitting a transaction sends it to the network, while confirmation means '
            'it has been included in a block and verified by a receipt. If confirmation '
            'takes longer than expected, check Activity before trying again.',
      ),
      const _HelpTopic(
        title: 'What non-custodial ownership means',
        body:
            'Only your embedded wallet can authorize deposits or withdrawals for your '
            'address. Keep in mind that non-custodial apps still carry smart contract, '
            'stablecoin, network, and wallet-provider risks.',
      ),
      const _HelpTopic(
        title: 'How to receive supported assets',
        body:
            'Open Embedded Wallet to copy your address or scan your QR code. Make sure '
            'transfers are sent on Base Sepolia and use ETH or supported tokens.',
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Help & explanations')),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          itemCount: topics.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final topic = topics[index];
            final colors = context.gisavaColors;
            final theme = Theme.of(context);
            return Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(GisavaRadii.lg),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(topic.title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    topic.body,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.inkMuted,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HelpTopic {
  const _HelpTopic({required this.title, required this.body});

  final String title;
  final String body;
}
