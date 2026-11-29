# Changelog

## v1 (`bounty/v1`, `barkeep/v1`)

Fixes the four design-level findings reported by [@Makabeez](https://github.com/Makabeez) in [issue #1](https://github.com/ElTanque81/barkeep/issues/1) (paid via bounty #1 on the Barkeep board). Thanks for the thorough report and the runnable PoC! Each finding is covered by a regression test in `p/bounty/v1/issue1_test.gno`.

| # | Finding | Fix in v1 |
|---|---|---|
| 1 | Claim squatting: a rejected hunter could re-claim the same bounty forever, and the poster could not cancel while it was claimed | A hunter whose submission was rejected is **barred** from claiming that bounty again (`ErrBarred`). The poster can **cancel a claimed bounty that has no submission yet**; this is shown publicly as `CancelledClaims` on the poster's profile. |
| 2 | Junk + 72 h silence = payout | The **review window is chosen per bounty** (`Post(…, claimHours, reviewHours)`), from 72 h up to 30 days. Posters who expect to be slow can give themselves more time. |
| 3 | The proof could change between review and approval | `Approve(id, proof)` **binds to the exact proof the poster reviewed**. If the hunter swapped it, the call fails with `ErrProofChanged`. The bounty page pre-fills the reviewed proof in the Approve link. |
| 4 | `History` grew without bound | Each bounty keeps at most `MaxHistory` (32) events: the `posted` event plus the most recent ones. `HistoryDropped` counts the rest, and the page says how many are hidden. |

Other changes:

- `Cancel` refuses bounties with a pending submission (`ErrHasSubmission`): approve or reject first.
- The detail table on the bounty page has a proper header.
- `Config` replaces `ReviewWindow` with `MinReviewWindow` / `MaxReviewWindow`. `Board.ReviewDeadline(b)` became `Bounty.ReviewDeadline()`.

### Migration

`bounty/v0` and the v0 realm stay deployed and unchanged (Gno packages are immutable), so anything importing v0 keeps working. For v1:

```diff
-import "gno.land/p/g1vx95s9pfwpg2flkw6x8z35546espgqemks8zkm/bounty/v0"
+import "gno.land/p/g1vx95s9pfwpg2flkw6x8z35546espgqemks8zkm/bounty/v1"

-board.Post(poster, title, desc, reward, claimWindow, now)
+board.Post(poster, title, desc, reward, claimWindow, reviewWindow, now)

-board.Approve(id, poster, now)
+board.Approve(id, poster, reviewedProof, now)
```

## v0 (`bounty/v0`, `barkeep`)

Initial release for the Gnome Tavern Hackathon: bounty engine, GNOT escrow realm, gnoweb UI, leaderboard and profiles.
