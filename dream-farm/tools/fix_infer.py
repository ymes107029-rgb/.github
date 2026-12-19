import re,subprocess,sys
def run():
    out=subprocess.run(['godot','--headless','--path','.','--import'],capture_output=True,text=True).stdout+''
    return out
for it in range(30):
    out=subprocess.run(['godot','--headless','--path','.','--import'],capture_output=True,text=True)
    txt=out.stdout+out.stderr
    pat=re.compile(r'Cannot infer the type of "(\w+)" variable[^\n]*\n\s+at: GDScript::reload \(res://([^:]+):(\d+)\)')
    ms=pat.findall(txt)
    if not ms:
        errs=[l for l in txt.splitlines() if 'ERROR' in l or ' at: ' in l]
        print('\n'.join(errs[:40])); break
    fixes={}
    for v,f,l in ms: fixes.setdefault(f,[]).append((int(l),v))
    for f,lst in fixes.items():
        lines=open(f).read().split('\n')
        for l,v in lst:
            lines[l-1]=lines[l-1].replace(f'var {v} :=',f'var {v} =',1)
        open(f,'w').write('\n'.join(lines))
    print('pass',it,len(ms),'fixed')
