import sys,unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
from build_chain_data import extract_static,apply_updates
class ChainMetadata(unittest.TestCase):
 def test_progression_corrections_ignore_unrelated_eligibility_fields(self):
  text='''        [99] = {
            [questKeys.nextQuestInChain] = 98298,
            [questKeys.requiredLevel] = 14,
        },
        [98298] = {
            [questKeys.preQuestSingle] = {99},
            [questKeys.name] = "Arugal's Folly",
        },'''
  out=extract_static(text)
  self.assertEqual(apply_updates({'any':[424]},out[99][0]),{'any':[424],'next':98298})
  self.assertEqual(apply_updates({},out[98298][0]),{'any':[99]})
  self.assertEqual(out[98298][1],'"Arugal\'s Folly"')
 def test_overrides_clears_and_deltas(self):
  r={'next':2,'all':[1,2]}
  apply_updates(r,[('next','',0),('all','',[]),('any','_add',[3,4]),('any','_add',[4,5]),('any','_remove',[3])])
  self.assertEqual(r,{'next':0,'all':[],'any':[4,5]})
  apply_updates(r,[('next','',None)])
  self.assertNotIn('next',r)
 def test_dynamic_and_unsupported_expressions_are_not_silently_applied(self):
  text='''function T:LoadDynamic()
        [1] = {
            [questKeys.nextQuestInChain] = 77,
        },'''
  self.assertEqual(extract_static(text),{})
  with self.assertRaises(ValueError):extract_static('''        [1] = {
            [questKeys.nextQuestInChain] = determineQuest(),
        },''')
if __name__=='__main__':unittest.main()
