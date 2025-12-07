--!strict

--[[
	WaitForAttribute.lua
    MIT License 
    
    	- Howhow @ https://github.com/howhow2315
    		"Waits until the given attribute exists on the instance"
]]

local function WaitForAttribute(instance: Instance, attr: string): any
	assert(typeof(instance) == "Instance", "WaitForAttribute: expected Instance")
	assert(typeof(attr) == "string", "WaitForAttribute: expected string attribute name")
	
	local signal = instance:GetAttributeChangedSignal(attr)
	while true do
		local v = instance:GetAttribute(attr)
		if v ~= nil then
			return v
		end
		
		-- Check each value change until the attribute becomes available
		signal:Wait()
	end
end

return WaitForAttribute