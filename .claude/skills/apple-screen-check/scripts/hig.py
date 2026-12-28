"""Prints current HIG pages as text: hig.py layout typography ..."""
import json,sys,urllib.request
def inl(x,r):
    o=''
    for i in x:
        t=i.get('type')
        if t=='text':o+=i['text']
        elif t=='codeVoice':o+=i['code']
        elif t=='reference':o+=i.get('overridingTitle') or r.get(i['identifier'],{}).get('title','')
        else:o+=inl(i.get('inlineContent',[]),r)
    return o
def blk(c,r,ind=''):
    for b in c:
        t=b.get('type')
        if t=='heading':print('\n'+'#'*b['level'],b['text'])
        elif t=='paragraph':print(ind+inl(b['inlineContent'],r))
        elif t in('unorderedList','orderedList'):
            for i in b['items']:blk(i['content'],r,'- ')
        elif t=='table':
            for row in b['rows']:print(' | '.join(''.join(inl(p.get('inlineContent',[]),r) for p in cell) for cell in row))
        elif t=='tabNavigator':
            for i in b['tabs']:print('['+i['title']+']');blk(i['content'],r)
        elif t=='row':
            for i in b['columns']:blk(i['content'],r)
        elif 'content' in b:blk(b['content'],r)
for p in sys.argv[1:]:
    u=f'https://developer.apple.com/tutorials/data/design/human-interface-guidelines/{p}.json'
    try:d=json.load(urllib.request.urlopen(u))
    except Exception as e:print('!!',p,e);continue
    print('\n==========',p)
    for s in d.get('primaryContentSections',[]):blk(s.get('content',[]),d.get('references',{}))
