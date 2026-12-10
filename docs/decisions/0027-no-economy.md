# 0027: no currency, no store

- Date: 2026-12-09
- Initials: pending

## Context
Phase 27 is a decision gate. The product has no monetization (product decision; rule R-33 forbids store, ad and currency elements). The audience includes children under 13. Nothing here is legal advice.

## Options
1. Build nothing (default).
2. Soft currency for cosmetics.
3. Paid premium or in-app purchases.

## Decision
Option 1. No currency, no wallet, no entitlement field in the profile, no billing library, no purchase wording. `IWallet` stays reserved and unbuilt. Rewards are level unlocks only (Phase 26).

## Consequences
Changing this needs a new decision, a named privacy owner and legal adviser, and store-listing work in Phase 36. The owner has not been asked the two written questions of 027.1; this record stands on the existing product decision and must be confirmed by the owner.

## Amendment, 2026-12-10: collectible coins
Asked for by the team. A level may have coins to pick up, counted on screen during the run as a score. They are not a currency: they cannot be bought, spent, traded or exchanged, nothing is kept in the profile after the run, and there is no wallet, store or purchase wording. Each coin also gives back a little push energy.

So the word "coin" is allowed in source, data and player text. Everything else above stays: spending coins on anything, or keeping a balance between runs, is option 2 and needs a new decision, a named privacy owner and legal advice.

## Verification
`tests/unit/test_monetization_absence.gd` fails on billing, wallet, currency and purchase words in source, data, scenes and player text; on an addons folder, a Gradle build or a billing, network, location, account or advertising permission in the export presets; and on any currency-like field in the profile. The packaged-APK check (no permissions, no `src/dev` in release) is recorded in `docs/environment.md` per build. A screen walk on the phone is still to do.
