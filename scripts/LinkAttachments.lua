-- Decompiled with Konstant V2.1, a fast Luau decompiler made in Luau by plusgiant5 (https://discord.gg/brNTY8nX8t)
-- Decompiled on 2026-03-16 15:27:38
-- Luau version 6, Types version 3
-- Time taken: 0.001259 seconds

return {
	Solve = function(arg1, arg2) -- Line 9, Named "Solve"
		return arg2.Instances[1].WorldPosition, arg2.Instances[2].WorldPosition - arg2.Instances[1].WorldPosition
	end;
	UpdateToNextPosition = function(arg1, arg2) -- Line 16, Named "UpdateToNextPosition"
		return arg2.Instances[1].WorldPosition
	end;
	Visualize = function(arg1, arg2) -- Line 20, Named "Visualize"
		return CFrame.lookAt(arg2.Instances[1].WorldPosition, arg2.Instances[2].WorldPosition)
	end;
}
