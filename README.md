# Forever Market

**Auction House price tracking, shopping lists and historical market analysis for World of Warcraft: Forever.**

![Version](https://img.shields.io/badge/version-0.3.6-blue) ![Interface](https://img.shields.io/badge/interface-16001-gold) ![License](https://img.shields.io/badge/license-All%20Rights%20Reserved-lightgrey)

Developed by **qip pie - EuPVP**.

Forever Market helps you decide when to buy items by collecting Auction House prices over time. Create shopping lists for raid consumables, crafting materials or other purchases, and compare today's estimated cost with previous scans.

## Features

- Full Auction House scanning using incremental browse results.
- Optional targeted scanning of items on your shopping lists.
- Scan progress, status messages, cancellation and debug reports.
- Multiple shopping lists with highlighted selection, creation, renaming and deletion.
- Item name search with suggestions from scanned market data.
- Editable quantities, unit prices, item subtotals and estimated whole-list cost.
- Automatic price updates following successful scans.
- Historical line graphs for individual items and entire shopping lists.
- 24-hour, 7-day, 30-day and all-time graph views.
- Lowest, average and highest observed prices, cheapest recorded date and time, and comparison with historical prices.
- Item categories, icons and tooltips showing available quantity, price source and timestamp.
- Reset individual item history or all history for the current market without deleting shopping lists.
- Persistent local price history and shopping lists.
- Translucent black interface with gold accents and visible addon version.

## Compatibility

| | |
|---|---|
| Game | World of Warcraft: Forever |
| Tested client | 1.60.1 (build 71346) |
| Interface | 16001 |
| Current version | 0.3.6 |
| Dependencies | None |

The full browse scanner and shopping list item addition have been confirmed working in earlier builds on this client. Other client versions and all features of the latest build have not been comprehensively tested.

## Changes in v0.3.6

- Replaced the old alarm input popup with a dedicated editor using separate gold, silver and copper fields.
- Item alarm targets appear alongside item prices; list targets appear next to the list total.
- Save, disable or test an alarm, and select sound, popup and chat notifications independently.
- Existing alarm targets and shopping lists are retained.
- Matching alarms use fresh prices from completed scans, trigger at or below the target and re-arm after a later scan goes above it.

Lua syntax and simulated Auction House tests passed. Live in-game verification remains pending.

## Changes in v0.3.5

- Both scan modes now use browse minimum prices, avoiding the previous item buyout division issue.
- Shopping list scans match exact item IDs and handle browse pagination.
- Categories, item icons, price diagnostics and history reset controls have been added.
- Previously recorded incorrect prices are not automatically removed.

The v0.3.5 changes still require in-game verification.

## History reset controls (v0.3.5)

The **Reset pricehistory** menu is located below the graph time-range controls. It is collapsed by default; click to reveal the reset buttons and explanations. The graph and window resize automatically when the menu opens or closes.

- **Reset item:** clears the selected item's history across all lists.
- **Reset list:** resets only the selected list's combined graph using a saved timestamp cutoff.
- **Reset all:** clears all price history for the current market.

All resets require confirmation and preserve shopping lists, quantities and latest prices. The window also scales to fit smaller screens.

## Graph improvements in v0.3.3

- The 24-hour, 7-day and 30-day views use the full selected time window; All time spans the available observations.
- The selected range is highlighted and the graph displays dates and scan counts.
- Missing observations are not fabricated. Both item and list graphs use the updated range handling.

In-game verification of this update is pending.

## Purchasing and low-price alarms

- Each item has a Buy button to the right of its total price and price alarm.
- Buy all appears beneath the visible item rows and queues the entire selected list.
- The purchase queue supports searching, manually marking purchases complete, skipping and cancelling. Actual purchases must be confirmed in the native Auction House; automated purchasing and live quote protection are not implemented.
- Click **Set alarm** in an item row to set a unit-price target for that item across all lists. Click **Set alarm** next to the list total to set an estimated total-price target for the selected list.
- Enter gold, silver (0–99) and copper (0–99), choose notification methods, then click **Save alarm**. Click an existing target to edit it, or **Disable** to remove the alarm. **Test alarm** previews notifications without changing the saved rule.
- Alarms are evaluated after completed scans using fresh observations, trigger at or below the target, and re-arm above it. A list alarm requires fresh prices for every item in the list; the total is still an estimate.

In-game verification of these changes is pending.

## Installation

1. Download this repository using **Code → Download ZIP**.
2. Extract the archive.
3. Copy the inner `ForeverMarket` folder into your WoW Forever installation's `Interface/AddOns/` directory.
4. Start the game and enable Forever Market in the AddOns menu.
5. Type `/fm` to open the addon.

The installed folder should look like this:

```text
Interface/
└── AddOns/
    └── ForeverMarket/
        ├── ForeverMarket.toc
        ├── ForeverMarket.lua
        └── LICENSE.txt
```

When updating, replace the addon folder, not your SavedVariables. Back up your saved data before upgrading.

## Getting started

1. Visit an auctioneer and open the Auction House.
2. Open Forever Market and click **Scan AH**. You do not need a shopping list to scan.
3. Enter a list name and click **New list**.
4. Select your list, search for an item by name, choose a suggestion, enter a quantity and click **Add**.
5. Edit quantities directly in the list and press Enter to save.
6. Select an item to see its unit price history, or click **List history** to see the estimated combined cost.
7. Scan regularly to collect more historical observations.

## Understanding the prices

A full browse scan records the lowest reported price and available quantity for each item. Shopping list totals are estimates calculated from the lowest recorded unit price multiplied by the requested quantity. The actual purchase cost may be higher when the cheapest auctions do not cover the requested quantity.

List history uses the current list contents and quantities to calculate comparable historical totals. Only timestamps with a recorded price for every item in the list are included. Changing quantities therefore recalculates historical totals rather than introducing artificial price changes.

Graphs reflect observed scans, not continuous market monitoring or guaranteed future prices. Each item retains up to 1,000 historical observations. Market data is separated by region, realm and faction.

## Commands

| Command | Description |
|---|---|
| `/fm` | Toggle the addon window |
| `/fbuy` | Legacy shortcut |
| `/fm debug` | Toggle debug logging |
| `/reload` | Reload the game interface |

## Troubleshooting

- Keep the Auction House open while scanning.
- Allow a scan to finish before starting another search.
- The full scan progress is estimated when the total number of results is unknown.
- If a scan fails, use **Copy debug** to collect diagnostic information.
- If you encounter a Lua error, enable error reporting with `/console scriptErrors 1` and include the error in your bug report.
- Report issues through [GitHub Issues](https://github.com/mrqip/ForeverMarked/issues), including your addon version, game build and relevant debug output. Do not include personal account information.

## Privacy and future development

The current addon stores its data locally using WoW SavedVariables (`ForeverBuyDB`). It does not connect to an external web service.

Potential future improvements include community price synchronization through a transparent Windows/Linux companion client, a shared market database and weekday/hourly price heatmaps. These are planned concepts, not features of v0.3.6.

## License

Copyright © 2026 qip pie - EuPVP. **All rights reserved.**

The source is publicly viewable for transparency, but Forever Market is proprietary software, not open-source software. See [LICENSE.txt](ForeverMarket/LICENSE.txt) for the applicable terms.

Forever Market is an independent addon and is not affiliated with or endorsed by Blizzard Entertainment.
