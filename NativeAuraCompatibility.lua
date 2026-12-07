local _, A = ...
-- Leave Blizzard's native Maw aura predicate untouched to avoid global-wrapper taint.
-- Native calls still retain their caller taint; report failures through diagnostics.
A.nativeAuraCompatibility = {status="DISABLED; native aura predicate preserved"}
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
