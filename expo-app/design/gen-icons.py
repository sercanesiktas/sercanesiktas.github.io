# PRIZMA ikon seti uretici: python3 gen-icons.py -> *.svg
cols=['#ff2d55','#ff8a1f','#ffd92e','#3ee06a','#2bbcff','#4a5bff','#a45bff']
def fan():
    out='';n=len(cols);top=300;bot=770;h=(bot-top)/n
    for i in range(n):
        y0=top+i*h;y1=y0+h+2
        k=(1700-656)/(1100-656);Y0=520+(y0-520)*k;Y1=520+(y1-520)*k
        out+=f'<polygon points="656,514 1700,{Y0:.0f} 1700,{Y1:.0f} 656,526" fill="{cols[n-1-i]}"/>'
    return out
DEFS='''<defs>
<radialGradient id="bg" cx="38%" cy="30%" r="95%"><stop offset="0" stop-color="#4a45e0"/><stop offset=".45" stop-color="#231f86"/><stop offset="1" stop-color="#090b38"/></radialGradient>
<linearGradient id="glass" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".92"/><stop offset=".45" stop-color="#bfe4ff" stop-opacity=".55"/><stop offset="1" stop-color="#b99bff" stop-opacity=".6"/></linearGradient>
<linearGradient id="faceR" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#6fb8ff" stop-opacity=".55"/><stop offset="1" stop-color="#6a4fe8" stop-opacity=".75"/></linearGradient>
<linearGradient id="beam" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#fff" stop-opacity="0"/><stop offset=".6" stop-color="#fff" stop-opacity=".95"/><stop offset="1" stop-color="#fff"/></linearGradient>
<filter id="glow" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="14"/></filter>
</defs>'''
P="500,205 270,655 730,655"
ART=f'''<polygon points="{P}" fill="#7fd0ff" opacity=".35" filter="url(#glow)"/>
<g filter="url(#glow)" opacity=".8">{fan()}</g>
<polygon points="{P}" fill="url(#glass)"/>
<polygon points="500,205 500,655 730,655" fill="url(#faceR)"/>
<polygon points="500,205 270,655 500,655" fill="#fff" opacity=".14"/>
<polygon points="{P}" fill="none" stroke="#fff" stroke-width="14" stroke-linejoin="round"/>
<polyline points="500,205 500,655" stroke="#fff" stroke-width="5" opacity=".3"/>
<polygon points="500,235 468,300 500,300" fill="#fff" opacity=".55"/>
{fan()}
<polygon points="-10,590 344,528 344,512 -10,548" fill="url(#beam)"/>
<polygon points="-10,590 344,528 344,512 -10,548" fill="#fff" filter="url(#glow)" opacity=".7"/>
<polygon points="344,513 656,516 656,524 344,527" fill="#fff" opacity=".55"/>
<g transform="translate(344,520)"><circle r="46" fill="#fff" opacity=".85" filter="url(#glow)"/><path d="M0 -70 L10 -10 L70 0 L10 10 L0 70 L-10 10 L-70 0 L-10 -10Z" fill="#fff"/></g>'''
STARS=''.join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff" opacity="{o}"/>' for x,y,r,o in [(120,140,5,.8),(880,120,4,.7),(940,880,5,.6),(150,860,4,.7),(820,230,3,.6),(260,300,3,.5),(60,430,3,.5),(960,430,3,.5)])
def svg(inner):return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">{DEFS}{inner}</svg>'
def tr(s):return f'<g transform="translate(512,512) scale({s}) translate(-500,-470)">{ART}</g>'
open('icon.svg','w').write(svg(f'<rect width="1024" height="1024" fill="url(#bg)"/>{STARS}{tr(1.0)}'))
open('icon-fg.svg','w').write(svg(tr(.72)))
open('icon-bg.svg','w').write(svg(f'<rect width="1024" height="1024" fill="url(#bg)"/>{STARS}'))
open('splash-mark.svg','w').write(svg(tr(.9)))
