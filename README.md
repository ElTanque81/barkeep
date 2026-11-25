<p align="center"><img src="assets/logo.png" width="160" alt="Barkeep logo"></p>

# 🍺 Barkeep

**The tavern notice board of Gno.land.** Post a task, put GNOT on it, and pay whoever gets it done, with no middleman and no admin key.

Barkeep is a trustless bounty board built on [Gno.land](https://gno.land). A poster pins a task with a reward attached. The reward is locked in the realm's escrow. A hunter claims the task, delivers and submits proof. The poster approves and the realm pays the hunter on the spot. Every claim, rejection and payout is on-chain and public, so both sides build a reputation.

It ships as two pieces:

| Piece | Path | What it is |
|---|---|---|
| **Realm** | `gno.land/r/g1vx95s9pfwpg2flkw6x8z35546espgqemks8zkm/barkeep` | The live bounty board: GNOT escrow, payouts and a full UI rendered directly in gnoweb |
| **Package** | `gno.land/p/g1vx95s9pfwpg2flkw6x8z35546espgqemks8zkm/bounty/v0` | A reusable, coin-agnostic bounty engine any realm can import (DAOs, games, project treasuries) |

> Built for the [Gnome Tavern Hackathon](https://dorahacks.io/hackathon/gnome-tavern/detail).

## Demo video

▶️ [Watch the demo on YouTube](https://youtu.be/KoQ4hDvsmLA) (3 min, recorded on a local gnodev devnet running the deployed code)

## Live deployment (testnet `onyx-1`)

- Realm: [onyx.testnets.gno.land/r/g1vx95s9pfwpg2flkw6x8z35546espgqemks8zkm/barkeep](https://onyx.testnets.gno.land/r/g1vx95s9pfwpg2flkw6x8z35546espgqemks8zkm/barkeep)
- Package: [onyx.testnets.gno.land/p/g1vx95s9pfwpg2flkw6x8z35546espgqemks8zkm/bounty/v0](https://onyx.testnets.gno.land/p/g1vx95s9pfwpg2flkw6x8z35546espgqemks8zkm/bounty/v0)
- Deploy txs: `vtenS0Cs0pNSdd8xmMPO7eF5y25BVGU4ZrZkM8Xukeg=` (package, height 1410699), `dXuYAdUC1TPqXdnmJYjo90za2iTx5QyYr0yAXUcDz5U=` (realm, height 1410706)

## Why

Open-source ecosystems run on small tasks: translate a doc page, write a tutorial, fix a bug, design a logo, test a release. Today the reward is usually promised in a Discord message and paid by hand, if it gets paid at all. Barkeep makes the promise enforceable:

- **The money is there before the work starts.** You can't post a bounty without locking the reward.
- **Nobody can run away with it.** There is no owner or admin key; only the rules below move coins.
- **Ghosting doesn't work, on either side.** A poster who never reviews loses the right to refuse, and a hunter who never delivers loses the claim.

## How it works

```
Open ──Claim──▶ Claimed ──Submit──▶ Submitted ──Approve / Collect──▶ Paid 💰
 ▲  │             │                      │
 │  └──Cancel──▶ Cancelled (full refund) │
 └────────Release (claim expired) / Unclaim / Reject ◀┘
```

| Action | Who | Effect |
|---|---|---|
| `Post(title, description, claimHours)` + **send ugnot** | anyone | Pins a bounty; the attached GNOT is the reward (min 1 GNOT) |
| `Claim(id)` | anyone but the poster | Reserves the bounty for its claim window |
| `Submit(id, proof)` | hunter | Hands in a link, PR or tx hash (can be updated until reviewed) |
| `Approve(id)` | poster | Pays the reward to the hunter immediately |
| `Reject(id, reason)` | poster | Declines the work; the bounty goes back on the board |
| `Collect(id)` | hunter | Takes the reward if the poster didn't review within **72 h** |
| `Release(id)` | anyone | Reopens a bounty whose claim window expired |
| `Unclaim(id)` | hunter | Gives the bounty back voluntarily |
| `Cancel(id)` | poster | Withdraws an open bounty and refunds the reward |

Every action is a clickable link in the realm's gnoweb page: open a bounty, click **Claim this bounty**, and gnoweb opens the call form for your wallet ([Adena](https://adena.app)) with the arguments filled in.

### Pages

| Path | Shows |
|---|---|
| `:` (home) | Open bounties, live stats (open, in progress, escrow, paid out, patrons) and a **📌 Pin a new bounty** button |
| `:status/{open,claimed,submitted,paid,cancelled,all}` | Filtered boards with pagination |
| `:bounty/{id}` | Details, deadlines, proof, the actions available right now, and the full history |
| `:hunters` | 🏆 Hall of Hunters leaderboard |
| `:u/{address}` | Public reputation of any address, as hunter and as poster |
| `:help` | The rules in plain words |

### Reputation

Each address has public stats on both sides of the table:

- **As hunter:** completed, earned, rejected, abandoned. Score = `10 × completed − 3 × abandoned − 2 × rejected`.
- **As poster:** posted, paid out, rejections made, cancelled. A poster who rejects a lot is visible to everyone.

## Using it

### In the browser

1. Get test GNOT from the [faucet](https://faucet.gno.land) (network: testnet).
2. Open the realm page and connect Adena.
3. Click **📌 Pin a new bounty**, fill in title, description and claim hours, set the amount to send (e.g. `5000000ugnot` = 5 GNOT) and sign.

### With gnokey

```sh
REALM=gno.land/r/g1vx95s9pfwpg2flkw6x8z35546espgqemks8zkm/barkeep
NET="-chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443"

# post a 5 GNOT bounty with a 48h claim window
gnokey maketx call -pkgpath $REALM -func Post \
  -args "Translate the Gno docs intro to German" \
  -args "Page: docs/README.md. Deliver as a PR." \
  -args 48 \
  -send 5000000ugnot -gas-fee 10000ugnot -gas-wanted 10000000 $NET mykey

# claim it, then submit proof
gnokey maketx call -pkgpath $REALM -func Claim  -args 1 -gas-fee 10000ugnot -gas-wanted 10000000 $NET hunterkey
gnokey maketx call -pkgpath $REALM -func Submit -args 1 -args "https://github.com/…/pull/42" \
  -gas-fee 10000ugnot -gas-wanted 10000000 $NET hunterkey

# approve and pay
gnokey maketx call -pkgpath $REALM -func Approve -args 1 -gas-fee 10000ugnot -gas-wanted 10000000 $NET mykey
```

Read-only helpers for other realms and clients: `GetBounty(id)`, `Reputation(addr)`, `Escrowed()`.

## For builders: import the bounty engine

`gno.land/p/g1vx95s9pfwpg2flkw6x8z35546espgqemks8zkm/bounty/v0` contains the whole state machine (bounties, deadlines, history, reputation, leaderboard) and **never touches coins**. Your realm decides who is acting and holds the escrow; the package tells you when to pay. That makes it usable with GNOT, GRC20 tokens, points or anything else.

```go
package mydao

import (
	"time"

	"gno.land/p/g1vx95s9pfwpg2flkw6x8z35546espgqemks8zkm/bounty/v0"
)

var board = bounty.NewBoard(bounty.Config{MinReward: 1, ReviewWindow: 48 * time.Hour})

func PostTask(cur realm, title string, points int64) uint64 {
	// e.g. only DAO members may post; rewards are DAO points
	b, err := board.Post(cur.Previous().Address(), title, "", points, 7*24*time.Hour, time.Now())
	if err != nil {
		panic(err)
	}
	return b.ID
}

func ApproveTask(cur realm, id uint64) {
	b, err := board.Approve(id, cur.Previous().Address(), time.Now())
	if err != nil {
		panic(err)
	}
	mintPoints(b.Hunter, b.Reward) // your payout logic
}
```

API overview: `NewBoard`, `Post`, `Claim`, `Unclaim`, `Release`, `Submit`, `Approve`, `Collect`, `Reject`, `Cancel`, `Get`, `List(filter, offset, limit)`, `Count`, `ByStatus`, `ByAddress`, `Stats`, `Leaderboard`, `Escrowed`, `TotalPaid`, `Participants`.

## Security model

- **Escrow only through the rules.** The realm has no owner, no admin functions and no upgrade switch. Coins leave it only through `Approve`, `Collect` (to the hunter) or `Cancel` (back to the poster).
- **Accounting.** The package tracks `Escrowed()`; every payout subtracts exactly the reward that was added at `Post`.
- **Direct calls only for deposits.** `Post` requires a direct user call (`cur.Previous().IsUserCall()`), so `OriginSend` really describes the coins this realm received. Other denoms are refused, and the transaction reverts, so nothing gets stuck.
- **No accidental deposits.** Every non-payable function refuses attached coins.
- **Sanitized rendering.** Titles, descriptions, proofs and notes are user input and go through `gno.land/p/nt/markdown/sanitize/v0` (no injected links, scripts or layout breaks). Proof links are only rendered for `http(s)` URLs.
- **The board is unexported.** Nobody outside the realm can hold a pointer to it.

Known trade-off: a dishonest poster can reject good work and then cancel. Barkeep doesn't hide this, it records it: every rejection and cancellation is public on the poster's profile, and the submitted proof stays in the bounty's history.

## Tests

```sh
gno test -v ./p/bounty/v0   # 9 tests: state machine, deadlines, reputation, pagination
gno test -v ./r/barkeep     # 8 tests: escrow, payouts, refunds, validation, rendering
```

## Deploy

```sh
gnokey add mykey                 # create a key
# fund it at https://faucet.gno.land (testnet)
./deploy.sh mykey                # deploys the package, then the realm
```

`deploy.sh` publishes under the key's address namespace (`gno.land/{p,r}/<g1…>/…`), so no name registration is needed.

## Project structure

```
p/bounty/v0/
  bounty.gno        types: Bounty, Status, Event, Stats
  board.gno         Board: state machine, listing, reputation, leaderboard
  board_test.gno
r/barkeep/
  barkeep.gno       public crossing functions + GNOT escrow
  render.gno        gnoweb UI (mux routes, tx links, sanitized markdown)
  barkeep_test.gno
deploy.sh           testnet deployment with gnokey
```

## Roadmap

- GRC20 rewards (e.g. pay bounties in project tokens)
- Multiple contributors topping up one bounty (crowdfunded bounties)
- Optional arbiter for disputes (a third address chosen at post time)
- Bounty templates for DAOs via `gno.land/p/g1vx95s9pfwpg2flkw6x8z35546espgqemks8zkm/bounty/v0`

## License

MIT, see [LICENSE](LICENSE).
