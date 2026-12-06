# Visuals Client

Base: official Telegram iOS, commit 4334a025cfdfcbf10ed5d98d5f07914797e7c19f.

Implemented foundation: Settings > Visuals in ProfileScreen, separate atomic JSON store,
enable switch, decimal balance strings, editable gift metadata, random batches of
100/500/1000, individual deletion, collection deletion and reset. UITableView reuses cells.
No TelegramCore asset or payment data is modified.

Not finished: real licensed gift catalog, Telegram gift animation renderer, collection
showcase, appearance/performance controls, legacy settings entry point, number formatting,
automated model tests and simulator/device verification. Metadata rows are not NFT renders.

## CI preparation

Push this checkout to your own GitHub repository. The Visuals IPA workflow is manual.
It requires the exact Xcode from versions.json (currently 27.1); the default hosted
runner is not guaranteed to include it. Version mismatch deliberately fails early.

Repository secrets:

- TELEGRAM_BUILD_CONFIGURATION_JSON: filled-in copy of build-system/template_minimal_development_configuration.json with your own API credentials and bundle/team IDs.
- TELEGRAM_CODESIGNING_ZIP_BASE64: base64 ZIP containing certs/ and profiles/ matching the upstream codesigning directory layout.
- TELEGRAM_P12_PASSWORD: password for the certificates.

This workflow currently uses upstream signed device builds. An unsigned device build
has not been verified; --disableProvisioningProfiles is documented for simulators only.
Do not upload credentials, certificates or provisioning profiles to git.

After a successful run, download Visuals-iPhone-IPA, extract Telegram.ipa and re-sign/install
with Sideloadly on Windows. Device installation, Apple account provisioning, push and
entitlements must still be verified. No IPA has yet been built in this environment.

Retain upstream licensing and publish modifications as required. Use your own app name
and icon before distribution, and clearly identify the client as unofficial.
