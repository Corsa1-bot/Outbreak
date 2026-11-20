-- new("Frame", { props }, { children }) -> instance. Parent is set last.
return function(class, props, children)
	local inst = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then
			inst[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	inst.Parent = props.Parent
	return inst
end
