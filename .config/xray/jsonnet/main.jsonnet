local profiles = import 'profiles.libsonnet';
local profile = std.extVar('profile');

// Render exactly one profile selected by scripts/gen-config or Makefile.
if std.objectHas(profiles, profile) then
  profiles[profile]
else
  error 'unknown profile: ' + profile + '. Known profiles: ' + std.join(', ', std.objectFields(profiles))
