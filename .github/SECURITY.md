# Security policy

## Supported versions

Only the latest release of `rtl_radar` on [pub.dev](https://pub.dev/packages/rtl_radar) gets security fixes. Older versions are not patched. Before you report a problem, update to the latest release and check that it still happens.

## How to report a vulnerability

Please report security problems by email to banitabaparsa@gmail.com. Do not open a public issue or pull request for them. Include:

- the `rtl_radar` version and your Flutter version (`flutter --version`)
- the steps to reproduce the problem, or a small project that shows it
- what you expected to happen, and what happened instead

## What to know

- The package makes no network requests of its own.
- The overlay is off in release builds by default.
- The package has no runtime dependencies beyond the Flutter SDK, and it is meant to stay that way.
- `dart run rtl_radar:fix` reads files only under the folders or files you give it (`lib` by default). It writes to them only when you pass `--apply`.
