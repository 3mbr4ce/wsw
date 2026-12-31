-- WSW: Whisper Some Wishes - the texts of the windows in English and German. Every text is written in English in the
-- code; this table holds the German one. The whispers themselves are in WSW_Sentences.lua.
local ADDON, WSW = ...

local EN = { ["Ask|one"] = "Ask" }

local DE = {
  -- buffs, cities, classes
  ["Mark of the Wild"] = "Mal der Wildnis", ["Fortitude"] = "Seelenstärke", ["Blessing of Kings"] = "Segen der Könige",
  ["Blessing of Might"] = "Segen der Macht", ["Blessing of Wisdom"] = "Segen der Weisheit",
  ["Arcane Intellect"] = "Arkane Intelligenz", ["Divine Spirit"] = "Göttlicher Willen", ["Thorns"] = "Dornen",
  ["Shadow Protection"] = "Schattenschutz", ["Fear Ward"] = "Furchtzauberschutz", ["Amplify Magic"] = "Magie verstärken",
  ["Dampen Magic"] = "Magie dämpfen", ["Unending Breath"] = "Unendlicher Atem", ["Water Breathing"] = "Wasseratmung",
  ["Water Walking"] = "Wasserwandeln", ["Detect Invisibility"] = "Unsichtbarkeit entdecken",
  ["Stormwind"] = "Sturmwind", ["Ironforge"] = "Eisenschmiede", ["Darnassus"] = "Darnassus", ["Orgrimmar"] = "Orgrimmar",
  ["Undercity"] = "Unterstadt", ["Thunder Bluff"] = "Donnerfels",
  ["Warrior"] = "Krieger", ["Paladin"] = "Paladin", ["Hunter"] = "Jäger", ["Rogue"] = "Schurke", ["Priest"] = "Priester",
  ["Shaman"] = "Schamane", ["Mage"] = "Magier", ["Warlock"] = "Hexenmeister", ["Druid"] = "Druide",

  -- the small window
  ["Buffs"] = "Buffs", ["Portals"] = "Portale", ["Sentences"] = "Sätze", ["Settings"] = "Einstellungen",
  ["Ask"] = "Frag", ["Ask|one"] = "Fragen", ["Ask next"] = "Nächsten fragen",
  ["1 buff missing"] = "1 Buff fehlt", ["1 buff missing: %s"] = "1 Buff fehlt: %s", ["%d buffs missing"] = "%d Buffs fehlen",
  ["You have all your buffs."] = "Du hast alle deine Buffs.",
  ["Where do you want to go?"] = "Wo willst du hin?",
  ["1 mage near you"] = "1 Magier in der Nähe", ["%d mages near you"] = "%d Magier in der Nähe",
  ["%d near you"] = "%d in der Nähe", ["%d in the city"] = "%d in der Stadt", ["%d mages in the city"] = "%d Magier in der Stadt",
  ["Near you, asked in this order:"] = "In deiner Nähe, in dieser Reihenfolge gefragt:", ["Somewhere in the city:"] = "Irgendwo in der Stadt:",
  ["No level %d mage near you"] = "Kein Magier ab Stufe %d in der Nähe",
  ["Where is %s?"] = "Wo ist %s?",
  ["Click: targets them and shows the arrow for 20 seconds. Nothing is whispered."] = "Klick: wählt den Spieler an und zeigt 20 Sekunden den Pfeil. Es wird nichts geflüstert.",
  ["%s is not on your screen. Turn around: the arrow appears when you see them."] = "%s ist nicht im Bild. Dreh dich um: Der Pfeil erscheint, sobald du den Spieler siehst.",
  ["Asked just now"] = "Gerade gefragt", ["Asked %d min ago"] = "Vor %d Min. gefragt",
  ["Replied. Look at your chat"] = "Hat geantwortet. Schau in den Chat", ["Gave you %s"] = "Hat dir %s gegeben",
  ["Portal taken"] = "Portal genommen", ["and %d more"] = "und %d weitere",
  ["Nobody near you can give you these right now. WSW keeps looking."] = "Gerade kann dir das niemand in der Nähe geben. WSW sucht weiter.",
  ["WSW finds players by the names over their heads. They are switched off."] = "WSW findet Spieler über die Namen über ihren Köpfen. Die sind gerade aus.",
  ["Show player names"] = "Spielernamen anzeigen",
  ["Search the whole city"] = "Ganze Stadt durchsuchen", ["Searching..."] = "Suche läuft...",
  ["Hide this player"] = "Spieler ausblenden", ["Hide %s"] = "%s ausblenden", ["For 1 hour"] = "Für 1 Stunde", ["Today"] = "Heute",
  ["Always"] = "Immer",
  ["Click: hide in WSW for 1 hour. Right-click: choose how long. Bring players back in Settings, Hidden players."] = "Klick: 1 Stunde in WSW ausblenden. Rechtsklick: Dauer wählen. Zurückholen kannst du Spieler in den Einstellungen unter Ausgeblendete Spieler.",
  ["Close"] = "Schließen", ["Open it again with /wsw or the minimap button."] = "Mit /wsw oder dem Minikarten-Knopf öffnest du es wieder.",
  ["Buffs, sentences and settings"] = "Buffs, Sätze und Einstellungen", ["Opens the big WSW window."] = "Öffnet das große WSW-Fenster.",
  ["Targets the next player, shows an arrow over them and whispers. You can set a key for this in the game's key bindings."] = "Wählt den nächsten Spieler an, zeigt einen Pfeil über ihm und flüstert. In der Tastaturbelegung des Spiels kannst du eine Taste dafür setzen.",
  ["Looks for mages in your zone with one /who search. The game allows only one every few seconds."] = "Sucht mit einer /who-Anfrage nach Magiern in deinem Gebiet. Das Spiel erlaubt nur alle paar Sekunden eine.",

  -- messages
  ["The game does not let addons whisper here. Try again outside."] = "Hier lässt das Spiel Addons nicht flüstern. Versuch es draußen noch einmal.",
  ["The game does not let addons whisper here."] = "Hier lässt das Spiel Addons nicht flüstern.",
  ["Not in combat. Try again after the fight."] = "Nicht im Kampf. Versuch es nach dem Kampf noch einmal.",
  ["Found 1 mage in this zone."] = "1 Magier in diesem Gebiet gefunden.", ["Found %d mages in this zone."] = "%d Magier in diesem Gebiet gefunden.",
  ["The search did not work. Try again in a moment."] = "Die Suche hat nicht geklappt. Versuch es gleich noch einmal.",
  ["No answer from the search. The game allows only one every few seconds."] = "Keine Antwort auf die Suche. Das Spiel erlaubt nur alle paar Sekunden eine.",
  ["Sample data is on, so WSW does not search."] = "Die Beispieldaten sind an, deshalb sucht WSW nicht.",
  ["Sample, not sent. To %s: %s"] = "Beispiel, nicht gesendet. An %s: %s",
  ["Sample data on: made-up players. Nothing is whispered."] = "Beispieldaten an: ausgedachte Spieler. Es wird nichts geflüstert.",
  ["Sample data off."] = "Beispieldaten aus.",
  ["One language always stays on."] = "Eine Sprache bleibt immer an.",
  ["Everything deleted. WSW starts fresh."] = "Alles gelöscht. WSW fängt neu an.",
  ["WSW is ready. Type /wsw to open it."] = "WSW ist bereit. Mit /wsw öffnest du es.",
  ["/wsw  open or close the small window"] = "/wsw  kleines Fenster öffnen oder schließen",
  ["/wsw settings  open the big window (also: buffs, portals, sentences, hidden)"] = "/wsw settings  großes Fenster öffnen (auch: buffs, portals, sentences, hidden)",
  ["/wsw reset-window  put both windows back   /wsw about  links"] = "/wsw reset-window  beide Fenster zurücksetzen   /wsw about  Links",

  -- the big window
  ["Open again with the minimap button (right-click) or /wsw settings."] = "Mit Rechtsklick auf den Minikarten-Knopf oder /wsw settings öffnest du es wieder.",
  ["Buffs for your class: %s"] = "Buffs für deine Klasse: %s",
  ["WSW asks for every buff that is switched on. Each character has its own choice."] = "WSW fragt nach jedem Buff, der an ist. Jeder Charakter hat seine eigene Auswahl.",
  ["You need these"] = "Die brauchst du", ["Extra, off by default"] = "Extra, anfangs aus", ["Of little use to you"] = "Bringt dir wenig",
  ["1 hour"] = "1 Stunde", ["%d min"] = "%d Min.", ["Open small window"] = "Kleines Fenster öffnen",
  ["Play style"] = "Spielweise", ["Auto (%s)"] = "Auto (%s)", ["Melee"] = "Nahkampf", ["Caster"] = "Zauber",
  ["Auto looks at your talents. Melee needs Might, casters and healers need Wisdom and Spirit."] = "Auto schaut auf deine Talente. Nahkampf braucht Macht, Zauberer und Heiler brauchen Weisheit und Willenskraft.",
  ["Reset to my class"] = "Auf meine Klasse zurücksetzen", ["Show hidden buffs"] = "Ausgeblendete Buffs zeigen", ["Hide them again"] = "Wieder ausblenden",
  ["The cities you can ask mages for in the small window."] = "Die Städte, nach denen du Magier im kleinen Fenster fragen kannst.",
  ["Portal: mage from level %d. (Teleport, only for the mage: level %d.)"] = "Portal: Magier ab Stufe %d. (Teleport, nur für den Magier selbst: Stufe %d.)",
  ["%s from level %d. Lasts %s."] = "%s ab Stufe %d. Hält %s.", ["Near you: %s"] = "In deiner Nähe: %s",
  ["Nobody near you can give it right now."] = "Gerade kann dir das niemand in der Nähe geben.",
  ["Offer a tip"] = "Trinkgeld anbieten", ["Off"] = "Aus",
  ["Adds only the amount to the end of portal whispers, like \"sw portal plz :D 50s\". The rune costs the mage 20 silver."] = "Hängt nur den Betrag an Portal-Flüstern an, z. B. \"sw portal plz :D 50s\". Die Rune kostet den Magier 20 Silber.",
  ["\"Search the whole city\" in the small window finds mages who are too far away to see."] = "\"Ganze Stadt durchsuchen\" im kleinen Fenster findet auch Magier, die zu weit weg sind.",
  ["Template"] = "Vorlage", ["My own"] = "Eigene", ["English"] = "Englisch", ["German"] = "Deutsch", ["Both"] = "Beides",
  ["Portal: %s"] = "Portal: %s", ["Thanks"] = "Danke", ["Example"] = "Beispiel",
  ["WSW picks one of these at random when you ask."] = "Wenn du fragst, nimmt WSW zufällig einen davon.",
  ["WSW picks one after somebody you asked helped you."] = "WSW nimmt einen davon, wenn dir ein Gefragter geholfen hat.",
  ["Empty. WSW skips this line."] = "Leer. WSW überspringt diese Zeile.",
  ["Copy from template"] = "Vorlage kopieren", ["Overwrite my sentences?"] = "Meine Sätze überschreiben?",
  ["{name} becomes the first name of the player."] = "{name} wird zum Vornamen des Spielers.",
  ["The template cannot be changed. Copy it to make it your own."] = "Die Vorlage ist fest. Kopiere sie, um sie zu ändern.",
  ["Welcome to WSW"] = "Willkommen bei WSW", ["Start"] = "Los geht's",
  ["WSW asks players near you for buffs and portals. Three quick choices and you are done."] = "WSW fragt Spieler in deiner Nähe nach Buffs und Portalen. Drei kurze Fragen und du bist fertig.",
  ["Ask other players in"] = "Andere Spieler fragen auf", ["The language of your whispers."] = "Die Sprache deiner Flüsternachrichten.",
  ["WSW finds players by the names over their heads. Without them it sees only your group and your target."] = "WSW findet Spieler über die Namen über ihren Köpfen. Ohne sie sieht es nur deine Gruppe und dein Ziel.",
  ["You can change all of this later in Settings."] = "Das alles kannst du später in den Einstellungen ändern.",
  ["Click: small window. Right-click: big window. Drag: move the button."] = "Klick: kleines Fenster. Rechtsklick: großes Fenster. Ziehen: Knopf verschieben.",

  -- settings
  ["General"] = "Allgemein", ["Asking"] = "Fragen", ["Small window"] = "Kleines Fenster", ["Hidden players"] = "Ausgeblendete Spieler",
  ["Data and help"] = "Daten und Hilfe",
  ["Language, look and the minimap button."] = "Sprache, Aussehen und der Minikarten-Knopf.",
  ["How WSW talks to other players."] = "Wie WSW mit anderen Spielern spricht.",
  ["When the small window opens and how big it is."] = "Wann das kleine Fenster aufgeht und wie groß es ist.",
  ["Players that WSW leaves out of its lists."] = "Spieler, die WSW in seinen Listen weglässt.",
  ["This is NOT the game's ignore list!"] = "Das ist NICHT die Ignorierliste des Spiels!",
  ["WSW never puts anybody on ignore. These players are only hidden inside WSW."] = "WSW setzt niemanden auf Ignorieren. Diese Spieler sind nur in WSW ausgeblendet.",
  ["You still see their chat, and they can whisper, invite and trade with you as always."] = "Du siehst ihren Chat weiterhin. Flüstern, Einladen und Handeln gehen wie immer.",
  ["WSW just does not list or ask them until their time is up or you bring them back."] = "WSW zeigt und fragt sie nur nicht, bis die Zeit um ist oder du sie zurückholst.",
  ["Sample data, version and links."] = "Beispieldaten, Version und Links.",
  ["Addon language"] = "Sprache des Addons", ["The language of all WSW windows. It does not change your whispers."] = "Die Sprache aller WSW-Fenster. Dein Flüstern ändert sie nicht.",
  ["Look"] = "Aussehen", ["The colours of the windows."] = "Die Farben der Fenster.",
  ["Window size"] = "Fenstergröße", ["How big this window is."] = "Wie groß dieses Fenster ist.",
  ["Minimap button"] = "Minikarten-Knopf", ["Click: small window. Right-click: big window."] = "Klick: kleines Fenster. Rechtsklick: großes Fenster.",
  ["Ask in English"] = "Auf Englisch fragen", ["Shows Ask EN, the English sentences and English thanks."] = "Zeigt Frag EN, die englischen Sätze und das englische Danke.",
  ["Ask in German"] = "Auf Deutsch fragen", ["Shows Ask DE, the German sentences and German thanks."] = "Zeigt Frag DE, die deutschen Sätze und das deutsche Danke.",
  ["Say thanks"] = "Danke sagen", ["Thanks a player you asked, a few seconds after the buff or portal."] = "Bedankt sich bei einem Gefragten, ein paar Sekunden nach dem Buff oder Portal.",
  ["Arrow"] = "Pfeil", ["The arrow that shows you where a player is. Only you see it."] = "Der Pfeil zeigt dir, wo ein Spieler ist. Nur du siehst ihn.",
  ["Arrow when you ask"] = "Pfeil beim Fragen", ["Off: the arrow only comes when you click a player's class icon."] = "Aus: Der Pfeil kommt nur, wenn du auf das Klassensymbol eines Spielers klickst.",
  ["Arrow size"] = "Größe des Pfeils", ["How big the arrow is."] = "Wie groß der Pfeil ist.",
  ["Light and flashing"] = "Licht und Blinken", ["The light behind the arrow, or an arrow that blinks."] = "Das Licht hinter dem Pfeil, oder ein Pfeil, der blinkt.",
  ["Arrow colour"] = "Farbe des Pfeils", ["The colour of the arrow and its light."] = "Die Farbe von Pfeil und Licht.",
  ["Preview"] = "Vorschau", ["Your arrow at half size. For the class colour you see your own class here."] = "Dein Pfeil in halber Größe. Bei der Klassenfarbe siehst du hier deine eigene Klasse.",
  ["Try it in the game"] = "Im Spiel ausprobieren", ["Shows the arrow over your target for 5 seconds."] = "Zeigt den Pfeil 5 Sekunden über deinem Ziel.",
  ["Test Arrow On Current Target"] = "Pfeil auf aktuellem Ziel testen", ["Target somebody first."] = "Wähle zuerst jemanden an.",
  ["Your target has no nameplate right now, and the arrow needs one. Go closer or switch on nameplates."] = "Dein Ziel hat gerade keine Namensplakette, und der Pfeil braucht eine. Geh näher ran oder schalte Namensplaketten ein.",
  ["No light"] = "Kein Licht", ["Steady light"] = "Ruhiges Licht", ["Slow pulse"] = "Langsames Pulsieren", ["Fast flash"] = "Schnelles Blitzen", ["Blinking arrow"] = "Blinkender Pfeil",
  ["Gold"] = "Gold", ["Red"] = "Rot", ["Orange"] = "Orange", ["Green"] = "Grün", ["Light blue"] = "Hellblau", ["Blue"] = "Blau", ["Purple"] = "Lila", ["Pink"] = "Rosa", ["White"] = "Weiß",
  ["Class of the player"] = "Klasse des Spielers",
  ["Key for Ask next"] = "Taste für Nächsten fragen", ["Set it in the game menu: Options, Keybindings, WSW."] = "Im Spielmenü setzen: Optionen, Tastaturbelegung, WSW.",
  ["Not set"] = "Nicht gesetzt",
  ["Opens by itself"] = "Geht von selbst auf", ["When somebody near you can give you a missing buff. Never during a fight."] = "Wenn dir jemand in der Nähe einen fehlenden Buff geben kann. Nie im Kampf.",
  ["Everywhere"] = "Überall", ["Only in cities and inns"] = "Nur in Städten und Gasthäusern", ["Never"] = "Nie",
  ["Size"] = "Größe", ["How big the small window is."] = "Wie groß das kleine Fenster ist.",
  ["The game's own setting. WSW finds players by the names over their heads."] = "Eine Einstellung des Spiels. WSW findet Spieler über die Namen über ihren Köpfen.",
  ["Close with Escape"] = "Mit Escape schließen", ["The Escape key closes the small window. Off: it stays open."] = "Die Escape-Taste schließt das kleine Fenster. Aus: Es bleibt offen.",
  ["Position"] = "Position", ["Drag the window by its top bar. This puts it back to the right side."] = "Du ziehst das Fenster an der oberen Leiste. Das hier setzt es wieder nach rechts.",
  ["Reset"] = "Zurücksetzen",
  ["Nobody is hidden. Click the small x next to a player to hide them."] = "Niemand ist ausgeblendet. Mit dem kleinen x neben einem Spieler blendest du ihn aus.",
  ["You hid this player"] = "Von dir ausgeblendet", ["No reaction, hidden for buffs only"] = "Keine Reaktion, nur bei Buffs ausgeblendet",
  ["No reaction, hidden for portals only"] = "Keine Reaktion, nur bei Portalen ausgeblendet",
  ["%d min left"] = "noch %d Min.", ["%d h left"] = "noch %d Std.", ["Bring back"] = "Zurückholen",
  ["Try with sample data"] = "Mit Beispieldaten testen", ["Shows made-up players in the small window. Nothing is whispered or saved."] = "Zeigt ausgedachte Spieler im kleinen Fenster. Nichts wird geflüstert oder gespeichert.",
  ["Delete everything"] = "Alles löschen", ["Removes your own sentences, buff choices and hidden players. Asks you first."] = "Löscht eigene Sätze, Buff-Auswahl und ausgeblendete Spieler. Fragt vorher nach.",
  ["Delete"] = "Löschen", ["Yes, delete all"] = "Ja, alles löschen",
  ["About WSW"] = "Über WSW", ["Version %s, links."] = "Version %s, Links.", ["Open"] = "Öffnen",
  ["Search settings"] = "Einstellungen suchen", ["Search"] = "Suche", ["Settings that match your word."] = "Einstellungen, die zu deinem Wort passen.",
  ["Nothing found. Try a shorter word."] = "Nichts gefunden. Versuch ein kürzeres Wort.",
  ["Changes are saved right away."] = "Änderungen werden sofort gespeichert.", ["Reset this page"] = "Seite zurücksetzen",
  ["Ask next (English)"] = "Nächsten fragen (Englisch)", ["Ask next (German)"] = "Nächsten fragen (Deutsch)",

  -- the page in the game's options
  ["Version %s"] = "Version %s", ["Open WSW settings"] = "WSW-Einstellungen öffnen", ["Open WSW"] = "WSW öffnen", ["About"] = "Über",
  ["Asks players near you for buffs and portals. All settings are in WSW's own window."] = "Fragt Spieler in deiner Nähe nach Buffs und Portalen. Alle Einstellungen findest du im WSW-Fenster.",
  ["Click a link and press Ctrl+C to copy it."] = "Klick auf einen Link und drück Strg+C, um ihn zu kopieren.",
  ["Hey, I'm 3mbr4ce. Right now I spend most of my time in WoW Forever. I'm a pretty casual player, but I know the game, my class and addons really well.\n\nWSW started with a simple wish: standing in a city before a dungeon, I wanted my buffs without typing the same whisper ten times. It finds the players near you who can help, asks them politely and says thanks.\n\nI build my addons for the way I play and figured some of you might enjoy them too. All of them are on my CurseForge page, and everything is free to use."] =
    "Hey, ich bin 3mbr4ce. Zurzeit verbringe ich die meiste Zeit in WoW Forever. Ich spiele eher locker, kenne das Spiel, meine Klasse und Addons aber richtig gut.\n\nWSW fing mit einem einfachen Wunsch an: Vor einem Dungeon wollte ich in der Stadt meine Buffs, ohne zehnmal dasselbe zu flüstern. Es findet Spieler in deiner Nähe, die helfen können, fragt sie höflich und sagt danke.\n\nIch baue meine Addons so, wie ich spiele, und dachte mir, dass sie einigen von euch auch gefallen. Alle findest du auf meiner CurseForge-Seite, und alles ist kostenlos.",
}
WSW.DE = DE

function WSW.lang() return WSWDB and WSWDB.settings and WSWDB.settings.lang == "de" and "de" or "en" end

function WSW.L(s, ...)
  if s == nil then return "" end
  local out = WSW.lang() == "de" and DE[s] or EN[s] or s
  if select("#", ...) > 0 then
    local ok, r = pcall(string.format, out, ...)
    return ok and r or out
  end
  return out
end
