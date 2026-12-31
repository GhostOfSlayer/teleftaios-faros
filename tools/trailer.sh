#!/bin/sh
# The trailer, filmed out of the game: tools/trailer.sh OUT_DIR [PICTURES_DIR]
# Makes trailer-el.mp4 and trailer-en.mp4, about 37 seconds, 1280x720. Pictures already filmed are used again.
set -e
cd "$(dirname "$0")/.."
OUT=$1; PICS=${2:-$OUT/pictures}
mkdir -p "$OUT" "$PICS"
if [ ! -f "$PICS/done" ]; then
	seq 7 | LP_NUM_THREADS=1 xargs -P 4 -I{} xvfb-run -a -s "-screen 0 1700x1700x24" godot --path game --rendering-driver opengl3 \
		--fixed-fps 30 --script ../tools/trailer.gd -- scene={} out="$PICS" size=1280x720 >/dev/null 2>&1
	touch "$PICS/done"
fi
python3 - "$OUT" "$PICS" <<'P'
import subprocess, sys
out, pics = sys.argv[1:]
FONT, A, X = 'game/fonts/GFSDidot-Regular.ttf', 'game/audio/', 0.5
secs = [5.0, 8.6, 5.2, 5.0, 5.5, 5.0, 6.6]      # as in trailer.gd
starts = [round(sum(secs[:i]) - X * i, 2) for i in range(7)]
total = starts[6] + secs[6]
words = {
	'el': [(0, 'Έμειναν πέντε βάζα λάδι.'), (1, 'Όπου πέσει το φως, το νησί γίνεται όπως ήταν.'), (2, 'Ό,τι μένει στο σκοτάδι είναι ερείπιο.'), (3, 'Δεν τους βλέπεις ποτέ καθαρά. Μα ήταν εδώ.'), (4, 'Κάθε βάζο ανάβει ένα μόνο μέρος.'), (5, 'Ποιους θα θυμηθείς;')],
	'en': [(0, 'Five jars of oil are left.'), (1, 'Where the light falls, the island is as it was.'), (2, 'What stays in the dark is a ruin.'), (3, 'You never see them clearly. But they were here.'), (4, 'Each jar lights one place only.'), (5, 'Who will you remember?')]}
end = {'el': ('Τελευταίος Φάρος', 'Ένα ήρεμο παιχνίδι γρίφων. Δωρεάν.'), 'en': ('The Last Lighthouse', 'A calm puzzle game. Free.')}
# sounds: file, when, how loud, from where in it
sounds = [('sea', 0, .55, 0), ('lullaby', starts[1] + 2.2, .85, 0), ('drone', 0, .5, 0), ('ignite', starts[1] + .5, .8, 0), ('rise', starts[1] + 3.2, .7, 0), ('hum', starts[3], .55, 2),
	('answer', starts[4] + .3, .25, 0), ('rise', starts[5] + 1.0, .6, 0), ('kids', starts[5] + 2.0, .4, 3), ('school', starts[5] + 1.5, .35, 0), ('answer', starts[6] + 2.6, .5, 0)]
long_ones = {'hum': secs[3], 'kids': 3.5, 'school': 3.6, 'drone': starts[1] + 3}
def text(t, size, y, a, b, dark=False):
	t = t.replace("'", "’").replace(':', r'\:').replace(',', r'\,')
	fade = f"if(lt(t\\,{a})\\,0\\,if(lt(t\\,{a + .7})\\,(t-{a})/0.7\\,if(lt(t\\,{b - .6})\\,1\\,if(lt(t\\,{b})\\,({b}-t)/0.6\\,0))))"
	look = 'fontcolor=0x2B1208' if dark else 'fontcolor=0xFFE8C4:box=1:boxcolor=0x02060F@0.62:boxborderw=14'      # the dawn is bright
	return f"drawtext=fontfile={FONT}:text='{t}':fontsize={size}:{look}:x=(w-tw)/2:y={y}:alpha='{fade}'"
for lang in words:
	cmd = ['ffmpeg', '-y', '-v', 'error']
	for i in range(7): cmd += ['-framerate', '30', '-i', f'{pics}/{i + 1}-%04d.jpg']
	for f, *_ in sounds: cmd += ['-stream_loop', '1', '-i', f'{A}{f}.ogg'] if f in ('sea', 'lullaby') else ['-i', f'{A}{f}.ogg']
	g, last = [], '0:v'
	for i in range(1, 7):
		g.append(f'[{last}][{i}:v]xfade=transition=fade:duration={X}:offset={starts[i]}[v{i}]')
		last = f'v{i}'
	draws = [text(t, 40, 'h-104', round(starts[i] + (1.0 if i != 1 else 3.6), 2), round(starts[i] + secs[i] - .3, 2)) for i, t in words[lang]]
	draws += [text(end[lang][0], 92, 'h*0.13', starts[6] + 2.2, total + 9, True), text(end[lang][1], 38, 'h*0.13+112', starts[6] + 3.0, total + 9, True), text('ghostofslayer.github.io/teleftaios-faros', 26, 'h-64', starts[6] + 3.4, total + 9)]
	g.append(f'[{last}]' + ','.join(draws) + f',fade=t=in:d=0.8,fade=t=out:st={total - .7}:d=0.7,format=yuv420p[v]')
	for k, (f, at, vol, skip) in enumerate(sounds):
		d = long_ones.get(f, total - at)
		cut = f'atrim={skip}:{skip + d},asetpts=PTS-STARTPTS,afade=t=in:d={.6 if f not in ("ignite", "rise", "answer") else .01},' + (f'afade=t=out:st={max(d - 1.2, 0):.2f}:d=1.2,' if f in long_ones else '')
		g.append(f'[{7 + k}:a]aformat=sample_rates=48000:channel_layouts=stereo,{cut}volume={vol},adelay={int(at * 1000)}:all=1[a{k}]')
	g.append(''.join(f'[a{k}]' for k in range(len(sounds))) + f'amix=inputs={len(sounds)}:duration=longest:normalize=0,afade=t=out:st={total - 1.8}:d=1.8,alimiter=limit=0.9,atrim=0:{total}[a]')
	cmd += ['-filter_complex', ';'.join(g), '-map', '[v]', '-map', '[a]', '-t', str(total), '-c:v', 'libx264', '-crf', '19', '-preset', 'medium', '-c:a', 'aac', '-b:a', '160k', '-movflags', '+faststart', f'{out}/trailer-{lang}.mp4']
	subprocess.run(cmd, check=True)
	print(f'{out}/trailer-{lang}.mp4  {total:.1f} s')
P
