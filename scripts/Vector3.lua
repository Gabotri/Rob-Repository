-- Decompiled with Konstant V2.1, a fast Luau decompiler made in Luau by plusgiant5 (https://discord.gg/brNTY8nX8t)
-- Decompiled on 2026-03-16 15:29:45
-- Luau version 6, Types version 3
-- Time taken: 0.001401 seconds

local module = {}
local zero_vector3_upvr = Vector3.new()
function module.Solve(arg1, arg2) -- Line 11
	--[[ Upvalues[1]:
		[1]: zero_vector3_upvr (readonly)
	]]
	local _1 = arg2.Instances[1]
	local var4 = _1.Position + _1.CFrame:VectorToWorldSpace(arg2.Instances[2])
	if not arg2.LastPosition then
		arg2.LastPosition = var4
	end
	local LastPosition = arg2.LastPosition
	if not LastPosition then
		LastPosition = zero_vector3_upvr
	end
	arg2.WorldSpace = var4
	return arg2.LastPosition, var4 - LastPosition
end
function module.UpdateToNextPosition(arg1, arg2) -- Line 30
	return arg2.WorldSpace
end
function module.Visualize(arg1, arg2) -- Line 34
	return CFrame.lookAt(arg2.WorldSpace, arg2.LastPosition)
end
return module
