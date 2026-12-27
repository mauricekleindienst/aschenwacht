#!/bin/bash
# Joins scenes to a trailer: tools/trailer.sh <folder with t0.mp4 .. t6.mp4> <out.mp4>. Cards between them, one piece of music below.
set -e; cd "$(dirname "$0")/.."; F=$1; c=$(mktemp -d); trap "rm -rf $c" EXIT
python3 - $c <<'P'
import io, sys
from PIL import Image, ImageDraw, ImageFont
from fontTools.ttLib import TTFont
def face(n, s):
    f = TTFont('assets/fonts/%s.woff2' % n); f.flavor = None; b = io.BytesIO(); f.save(b); b.seek(0); return ImageFont.truetype(b, s)
for i, t in enumerate(['THEY FIGHT ON THEIR OWN', 'YOU GIVE THE ORDERS', 'GUARDIANS WANT AN ANSWER', 'LEARN YOUR WAY', 'WORSE THINGS WAIT BELOW', 'THERE IS ALWAYS MORE']):
    im = Image.new('RGB', (1920, 1080), (8, 5, 8)); ImageDraw.Draw(im).text((960, 540), t, font=face('title', 84), anchor='mm', fill=(255, 223, 154)); im.save('%s/c%d.png' % (sys.argv[1], i))
im = Image.open('docs/store/steam/logo.png'); o = Image.new('RGBA', (1920, 1080)); o.paste(im, (960 - im.width // 2, 150)); o.save(sys.argv[1] + '/logo.png')
o = Image.new('RGB', (1920, 1080), (8, 5, 8)); o.paste(im, (960 - im.width // 2, 380), im); d = ImageDraw.Draw(o); d.text((960, 660), 'Bring back the ember', font=face('text', 54), anchor='mm', fill=(232, 199, 154)); d.text((960, 740), 'No ads. No purchases. No account.', font=face('text', 38), anchor='mm', fill=(170, 160, 170)); o.save(sys.argv[1] + '/end.png')
P
enc="-an -r 30 -c:v libx264 -crf 18 -preset fast -pix_fmt yuv420p -video_track_timescale 30000"
cut() { d=$(ffprobe -v error -select_streams v -show_entries stream=duration -of csv=p=0 $F/$1.mp4); ffmpeg -v error -y -i $F/$1.mp4 ${2:+-i $2} -filter_complex "${2:+[0:v][1:v]overlay,}fade=in:0:8,fade=out:st=$(echo "$d-0.27" | bc):d=0.27" $enc $c/$1.mp4; }
card() { ffmpeg -v error -y -loop 1 -t $2 -i $c/$1.png -vf "fade=in:0:8,fade=out:st=$(echo "$2-0.27" | bc):d=0.27" $enc $c/$1.mp4; }
cut t0 $c/logo.png; for i in 1 2 3 4 5 6; do cut t$i; done; for i in 0 1 2 3 4 5; do card c$i 1.5; done; card end 3.5
for n in t0 c0 t1 c1 t2 c2 t3 c3 t4 c4 t5 c5 t6 end; do echo "file '$c/$n.mp4'"; done > $c/l
ffmpeg -v error -y -f concat -safe 0 -i $c/l -c copy $c/v.mp4; d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 $c/v.mp4)
ffmpeg -v error -y -i $c/v.mp4 -i assets/music/waechter.ogg -filter_complex "[1:a]afade=in:d=0.6,afade=out:st=$(echo "$d-2.5" | bc):d=2.5[a]" -map 0:v -map '[a]' -c:v copy -c:a aac -b:a 192k -ar 48000 -shortest -movflags +faststart "$2"; echo "$2 $d s"
