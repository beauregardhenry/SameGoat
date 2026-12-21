# App Store listing

Copy for App Store Connect. Character limits are Apple's; counts are noted where they bite.

## Name (30)
Same Goat: Family Chores

## Subtitle (30)
Chores, points and rewards

## Category
Primary: Lifestyle. Secondary: Productivity.

## Languages
English, Spanish. The Spanish App Store copy is in listing-es.md; add it as the Spanish (Mexico)
and Spanish (Spain) localizations in App Store Connect.

## Age rating
4+. No user-generated content leaves the family, no web access, no ads. The only purchase is the
yearly subscription, which only a parent can start (see below).

## Promotional text (170)
Chores, points and rewards that make kids want to help, plus projects for "guests are coming", a family board for the kitchen tablet, and a daily family mood check-in.

## Description (4000)
We're all in the same goat.

Same Goat turns everyday chores into something kids actually want to finish, and makes helping out feel like a family thing, not a battle.

Parents assign chores and set what each is worth, or let the app suggest fair points from how long it takes and how hard it is. Kids mark them done, add a note or a photo, and a parent confirms. Points only count once a grown-up says so.

EARN AND SAVE
• Points add up to rewards you choose together, or real pocket money in allowance mode.
• Kids pick a reward to save for and watch the goat sail toward it.
• Streaks, badges and celebrations make finishing feel great.

LESS NAGGING FOR PARENTS
• Approve or send back a chore straight from the notification, or with one tap in Review.
• Repeating chores, routines with checklists, chores kids take turns on, and "up for grabs" chores anyone can claim.
• Every chore can say how it helps the family and give a tip, so you don't have to repeat yourself.
• Start in seconds with ready-made chore ideas for ages 3 to 10+.

BIG JOBS, TOGETHER
• Projects like "Guests are coming", the garage or the yard: chores in the right order, shared out fairly, with regular chores on hold until it's done.
• Grown-ups' chores show up too, so kids see that everyone pitches in.

FITS REAL LIFE
• "How much energy?" suggests what fits right now, and kids get one reset pass a day.
• Let kids choose from a menu of chores; big-picture tiles for little ones who can't read yet.
• Vacation pause, due times, extra credit and a family board for the kitchen tablet.
• A daily family mood check-in, with gentle ideas for lifting everyone's spirits.

MADE FOR THE WHOLE FAMILY
• Everyone uses their own iPhone, iPad or Mac, synced through iCloud, or share one device with a profile picker.
• Home Screen, Lock Screen and Mac widgets, Siri and Shortcuts, in English and Spanish.

PRIVATE BY DESIGN
Your family's chores, points, photos and mood check-ins live in your own iCloud account and are shared only with the people you invite. There are no ads, no tracking, no AI services and no accounts to create.

ONE SUBSCRIPTION FOR THE WHOLE FAMILY
Try Same Goat free for one month, then $19.99 a year. One subscription covers everyone in your household: every parent, every kid, every device. It renews automatically unless you turn it off in your Apple Account settings at least 24 hours before the end of the current period. If it ends, nothing is deleted; you can still see everything, and adding and approving chores picks up again when you resubscribe.

Terms of Use: https://www.apple.com/legal/internet-services/itunes/dev/stdeula/
Privacy Policy: https://software.withsasquatch.com/samegoat/privacy/

## Keywords (100, comma-separated, no spaces after commas)
chores,chore chart,allowance,kids,family,rewards,routine,mood,projects,responsibility,parenting

## Support URL
https://software.withsasquatch.com/samegoat/support/

The page gives samegoat@withsasquatch.com as the contact. Send it a test message before
submitting: App Review checks that the support contact works.

## Privacy policy URL
https://software.withsasquatch.com/samegoat/privacy/

It's served from the `samegoat/` folder of the beauregardhenry/software repository, which
GitHub Pages serves at software.withsasquatch.com. `scripts/build-site.py` builds that folder from
docs/app-store/privacy-policy.md and docs/app-store/support.md: edit the Markdown, run
`python3 scripts/build-site.py <software checkout>/samegoat`, then commit and push the software
repository. The old www.withsasquatch.com/SameGoat/ addresses (build 6's privacy link) redirect
from a `SameGoat/` folder in the beauregardhenry.github.io repository. Since this repository was
renamed to `samegoat`, its `gh-pages` branch serves redirects at www.withsasquatch.com/samegoat/.

## Marketing URL (optional)
https://software.withsasquatch.com/samegoat/

## App Privacy ("nutrition label")
Data Not Collected. Household data is stored in the user's iCloud (CloudKit private and shared
databases), which the developer can't access, so under Apple's definitions it isn't collected.

## In-app purchase
Auto-renewable subscription, group "Same Goat":
- Reference name: Same Goat Yearly
- Product ID: `com.samegoat.SameGoat.yearly` (must match `Subscriptions.productID`)
- Duration: 1 year; price: $19.99 (Tier for USD 19.99)
- Introductory offer: free, 1 month, new subscribers
- Family Sharing: on
- Display name: "Same Goat Yearly"; description: "Chores, points and rewards for the whole family."
- Spanish: "Same Goat anual"; "Tareas, puntos y premios para toda la familia."
Needs the Paid Apps Agreement, banking and tax info in App Store Connect, and a review screenshot
of the subscription screen (Family → Subscribe).

## Notes for App Review
Same Goat syncs a household through iCloud. To review on one device:
1. Sign in to iCloud on the device and open the app.
2. Tap Get started, enter a household name and your name, and add a kid on the next step.
3. To act as that kid, turn on "Shared family device" under Family, then pick the kid on the
   "Who's using Same Goat?" screen. Parent profiles ask for the parent code shown under Family.
4. As the parent, add a chore (or tap the lightbulb for ideas); as the kid, mark it done; as the
   parent, approve it with the check button under Review to award the points.
Inviting a second person uses the standard iCloud sharing sheet (Family → Invite).

Subscription: a new household has no subscription, so a strip along the bottom offers one. Tap
Subscribe (or Family → Subscribe) to see the yearly plan with its free month, then subscribe with
the sandbox account. Only the parent who subscribes pays; everyone in the household gets the full
app through the household's iCloud record. Without a subscription the family can still see
everything, but adding, finishing and approving chores is paused.
