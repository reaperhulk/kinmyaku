"""Puts the finished styles side by side. Usage: compare.py DIR OUT.png"""
import sys
from PIL import Image, ImageDraw, ImageFont
d, out = sys.argv[1:3]; names = [('woodblock', 'A. Woodblock print'), ('cutpaper', 'B. Layered cut paper'), ('inkgold', 'C. Ink and gold'), ('storybook', 'D. Painted storybook')]
w, h, g = 800, 1738, 30; W = Image.new('RGB', (g + (w + g) * 4, h + 130), (24, 23, 28)); q = ImageDraw.Draw(W); ft = ImageFont.load_default(46)
for i, (n, t) in enumerate(names): x = g + i * (w + g); W.paste(Image.open(f'{d}/{n}.png').resize((w, h), Image.LANCZOS), (x, 100)); q.text((x + w / 2, 50), t, font=ft, fill=(238, 230, 214), anchor='mm')
W.save(out)
