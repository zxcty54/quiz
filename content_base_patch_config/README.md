# content_base config fixes — two files

Two small data errors on `zxcty54/content_base` `main`. The agent token cannot
write to that repo (HTTP 403), so both corrected files are delivered here,
ready to paste over the existing ones at the repository root.

Both were generated from the current `main` (`9819d2dd61`) and only the fields
described below were changed — everything else is byte-for-byte what is already
live.

## 1. `sectional_data.json` — 11 BPSC sets were hidden

`bpsc` declared 7 sets while `sectional_mock/bpsc/cce/` holds 18 files
(`1-8, 10, 14, 18, 19, 22, 23, 25-28`), so 11 sets never appeared in the app.

```diff
 "bpsc": {
-  "total_sets": 7,
-  "set_numbers": [1, 2, 3, 4, 5, 6, 7],
+  "total_sets": 18,
+  "set_numbers": [1, 2, 3, 4, 5, 6, 7, 8, 10, 14, 18, 19, 22, 23, 25, 26, 27, 28],
```

Verified after the change: **126 set paths, 0 missing** (was 115 paths). Every
other key is untouched.

Safe to apply before the next APK ships — builds already installed ignore
`set_numbers` and keep using `total_sets`, and the recursive sectional folder
code reads this file live through the Cloudflare proxy (TTL 300 s), so the extra
sets appear within about five minutes with no rebuild.

## 2. `app_config.json` — featured mock pointed at a path that does not exist

`promo_banners[0]` ("BPSC Mega Mock 01") and `featured_mock` both referenced
`bpsc/science/Modern History/set1.json`. That path exists nowhere in the
repository, so the banner opened nothing.

```diff
-"json": "bpsc/science/Modern History/set1.json"
+"json": "sectional_mock/bpsc/cce/set1.json"
```

Both occurrences (2 total) were corrected. The replacement exists in the repo.
No other field was changed.

## Applying

Copy both files to the root of `content_base` on `main`, overwriting the
existing ones. Or cherry-pick just the two diffs above if you would rather edit
in the GitHub UI.

## Still open, not covered here

- `confusion_busters/` and `trap_to_truth/` are not merged to `main` (0 files),
  so neither widget can go live until that merge happens. The content fix for
  the 66 templated subtopics is in `content_base_patch_widgets/`.
