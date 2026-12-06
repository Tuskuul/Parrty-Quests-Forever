local _, A = ...
-- GAMEPAD COMPATIBILITY INVESTIGATION: deliberately leave Blizzard's Maw predicate untouched.
-- This removes the workaround only; it does not claim to fix the gamepad issue.
A.nativeAuraCompatibility = {status="DISABLED for gamepad compatibility testing (1.2.1-beta3)"}
function A:InstallNativeAuraCompatibility()
    -- No global replacement, aura query or native callback registration.
    return false
end
function A:NativeAuraCompatibilityReport()
    local state=self.nativeCallDiagnostics or {}
    return "Native aura compatibility: "..self.nativeAuraCompatibility.status
        .."; native calls="..(state.calls or 0).." failures="..(state.failures or 0)
        .." last="..tostring(state.lastMethod or "none").." error="..tostring(state.lastError or "none")
end
