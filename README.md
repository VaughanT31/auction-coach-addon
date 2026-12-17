# Auction Coach

**A plain-English Auction House coach for World of Warcraft (Retail).** Auction Coach tells you what your stuff is worth, what to sell, what price to post at and how likely it is to sell. No groups, operations or price formulas to set up.

**New here?** The [wiki](wiki/Home.md) explains every feature step by step (also on the [website](https://ctrlshiftzed.com/wiki/auction-coach/)). Questions it doesn't answer: ask on [Discord](https://discord.gg/wz7fw6jM9Z).

**It advises and never automates.** You do all the buying, posting and cancelling yourself.

[Download on CurseForge](https://www.curseforge.com/wow/addons/auction-coach) | [Website](https://auctioncoach.ctrlshiftzed.com) | [Report a bug or suggest an idea](https://github.com/VaughanT31/auction-coach-addon/issues/new/choose)

<img src="Docs/DailyTodayTab.png" alt="Today's Plan: a to-do list with the gold each step should make" width="600">

## What it does

### Today's Plan

Got 15 minutes? Pick your time and get a short to-do list, best gold per minute first: what to post (from your bags, bank and warband bank), which undercut listings to repost, which deals you can afford and what to vendor. Each step shows the gold it should actually bring in, after the AH cut. Tick steps off as you go.

### What your stuff is worth

The **My Stuff** tab adds up everything sellable on all your characters and your warband bank, item by item. Most players are surprised by how much is sitting in their banks.

<img src="Docs/MyStuffTab.png" alt="My Stuff: the AH value of everything on all your characters" width="600">

Item tooltips say what an item is worth, how many you have across your characters, whether a vendor pays more and how tough the competition is. Once you have disenchanted, milled or prospected a few of something, they also say what it is worth destroyed and whether that beats selling it.

Beside the list, the **gold overview** shows each character's gold and the warband bank's. **History** below it shows how your gold changed today, this week and this month, with your AH sales and purchases day by day.

### What to sell, and for how much

The **Sell** tab lists everything in your bags with one suggested price, how fast it sells and whether to post, hold or vendor it. At the Auction House, click a row to put the item in the sell box.

<img src="Docs/SellTabCurrentInventory.png" alt="Sell tab: a suggested price for everything in your bags" width="600">

When you put an item in the sell box, the **post helper** suggests a price and shows the chance your stack sells in time. "Use this price" fills it in, and you still click Post.

<img src="Docs/PerItemMessagesAuctionHouse.png" alt="Post helper next to the Auction House sell box" width="260">

### Deals

The **Deals** tab lists items listed well below their usual price that sell at least 10 a day and aren't buried in other listings, with your profit after the AH cut. At the AH, click a row to open its listings. Buying is up to you.

Two more views on the same tab:

- **Shopping:** your shopping list. Alt-click any item (bags, chat, the Auction House) to add it with the most you'll pay, and Auction Coach tells you (in the list, the tooltip and chat) when one is listed at or below that. Right-click an item to edit or remove it. At the Auction House the list opens beside it, grouped by who added each item (you, Patron Planner, a craft). The **+** on a Cheapest materials row adds that craft's materials, less what you already have. If your crafts don't use what's in your warband bank, turn off **Count the warband bank** in the settings and it's left out of what you have.
- **Sell alerts (1.9):** the other side of the shopping list. Right-click an item on the Buy page (**Sell alert...**) or type `/ac alert [item] 25`, and Auction Coach tells you, in chat with a sound, when the cheapest listing is at or above your price. The desktop app sends them as Windows notifications and Discord messages too.
- **Other realms:** cross-realm flips. Items that are cheap on one of your realms and usually sell for more on another. Buy, move it through the warband bank, post.
- **Craft:** every recipe your characters know, with what its materials cost against what the crafted item sells for.

<img src="Docs/CurrentDeals.png" alt="Deals: items listed well below their usual price" width="600">

<img src="Docs/CrossRealmFlipping.png" alt="Other realms: flips between your realms" width="600">

<img src="Docs/CraftingDeals.png" alt="Craft: material cost against what each crafted item sells for" width="600">

<img src="Docs/AuctionHouseShoppingList.png" alt="Shopping list beside the Auction House" width="360">

### Lumber Crafting

The **Lumber** tab lists every profession recipe that uses lumber, from every expansion and every profession, including ones none of your characters know. Lumber is Warbound, so it never sells on the Auction House, but you only have so much. The list is sorted by how many of the decor sell a day, most first, with its lowest listing right now, the **gold each lumber makes** at that price after the other materials and the AH cut, and a verdict (Worth it, Slow seller, Not worth it).

Each recipe shows whether one of your characters knows it, who could learn it, and where it's learned. Hover a recipe to see the materials, and how much of that lumber you have across your characters and the warband bank. Filter by Known, Known + can learn or All, and by lumber type.

Today's Plan suggests a lumber craft when you have the lumber and the materials, decor tooltips show their Lumber Crafting line, and lumber and Essence of Lumber tooltips say how much you have, who has it and what it's best used for. When you can't make a recipe yet, its tooltip says how much lumber one craft is short and whether your Essence of Lumber covers it, and the top of the tab names the best seller you know but can't make yet, with what it's missing.

### Mailbox, reposting and accounting

- **A new inbox:** every mail in one searchable list, with one click to collect all Auction House mail or just one kind. My Stuff shows the gold from your sales still on its way by mail.
- **Repost list:** the items you post again and again beside the Auction House, posted one click each at Auction Coach's price, never under your floor. Groups you switch on and off, and batches to sell once that leave the list when sold.
- **Sell lists:** plan a sale on one realm, move it through the warband bank, post it on another.
- **Why isn't it selling?** Hover a listing on the Auctions tab for a plain answer.
- **Accounting:** the Accounting tab shows where your gold comes from and goes, by category, per character, realm or account.

<img src="Docs/mailbox.png" alt="The Auction Coach inbox at the mailbox" width="420"> <img src="Docs/RepostLists.png" alt="The repost list beside the Auction House" width="340">

<img src="Docs/Accounting.png" alt="Accounting: income and spending by category" width="600">

### And also

- **Sale messages:** when an auction sells, a chat line says so. The game doesn't say how many of a stack sold, so the mailbox gives the exact amount: open it and one line per item says how many sold and the gold after the AH cut. Partly sold stacks show *112 sold* on the Auctions tab.
- **Undercut timing:** learns how fast each item gets undercut, so you know which ones need watching.
- **Undercut popup:** a small popup that fades away when one of your listings is undercut, never in combat or an instance.
- **Fits how you play:** tell it whether you check the AH rarely, often or constantly (casual, active or camper), and the advice adapts.
- **Grey items:** says to vendor them. Most grey AH listings are gold sellers moving gold, so their AH prices are not real.
- **Vendor and delete protection:** warns before you sell or delete something valuable, and offers to buy it straight back from the vendor.
- **Old price warning:** tells you at login when the desktop app's prices are getting old.

## Install

### 1. The addon

- **[CurseForge](https://www.curseforge.com/wow/addons/auction-coach):** click Install, or search for **Auction Coach** in the CurseForge app.
- **By hand:** download `AuctionCoach-x.y.z.zip` from the [releases](https://github.com/VaughanT31/auction-coach-addon/releases) and unzip it into `World of Warcraft\_retail_\Interface\AddOns`.

Log in, open the Auction House once and Auction Coach scans it. The advice starts straight away. That is all you need: the desktop app below is optional.

### 2. The desktop app (optional, recommended)

The free Windows app sits in the tray and downloads fresh prices every hour, with 14-day averages and sales estimates. These make deals, sell chances and Today's Plan much better.

1. **Download** the [latest desktop app installer](https://auctioncoach.ctrlshiftzed.com/v1/desktop/download) (all versions are on the [releases page](https://github.com/VaughanT31/auction-coach-addon/releases)).
2. **Run it.** Windows may say it protected your PC, because the installer is not code signed yet: click **More info**, then **Run anyway**. No admin rights needed.
3. **Pick your WoW folder.** The app usually finds it on its own: click it, then **Continue**.
4. **Pick your realms.** Your characters' realms are ticked for you if you have logged in with the addon before. Check the **Region** (EU or US), tick any others you play, then **Save realms**.
5. **Wait for "Prices are up to date"**, then click **Finish**.
6. **In game, type `/reload`.** The Auction Coach window now says "Prices updated ... ago" at the top right.

From then on the app starts with Windows and keeps prices fresh. WoW loads new prices when you log in or `/reload`. To change settings later, double-click the Auction Coach coin in the Windows tray. To remove it, use Windows **Settings > Apps > Auction Coach**.

**No desktop app?** Type `/ac export` in game, paste it under **My report** on [the website](https://auctioncoach.ctrlshiftzed.com/#/report), then copy the prices string it gives you back into `/ac import`.

## Commands

| Command | What it does |
|---|---|
| `/ac` | Open or close the Auction Coach window |
| `/ac plan` | Open Today's Plan |
| `/ac auctions` | See which of your auctions are undercut |
| `/ac gold` | Your gold and AH sales over time |
| `/ac renamed OldName` | After a character rename, fold the old name into the new one |
| `/ac accounting` | Where your gold comes from and goes |
| `/ac repost` | Open the repost list at the Auction House |
| `/ac export` | A string for your report on the website |
| `/ac destroy` | What Auction Coach has learned about milling, prospecting and disenchanting |
| `/ac shop add [item] 12.5` | Add an item to your shopping list (shift-click it in), with the most you'll pay |
| `/ac alert [item] 25` | Sell alert: tell me when the cheapest listing is at least 25g (`/ac alert` lists them) |
| `/ac since` | What changed since you were last here (`/ac since off` turns the login line off) |
| `/ac scan` | Scan the Auction House now (it must be open) |
| `/ac options` | Open the options, including your seller style |
| `/ac help` | List every command |

The minimap button opens the window too. Right click it for the options.

## Questions

**Does it post or buy for me?** No, never. It only gives advice. Every click is yours.

**Do I need the desktop app?** No. The addon works on its own from its own AH scans. The app adds price history and sales estimates, which make the advice much better.

**Which regions work?** EU and US.

**The Auction House scan is slow or does not start.** Blizzard allows one full scan every 15 minutes, shared by all addons. If another auction addon has just scanned, Auction Coach has to wait until the 15 minutes are up. `/ac status` shows what the scanner is doing.

## Roadmap

What is coming, roughly in order. Plans change with feedback, so there are no dates. Got an idea, or want something sooner? [Open an idea](https://github.com/VaughanT31/auction-coach-addon/issues/new/choose) or give an existing one a 👍.

**Now**
- Prices for more realms in both EU and US.

**Just added: 1.5.0**
- Side panels beside the profession window can be moved with Shift-drag, and on WoW Forever they no longer cover the profession tabs.

**Added in 1.4.0**
- Lumber crafts in Today's Plan, Lumber Crafting lines on decor and lumber tooltips, and Essence of Lumber counted across your characters.

**Added in 1.3.0**
- Lumber Crafting: every lumber recipe, known or not, most sold first, with the gold each lumber makes, with where to learn it and how much lumber you have.

**Added in 1.1.0**
- Profit counts what multicraft and resourcefulness add on average, with your own stats, and gold per hour shows your rate for each gathering profession.

**Added in 1.0.0, the full release**
- The mailbox inbox and gold on the way, the repost list with groups and sell-once batches, sell lists for your other realms, *Why isn't it selling?*, the Accounting tab, fast sellers in Today's Plan, safer full scans, and a gold goal and fuller report on the website. The [changelog](CHANGELOG.md) has the details.

**Added in 0.14.0 and desktop app 0.9**
- **Exact sold amounts:** at the mailbox, on the Auctions tab, and as a Discord message or Windows notification when something sells while the game is closed.

**Added in desktop app 0.7**
- **Alerts outside the game:** when one of your listings is undercut, or something on your shopping list hits your price, a Windows notification and, if you link it, a Discord direct message.

**Added in 0.13.0**
- **Gold per hour:** the *Gold per hour* button in the main window, Shift-click on the minimap or addons button, or `/ac gph` opens it. You start a farming session by hand, and it shows gold per hour from looting and gathering, your best items and a history of past sessions.

**Added in 0.12.0**
- **Cheapest materials:** beside the profession window, each quality you can make with the cheapest mix of material qualities that gets there, its cost and profit, and a Use button that fills the recipe in. The game itself says which quality each mix makes.

**Added in 0.10.0**
- **Craft steps in Today's Plan:** crafts that clearly beat selling the materials, as many as should sell.
- **Craft or sell knows your quality**, and what concentration would add.

**Added in 0.9.0**
- **Craft or sell:** which of your recipes make more on the AH than their materials, on the Deals tab.
- **Manipulation warnings:** a note when a price looks pushed up by someone resetting the market.
- **Market calendar hints:** what today and the Darkmoon Faire usually do to consumable and trade good prices, in Today's Plan and the post helper.

**Added in 0.8.0**
- **Shared destroy values:** what everyone's disenchanting, milling and prospecting yields, through the desktop app, so values show before you have destroyed anything yourself.
- **Today's Plan** now lists your shopping list buys first, and tells you when disenchanting, milling or prospecting beats selling.
- Settings for the destroy tooltip line and shopping alerts; per-character gold in the gold history.

**Added in 0.7.0**
- **Gold history:** your gold and AH sales over time, per day, from the History button on My Stuff.
- **Shopping list:** items you want, with a note when one is listed at or below your price.
- **Cross-realm flips:** items cheap on one of your realms that sell for more on another.
- **Destroy values:** what an item is worth disenchanted, milled or prospected, learned from what you get.

**Added in 0.6.0**
- **A new look**, matching the other CtrlShift_Zed addons.
- **Gold overview** on the My Stuff tab: your total gold, each character's gold and the warband bank's.
- **Today's Plan, more steps:** collect your mailbox, repost expired items and cancel listings a vendor now pays more for.
- **Auctions tab:** see which of your auctions have been undercut and what to do about each one.

**Next**
- Auction Coach prices inside popular crafting addons.

**Later**
- **Optional accounts** on the website (no Blizzard login needed) so your saved reports follow you to any device, updated by the desktop app.
- **My auctions** on the website: what you have listed, what has been undercut and what has sold.
- Other languages, a code-signed installer and a macOS desktop app.

Never planned: automatic buying, posting or cancelling, or TSM-style groups and price formulas. Auction Coach advises, you click.

## Support

Auction Coach is free. If it helps you, you can [buy me a coffee](https://ko-fi.com/G2G01YLR68).

Addon developers: Auction Coach can be a price source for your addon, see [Docs/DEVELOPERS.md](Docs/DEVELOPERS.md).

MIT licence, see [LICENSE](LICENSE).
