--!strict
local ButtonFx = {}

function ButtonFx.target(hovered: boolean, selected: boolean, pressed: boolean): number
	if pressed then return 0.95 end
	return if hovered or selected then 1.04 else 1
end

-- With reduced motion an outline shows or hides at once, and the size stays the same.
function ButtonFx.outlined(hovered: boolean, selected: boolean, pressed: boolean): boolean
	return hovered or selected or pressed
end

-- The outline sits on a frame of its own, so a UIStroke the button already has is not changed.
local function addOutline(button: GuiButton): Frame
	local cue = Instance.new("Frame")
	cue.Name = "ButtonFxOutline"
	cue.BackgroundTransparency = 1
	cue.Size = UDim2.fromScale(1, 1)
	cue.ZIndex = button.ZIndex + 1
	cue.Visible = false
	local corner = button:FindFirstChildOfClass("UICorner")
	if corner then corner:Clone().Parent = cue end
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Thickness = 3
	stroke.Parent = cue
	cue.Parent = button
	return cue
end

export type Options = {reducedMotion: boolean?}

function ButtonFx.attach(button: GuiButton, options: Options?): () -> ()
	assert(not button:FindFirstChildOfClass("UIScale"), "Button already has a UIScale")
	local service = game:GetService("TweenService")
	local outline: Frame? = if options and options.reducedMotion then addOutline(button) else nil
	local scale = Instance.new("UIScale")
	scale.Parent = button
	local hovered = false
	local selected = game:GetService("GuiService").SelectedObject == button
	local pressed = false
	local current: Tween? = nil
	local connections: {RBXScriptConnection} = {}
	local detached = false

	local function update()
		if detached then return end
		if outline then
			outline.Visible = ButtonFx.outlined(hovered, selected, pressed)
			return
		end
		if current then current:Cancel() end
		local goal = ButtonFx.target(hovered, selected, pressed)
		local tween = service:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {Scale = goal})
		current = tween
		tween:Play()
	end

	local function detach()
		if detached then return end
		detached = true
		for _, connection in connections do connection:Disconnect() end
		if current then current:Cancel() end
		if outline then outline:Destroy() end
		scale:Destroy()
	end

	table.insert(connections, button.MouseEnter:Connect(function()
		hovered = true
		update()
	end))
	table.insert(connections, button.MouseLeave:Connect(function()
		hovered = false
		update()
	end))
	table.insert(connections, button.SelectionGained:Connect(function()
		selected = true
		update()
	end))
	table.insert(connections, button.SelectionLost:Connect(function()
		selected = false
		update()
	end))
	local pulse = 0
	table.insert(connections, button.Activated:Connect(function()
		pulse += 1
		local id = pulse
		pressed = true
		update()
		task.delay(0.12, function()
			if id == pulse then
				pressed = false
				update()
			end
		end)
	end))
	table.insert(connections, button.Destroying:Connect(detach))
	update()
	return detach
end

return ButtonFx
