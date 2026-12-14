# Remote mock marking and timer rules

The app fetches `mock_exam_rules.json` from the root of `zxcty54/content_base` on opening a new mock. The file at the root of this repository is the complete starter copy; it must be published to the **content_base** root for remote control to take effect. Existing installed APKs without this feature do not fetch it and must first be updated once.

## Update in GitHub browser

1. First time, create `mock_exam_rules.json` at the root of content_base by pasting the full starter file. Subsequently edit that file in GitHub.
2. Edit the existing exam's entry in `profiles`, and change `revision` to a new short value. Save/commit the JSON to content_base's main branch. Do not delete fields or break JSON syntax.
3. A new test fetches the latest valid config. It displays Online (GitHub or proxy), Cached, or Built-in with the applicable profile. A proxy can cache responses; if online fetching is unavailable, the last valid cached config is used, otherwise built-in defaults are used. Cached/default rules may be out of date.

## Fields

- `correct`: points for a correct answer (positive).
- `wrong_penalty`: points **subtracted**, not a negative number. Use `{"numerator": 1, "denominator": 3}` for exact one-third.
- `blank_penalty`: points subtracted for a completely blank response. May differ from wrong penalty.
- `explicit_skip`: `true` enables one dedicated, zero-mark skip option. `skip_index` is its zero-based position (E = 4, F = 5); the skip option must be the last option. `skip_label_en` and `skip_label_hi` provide the displayed labels. The engine adds the skip option when absent, or accepts it if the existing last option matches a skip label. An incompatible set is blocked rather than mis-scored. `false` removes a recognised existing last skip option. A different number of ordinary answer options can be read from the question JSON; if a skip option is enabled, update `skip_index` accordingly.
- `full_minutes`, `sectional_minutes`: durations in minutes, 1–360.
- `label`, `provisional`: user-visible label and reference-only warning. Rules must be verified against the applicable exam notice; an example is not a guarantee of correctness.
- `routes`: lowercase folder prefixes ending in `/`, mapped to profile IDs. Longest prefix wins. The engine falls back to its bundled rules when a path has no matching route. Add a new profile and route to control a new mock folder without rebuilding.
- `full_paths`: lowercase folder prefixes ending in `/` identifying full mocks; other matching routes use the sectional timer. Include any new full mock folder here.
- `schema_version`: leave at `1`; unsupported schema or any invalid profile invalidates the **entire** document. Values must be finite nonnegative numbers <=100 (correct must be >0), or numerator/denominator objects with integer numerator and positive integer denominator. Revision and label must not be empty.

Scores are raw mock scores, not normalized scores or predicted cutoffs. An in-progress attempt saves a snapshot of its scoring rules and its remaining time: a later JSON update does **not** silently change it. Restart the mock for new rules. Old attempts without a snapshot offer resume under the previous built-in profile or restart under current rules. Completed scores are not recalculated. Custom/batch tests and the retired shared SSC/NTPC path retain their existing behavior; the remote JSON applies to mapped sectional_mock folders.

This version supports single-correct MCQs, a configurable final skip option, per-question uniform marks and timers. Multiple correct answers, section-specific weights within one test, or other new response types require an engine change; JSON cannot implement arbitrary new logic.
