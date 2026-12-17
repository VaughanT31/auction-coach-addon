# Changelog

## 1.9.0

- **14 days of prices on the Buy page:** pick an item and a small chart shows its market value for each of the last 14 days, with the lowest and highest. Hover it for every day's price. It comes with the desktop app's prices, so update the desktop app and let it download once.
- **Sell alerts:** the other side of the shopping list. Right-click an item on the Buy page and pick **Sell alert...**, or type `/ac alert [item] 25`, and Auction Coach tells you (chat and a sound) when the cheapest listing is at or above your price, so you can post at your price and still be the cheapest. `/ac alert` lists them, `/ac alert remove [item]` takes one off. With the desktop app (0.11) running, they come as a Windows notification or a Discord message too, like shopping list alerts.
- **Since you were last here:** at login, one chat line says how the prices of what you hold moved since your last logout, the items that moved most, and how many shopping list items and sell alerts are at your price. `/ac since` shows it again, `/ac since off` turns it off. Both have a switch on the Settings page.

## 1.8.5

- **Shopping counted bought items twice:** a list's count is already what you still need to buy (Patron Planner and the recipe button take off what you have), but the Shopping page took off what you have again. After buying, the bought items came off the count and were added to Have, so it could say *You have enough* while you were still short. The count is now used as it is, and Have is shown for information.
- **Count the warband bank:** a new setting on the Settings page (Shopping) and in the options. Turn it off if your crafts, such as patron orders, don't take materials from the warband bank. Have, materials added from a recipe and Patron Planner's counts then leave it out, so you buy enough.
- **12.1.5 dropped:** patch 12.1.7 is live, so the addon no longer lists 12.1.5 as a supported version.

## 1.8.4

- **Shift-click to search:** on the Buy page, Shift-click an item in your bags or a link in chat to search for it, like Blizzard's Buy tab.
- **Typing a quantity:** the quantity box on the Buy page lost its focus after each digit, so you had to click it again for the next one. You can now type the whole number.

## 1.8.3

- **Blizzard view looked broken:** switching to Blizzard's Auction House after using Auction Coach's could show huge grey bars across the screen and Blizzard's window without its frame. Blizzard's window is now moved out of sight while ours is open, instead of shrunk, so it comes back exactly as it was.
- **Right-click to sell:** right-clicking an item in your bags at the Auction House opens it on Auction Coach's Sell page, ready to post, like it does on Blizzard's.

## 1.8.2

- **Shopping quantities:** what you buy at the Auction House goes to your mailbox, and the shopping list didn't count it until you opened the mailbox, so Buy asked for the full amount again. Purchases now count straight away. The quantity box on the Buy page also always shows the amount Shopping sent over, even if you'd typed in it before.
- **Back to Shopping after buying:** an item opened from the Shopping page goes back to Shopping once it's bought (for gear and pets, once you've bought as many as you needed), and says what you bought.
- **Quality stars:** the Buy and Shopping pages show an item's crafting quality (the silver or gold star) after its name, so you don't have to hover to see it.

## 1.8.1

- **Back to Auction Coach from Blizzard's Auction House:** after switching to Blizzard view, the **Auction Coach** button that switches back was hidden behind the top of Blizzard's window. It now sits after the Buy, Sell and Auctions tabs at the bottom, like the tab at the mailbox, and moves along if another addon adds tabs. `/ac ah` also switches back.

## 1.8.0

- **A new Auction House window:** Auction Coach now has its own Auction House, with a menu down the left: Today, Buy, Sell, Auctions, Shopping, Rules and Settings. It opens with the Auction House. **Blizzard view** at the bottom left switches to Blizzard's window, which gets an **Auction Coach** button to switch back. Your choice is remembered. Type `/ac ah` to open it too.
- **Buy:** search with recent searches and favourites, categories down the left, and every result marked Deal, Fair, Pricey or Pushed against its usual price, with sales a day. Pick an item to see its listings, usual prices and a Buy button. Materials are quoted first (Buy, then Confirm), and the Max button fills in as many as you can afford. **Filters** hides rarities you don't want, like grey items, or shows only items you can use or from this expansion, and is remembered. Click a column title to sort by it, and again to flip the order. The WoW Token shows its current price, with a button to buy it in Blizzard's window.
- **Sell:** your bags grouped Post now, Hold, Vendor, Destroy and No price yet. The picked item's price comes from its posting rule, with the reason in plain English, the deposit, what you get after the cut, and where your auction lands among the current listings. **Post all** posts the next ready item, one click each.
- **Auctions:** your listings with Cheapest, Undercut or Tied, sold so far and time left, filters, totals, a Cancel button on each row and **Cancel next undercut**.
- **Shopping:** your shopping lists with what you need, what you have across characters, your max price and the lowest price now. Buy opens the item with the quantity filled in.
- **Today:** the steps from Today's Plan you can do at the Auction House, with a Go button that opens each one.
- **Posting rules:** the new Rules page sets how items are priced: which items a rule applies to (category, quality, item level, or items you pick), where the price starts, how much to undercut, a floor and a ceiling, what to do under the floor, the duration, how many to keep and how many per auction. Rules are checked from the top. **Try it** explains exactly what happens to any item in your bags. The Default rule prices just like before, so nothing changes until you add rules. The Sell page, Today's Plan, the repost list and the post helper all follow your rules.
- **Send Mail page:** the mailbox's Send Mail page now has an Auction Coach view too, next to the inbox. Pick who it's for from your characters on this realm or people you sent to lately. Your bags are listed by item with what each is worth, with a search and a filter (materials, gear, consumables). Click an item to add a stack, Shift-click to add every stack, or **Add all shown**. Right-clicking a bag item adds it too. The list can hold more than one mail: Send splits it into mails of 12 stacks and sends them one after another, numbering the subjects. Gold or C.O.D., postage and an automatic subject are included. **Blizzard send** swaps back.
- **Ask before big posts:** a post over 10,000 gold, or under half the usual price, takes a second click. Turn it off in Settings.
- Borders and lines in the new window are snapped to whole screen pixels, so they stay sharp and even at any UI scale and screen size.

## 1.7.0

- **Undercut popup:** when one of your listings is undercut, a small popup near the top of the screen names the item, the new lowest price and yours, then fades away after a few seconds. Several at once share one popup. It never shows in combat or inside a dungeon, raid, arena or battleground: it waits until you're out. Click it to close it early, or turn it off with **Undercut popup** in the options.
- **Gold per hour window:** Session, History and By profession are now three tabs above the Start button, so your gold per hour for each gathering profession is one click away. The Stop button no longer overlaps History.
- Ready for patch 12.1.7.

## 1.6.0

- **Lumber shortfall:** on the Lumber tab, a recipe you can't make yet now says in its tooltip how much lumber one craft is short, across every lumber type it takes, and whether your Essence of Lumber covers it (each trades for 20 lumber of any type), or how much you'd still be short after trading.
- **Best seller you can't make yet:** the top of the Lumber tab names the best-selling recipe one of your characters knows that's worth crafting but you don't have the lumber for, how much it's short, and how many Essence of Lumber to trade when that covers it.

## 1.5.0

- **Side panels can be moved:** Shift-drag Cheapest materials (or any side panel) by its title to move the whole column beside the profession window, and Shift-right-click to put it back. The spot is remembered. On WoW Forever the panels also start past the profession tabs on the window's right edge instead of covering them.

## 1.4.0

- **Lumber crafts in Today's Plan:** when this character knows a decor recipe that's worth crafting and you have the lumber (on this character or in the warband bank) and the other materials, the plan suggests crafting it, the best seller first. It says how much lumber it uses and what it makes over the other materials.
- **Decor tooltips:** any decor a lumber recipe makes now shows its Lumber Crafting line: the lumber it takes, gold per lumber, how many sell a day, and whether one of your characters knows it or can learn it.
- **Lumber tooltips:** lumber is Warbound, so instead of "no price" its tooltip now says how much you have, who has it, and the best decor you know to craft with it.
- **Essence of Lumber:** counted across your characters and the warband bank. Its tooltip says each one trades for 20 lumber of any type at your neighborhood lumberjack, how much lumber yours is worth, who has it, and that the weekly housing quests from Vaeli give one. The Lumber tab counts it too.

## 1.3.1

- **Lumber tab sorted by sales a day:** the decor that sells the most a day comes first, so the lumber goes where it sells. Ties go to the one that makes more gold per lumber.
- **Lowest now instead of the usual price:** the price column showed what the decor usually sells for, even when someone had undercut it far below that. It now shows the lowest listing right now (fresher still when you search it at the Auction House), and gold per lumber and the verdict use that price. It turns amber when someone is selling well under the usual price; hover for both prices.

## 1.3.0

- **New Lumber tab, Lumber Crafting:** every profession recipe that uses lumber, from every expansion and every profession, including ones none of your characters know. For each one you see:
  - the lumber it takes
  - what the other materials cost, at the cheapest quality
  - what the decor sells for
  - the **gold each lumber makes**
  - how many sell a day (amber when it's less than one a day)
  - a verdict: Worth it, Slow seller, Not worth it, or no price yet
- **Ranked by gold per lumber:** lumber is Warbound, so it never sells on the Auction House and costs nothing there, but you only have so much. Recipes are ranked by what each lumber earns after the other materials and the AH cut.
- **Known, can learn, or no one:** each recipe shows whether a character knows it, which characters have the profession to learn it, and where it's learned (trainer, or the recipe that teaches it with its AH price). Open a crafter's profession window once and the game's own "where to learn it" text replaces the general one.
- **Your lumber:** hover a recipe to see how much of that lumber you have across your characters and the warband bank, and how many crafts that makes. The warband bank's lumber is read when you open a bank.
- **Filters:** Known, Known + can learn, or All, and one lumber type at a time. `/ac lumber` opens the tab. Click a row at the Auction House to see that decor's listings. Searching it gives a fresh price and the list re-sorts, so the row you clicked stays highlighted and is scrolled back into view if it moved. Hover a row for when its lowest listing was last seen.

## 1.2.4

- **Update checks in addon managers:** the addon now carries its CurseForge project ID, so addon managers that read it can match it to CurseForge and tell you when an update is out.

## 1.2.3

- **Fixed an error when putting an item in the sell box** ("attempt to compare table with number" in Phrases.lua). It happened on items with a shared "usually sells in" time, and because it struck while the game was still setting up the sell box, it could leave posting half set up and lead to "You're doing that too fast". The price helper now draws a moment after the game is done, so an error there can never get in the way of posting.
- **Collecting mail no longer leaves Auction House mail behind:** opening a mail to mark it read was taken as that mail being collected, so the next one could start too soon and the server refused it. Each mail is now taken only once its gold or items have actually gone.
- **More than 50 mails:** the inbox only lists 50 at a time. Instead of stopping there, collecting now waits up to a minute for the rest to arrive and carries on.

## 1.2.2

- **Renamed characters no longer show twice:** a renamed character kept its old name as a second character, so its gold counted twice. Auction Coach now spots the rename when you log in on that character and moves the old name's gold history, ledger and recipes to the new name.
- **`/ac renamed OldName`:** for a character renamed before this version, type it once on the renamed character to do the same by hand.
- **Fixed "You're doing that too fast" when posting just after opening the Auction House:** the check of your own listings (which runs when the desktop app's prices are fresh) searched in the background while you were selling, and a post straight after one of its searches was refused. It now waits while the Sell tab is open and stops once you post. The automatic full scan also waits until you leave the Sell tab.

## 1.2.1

- Fixed: an error on item tooltips and in the Craft list ("attempt to index field 'CraftStats'") since 1.1.0, so crafting profit didn't show. Multicraft, resourcefulness and ingenuity now count as 1.1.0 described.

## 1.2.0

- **Cheapest materials stacks with the other side panels:** it no longer overlaps Patron Planner's order queue or Alt Inventory's Other characters. They stack beside the profession window, the order queue on top, and a panel that doesn't fit starts a new column. The Crafting Results log moves out of the way of all of them.
- **A button beside the profession window's tabs** turns Cheapest materials on and off, the same as its option. A gold line means it's on.

## 1.1.0

- **Profit now counts your crafting stats:** the Craft list, Today's Plan, tooltips and the profit under each recipe now include what multicraft and resourcefulness add on average, with your character's own chances on that recipe. Hover for how much each adds. The concentration line also counts ingenuity's refund. A recipe picks up your stats the next time you open that profession's window on that character. What a proc is worth is an average, not a promise.
- **Gold per hour by profession:** finished farming sessions now count for the gathering profession most of their loot came from (Herbalism, Mining, Skinning or Fishing, or Mixed farming). The button at the bottom of the Gold per hour window now goes through Session, History and **By profession**, your own gold per hour for each one, best first. Sessions from before this version aren't counted.

## 1.0.12

- **See and change your sell lists:** the Deals tab has a new **Sell lists** view (or type `/ac sell`) showing everything planned for your other realms, by realm, with how many, what it sells for there and how many you have. Add any item yourself: shift-click it into the box at the bottom, pick the realm and click **Add**, even when it doesn't meet your Other realms settings. Right-click a row to remove it. The Sell lists panel at the bank then prompts you to put it in and take it out, as usual.
- **Tied for cheapest:** when other sellers are at exactly your price, the Auctions tab and the Status column on Blizzard's Auctions tab now say *tied for cheapest* and how many, instead of *still the cheapest* with the promise that yours sells next. A full scan now tells ties too, not only a search of the item.

## 1.0.11

- **Enchants on the Craft list:** enchanting recipes now show, priced as the scroll they make on Enchanting Vellum (the scroll is what sells on the AH), at the quality you make and with concentration, like any other recipe. The game doesn't say which scroll an enchant makes, so Auction Coach now carries that list itself. Open your Enchanting window once on each enchanter so their enchants are read. The vellum itself isn't counted in the cost.

## 1.0.10

- **How long it takes to sell:** *sells 30 a day* doesn't help much when 120 are already listed. The tooltip's *Sells for more on* line and every Other realms row now add how long it takes to sell there: everything listed now plus yours, at the pace it sells on that realm, for example *Takes about 4 days to sell on Kazzak: 120 listed there now, and yours joins the queue.*
- **Sales a day are more honest for gear, pets and other realm items** (with fresh prices from the desktop app): an auction cancelled and reposted cheaper within the hour no longer counts as a sale, so undercut wars stop making an item look like it sells many a day. The numbers settle over the next 7 days as older counts drop out. Sales a day were already measured on each realm on its own, so a quieter realm shows fewer.

## 1.0.9

- **Tooltip: why the realm that pays the most isn't the one to move it to.** The *Sells for more on* line picks a realm where the item also sells often enough and isn't buried in listings, so it can name a different realm from the *pays the most* line. That line now says why, for example *Quel'Thalas pays the most (6,650g each after the AH cut), but it only sells 2 a day there, under your 5*, or that too many are listed there to sell soon.

## 1.0.8

- **What you paid:** Auction Coach now remembers what you pay for everything you buy at the Auction House, shopping list or not. An item's tooltip says what you paid for the ones you still have (the average, when you bought several) and how its price has moved since, up or down, so a slow flip like a raid BoE shows whether it's gaining or losing value. Hold Shift to see your last 5 buys of it. Purchases from before this version aren't known.
- **Your items on other realms, a lower bar:** your own items only need another of your realms to pay 10% more (it was 25%, the same as buying a flip), as well as your smallest profit and sales a day. Moving something you already have costs nothing but a trip through the warband bank, so an 18,000g item that sells for 1,900g more elsewhere now shows under *Yours* in Other realms and on its tooltip.
- **Fixed: the tooltip explained the wrong realm.** When several of your realms fell short for the same reason, the tooltip named the first one it checked (say, one paying 0% more) instead of the one that came closest. It now names the realm that pays the most.

## 1.0.7

- **No more waiting on full scans with the desktop app:** when the app's prices for your realm are under 2 hours old, opening the Auction House no longer runs the full scan. The app's prices are used instead, and only the items you have listed are searched, one by one, to spot undercuts. It steps aside the moment you search something yourself. Without the app, or with older prices, it scans as before. `/ac scan` always scans, and the new **Full scan even with fresh app prices** option brings back the old way.
- **Buyout, Buyout, Buyout:** gear, pets and other items that aren't commodities are one auction per listing, so buying several meant picking the listing again after every Buyout. Now, when an item on your shopping list is open at the Auction House, its cheapest listing at or under your max is selected for you, and the next one after each Buyout, until you've bought the count. You still click Buyout yourself, and a listing you pick is left alone. Turn it off with **Select the next listing to buy** in the options.
- **Which realm pays the most:** on items you have (and any item with Shift held), the tooltip says which of your realms pays the most for it, whatever the margin, so you can pick where to sell. Not for reagents and other commodities, which cost the same on every realm.
- **Other realms filters in the window:** pick an Auction House category (Weapons, Armor, Battle Pets and so on), the smallest profit and how many a day it must sell, right above the list. Profit and sales are the same settings as in the options. Each category shows its own best 100, so a busy category no longer pushes the rest out.
- **Tooltips explain more:** on items you have, the tooltip now says why another of your realms isn't better (pays less than 25% more, sells too slowly, too many listed...) without holding Shift. Shift still shows it on everything else. Reagents and other commodities cost the same on every realm, so they never get this line.
- **Scans:** a full scan that never got any data, for example when the Auction House closed straight away, no longer starts the 15 minute wait. `/ac scan` now always asks Blizzard for a scan, even inside the 15 minutes: if Blizzard says no, the scan stops after a short wait and tells you.

## 1.0.6

- **Why isn't it selling, at a glance:** the Auctions tab has a new **Why** column with a short answer for every listing, the same as your website report: *Undercut*, *Overpriced*, *Slow seller*, *Long queue*, *Just posted* or *Fast seller*, coloured by how much it matters. Hover the row for the full reason, as before.

## 1.0.5

- **Crafting Results stays in view:** the game's Crafting Results list opens in the same spot as the Cheapest materials panel, behind it. While the panel shows, the list now moves to its right (and to the right of Patron Planner's order queue), and goes back when the panel closes. When there's no room on screen, it stays where the game puts it.

## 1.0.4

- **Fixed: crafting costs missing materials.** Midnight materials that come in qualities, such as Sunfire Silk and Sunfire Silk Bolt, were taken for the season's Spark and left out of a recipe's cost, so the Craft list showed recipes like the Sunfire Silk Backpack costing a few gold. They're counted again. Open each crafter's profession window once to update their recipes; until then those recipes are left off the Craft list rather than shown with the wrong cost.

## 1.0.3

- **Sell lists panel:** on the realm where you planned a sale, the panel now also lists the items you still need to put in when they're on another character, so you can see what's left to move.

## 1.0.2

- **Sell lists panel:** it now opens at the bank whenever you have sell lists, not only when an item is in your bags. Items in your character bank get a *To bags* button, and items already in the warband bank say so.
- **ElvUI:** the panel now sits beside ElvUI's bank window and in front of it.
- **Clearer message** after adding items to a sell list: it says to open your bank on that character.

## 1.0.1

- **Accounting:** the commission from a crafting order you complete for someone else (a craft or a recraft) now counts as *Crafting orders* income instead of *Other*.

## 1.0.0

**Auction Coach 1.0: the full release.** Everything since 0.20.7 in one update:

- **A new inbox at the mailbox:** every mail in one searchable list, one click to collect all Auction House mail or just the sold, bought, cancelled, expired or outbid ones, and gold still collected when your bags are full.
- **Gold on the way:** My Stuff shows the gold from your sales that's still coming by mail, and when the next one lands.
- **Repost list:** the items you post again and again beside the Auction House, posted one click each at Auction Coach's price and never under your floor. Keep them in groups you switch on and off, and add batches to sell once, from your bags or from expired and cancelled auctions, that leave the list once sold.
- **Sell lists for your other realms:** plan a sale on one realm, move the items through the warband bank in a click, and post them on the other.
- **Why isn't it selling?** A plain answer for each of your listings, from undercut to a long queue of cheaper listings ahead of you.
- **Accounting:** where your gold comes from and goes, by category, for today, this week, this month or all time, per character, realm or account.
- **Today's Plan favours fast sellers,** and lists what sells fast on your realm, worth farming or crafting.
- **Safer full scans:** closing the Auction House mid-scan keeps what it read, and scans run faster.
- **On the website:** a gold goal with your pace and milestones, and your report now explains why listings aren't selling and where your gold went.
- **Fixes:** a season's Spark is no longer counted as a crafting cost, and collected mail no longer leaves the new mail icon lit.

The details of each are in the sections below.

## 0.28.0

- **Today's Plan favours fast sellers:** items that sell 20 or more a day on your realm (100 or more for materials) are marked **Fast:** on post, repost and craft steps, and win a near tie in the ranking, since their sale is the surer one.
- **Sells fast here:** under the plan, the five items that trade the most gold a day on your realm and across the region's materials, worth farming or crafting. Items one of your characters can craft are marked. Click one at the AH to see its listings, or right-click to hide it. Needs the desktop app's prices or an import from the website.

## 0.27.0

- **Repost list groups:** keep items in groups you name, like Herbs or Transmog, beside your regulars. **Groups...** switches a group on or off for a posting run, makes new ones and deletes them. Right-click an item to move it to another group.
- **Sell once:** items you only want to sell one time come off the list by themselves once they've sold (none left in your bags, on the AH or in the mail), and their batch goes when it's empty. Right-click any item to make it sell once, or to keep it after all.
- **Add items...** at the bottom of the repost list:
  - **Back from the AH by mail:** items an expired or cancelled auction sent back, collected from the mailbox, as one batch to sell once. The button shows how many are waiting, and the mailbox says so when you close it.
  - **From your bags:** a checklist of what's worth posting from your bags (the Sell tab's Post items), all ticked, as a batch to sell once. Untick what you'd rather keep.
  - **Posted lately:** items you posted in the last two days, as regulars.
- With more than one group, the list shows each group under its own heading.

## 0.26.1

- **Sparks aren't a crafting cost:** a recipe's season Spark is no longer counted in what it costs to craft, on the recipe's cost and profit lines, the cheapest materials panel and the crafting list. Its price used to be added in, and with no price yet it left the profit blank. The recipe now says the Spark isn't counted.

## 0.26.0

- **Accounting tab:** where your gold comes from and where it goes. Every change in your gold is sorted by what caused it: AH sales, purchases and deposits, vendor sales and purchases, repairs, looted gold, quests, flight paths, trainers, transmog, the barber, crafting orders, mail, trades and the guild bank, with anything else as Other. Pick today, this week (from the weekly reset), this month or all time, for this character, your characters on this realm or the whole account. The top line gives your net gold, where most of it came from and your biggest cost ("Repairs cost you 4,200g this week"). Hover a category to split it by character.
- Gold moved between your own characters (the warband bank, or mail between them) is kept apart, so it never counts as income or spending.
- **Gold per hour:** hover the numbers for all the gold in and out during the session, costs like repairs included.
- **On the website:** `/ac export` now carries your accounting, and the report has a *Where your gold went* section for the last 7 and 30 days.
- The main window's tabs now fit their names, so all six fit beside the gold per hour button. `/ac accounting` opens the new tab.

## 0.25.0

- **Why isn't it selling?** Hover one of your listings on the Auctions tab for a plain answer: someone listed it cheaper, you're well over its usual price, it only sells now and then on your realm, there's a queue of cheaper listings ahead of you (and how long that takes to sell through), you only just posted it, or it's a fast seller and you're the cheapest, so just wait. The Sell tab tooltip says how long an item should take to sell at the suggested price.
- **On the website:** `/ac export` now carries your listings, and the report on auctioncoach.ctrlshiftzed.com has a *Why isn't it selling?* section for each of them, checked against today's Auction House (exactly how many are listed cheaper than you), plus *How to sell more* tips and the fastest sellers on your realms and across the region's materials.

## 0.24.0

- **Sell lists for your other realms:** plan a sale on one realm and do it on another. In *Deals > Other realms*, tick your own items that sell for more elsewhere and click *Add yours to sell lists*: each goes on the list of the realm that pays more. At the bank, a *Sell lists* panel puts those items into the warband bank with one click (per item or all), and on the other realm the same panel takes them out. There they show up in the repost list at the Auction House, so *Post next* posts them, and they come off the sell list as they're posted. Items already on a list are marked in Other realms, and the panel can be turned off in the options.
- **Fix:** mail collected with the Auction Coach inbox no longer leaves the minimap's new mail icon lit.

## 0.23.0

- **Repost list:** keep the items you post again and again on a list beside the Auction House, and post them with one click each. *Post next* posts the next item at Auction Coach's price, never under the floor you set for it, then moves on (Blizzard allows one post per click). When a price is more than 5 minutes old, the first click checks it on the AH and the next click posts. Each item shows whether it's ready, under its floor, worth holding or not in your bags. Add items with *Add to my repost list* in the post helper, by dragging them onto the list, or with one click for everything you posted lately. Right-click an item to set its floor, the most to post at once, or its place in the list, and Skip passes on one for this visit. It stacks under the post helper and the shopping list, so the panels never overlap. Pick 12, 24 or 48 hour auctions in the options, or open it any time with `/ac repost`.

## 0.22.0

- **A new inbox at the mailbox:** every mail in one list with its item, type (sold, bought, cancelled, expired, outbid or other), days left and gold, a search box, and the total mails, items and gold underneath. *Collect all AH mail* takes every Auction House mail, a row of buttons collects just the sold, bought, cancelled, expired, outbid or other mail, and clicking a single mail collects just that one. Mail is taken one at a time so the server keeps up, and when your bags fill up it still collects the gold and leaves the items in the mail. Mail from other players opens as normal when clicked, and anything with cash on delivery is never collected. The *Blizzard inbox* button swaps to the usual inbox, and the *Auction Coach* tab next to Send Mail brings it back. Turn it off in the options if you use another mail addon.
- **Gold on the way:** the gold from a sale arrives by mail an hour later, long after Blizzard's own "Sold" line has gone. My Stuff now shows it under your gold: how many sales and how much gold is on the way, when the next mail arrives, and what's waiting in your mailbox. Hover the gold box to see which character each mail goes to. It clears as you collect the mail.

## 0.21.1

- **Closing the Auction House mid-scan no longer loses the scan:** the prices already read are saved, and the chat says how far it got and when the next full scan is allowed. Items it didn't reach keep their old prices, and none of your listings is marked as the cheapest just because the scan didn't get to it.
- **Faster full scans:** out of combat the scan reads more auctions at a time, so it finishes sooner.
- **Scan progress on every tab:** while a scan runs, the line at the bottom of the Auction Coach window shows how far it is and asks you to keep the Auction House open.

## 0.21.0

- **Gold goal on the website:** set a gold goal and a deadline on auctioncoach.ctrlshiftzed.com (the new *Gold goal* page) and see each day how far you've come, the gold a day it needs, your own pace and when you'll get there, with milestones along the way. Share the link with friends or your guild: it shows a name you pick, and gold amounts only if you allow it (otherwise percentages). `/ac export` now carries your account's gold total for each day to paste there, one number a day, never character names. With the desktop app (0.10), turn on *Gold goal on the website* in its settings and it keeps the goal up to date after every logout or `/reload`.

## 0.20.7

- **Why no "sells for more on" line?** Hold Shift while you hover an item you can trade, and when it has no line about another realm, the tooltip says why: no price there yet, the other realm pays only 12% more (it needs 25%), less than your smallest profit, fewer sales a day there than your *Flips sell at least* setting, or too many listed there. The line is only shown when another realm passes every one of those checks, and sales and listings change with each hourly price download, so an item near a limit can come and go.

## 0.20.6

- **Worth more on another realm?** Items you have now say so in their tooltip when another of your realms pays clearly more for them: *Sells for about 1,200g more on Kazzak... Move it through the warband bank and post it there.* The Other realms view also lists them at the top, under *Yours: sell on Kazzak, not Draenor*, with what you'd gain for all of them: your bags, bank, reagent bank and the warband bank. Same rules as flips: at least 25% more, your smallest profit more after the AH cut, and it sells often enough there. Reagents and other commodities cost the same on every realm, so they're never listed. Needs the desktop app's prices for your realms.

## 0.20.5

- **A key for the shopping list:** set one in Options > Keybindings > AddOns (*Add the item under the mouse to the shopping list*), point at any item and press it. It works wherever an item shows its tooltip: bags, the Auction House's results, chat links, vendors, loot. Handy if a modifier click is already taken or doesn't reach an Auction House row. The click option still works as before.
- Fixed: with a click option that includes Shift (Shift-Alt or Ctrl-Shift), clicking a stack in your bags also opened Blizzard's split stack box. It's closed again straight away now.

## 0.20.4

- Fixed: big lag spikes with the Other realms list open, worst with several realms. It looked up every item on every realm against every other realm in full, and rebuilt itself after every AH search (other addons' searches too) and every bag change. It now rules out the items that can't be a flip with a quick check first (same results, a fraction of the work), skips bag changes, and rebuilds for a new AH price at most every 15 seconds.

## 0.20.3

- Fixed: items listed in a stack (several of a recipe, say) read far too cheap after you searched them or listed them yourself: a stack of 4 at 1,404g each counted as 351g. That showed as fake cross-realm flips and could put your own stacks wrongly as cheapest or undercut. Search an affected item again, or wait for the next prices, to replace the wrong price.

## 0.20.2

- **Is it worth crafting? now uses the quality you'll make:** the cost and profit under a recipe now price the materials you've actually chosen in the recipe's slots, and value what you make at the quality those materials reach, the same quality Blizzard's Crafting Details shows. Before, it always assumed the cheapest materials, so a craft that makes 2 stars was valued as 1 star (for example 97g instead of 444g). It updates when you change a material's quality, tick Use Best Quality Reagents or use concentration, and the line under the profit says which quality it priced.
- Fixed: with Auctionator also on, the two addons' cost and profit lines no longer sit on top of each other. Auction Coach's move to the bottom of the recipe, above Use Best Quality Reagents.

## 0.20.1

- **Flips to your shopping list:** every flip in Other realms has a tick box. Tick the ones you want and press *Add checked to shopping list*. Each goes on at the most you can pay and still make your smallest profit (Options), grouped under *Flip, buy on* the realm to buy it on, so the shopping list tells you when one is cheap enough while you're there.

## 0.20.0

- **Mini gold per hour window:** the gold per hour window has a minimise button beside its X. Minimised, it shows only the gold per hour, time, what you've made, gold looted and items looted, so it takes far less of the screen while you farm. Click it again for the full window with the best items, history and buttons. It remembers which size you left it at.

## 0.19.3

- **Choose how fast flips must sell:** a new *Flips sell at least* option sets how many a day an item must sell on the realm you'd sell it on before Other realms shows it. It was fixed at 1 a day, which let through items that sell once or twice a day. The default is still 1, so nothing changes until you raise it. The line under the Other realms title shows the current setting.

- **Other realms grouped by route:** cross-realm flips now sit under a heading for each route, such as *Buy on Draenor, sell on Quel'Thalas*, so you can see which realm the Buy for and Sells for prices are on. Before, the route was squeezed in after each item's name.

## 0.19.2

- **Clearer empty Deals and Other realms:** both need each item's usual price and how many sell a day, which your own AH scans can't tell, so without them the lists stay empty however much you scan. The messages now say so, and that the free desktop app (Windows) is what fills them. The website's prices string only covers the items you own, so it helps My Stuff and Sell but not these. The old Other realms message wrongly said scanning each realm was enough.

## 0.19.1

- **Refresh checks prices:** opening Blizzard's Auctions tab, or pressing its refresh button, now searches each item you have listed, one at a time at the pace the game allows, and the Status column updates as each answer comes in (*Checking...* until then). Before, refresh only reloaded your own auctions, so an undercut only showed after a full scan or after you searched the item yourself. Items searched in the last minute are skipped, and the check stops as soon as you click an auction or leave the tab, so it never gets in the way of your own searches.
- Fixed: when a search finds only your own listings (the cheaper one sold or expired), you're now the cheapest. Before, the older, lower price was kept, so the item still showed as undercut.

## 0.19.0

- **Cheapest or undercut, right on the Auction House:** Blizzard's Auctions tab gets a *Status* column after Time left. Each of your auctions says *Cheapest*, or *Undercut* with how much lower the cheapest listing is and, in brackets, how many cheaper auctions other sellers have (units, for reagents and other stackables). Hover it for the prices.
- The cheaper count comes from your last search of that item, so click the auction to fill it in. The column uses the same check as Auction Coach's own Auctions tab, so the two always agree.
- Turn it off with *Cheapest or undercut on Blizzard's Auctions tab* in the options.

## 0.18.0

- **Is it worth crafting?** Under every recipe you know, cooking and feasts included, the profession window now shows *To craft* (what one craft's materials cost, each at its cheapest quality) and *Profit* (what it makes at the quality you make, after the AH cut, less the materials), with how many one craft makes and what each sells for. Hover it for the materials one by one.
- **Add to shopping list from the recipe:** the button under it asks how many you want to make, works out the crafts, and puts the materials on your shopping list, less what you already have.
- **Vendor materials count:** Auction Coach now remembers what vendors charge whenever you open one, so recipes with butter, spirits, flux and other vendor materials can be costed. Craft or sell, Today's Plan and Cheapest materials use the vendor's price when it's cheaper than the AH, and the shopping list says to buy those from a vendor instead of adding them. Open the vendor that sells a material once if a recipe says it has no price.
- Turn the recipe lines off with *Cost and profit on the recipe* in the options.

## 0.17.3

- Fixed: with the Auction Coach window open at the Auction House, searching could freeze the game for a moment. Every search (one per item level for gear) redrew the open tab from scratch, several times in the same frame. The window now redraws once for a burst of searches and at most every 5 seconds while you browse; posting, buying and scans still show straight away.

## 0.17.2

- **Pick the click that adds to your shopping list:** if Alt-click already does something for you, like adding items to sell with another addon, choose Ctrl-Alt, Shift-Alt or Ctrl-Shift-click instead in the options (*Add to the shopping list with*), or turn it off. Alt-click is still the default, and the hints show whichever you pick.

## 0.17.1

- **Open with the Auction House:** a new option opens Auction Coach when you open the Auction House and closes it when you leave, unless you already had it open. Off by default.

## 0.17.0

- **A bigger window if you want one:** drag the bottom right corner of the main window to make it bigger. The columns get wider with it, so long names and the Other realms view fit. It never goes smaller than it started, and remembers its size and place.
- **Never suggest an item:** right-click a step in Today's Plan and pick *Never suggest this item*, for the flasks and potions you keep for raid. The plan says how many you've hidden, and *Show them again* in the options brings them back.
- **Leave a character out:** tick *Leave this character's items out* in the options on your main, and Today's Plan stops suggesting selling, vendoring, destroying or crafting with what's in its bags, bank or mail. Deals, the shopping list, reposting what it already listed and the warband bank still count.
- **Other realms says why it's empty:** when there are no cross-realm flips it now shows how many items it compared on your realms and what stopped each one: not listed, a cheap price older than 3 hours (the desktop app isn't running), not enough cheaper, under your minimum profit, too slow or too crowded on the other realm, and any of your realms with no prices yet.
- **Hide tabs you don't use:** untick any of the main window's tabs in the options. Their slash commands still open them.

## 0.16.1

- **Today's Plan is gold for today:** every step that sells something now needs at least an even chance of a sale before you're back. Slow sellers move to their own list under the plan, *post these when you're done*, with the chance of a sale and how many sell a day, and aren't counted in the plan's gold. Click one at the Auction House to post it.
- **No more slow flips or crafts:** deals that wouldn't resell before you're back are left out (the footer says how many), and crafts of items that won't sell today aren't suggested, so the materials get posted instead.
- **Truer gold figures:** expected sales follow the item's sales rate, so a stack of 20 that sells 4 a day counts about 4, and a single item that sells once a week barely counts.
- **No reposting slow sellers:** an undercut listing that's unlikely to sell anyway isn't worth a new deposit, so it's no longer a REPOST step.

## 0.16.0

- **Shopping list without commands:** Alt-click any item in your bags, a chat link or an Auction House result to add it, with a max a little over its usual price already filled in (already on the list: change it instead). The shopping list at the Auction House also has an **Add** button. Turn Alt-click off in the options if it clashes with another addon.
- **Change items instead of removing and re-adding them:** right-click an item on the shopping list (at the Auction House or in Deals > Shopping) for Search, Edit count and max, Remove, and Remove all from the same source.
- **Grouped by where they came from:** the shopping list at the Auction House groups items under *Added by you*, *Patron Planner* and each craft, with a **Clear** button per group.
- **Add a craft's materials:** the **+** on each Cheapest materials row puts that mix's materials on your shopping list, for as many crafts as you type, less what this character already has in bags and banks. Materials already on the list just get their count raised.
- **A clearer shopping panel:** wider, with columns for Need, Lowest, Max and Status, and the mouse wheel scrolls a long list instead of sending you to the Deals tab.

## 0.15.4

- Fixed: the **Gold per hour** window closed when you changed zones or took a portal. It now stays open until you close it with its X, the *Gold per hour* button or Shift-click, so Escape no longer closes it either. If it was open, it also comes back after a /reload or logging in while a session is running. Your session itself was never lost.

## 0.15.3

- **Gold per hour is easier to find:** a *Gold per hour* button sits at the end of the main window's tabs (green while a session is running), and Shift-click on the minimap button or the addons button opens it too. The minimap button's tooltip shows your running session's time and gold per hour. `/ac gph` still works.

## 0.15.2

- **Shopping list fills in how many you need:** clicking an item on the shopping list now sets the Auction House quantity to the amount on your list (*x12* puts 12 in Quantity, with the total price to match). If fewer are listed, it takes all that's there.
- **Bought items come off the shopping list:** buy an item at the Auction House and it's taken off your list. Buy fewer than you need and the count goes down instead (*bought 5, 7 more to go*).
- Fixed: **Cheapest materials** could sit on top of Patron Planner's order queue. It now moves under the queue whenever the queue appears, and back beside the profession window when it closes.
- Fixed: picking a second item from the shopping list while the first one's listings were still open left the Auction House stuck on *Searching...*.

## 0.15.1

- **Your shopping list at the Auction House:** open the AH with items on your list and the list opens beside it: what you need, the lowest listing now against your max, and *Buy now* items first. Click an item to search for it, right-click to take it off. It sits under the price helper while you're selling, the chat line no longer repeats what the panel already shows, and `/ac shop` opens it again if you closed it. Turn it off in the options (Shopping list at the Auction House).

## 0.15.0

- **Other addons can fill your shopping list:** an item can now go on the list with how many you need and who added it. Patron Planner uses this to send what your queued crafting orders still need, and the Deals tab's Shopping view shows the count (*Sunfire Silk x12*) with *You need 12 (added by Patron Planner)* in the tooltip. Auction Coach still tells you when each one is listed at or under your price.
- For addon authors: `AuctionCoachAPI.AddToShoppingList(item, count, maxPrice, note)` and `AuctionCoachAPI.RemoveFromShoppingList(item)`.
- The **Cheapest materials** panel moves under Patron Planner's order queue when both are beside the profession window, instead of covering it.

## 0.14.1

- **Scans that never started:** the Auction House handles one request at a time, and when it opens the game's own window searches straight away. A scan asked for at that moment could be dropped without a reply, and after 2 minutes Auction Coach gave up. The scan now waits until the Auction House is ready and asks again if nothing arrives.
- A scan whose data is still arriving after 2 minutes is no longer stopped.

## 0.14.0

- **Exact amounts at the mailbox:** the game's sale message only names the item, never how many sold, so a stack can't be counted when it sells. Open the mailbox and Auction Coach now says exactly what the sale mails hold, one line per item: *Mailbox: Void-Shrouded Tincture sold 112, 2,021g after the AH cut (3 sales).* Each mail is reported once, however often you open the mailbox.
- **Sold so far on the Auctions tab:** a stack that has partly sold shows how many went, for example *x777 112 sold*, and its tooltip says *112 of 889 sold so far* with the gold after the cut.
- The chat line when a stack sells no longer suggests the whole stack went: it gives the price each and says the mailbox has the exact amount.
- **Deals are judged on what they really resell for:** a few cheap items under a big stack of normal listings now resell just under those listings, not at an inflated "usual" price. The usual price itself is now the typical hour's lowest, so hours when only silly-priced stacks were left no longer push it up (one scroll showed 9,830g profit when it really makes about 125g). The Deals column is now called Resell.
- **With desktop app 0.9:** when something sells while the game is closed, a Windows notification and Discord message say exactly how many sold, for how much after the cut, and how many are still listed. Sales during play stay in the game's chat. Checked against the hourly Auction House snapshot.

## 0.13.0

- **Gold per hour:** type `/ac gph` and press **Start** when you start farming. The window shows your gold per hour, the time, gold looted, what your looted and gathered items are worth, and your best items so far. Only looting and gathering count: quest rewards, vendor and AH sales don't.
- Items are valued at what they sell for on the AH after the cut, or at the vendor when that pays more (or they can't go on the AH), and the value follows the latest prices.
- Started, paused and stopped by hand only, so keys and raids never count; you get a reminder if you enter a dungeon or raid with a session running. A /reload or logout keeps it going without counting the time away.
- **History** lists your last 30 sessions with where you farmed, how long and the gold per hour.

## 0.12.0

- **Cheapest materials:** open one of your recipes and a panel beside the profession window lists each quality you can make, with the cheapest mix of material qualities that gets there, what those materials sell for, and the profit when each quality is its own item. The game itself says which quality each mix makes, so it follows Blizzard's rules exactly.
- **Concentration rows** show up only when concentration reaches a quality with cheaper materials, with how much concentration it costs.
- Hover a row for the materials, how many of each quality. **Use** puts that mix in the recipe. Turn the panel off with "Cheapest materials" in the options.

## 0.11.2

- **Usual prices ignore overpriced walls:** when only a couple of copies were listed at the real price and big overpriced stacks sat above them, the usual price came out near the overpriced stacks. That made cheap listings look like huge deals and crafts look far more profitable than they are. Now a big jump in price after two listings (or two copies) ends the average. Your own AH scans use the new rule straight away; the desktop app's prices follow once the server is updated.

## 0.11.1

- **Craft or sell prices what you'd really get:** a crafted item is valued at the lowest listing when that's below its usual price, since a new post has to undercut it. Items with a few cheap listings and a big overpriced stack looked hugely profitable before (Blood Knight's Armor Kit showed 16,900g when it sells for about 1,000g).
- The Craft view's title no longer gets cut off.

## 0.11.0

- **Deals that actually resell:** an item now has to sell at least 10 a day across the Auction House to count as a deal (change it in the options under Deals: "Sells at least"). Items that sold about once a day showed up before, and they're hard to resell however cheap they are.
- **Counts the competition:** with the desktop app's data, a deal also needs a fair chance of reselling before you're back: the sales expected in that time against the copies already listed at or under the usual price. One sale a day with 30 copies listed is no deal. Each deal now says how many are listed, and Today's Plan uses the same chance for buy steps.
- **Other realms:** flips need at least one sale a day (was one every two days) and the same fair chance of reselling.
- **Updated for patch 12.1.5.**

## 0.10.0

- **Craft steps in Today's Plan:** when a recipe the character you're on knows clearly makes more than selling its materials, and the materials are in your bags, bank or warband bank, the plan says "Craft 2x Flask" with the gold it should bring in. It crafts only as many as should sell before you're back, and the materials it uses aren't suggested for posting as well.
- **Craft or sell knows your quality:** for reagents and consumables, where each quality is its own item, Auction Coach learns which quality each character makes when the profession window is open, and prices that quality instead of the lowest one.
- **Concentration:** when concentration would make the next quality, the Craft view and the plan say how much more it's worth per craft. It's never counted in the profit, since you decide where your concentration goes.

## 0.9.0

- **Craft or sell (new view on the Deals tab):** your characters' recipes, with what one craft's materials sell for against what the crafted item sells for, after the AH cut. Crafts that make money come first; for the rest it says selling the materials makes more. Open each character's profession window once and Auction Coach learns their recipes (the expansion shown there). Hovering a crafted item says what crafting it makes too.
- **Manipulation warnings:** when an item's lowest listing is far above what it usually is and its market value has jumped with it, the tooltip and the post helper say the price looks pushed up (someone may have bought out the cheap listings to reset it), so you don't buy into it or count on that price. Deals whose usual price itself looks pushed up are marked and left out of Today's Plan. Needs the desktop app's price history.
- **Market calendar hints:** Today's Plan notes when today usually means higher or lower prices for consumables and trade goods, and in Darkmoon Faire weeks what the Faire usually does. The post helper says which day consumables or trade goods usually sell best. From the server's price history, through the desktop app; it shows up once there are a few weeks of history.
- **Server:** when more realms are wanted than the server collects, the realms the most players use come first, and realms already being collected keep their place.

## 0.8.1

- **Fixed:** a Lua error that repeated in dungeons and raids when a system message or item tooltip was hidden from addons (Midnight's secret values).

## 0.8.0

- **Shared destroy values:** players who share through the desktop app (0.6.0 or later) now also share what their disenchanting, milling and prospecting gives. Tooltips and Today's Plan use the average from everyone until you have destroyed enough of something yourself, so values show from the start: "Mills into about 38g of materials each (from 4 players' milling)". Your own results take over once you have enough of them. `/ac destroy` shows how many shared values you have.
- **Today's Plan, shopping list:** items on your shopping list that are listed at or below your price now show near the top of the plan as a SHOP step, before the money-making steps. Click it at the Auction House to search for the item. Only items you have the gold for are added.
- **Today's Plan, destroy instead of selling:** when disenchanting, milling or prospecting something in your bags is worth clearly more than selling it, the plan says so in one step per kind ("Mill 40 herbs, about 120g more than selling"), and those items leave the post and vendor steps. Only for what this character can do (Disenchant, Inscription, Jewelcrafting), and only once Auction Coach has learned the item's yield.
- **Settings:** switches for the destroy line on tooltips and for the shopping list chat alerts, in the Auction Coach options.
- **Gold history:** hover a day to see each character's gold and the warband bank's that day. A note shows when gold is still waiting in a mailbox, since sales are counted when you collect them.

## 0.7.0

- **Gold history:** a History button under the gold overview on My Stuff (or `/ac gold`) shows how your gold changed today, this week and this month, with a day-by-day list. AH sales and purchases come from the Auction House's own mails, counted on the day you collect them, with how many items.
- **Shopping list:** add items you want with the most you'll pay (Deals tab > Shopping, or `/ac shop add [item] 12.5`). When one is listed at or below that, the list marks it "Buy now", its tooltip says so and a chat line tells you. Right-click a row to remove it. `/ac shop alerts` turns the chat line off.
- **Cross-realm flips:** Deals tab > Other realms lists items that are cheap on one of your realms and usually sell for more on another, with the profit after the AH cut. Buy, move it through the warband bank, post. Commodities cost the same on every realm, so these are mostly gear, pets and other realm-only items.
- **Destroy values:** tooltips say what an item is worth disenchanted, milled or prospected, and whether that beats selling it. There is no game data for what items destroy into, so Auction Coach learns it from what you get each time you destroy something. Until then the tooltip shows how far along it is, and `/ac destroy` lists everything learned. Herbs and ore milled or prospected straight from your bank or warband bank count too. Soulbound gear gets the disenchant line too.

## 0.6.0

- **A new look** matching the other CtrlShift_Zed addons: flat dark windows, flat tabs with a gold line under the open one, flat buttons and faint row bands. The post helper beside the Auction House keeps its gold border.
- **Auctions tab (new):** every auction you have listed on this character, your price next to the lowest one, and what to do about each: keep it, repost it at a new price, cancel it because a vendor now pays more, or let it run because reposting isn't worth it today. At the Auction House, click a row to see its listings. `/ac auctions` opens it.
- **Gold overview on My Stuff:** your total gold, each character's gold and the warband bank's, beside your hidden treasure.
- **Today's Plan, more steps:** collect your mailbox first (gold from sales, expired items), post expired items straight from the mail, and cancel listings a vendor now pays more for. Gold waiting in the mailbox counts toward the deals the plan can afford.
- Reposting advice now uses your real listings and their prices, so it also covers auctions posted before Auction Coach was installed.

## 0.5.1

- **Grey items are vendor trash.** Real players hardly buy grey items on the AH: most of their listings are gold sellers moving gold, so their AH prices are not real. Tooltips now say to vendor them, and they no longer count toward hidden treasure, show up as deals or trigger the vendor warning.
- **Today's Plan includes your bank and warband bank:** items worth posting there become "take out of the bank, then post" steps, counting the walk to the banker once. Other characters' items are still listed below the plan.
- **More realistic deals in the plan:** a deal only counts as much as the chance it resells before you are back, and the plan never spends more gold than the character has.
- Several cheap items with the same name are one step instead of a row each, with a reminder to check each one.
- The plan's title no longer runs into the time buttons; how long the plan takes is now in the line below.
- My Stuff: the per-character amounts are now labelled "Items worth", so they are not mistaken for each character's gold.

## 0.5.0

- **Today's Plan (new Today tab):** pick how much time you have (5, 15, 30 or 60 minutes) and get a short to-do list, best gold per minute first: what to post, which of your undercut listings to repost, which deals to buy and what to sell to a vendor, with the gold each step should make. Items better left alone today (prices crashed, or undercut faster than you check back) are listed separately.
- Gold figures are what should actually come in: how many will sell before you are back (from the desktop app's sales data and your seller style), after the AH cut.
- Click a step at the Auction House to start it, and tick steps off as you go. Ticks clear after the next full scan.
- The plan says how much is waiting on your other characters and the warband bank.
- `/ac plan` opens it. Set the default time in the options.

## 0.4.0 (first public release)

Everything so far, in one go:

- **What's it worth:** tooltips say in plain English what an item is worth, how many you have across your characters, whether a vendor pays more and how hard the competition is.
- **Hidden treasure (My Stuff tab):** the AH value of everything sellable across all your characters and your warband bank.
- **What to sell (Sell tab):** every tradeable item in your bags with a suggested price and whether to post, hold or vendor it.
- **Post helper:** suggests a price when you put an item in the AH sell box, with the chance it sells in time.
- **Deals tab:** items listed well below their usual lowest price, with the profit after the AH cut.
- **Undercut timing:** learns how long your listings stay the cheapest before someone posts lower.
- **Seller styles:** casual, active or camper. Advice changes with how often you check the AH, and items that get undercut faster than you check back are marked as contested.
- **Sale messages:** a chat line says what each sale made after the AH cut.
- **Vendor and delete protection:** warns before you sell or delete something valuable, and offers to buy back a valuable item you just sold.
- **Export and import strings:** your items for the website's My report, and prices from the website for players without the desktop app.
- **Old price warning:** the main window shows when prices were last updated, and at login a chat line warns when the desktop app's prices are over 6 hours old (the app has probably stopped) or are for another region. Can be turned off in the options.
- **Options page and minimap button.**
- **Public price API** (`AuctionCoachAPI`) for other addons.

Works on its own with its own AH scans. The free desktop app adds hourly prices, 14-day averages and sales estimates for your realm.
