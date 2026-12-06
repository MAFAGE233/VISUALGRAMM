# Telegram sideload troubleshooting

Current run 7 includes explicit Bazel disk-cache restore and save.
Save uses always() after the build when the restore step succeeded, including a cache miss.
A green restore step alone does not mean a cache hit.
After completion, inspect Save Bazel disk cache logs for a successful save and its key.
Cache eviction, size limits, cancellation, runner termination and network errors can prevent reuse.
Run 6 did not contain a save step; its intermediate outputs cannot be recovered.

If the application shows a black screen:
1. Keep the installed application and record which IPA/run was installed.
2. Distinguish an app remaining open from an app crashing.
3. For a crash, collect the application's own .ips report for the same timestamp.
4. For a persistent black screen, capture the device console during launch, filtering by the application's process.
5. Check App Group/container initialization, changed bundle identifier and entitlements after signing.
6. Fix the observed failure before launching another build.
7. Reuse the saved Bazel cache; changed targets and dependents still rebuild and relink.
A warm cache improves iteration but does not guarantee a particular build duration.

No diagnostic startup instrumentation has been added to the already-running build.
Its workflow and application binary cannot be edited mid-run.
