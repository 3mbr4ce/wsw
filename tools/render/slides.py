"""Makes the ten showcase slides (4K and 1080p) and the single window pictures.   python3 slides.py <output folder>
The addon's real code plays one demo session with made-up players; this script only draws what it builds."""
import sys, os, re
from concurrent.futures import ThreadPoolExecutor
OUT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else 'out'); sys.argv = [sys.argv[0], OUT]
import shots
from wsw_render import *

VER = re.search(r'## Version: (\S+)', open(REPO + '/WSW/WSW.toc', encoding='utf8').read()).group(1)
for d in ('slides', 'slides-4k', 'windows'): os.makedirs(f'{OUT}/{d}', exist_ok=True)
K = 2                                        # 4K pixels per slide unit (1920 x 1080 units)
GOLD, INK, DIM, PINK = (255, 209, 0), (243, 239, 230), (190, 184, 171), (255, 128, 255)
WINBG = (23, 24, 27)
MINI, BIG = shots.MINI, shots.BIG
KEYS = ('tex', 'col', 'uv', 'rot', 'desat', 'vc', 'blend', 'tc', 'text', 'insets', 'wrap', 'font', 'fsize', 'jv', 'jh', 'fflags', 'w')


class Snap(list): pass
class O: pass


def snap(g, frame):
    """a copy of the picture list, so the game can go on"""
    out, fr = Snap(), g.lua.eval(frame)
    for q in g.ops(fr):
        o, s = O(), O()
        for k in KEYS:
            v = getattr(q.o, '_' + k)
            if k in ('col', 'uv', 'vc', 'tc') and v is not None: v = {i: v[i] for i in (1, 2, 3, 4)}
            if k == 'insets' and v is not None: v = {1: v[1], 2: v[2]}
            setattr(o, '_' + k, v)
        s.o = o; s.kind = q.kind; s.l, s.b, s.w, s.h = q.l, q.b, q.w, q.h
        s.clip = None if q.clip is None else {i: q.clip[i] for i in (1, 2, 3, 4)}
        s.es, s.alpha = q.es, q.alpha
        out.append(s)
    out.rect = tuple(g.L.rect(fr))
    return out


# ------------------------------------------------------------------ play the session
P = {}                                       # pictures
def ready(**kw):
    g = shots.boot(**kw)
    g.run('SAID = {} E.C_ChatInfo.SendChatMessage = function(m, k, _, to) SAID[#SAID + 1] = to .. ": " .. m end')
    return g


def big(g, name, tab): g.run(f'UI.show(true) UI.selectTab("{tab}")'); P[name] = snap(g, BIG); g.run(f'{BIG}:Hide()')
def setting(g, name, key): g.run(f'UI.show(true) W.Settings.open("{key}")'); P[name] = snap(g, BIG); g.run(f'{BIG}:Hide()')


g = ready(); run = g.run                     # 1: first start and the tour
run('E.WSWDB.settings.setupDone = false UI.show(true)'); P['welcome'] = snap(g, BIG)
run('UI.pages.first.tour:Click() M.advance(.5) W.Tour.go(2)')
run('Mini.ui.rows[1].ask[1]:Click() M.advance(1) Mini.drawArrow(W.Tour.ui.stage.arrow, W.Tour.ui.class)')
P['tourmini'], P['tour'], P['stage'] = snap(g, MINI), snap(g, 'W.Tour.ui.box'), snap(g, 'W.Tour.ui.stage')

for col in ('red', 'cyan', 'green', 'purple'):
    run(f'Core.S().arrowColor = "{col}" Mini.drawArrow(W.Tour.ui.stage.arrow, W.Tour.ui.class)'); P['arrow-' + col] = snap(g, 'W.Tour.ui.stage')

g = ready(); run = g.run                     # 2: an evening in the city
P['mini'] = snap(g, MINI)
run('row("Thalen Brightoak").ask[1]:Click() M.advance(3) row("Maela Dawnford").ask[1]:Click() M.advance(3) row("Orlen Fairwind").ask[2]:Click()')
run('E.fire("CHAT_MSG_WHISPER", "one sec", "Thalen Brightoak") M.advance(1)'); P['asked'] = snap(g, MINI)
run('''E.auras = { { spellId = 25291, name = "x", auraInstanceID = 9, expirationTime = E.GetTime() + 3600, guid = "Player-1-Maela" } }
  E.fire("UNIT_AURA", "player") M.advance(1)'''); P['got'] = snap(g, MINI)
run('M.advance(7)')
run('row("Kira Stonewell").x:Click("RightButton")'); P['menu'] = snap(g, 'W.Theme.pop'); run('W.Theme.pop:Hide()')
run('Mini.ui.tabs.portals:Click()'); P['portals'] = snap(g, MINI)
run('Core.whoMages["Nola Starfall"] = { name = "Nola Starfall", class = "MAGE", level = 60, t = E.GetTime() } Mini.refresh()'); P['city'] = snap(g, MINI)
run('Core.S().tip = "50s" Mini.refresh() Mini.ui.rows[1].ask[1]:Click() M.advance(1)'); P['portalasked'] = snap(g, MINI)
SAID = list(g.lua.eval('SAID').values()); print(SAID)
for t in ('buffs', 'portals', 'sentences'): big(g, 'big-' + t, t)
run('Core.ignore("Kira Stonewell", "always", "PRIEST") Core.ignore("Sanna Whitlock", "hour", "MAGE") M.advance(130)')
for k in ('howto', 'general', 'asking', 'busy', 'arrow', 'small', 'ignored', 'data', 'about'): setting(g, 'set-' + k, k)
g = ready(lang='de'); P['mini-de'] = snap(g, MINI); big(g, 'big-de', 'buffs')
g = ready(look='blizzard'); P['mini-blizzard'] = snap(g, MINI); big(g, 'big-blizzard', 'buffs')
for k in P: print(k, [round(v) for v in P[k].rect[2:]], end='  ')
print()

# ------------------------------------------------------------------ slide parts
full = (0, 0, 1920 * K, 1080 * K)


def scene(n):
    """a dark night sky with the addon's violet and gold, a little different on every slide"""
    y, x = np.mgrid[0:270, 0:480].astype(np.float32); x /= 480; y /= 270
    c = np.empty((270, 480, 3), np.float32); c[:] = np.array((13, 12, 19), np.float32) / 255
    for cx, cy, r, col, a in ((.12 + n * .08, .05, .55, (126, 74, 176), .34), (.95 - n * .07, 1.0, .5, (150, 100, 30), .22)):
        d = np.exp(-(((x - cx) * 1.6) ** 2 + (y - cy) ** 2) / r ** 2 * 2.2)[..., None]
        c += d * a * np.array(col, np.float32) / 255
    big_ = [np.asarray(Image.fromarray(c[..., i]).resize((1920 * K, 1080 * K), Image.BICUBIC)) for i in range(3)]
    c = np.stack(big_, -1); rng = np.random.default_rng(n)
    c += rng.random(c.shape[:2])[..., None].astype(np.float32) * .006       # against colour steps
    return np.ascontiguousarray(np.clip(c, 0, 1))


HEAD, BODY = 'Quattrocento-Bold.ttf', 'QuattrocentoSans-Bold.ttf'


def write(c, x, y, s, size, col=INK, name=BODY, align='l', wrap=None, lead=1.3):
    f = font(name, round(size * K))
    lines = []
    for para in s.split('\n'):
        cur = ''
        for w in para.split(' '):
            t = cur + ' ' + w if cur else w
            if wrap and cur and f.getlength(t) > wrap * K: lines.append(cur); cur = w
            else: cur = t
        lines.append(cur)
    im = Image.new('RGBA', (int(max(f.getlength(l) for l in lines)) + 24 * K, int(len(lines) * size * lead * K + size * K)))
    d = ImageDraw.Draw(im)
    for i, l in enumerate(lines):
        lx = 8 * K + (0 if align == 'l' else (im.width - 16 * K - f.getlength(l)) * (.5 if align == 'c' else 1))
        d.text((lx, i * size * lead * K), l, font=f, fill=col + (255,))
    X = x * K - 8 * K - (0 if align == 'l' else (im.width - 16 * K) * (.5 if align == 'c' else 1))
    if X < 0 or X + im.width - 16 * K > c.shape[1]: print('TEXT OUTSIDE', s)
    blend(c, arr(im), round(X), round(y * K), full)
    return y + len(lines) * size * lead


def shadow(c, x, y, w, h, r=22, a=.6):
    im = Image.new('L', (round((w + 4 * r) * K), round((h + 4 * r) * K)))
    ImageDraw.Draw(im).rectangle([2 * r * K, 2 * r * K, (2 * r + w) * K, (2 * r + h) * K], fill=round(255 * a))
    s = np.zeros((im.height, im.width, 4), np.float32); s[..., 3] = arr(im.filter(ImageFilter.GaussianBlur(r * K * .8)))
    blend(c, s, round((x - 2 * r) * K), round((y - 2 * r + 8) * K), full)


def put(c, pic, x, y, scale=1.0, crop=None):
    """a WSW window (or a part of one) with its top left corner at x, y. crop: (left, top, width, height) in its own units"""
    l, b, w, h = pic.rect
    top = g.H - b - h
    cl, ct, cw, ch = crop or (0, 0, w, h)
    if x < 0 or y < 0 or x + cw * scale > 1921 or y + ch * scale > 1081: print('OUTSIDE', x, y, cw * scale, ch * scale)
    shadow(c, x, y, cw * scale, ch * scale)
    S = scale * K
    x0, y0, x1, y1 = round(x * K), round(y * K), round((x + cw * scale) * K), round((y + ch * scale) * K)
    sub = c[y0:y1, x0:x1]; sub[:] = np.array(WINBG, np.float32) / 255
    draw(sub, pic, -(l + cl) * S, -(top + ct) * S, S, g.H)
    if crop:
        for a in (sub[:K], sub[-K:], sub[:, :K], sub[:, -K:]): a[:] = np.array((76, 74, 66), np.float32) / 255
    return x + cw * scale, y + ch * scale


def title(c, head, sub): write(c, 60, 38, head, 54, GOLD, HEAD); write(c, 62, 112, sub, 25, INK)
def mark(c, n):
    if n > 1: write(c, 60, 1040, 'Part of WASD AddOn Suite by 3mbr4ce', 15, DIM)
    write(c, 1860, 1040, 'WSW %s  ·  %d / 10' % (VER, n), 15, DIM, align='r')


def notes(c, x, y, wrap, items, gap=34):
    for h, t in items: y = write(c, x, y, h, 30, GOLD, HEAD); y = write(c, x, y + 4, t, 23, INK, wrap=wrap) + gap
    return y


pool = ThreadPoolExecutor(4)
def save(c, n, name):
    mark(c, n); im = Image.fromarray((np.clip(c, 0, 1) * 255 + .5).astype('uint8')); f = 'wsw-%s-%02d-%s.png' % (VER, n, name)
    pool.submit(im.save, f'{OUT}/slides-4k/{f}'); pool.submit(im.resize((1920, 1080), Image.LANCZOS).save, f'{OUT}/slides/{f}', optimize=True)


# ------------------------------------------------------------------ the slides
# 1 cover
logo = Image.open(REPO + '/docs/logo.png').convert('RGBA')
c = scene(0)
blend(c, arr(logo.resize((180 * K, 180 * K), Image.LANCZOS)), 72 * K, 170 * K, full)
y = write(c, 72, 376, 'Whisper\nSome\nWishes', 104, GOLD, HEAD, lead=1.1)
y = write(c, 74, y + 24, 'Get your buffs and portals with one click.', 29, INK, wrap=440)
y = write(c, 74, y + 14, 'For World of Warcraft: Forever\nVersion %s  ·  Type /wsw' % VER, 21, DIM)
wasd = Image.open(REPO + '/docs/wasd-logo.png').convert('RGBA')
blend(c, arr(wasd.resize((56 * K, 56 * K), Image.LANCZOS)), 72 * K, round((y + 22) * K), full)
write(c, 140, y + 36, 'Part of WASD AddOn Suite by 3mbr4ce', 21, GOLD)
put(c, P['mini'], 640, 230, 1.675); put(c, P['stage'], 1310, 230, 1.65); put(c, P['portals'], 1310, 471, 1.337)
save(c, 1, 'cover')

# 2 start
c = scene(1)
title(c, 'Ready in a minute', 'Four quick choices, then a short tour with made-up players.')
put(c, P['welcome'], 60, 196, 1.3); put(c, P['tour'], 1265, 196, 1.75)
write(c, 62, 954, 'You find all of this again in Settings, on the page "How to use WSW".', 23, INK)
write(c, 1265, 812, 'The tour', 30, GOLD, HEAD)
write(c, 1265, 858, 'Click everything and see what happens. Nothing is whispered.', 23, INK, wrap=590)
save(c, 2, 'quick-start')

# 3 small window
c = scene(2)
title(c, 'Who can buff you?', 'WSW knows what you are missing and lists the players near you who can help.')
put(c, P['mini'], 60, 196, 2.2)
notes(c, 960, 214, 860, (('Opens by itself', 'The small window comes up when somebody near you has a buff for you. It closes for every fight.'),
    ('One buff per player', 'Two paladins near you? WSW asks one for Kings and the other for Might.'),
    ('Skips busy players', 'Somebody at the bank, the auction house, an innkeeper or a flight master is left out until they are done.'),
    ('Levels at a glance', 'Every row shows the level. You can also set the lowest level to ask, for example only 60.'),
    ('Ask next', 'Goes through the list one player at a time. Put it on a key if you like.'),
    ('English or German', 'Choose how you want to ask: in English, in German or both.')))
save(c, 3, 'small-window')

# 4 one click
c = scene(3)
title(c, 'One click, three things done', 'WSW targets the player, shows an arrow over them and whispers for you.')
put(c, P['stage'], 60, 196, 2.8)
notes(c, 62, 590, 860, (('Only you see the arrow', 'It drops onto the player and bounces for 20 seconds, so you find them in a crowd.'),
    ('Just looking?', "Click a player's class icon: target and arrow, but no whisper."),
    ('Always your click', 'WSW never asks anybody on its own.')))
put(c, P['set-arrow'], 970, 196, 1.25, (190, 46, 710, 288))
for i, k in enumerate(('red', 'cyan', 'green', 'purple')): put(c, P['arrow-' + k], 970 + i * 225.5, 586, 1.75, (94, 0, 120, 72))
write(c, 970, 736, 'Choose the size, the colour and the light, and test it on your target.', 23, INK, wrap=880)
save(c, 4, 'one-click')

# 5 answers
c = scene(4)
title(c, 'You always know who was asked', 'Asked players move down. You see who replied and who buffed you.')
put(c, P['got'], 60, 196, 2.2)
y = write(c, 960, 210, 'The whispers', 30, GOLD, HEAD) + 8
said = lambda n, i=0: [s.split(': ', 1)[1] for s in SAID if s.startswith(n)][i]
for s in ('To Thalen Brightoak: ' + said('Thalen'), 'To Maela Dawnford: ' + said('Maela'), 'To Orlen Fairwind: ' + said('Orlen'),
          'Thalen Brightoak whispers: one sec', 'To Maela Dawnford: ' + said('Maela', 1)): y = write(c, 960, y, s, 23, PINK) + 6
y = notes(c, 960, y + 30, 860, (('Says thanks', 'A few seconds after the buff lands on you. You can switch that off.'),
    ('No spam', 'Everybody is asked once per hour, even after a relog.')))
write(c, 960, y, 'Hide a player', 30, GOLD, HEAD)
write(c, 960, y + 45, 'Click the small x, or right-click it for longer. This never touches your ignore list.', 23, INK, wrap=540)
put(c, P['menu'], 1580, y + 4, 2.0)
save(c, 5, 'who-was-asked')

# 6 buffs
c = scene(5)
title(c, 'The right buffs for your class', 'WSW knows your class and switches on what you need.')
put(c, P['big-buffs'], 60, 196, 1.42)
notes(c, 1385, 210, 470, (('16 buffs', 'From Mark of the Wild to Water Walking.'), ('Your choice', 'Switch each one on or off. Every character has its own list.'),
    ('Running out?', 'With 10 minutes left, a buff counts as missing and WSW reminds you.'), ('Who has it?', 'Point at a buff to see who near you can give it.')))
save(c, 6, 'buffs')

# 7 portals
c = scene(6)
title(c, 'Portals without shouting', 'Ask a mage for one of your three cities.')
put(c, P['city'], 60, 196, 2.0); put(c, P['big-portals'], 860, 196, 1.111)
notes(c, 62, 750, 760, (('Mages near you', 'WSW shows their levels and skips those who are too low for that portal.'),
    ('Search the whole city', 'Finds mages who are too far away to see.')))
notes(c, 860, 850, 1000, (('Offer a tip', 'If you like, the amount goes at the end of your whisper: "%s"' % SAID[-1].split(': ', 1)[1]),))
save(c, 7, 'portals')

# 8 sentences
c = scene(7)
title(c, 'Short whispers, your way', 'Five for every buff and portal, picked at random.')
put(c, P['big-sentences'], 60, 196, 1.42)
notes(c, 1385, 210, 470, (('Template', 'Short and friendly, ready to use.'), ('My own', 'Write your own five. They stay saved when you switch back.'),
    ('Two languages', 'English and German each have their own sentences.'), ('Thanks', 'Also comes in five versions.')))
save(c, 8, 'sentences')

# 9 settings
c = scene(8)
title(c, 'You decide', 'Clear settings with a search, and everything is saved right away.')
for i, (k, s) in enumerate((('asking', 'Ask in English, German or both, and only from the level you like.'), ('busy', 'Leave out players who are busy. WSW also learns new NPCs.'),
                            ('general', 'Use only buffs or only portals. Two languages, two looks.'), ('ignored', 'Hide a player for 1 hour, today or always. Bring them back any time.'))):
    x, y = 60 + i % 2 * 912, 176 + i // 2 * 432
    put(c, P['set-' + k], x, y, 1.25, (190, 46, 710, 277)); write(c, x + 2, y + 358, s, 22, INK)
save(c, 9, 'settings')

# 10 everything
c = scene(9)
title(c, 'Everything in WSW', 'Two looks, English and German, no other addon needed.')
for x, k, t in ((60, 'mini-blizzard', 'Blizzard look'), (500, 'mini-de', 'German')):
    put(c, P[k], x, 196, 1.08); write(c, x + 205, 582, t, 20, DIM, align='c')
ALL = ['Finds buffers near you', 'Target, arrow and whisper', 'Ask next, also on a key', 'Class icon: find only', 'Asked once per hour',
       'Shows replies and buffs', 'Says thanks by itself', 'Kings and Might shared out', '16 buffs per character', 'Reminder at 10 minutes',
       'Portals to three cities', 'Mage search in the city', 'Optional tip', 'Lowest level for buffs', 'Own sentences',
       'Hidden players', 'Arrow size, colour, light', 'Guided tour', 'Skips busy players', 'Learns new bankers and co', 'Only buffs or only portals']
write(c, 60, 640, 'All features', 30, GOLD, HEAD)
for i, t in enumerate(ALL): write(c, 60 + i // 7 * 300, 694 + i % 7 * 42, t, 22, INK)
write(c, 1010, 190, 'Commands', 30, GOLD, HEAD)
CMD = [('/wsw', 'open or close the small window'), ('/wsw settings', 'open the big window'), ('/wsw buffs', 'also portals, sentences, hidden'),
       ('/wsw tour', 'the guided tour'), ('/wsw reset-window', 'put both windows back'), ('/wsw about', 'WSW and my other addons'), ('/wsw help', 'list all commands')]
for i, (a, b) in enumerate(CMD): write(c, 1010, 246 + i * 46, a, 24, GOLD); write(c, 1260, 246 + i * 46, b, 24, INK)
write(c, 1010, 640, 'Links', 30, GOLD, HEAD)
for i, (a, b) in enumerate((('CurseForge', 'curseforge.com/members/3mbr4ce'), ('GitHub', 'github.com/3mbr4ce/wsw'), ('YouTube', 'youtube.com/@3mbr4ce'), ('All links', 'linktr.ee/3mbr4ce'))):
    write(c, 1010, 694 + i * 42, a, 22, DIM); write(c, 1260, 694 + i * 42, b, 22, INK)
save(c, 10, 'everything')

# ------------------------------------------------------------------ single windows, 2x
for i, (k, n) in enumerate([('welcome', 'welcome'), ('mini', 'small-window'), ('got', 'small-window-asked'), ('portals', 'small-window-portals'), ('city', 'small-window-city-search'),
        ('mini-de', 'small-window-german'), ('mini-blizzard', 'small-window-blizzard-look'), ('tour', 'tour'), ('big-buffs', 'buffs'), ('big-portals', 'portals'), ('big-sentences', 'sentences'), ('big-de', 'buffs-german'),
        ('set-howto', 'settings-how-to-use-wsw'), ('set-general', 'settings-general'), ('set-asking', 'settings-asking'), ('set-busy', 'settings-busy-players'), ('set-arrow', 'settings-arrow'),
        ('set-small', 'settings-small-window'), ('set-ignored', 'settings-hidden-players'), ('set-data', 'settings-data-and-help'), ('set-about', 'settings-about-wsw')], 1):
    l, b, w, h = P[k].rect
    d = np.zeros((round(h * 2), round(w * 2), 3), np.float32) + .08
    draw(d, P[k], -l * 2, -(g.H - b - h) * 2, 2, g.H)
    pool.submit(Image.fromarray((d * 255 + .5).astype('uint8')).save, f'{OUT}/windows/wsw-{VER}-window-{i:02d}-{n}.png', optimize=True)
print('cut-off texts:', sorted({str(q.o._text) for k in P for q in P[k] if q.kind == 'text' and getattr(q.o, 'cut', None)}))
pool.shutdown()
