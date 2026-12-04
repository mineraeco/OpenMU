---
title: Connect a game client
sidebar_position: 4
description: How to point a MU Online client at your OpenMU server.
---

# Connect a game client

OpenMU does not ship a game client. Check the FAQs of
[our Discord](https://discord.gg/2u5Agkd) for where to get one.

## Play Season 6 Episode 3 in a local browser

The local Compose stack builds this checkout of OpenMU, the Babylon web client
and its marketplace plugin. It runs the game against PostgreSQL 18. The browser
reaches the client, WebSocket proxy and market API through a single loopback port.

Install Docker with Compose and Buildx on Linux or macOS. On macOS with Colima,
start a dedicated profile and select it for the current shell:

```sh
colima start --profile openmu --activate=false --cpu 4 --memory 7 --disk 45
export DOCKER_CONTEXT=colima-openmu
```

Clone the [Babylon client](https://github.com/Ignies/OpenMu-Client-Babylon) beside
the OpenMU repository, or set `MU_CLIENT_DIR` to the absolute path of your clone.
From the OpenMU repository root:

```sh
cd deploy/browser-local
./up.sh
```

On the first run, allow time for the game server to initialize the Season 6
database. Follow startup with `docker compose logs -f game`. Open
[the local game](http://127.0.0.1:5173/game). Select **Create account** on the
login or server selection screen, enter your account name and email address,
and confirm your password. The email address is saved with the account.
Sign in to create your first character. You can also sign in with a
[test account](test-accounts.md), for example `test1` with password `test1`.
The local stack allows ten registrations per network in 24 hours by default.
Set `REGISTER_DAILY_LIMIT` in the deployment's `.env` to change that limit.

The portrait at the top left follows your character's class and promotion. Click
the XP multiplier below it to see the server rate, your current rate and your
accumulated experience. Equipping a Pet Panda, for example, increases your rate.
Use the +/− button beside the level to collapse or expand the portrait and vitals.
The online figure counts connected characters across the game channels. Select
**Global** in the chat editor to send a server-wide message. The **−** button above the log shows only the latest message in the selected tab. Type **/dance** to dance.
Open the chat settings and clear **System messages** to keep **All** focused on
conversations. **System** still records experience gained and items received.
Press **P** to open the party panel. In **AutoParty**, a solo player or party leader can open recruitment on the current channel, set a minimum character level and restrict entry to the same guild. Other players can join from the open party list. To hand over leadership, select the star beside a member and confirm. The new leader takes over the recruitment settings. While recruitment is open, changing the guild checkbox applies immediately. Press Enter or leave the level field to apply a new minimum. With a support skill selected, click or right-click a nearby ally’s name in the on-screen party list to cast on that character.

Right-click a nearby player and choose **Guild** to request membership from a
guild master or, as guild master, invite the player. The recipient can accept
or decline. The recruit must be level 6 or higher.

Press **M** to see destinations grouped by map in Season 6 travel order.
Star a destination to pin a travel shortcut. Vulcanus requires membership in
the Duprian or Vanert Gens. The corner minimap and the **Tab** map show your
current map name. Both views include Arena.

The local stack adds hunting spots alongside the existing spawns. The new
spots have five monsters each, three in Raklion and the Swamp of Calmness, and
seven in each of the 14 Arena spots. Enter the Arena cages between the torches.

At Lahap, choose the jewel and a bundle of 10, 20 or 30. The confirmation
shows the Zen fee. The number on a bundle icon is the number of jewels inside.
Use **Dismantle** at Lahap to turn a bundle back into loose jewels.

In Season 6, the second wings of the wizard, knight, elf and summoner require
Soul Master, Blade Knight, Muse Elf and Bloody Summoner respectively. Their
master classes can also equip them. On login, wings from an earlier version
that the character can no longer equip return to the inventory. If there is
no space, they go into the character's waiting items.

The **Recovery** tab in the MU Helper settings contains the potion controls and
the healing options available to your class.

Press **Esc** for options, character selection or logout. The menu button on
the bottom bar opens the window shortcuts (**U**). Open **Friends** from the
same bar or press **F** to see friends, letters and chat rooms. Press **A** to
open the master skill tree. In the local world, **Reset skills** returns all points
spent in the tree. Confirm to redistribute them at your current master level.
The shop icon on the bottom bar opens the marketplace.
The compact shortcuts under the minimap open the market, the WCoin shop and the event schedule.

Expand **Events** under the minimap to see the current channel's activities.
Timed events count down to their next opening. Open and active states come from
the game server, including runs started by a game master. Ticketed instances,
the Raklion eggs and NPC activities show their entry condition when idle.
The browser-local stack configures Chaos Castle to open every two hours,
including overnight. The timetable uses the server's configured time zone.
Select the open Chaos Castle row and choose **Enter**, or use the Armor of
Guardsman in your inventory. The server selects your grade, checks your
ticket, equipment and Zen, and removes you from your party on admission.
If entry is refused, read the reason in the dialog before trying again.
The list shows Kundun's live state in all seven Kalimas. After a kill it
counts down using that floor's monster respawn time.

Each Kundun in Kalimas 1–5 drops one Excellent armor piece. The item has a 10%
chance of Luck and independently a 1% chance of a second distinct Excellent
option. The tiers follow the drop level of wearable chest armor, including
shared sets. Ties use the item's number. Shared families enter each pool once.

| Class | Kalima 1 | Kalima 2 | Kalima 3 | Kalima 4 | Kalima 5 |
| --- | --- | --- | --- | --- | --- |
| Dark Wizard | Pad | Bone | Sphinx | Legendary | Eclipse |
| Dark Knight | Leather | Bronze | Scale | Brass | Plate |
| Fairy Elf | Vine | Silk | Wind | Spirit | Guardian |
| Magic Gladiator | Pad | Leather | Bronze | Bone | Scale |
| Dark Lord | Leather | Bronze | Scale | Light Plate | Adamantine |
| Summoner | Mistery | Red Wing | Ancient | Black Rose | Lilium |
| Rage Fighter | Leather | Scale | Brass | Plate | Sacred |

In the browser-local world, healing, mana, shield, complex, elite and siege
potions and antidotes stack up to 255 of the same type and level per inventory
slot. Pick up a stack and click another to combine them. Any excess stays at
the source.

In the local Season 6 configuration each of these bosses drops one item.
Selupan rolls equally between level-380 Excellent equipment with two distinct
Excellent options and upper-tier Ancient armor. Both have Luck. Kalima 7 rolls
the same two pools with one Excellent option and a separate 50% chance of Luck.
Kalima 6 drops lower-tier Ancient armor. The boss reward plugins expose the
probabilities and allowed armor families in the administration panel.

In the Babylon client, open **Market**, select a bag item under **Sell** and choose
a price in Zen, WCoin C, or Bless, Soul, Chaos, Life or Creation jewels.
The market header shows the Zen and jewel totals in the character’s bag, including Lahap bundles and the account’s WCoin C balance. Each price uses the same currency icon as the header. The server announces the selling character, item and asking price in **All** and **Chat**, including when system messages are hidden. Hover or click the linked item to inspect its options. Click outside it or press Escape to close the description. Offers open to
negotiation show a negotiable price. Buyers can filter by currency, price range,
class, upgrade level and Excellent options.

After a sale, the market holds payment until the seller clicks **Collect**. A
notice at login and an exclamation mark on the market button identify unclaimed
sales. Zen and jewels are delivered to the selling character and WCoin C goes
to the account. A full bag or wallet keeps payment available for a later claim.
Buyers can pay with loose jewels and Lahap bundles of 10, 20 or 30. If a bundle
must be opened, the purchased item and the loose change must both fit.

Press **G** on a guildless character to search recruiting guilds and apply.
Guild masters can open or close recruitment, review each applicant's level and
resets, approve or decline applications, and transfer leadership to a member.

Outside a safe zone, open **MU Helper** with **End**. Choose the hunt and
pickup ranges, attack skills or normal attack, potions and pickup rules.
Save the settings, press **Home** to start, then open the settings again and
choose **Hunt with the tab closed**. Wait for the server to disconnect the
character before closing the tab. The game server continues charging the
Helper's usual Zen fees. Signing in again stops the offline hunt and loads
the saved XP and inventory. The game server must stay running during the hunt.

The Helper targets the nearest eligible monster inside the hunting radius,
including when hunting offline. If the current monster moves away and another
is closer, the Helper switches even if the first is still within skill range.
At equal distance it keeps its current target.

For a rendering check, open the performance overlay with
`Ctrl+Alt+Shift+P`. Record the rendering resolution and scale, browser, GPU,
nearby players, monsters and active skills when comparing combat frame rates.

Run `docker compose down` to stop and `docker compose up -d` to play again.
The first run generates local secrets with OpenSSL. Keep the `.env` file,
the `openmu-browser_dbdata` volume (characters, inventories and escrow) and the
`openmu-browser_market-data` volume (the marketplace's SQLite catalogue).
`docker compose down -v` deletes these volumes and character progress.
Run `./up.sh` again after changing either fork.

### Play the same characters in MuMain on macOS

With the local stack running, start the MuMain relay from `deploy/browser-local`.

```sh
docker compose --profile mumain up -d --no-deps mumain-relay
```

Use the macOS arm64 player and its matching game data from the
[MuMain releases](https://github.com/sven-n/MuMain/releases). The v1.49.0
player uses the Homebrew `jpeg-turbo` and `openssl@3` libraries. Set these
values in the player's `config.ini` under `[CONNECTION SETTINGS]`.

```ini
ServerIP=127.0.0.1
ServerPort=44406
Relay=ws://127.0.0.1:5174/?host=game&port={port}
```

Open the app, select a channel and sign in with your existing OpenMU account.
Sign out of one client before opening the same account in the other.

## Using the client launcher

The client needs to be started in a way that makes it connect to your server. Our
launcher does that:

1. Download
   [MUnique.OpenMU.ClientLauncher v0.9.6.zip](https://github.com/MUnique/OpenMU/releases/download/v0.9.0/MUnique.OpenMU.ClientLauncher_0.9.6.zip).
2. Install the [.NET 10 runtime](https://dotnet.microsoft.com/download/dotnet/10.0)
   or higher.
3. Start the launcher, enter the host/IP and port of your connect server, and
   select your client's `main.exe`.

## Which port to use

A freshly initialized database contains **two** connect servers:

| Port | Client |
|---|---|
| 44405 | The original client |
| 44406 | The [open source client](https://github.com/sven-n/MuMain), which supports a slightly extended protocol |

Both connect servers lead to the same game servers. If you connect through the
"wrong" port, it may currently still work — you will just get warnings in the
logs. That will change as soon as encryption keys or methods differ.

## Server and client on the same machine

Use any IP of `127.x.x.x` **except** `127.0.0.1`, because that one is blocked by
the client. `127.127.127.127` is the usual choice, and the `loopback` IP resolver
of the server reports exactly that address.

## Disconnects after selecting a server

The server selection screen works like this: the client asks the connect server
for the address of the selected game server, and the server answers with the
address that its **IP resolver** determined. If that address is not reachable
from the client, the client disconnects right after the server selection.

Fix it in the admin panel at **Configuration → System** by choosing a matching
IP resolver:

| Resolver | Reports |
|---|---|
| `Auto` | Detected automatically by considering the environment |
| `Public` | The public IP, determined via an external service ([ipify](https://www.ipify.org/)) |
| `Local` | A local IP of the host; falls back to the loopback IP |
| `Loopback` | `127.127.127.127` — for testing on the same machine |
| `Custom` | A fixed IP address or host name that you enter yourself |

See [Startup parameters](../deployment/startup-parameters.md) for the equivalent
start parameters and environment variables.
