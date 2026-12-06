local nativeCalls,created=0,0
local original=function() nativeCalls=nativeCalls+1;return true end
ShouldShowMawBuffs=original
CreateFrame=function() created=created+1;error("disabled aura module registered a callback") end
C_Secrets={ShouldAurasBeSecret=function() error("disabled module queried aura secrecy") end}
local A={}
assert(loadfile('NativeAuraCompatibility.lua'))('SimplyPartyQuests',A)
assert(ShouldShowMawBuffs==original and nativeCalls==0 and created==0)
for i=1,10 do assert(A:InstallNativeAuraCompatibility()==false) end
assert(ShouldShowMawBuffs==original and nativeCalls==0 and created==0)
assert(A:NativeAuraCompatibilityReport():find('DISABLED',1,true))
assert(not A.nativeAuraCompatibility.wrapper)
print('PASS: private aura isolation leaves native global unchanged; no queries, callbacks or wrapper; explicit diagnostic status')
