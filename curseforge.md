![WSW - Whisper Some Wishes](https://raw.githubusercontent.com/3mbr4ce/wsw/main/docs/logo.png)

# WSW - Whisper Some Wishes

[![YouTube](https://img.shields.io/badge/youtube-FF0000?logo=youtube)](https://www.youtube.com/@3mbr4ce) [![Ko-fi](https://img.shields.io/badge/ko--fi-FF5E5B?logo=kofi)](https://ko-fi.com/T1Y62C3ZJB) [![Linktree](https://img.shields.io/badge/linktree-43E55E?logo=linktree)](https://linktr.ee/3mbr4ce)

***
**Get your buffs without typing the same whisper ten times.** WSW sees which buffs you are missing, finds the players near you who can give them, and asks them with one click. It works for mage portals too, in English and German. Type **/wsw**.

![Get your buffs and mage portals with one click.](https://raw.githubusercontent.com/3mbr4ce/wsw/main/docs/slides/wsw-1.1-01-cover.png)

***
## Features

* **Small window**: opens by itself when somebody near you can help, and closes when you have everything.
* **Easy start**: a welcome page and a one-minute tour with made-up players show you how it works. Nothing is whispered during the tour.
* **One click**: targets the player, shows an arrow over them that only you see, and whispers. **Ask next** goes through the players one by one and can be put on a key. Click a player's class icon to only find them, without a whisper.
* **Nobody gets spammed**: every player is asked once per hour, also after a relog. You see who was asked, who replied and who buffed you. Every row shows the player's level, and you can choose the lowest level to ask for buffs, for example only 60.
* **No bothering busy people**: players at the bank, the auction house, an innkeeper or a flight master are left out until they are done. Four switches let you choose, and WSW learns NPCs it does not know yet.
* **Only buffs or only portals**: switch off the half you do not need.
* **Your class**: WSW switches on the buffs your class needs. You can change all 16 of them for each character.

![The small window lists the players near you who can give you a missing buff.](https://raw.githubusercontent.com/3mbr4ce/wsw/main/docs/slides/wsw-1.1-03-small-window.png)

![One click targets the player, shows an arrow only you see, and whispers for you.](https://raw.githubusercontent.com/3mbr4ce/wsw/main/docs/slides/wsw-1.1-04-one-click.png)

![See who was asked, who replied and who buffed you. WSW says thanks for you.](https://raw.githubusercontent.com/3mbr4ce/wsw/main/docs/slides/wsw-1.1-05-who-was-asked.png)

![WSW switches on the buffs your class needs. Change all 16 for each character.](https://raw.githubusercontent.com/3mbr4ce/wsw/main/docs/slides/wsw-1.1-06-buffs.png)

* **Short whispers**: 5 for every buff and portal, picked at random. Use the template or write your own.
* **Says thanks**: a few seconds after somebody you asked has helped you.

> **Please note:** a wrong "thanks" can happen. The game does not always tell addons who cast a buff or opened a portal. Then WSW goes by who you asked, and may thank a player although somebody else helped you. You can switch the automatic thanks off in Settings, Asking.
>
> **My trick:** if it happens, just whisper "wrong chat" or "mistell" afterwards, or "fc" (falscher Chat) in German.

![Short whispers in English and German: use the template or write your own.](https://raw.githubusercontent.com/3mbr4ce/wsw/main/docs/slides/wsw-1.1-08-sentences.png)

* **Portals**: ask mages for your faction's three cities, search the whole city for mages, and offer a tip if you like.
* **English and German**: choose the language of the windows and the language of your whispers separately.
* **Hide players**: for 1 hour, today or always. Only inside WSW, nobody lands on your ignore list. Bring them back in the settings.

![Ask mages for a portal, search the whole city, and offer a tip if you like.](https://raw.githubusercontent.com/3mbr4ce/wsw/main/docs/slides/wsw-1.1-07-portals.png)

![Skip busy players, use only buffs or only portals, and set everything else your way.](https://raw.githubusercontent.com/3mbr4ce/wsw/main/docs/slides/wsw-1.1-09-settings.png)

*The pictures show the windows of WSW 1.1 with made-up players. They are drawn from the addon's own code outside the game, so fonts and class icons look a little different in the game.*

***
## Using WSW

1. Turn on player names when WSW asks for it. WSW finds players by the names over their heads.
2. Go to a city. The small window opens when somebody can help you.
3. Click **Ask** or **Ask next**. That's it.

![Four quick choices and a one-minute tour with made-up players, and you are ready.](https://raw.githubusercontent.com/3mbr4ce/wsw/main/docs/slides/wsw-1.1-02-quick-start.png)

***
## How it works

WSW looks at the players the game shows around you (names, target, mouseover, group) and at your own buffs. It never whispers on its own: every request starts with your click, only the thank-you is automatic and can be switched off. The game does not let addons whisper in dungeons, raids and running PvP matches, so ask before you go in. The window closes during a fight.

***
## Commands

* `/wsw` opens or closes the small window
* `/wsw settings` opens the big window (also `/wsw buffs`, `/wsw portals`, `/wsw sentences`, `/wsw hidden`)
* `/wsw tour` starts the guided tour
* `/wsw reset-window` puts both windows back
* `/wsw about` opens WSW's page in the game's options
* `/wsw help` lists all commands

![All features, commands and links on one page.](https://raw.githubusercontent.com/3mbr4ce/wsw/main/docs/slides/wsw-1.1-10-everything.png)

***
## Why "WSW"?

Like my other addons, it had its three letters before it had a name. W, S, W sit right under your fingers on WASD, so it's quick to type. The full name came afterwards: **Whisper Some Wishes**. You make a wish, and WSW whispers it to somebody who can grant it.

***
## Credits

Idea and design by 3mbr4ce. WSW uses no other addon's code and needs no other addon.

***
## Author

Made by **3mbr4ce**. Find all my addons on [CurseForge](https://www.curseforge.com/members/3mbr4ce/projects) and everything else on [Linktree](https://linktr.ee/3mbr4ce).

Found a bug or have an idea? Open an [issue on GitHub](https://github.com/3mbr4ce/wsw/issues).

***
## Support

WSW is free. If it saves you some typing, feel free to buy me a coffee. No obligation at all.

[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/T1Y62C3ZJB)

## License

© 2026 3mbr4ce. All rights reserved. You may download WSW from its official pages (CurseForge and the GitHub releases) and use it in World of Warcraft. Please do not copy, modify or redistribute it without written permission.
