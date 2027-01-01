"""Draws WSW's own windows with made-up players. usage: shots.py out_dir [scale]"""
import sys, os
from wsw_render import *
OUT = sys.argv[1]; S = float(sys.argv[2]) if len(sys.argv) > 2 else 1.5
os.makedirs(OUT, exist_ok=True)
SETUP = '''
E.UnitExists = function(u) return E.units[u] ~= nil end
E.units.player.class = CLASS
local function p(i, a, b, c, l) E.units["nameplate" .. i] = { name = a, surname = b, class = c, level = l or 60, guid = "Player-1-" .. a } end
p(1, "Kira", "Stonewell", "PRIEST") p(2, "Borin", "Deepforge", "PALADIN") p(3, "Maela", "Dawnford", "PALADIN")
p(4, "Thalen", "Brightoak", "DRUID") p(5, "Orlen", "Fairwind", "DRUID") p(6, "Sanna", "Whitlock", "MAGE") p(7, "Perrin", "Ashdown", "MAGE", 44)
W = M.load(E, DIR) W.debug = true
E.fire("ADDON_LOADED", "WSW")
E.WSWDB.settings.setupDone = true E.WSWDB.settings.askDE = BOTH E.WSWDB.settings.lang = LANG E.WSWDB.settings.look = LOOK
E.fire("PLAYER_LOGIN") E.fire("PLAYER_ENTERING_WORLD", true, false) M.advance(3)
Core, Mini, UI = W.Core, W.Mini, W.UI
function row(n) for _, r in ipairs(Mini.ui.rows) do if r.who == n then return r end end end
'''
def boot(cls='ROGUE', both=True, lang='en', look='modern'):
    g = Game(); G = g.lua.globals()
    G.CLASS, G.BOTH, G.LANG, G.LOOK = cls, both, lang, look
    # the drawing layer replaced a few window functions of the mock: put the click and attribute ones back
    g.run(SETUP); return g
def shot(g, name, frame, pad=24):
    ops = g.ops(g.lua.eval(frame)); l, b, w, h = g.L.rect(g.lua.eval(frame))
    img = np.empty((round((h + 2 * pad) * S), round((w + 2 * pad) * S), 3), np.float32); img[:] = np.array((22, 26, 32), np.float32) / 255
    draw(img, ops, (pad - l) * S, (pad - (g.H - b - h)) * S, S, g.H)
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(f'{OUT}/{name}.png')
    for q in ops:
        if q.o.cut: print('CUT', name, q.o._text)
MINI, BIG = 'W.Mini.ui.frame', 'E.WSWMainFrame'
def main():
    for lang in ('en', 'de'):
        g = boot(lang=lang)
        shot(g, f'mini-buffs-{lang}', MINI)
        g.run('''row("Orlen Fairwind").ask[1]:Click() row("Thalen Brightoak").ask[1]:Click() row("Maela Dawnford").ask[1]:Click()
          E.fire("CHAT_MSG_WHISPER", "one sec", "Thalen Brightoak") E.auras = { { spellId = 25291, name = "x", auraInstanceID = 9, expirationTime = E.GetTime() + 3600, guid = "Player-1-Maela" } }
          E.fire("UNIT_AURA", "player") M.advance(1)''')
        shot(g, f'mini-asked-{lang}', MINI)
        g.run('row("Kira Stonewell").x:Click("RightButton")'); shot(g, f'menu-{lang}', 'W.Theme.pop')
        g.run('Mini.ui.tabs.portals:Click()'); shot(g, f'mini-portals-{lang}', MINI)
        g.run('Core.whoMages["Far Mage"] = { name = "Far Mage", class = "MAGE", level = 60, t = E.GetTime() } Mini.refresh()'); shot(g, f'mini-city-{lang}', MINI)
        for t in ('buffs', 'portals', 'sentences'):
            g.run(f'UI.show(true) UI.selectTab("{t}")'); shot(g, f'big-{t}-{lang}', BIG)
        g.run('UI.pages.buffs.all = true UI.selectTab("buffs")'); shot(g, f'big-buffs-all-{lang}', BIG)
        g.run('Core.ignore("Kira Stonewell", "always", "PRIEST") Core.ignore("Sanna Whitlock", "hour", "MAGE") M.advance(130)')
        for t in ('howto', 'general', 'asking', 'busy', 'arrow', 'small', 'ignored', 'data', 'about'):
            g.run(f'W.Settings.open("{t}")'); shot(g, f'set-{t}-{lang}', BIG)
        g.run('E.WSWDB.settings.setupDone = false UI.show(true)'); shot(g, f'first-{lang}', BIG)
        g = boot(lang=lang, both=False, look='blizzard'); shot(g, f'mini-one-{lang}', MINI)
        g.run('E.cvars.nameplateShowAll = "0" for i = 1, 7 do E.units["nameplate" .. i] = nil end M.advance(9) Mini.show(true)'); shot(g, f'mini-none-{lang}', MINI)
        g.run('for _, k in ipairs({"detect", "shadow"}) do Core.setWant(k, true) end E.units.nameplate1 = { name = "Zed", surname = "Longlock", class = "WARLOCK", level = 60 } M.advance(9) Mini.show(true)'); shot(g, f'mini-long-{lang}', MINI)
        g = boot('DRUID', lang=lang, look='blizzard'); g.run('UI.show(true)'); shot(g, f'big-druid-{lang}', BIG)
if __name__ == '__main__': main()
