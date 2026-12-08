"""Build static chain titles from the same pinned QuestieDB data as PQF metadata.
Requires lupa. Does not import third-party runtime code or any player state.
"""
from pathlib import Path
import re, urllib.request
from lupa import LuaRuntime
ROOT=Path(__file__).resolve().parents[1]
REV='0f7d8adc92b28ac6594f4ad8745257f4d9784edf'
source=urllib.request.urlopen('https://raw.githubusercontent.com/Questie/QuestieDB/'+REV+'/data/Forever/foreverQuestDB.lua',timeout=30).read().decode()
lua=LuaRuntime();data=lua.execute(re.search(r'questData\s*=\s*\[\[(.*?)\]\]',source,re.S).group(1))
def quote(s):
 return '"'+''.join('\\'+c if c in '\\"' else ('\\%03d'%ord(c) if ord(c)<32 else c) for c in s)+'"'
lines=['-- Static quest names: QuestieDB '+REV,
 '-- Provenance and GPLv3/historic contributor caveats: third_party/QuestieDB-NOTICE.txt',
 '-- Chain edges use bundled acceptance metadata; titles are identified by quest ID.',
 'local _,A=...','A.questChainTitles={']
for id,row in sorted(data.items()):
 if isinstance(row[1],str):lines.append(' [%d]=%s,'%(id,quote(row[1])))
lines.append('}')
(ROOT/'QuestChainTitles.lua').write_text('\n'.join(lines)+'\n')
print('Generated',len(lines)-6,'quest titles')
