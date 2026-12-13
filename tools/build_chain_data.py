"""Extract corrected Forever chain metadata and names; never acceptance policy.

Requires lupa only for the build. Static corrections are applied in upstream
Forever base -> trace -> authored order. Dynamic character-specific corrections
are excluded; this pinned snapshot has no dynamic chain-link assignments.
"""
from pathlib import Path
import re,urllib.request
ROOT=Path(__file__).resolve().parents[1]
REV='0f7d8adc92b28ac6594f4ad8745257f4d9784edf'
BASE='https://raw.githubusercontent.com/Questie/QuestieDB/'+REV+'/'
FIELDS={'preQuestGroup':'all','preQuestSingle':'any','nextQuestInChain':'next','parentQuest':'parent'}
INDICES={12:'all',13:'any',22:'next',25:'parent'}
CORRECTIONS=['src/corrections/Forever/generated/foreverBaseQuest.lua','src/corrections/Forever/traces/foreverQuestTraces.lua','src/corrections/Forever/foreverQuestFixes.lua']
STRING=r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\''
def extract_static(text):
 text=text.split(':LoadDynamic()',1)[0]
 blocks=list(re.finditer(r'^        \[(\d+)\]\s*=\s*\{',text,re.M));out={}
 pattern=r'\[questKeys\.('+ '|'.join(FIELDS)+r')(_add|_remove)?\]\s*=\s*'
 for i,m in enumerate(blocks):
  block=text[m.end():blocks[i+1].start() if i+1<len(blocks) else len(text)]
  updates=[]
  for field in re.finditer(pattern,block):
   tail=block[field.end():];value=re.match(r'\{[\s,\d-]*\}|-?\d+|nil|false',tail)
   if not value:raise ValueError('Unsupported chain expression for quest '+m.group(1)+': '+tail[:80])
   raw=value.group();parsed=None
   if raw.startswith('{'):parsed=[int(n) for n in re.findall(r'-?\d+',raw)]
   elif raw not in ('nil','false'):parsed=int(raw)
   updates.append((FIELDS[field.group(1)],field.group(2) or '',parsed))
  name=re.search(r'\[questKeys\.name\]\s*=\s*('+STRING+r')',block)
  if updates or name:out[int(m.group(1))]=(updates,name.group(1) if name else None)
 return out

def apply_updates(record,updates):
 for key,mode,value in updates:
  if mode=='_add':record[key]=list(dict.fromkeys(record.get(key,[])+(value or [])))
  elif mode=='_remove':record[key]=[n for n in record.get(key,[]) if n not in (value or [])]
  elif value is None:record.pop(key,None)
  else:record[key]=value
 return record

def quote(s):
 return '"'+''.join('\\'+c if c in '\\"' else ('\\%03d'%ord(c) if ord(c)<32 else c) for c in s)+'"'
def encode(v):
 return '{'+','.join(map(str,v))+'}' if isinstance(v,list) else str(v)
def main():
 from lupa import LuaRuntime
 lua=LuaRuntime()
 def read(path):return urllib.request.urlopen(BASE+path,timeout=30).read().decode()
 source=read('data/Forever/foreverQuestDB.lua')
 data=lua.execute(re.search(r'questData\s*=\s*\[\[(.*?)\]\]',source,re.S).group(1))
 records={};names={}
 for id,row in data.items():
  id=int(id);record={}
  for index,key in INDICES.items():
   value=row[index]
   if value is not None:record[key]=[int(v) for _,v in sorted(value.items())] if key in ('all','any') else int(value)
  records[id]=record
  if isinstance(row[1],str):names[id]=row[1]
 for path in CORRECTIONS:
  for id,(updates,name) in extract_static(read(path)).items():
   apply_updates(records.setdefault(id,{}),updates)
   if name:names[id]=lua.eval(name)
 prefix=['-- Corrected QuestieDB Forever chain metadata: '+REV,
 '-- GPLv3 and historic contributor caveats: third_party/QuestieDB-NOTICE.txt',
 '-- Base + generated base + traces + authored static chain corrections.',
 '-- Independent of acceptance-rule uncertainty; no third-party runtime code.', 'local _,A=...']
 lines=prefix+['A.questChainData={']
 for id,r in sorted(records.items()):
  if r:lines.append(' [%d]={%s},'%(id,','.join(k+'='+encode(v) for k,v in sorted(r.items()))))
 lines.append('}')
 (ROOT/'QuestChainData.lua').write_text('\n'.join(lines)+'\n')
 lines=prefix+['A.questChainTitles={']
 for id,name in sorted(names.items()):lines.append(' [%d]=%s,'%(id,quote(name)))
 lines.append('}')
 (ROOT/'QuestChainTitles.lua').write_text('\n'.join(lines)+'\n')
 print('Corrected chain records:',sum(bool(r) for r in records.values()),'titles:',len(names))
if __name__=='__main__':main()
