"""Draw the diagrams of the book from their TikZ sources.

  python3 misc/tikz/render.py ID ...    fig/tikz/ID.tex  ->  fig/tikz/ID.pdf (print) and fig/tikz/ID.svg (online)
  python3 misc/tikz/render.py --all

Both pictures have their final size: 10 pt type in the PDF, and in the SVG type as large as the text of the page. A chapter
includes the SVG without a width, ![Caption](fig/tikz/ID.svg){#fig-ID}; for the PDF of the book Quarto takes ID.pdf beside it.
Needs xelatex and pdftocairo.
"""
import os, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

DIR, STY = Path('fig/tikz'), Path('misc/tikz')
TEXT = 396     # pt, the width of the text block in print
COLUMN = 892   # px, the width of the text column online
PX = 1.7       # px per pt: 10 pt type becomes 17 px, the size of the online text
ENV = dict(os.environ, TEXINPUTS=f'{STY.resolve()}:', SOURCE_DATE_EPOCH='0', FORCE_SOURCE_DATE='1',
           PATH=os.path.expanduser('~/Library/TinyTeX/bin/universal-darwin:') + os.environ['PATH'])


def compile_tex(name, screen, folder):
    doc = '%s\\documentclass[border=0.5pt]{standalone}\n\\usepackage{diagram}\n\\begin{document}\n\\input{%s}\n\\end{document}\n' % (
        '\\def\\screen{}' if screen else '', (DIR / name).resolve())
    stem = 'screen' if screen else 'print'
    Path(folder, stem + '.tex').write_text(doc)
    r = subprocess.run(['xelatex', '-interaction=nonstopmode', '-halt-on-error', stem], cwd=folder, env=ENV, capture_output=True, text=True, errors='replace')
    if r.returncode:
        raise SystemExit(f'{name}: ' + '\n'.join(re.findall(r'^(?:!|l\.).*(?:\n.*)?', r.stdout, re.M)))
    lost = re.findall(r'Missing character.*', Path(folder, stem + '.log').read_text(errors='replace'))
    if lost:
        raise SystemExit(f'{name}: {lost}')
    return Path(folder, stem + '.pdf')


def render(name):
    with tempfile.TemporaryDirectory() as folder:
        pdf, page = (compile_tex(name, screen, folder) for screen in (False, True))
        (DIR / f'{name}.pdf').write_bytes(pdf.read_bytes())
        subprocess.run(['pdftocairo', '-svg', page, Path(folder, 'screen.svg')], check=True)
        svg = Path(folder, 'screen.svg').read_text()
        size = subprocess.run(['pdfinfo', pdf], capture_output=True, text=True).stdout
    w, h = (float(x) for x in re.search(r'Page size:\s+([\d.]+) x ([\d.]+)', size).groups())
    sw, sh = (float(x) * PX for x in re.search(r'<svg[^>]*? width="([\d.]+)(?:pt)?" height="([\d.]+)', svg).groups())
    svg = re.sub(r' width="[\d.]+(?:pt)?" height="[\d.]+(?:pt)?"', f' width="{sw:.0f}" height="{sh:.0f}"', svg, count=1)
    (DIR / f'{name}.svg').write_text(svg)
    note = ('  WIDER THAN THE TEXT BLOCK' if w > TEXT + 0.5 else '') + ('  WIDER THAN THE COLUMN' if sw > COLUMN else '')
    return f'{name}: {w / 72:.2f} x {h / 72:.2f} in, {100 * w / TEXT:.0f}% of the text width; online {sw:.0f} x {sh:.0f} px{note}'


if __name__ == '__main__':
    names = sys.argv[1:] if sys.argv[1:] != ['--all'] else sorted(p.stem for p in DIR.glob('*.tex'))
    with ThreadPoolExecutor(6) as pool:
        for line in pool.map(render, names):
            print(line)
