"""CI-only packaging patch. Output must be signed before device installation."""
from pathlib import Path
p = Path("build-system/bazel-rules/rules_apple/apple/internal/partials/provisioning_profile.bzl")
s = p.read_text()
a = "    if not profile_artifact:\n        fail("
assert s.count(a) == 1, "Upstream provisioning partial changed"
s = s.replace(a, "    if not profile_artifact:\n        return struct(bundle_files = [])\n        fail(", 1)
# Remove now-unreachable fail block entirely.
start = s.index("        fail(", s.index("    if not profile_artifact:"))
end = s.index("    # Create intermediate", start)
s = s[:start] + "\n" + s[end:]
p.write_text(s)
