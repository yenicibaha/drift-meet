#!/usr/bin/env python3
"""bake_assets.py: Gercek CarBuilder.luau ve WorldBuilder.luau kodunu Luau CLI ile
mock Roblox DOM uzerinde calistirip Edit Mode'da gorunen DriftWorld.rbxmx ve
CarTemplates.rbxmx (16 tam detayli 3D arac) dosyalarini uretir."""

import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets")
os.makedirs(ASSETS, exist_ok=True)

_DEV_LUAU = "/Volumes/Dev/Roblox/bin/luau"
_LOCAL_LUAU = os.path.join(ROOT, "tools", "bin", "luau")
LUAU_BIN = _DEV_LUAU if os.path.exists(_DEV_LUAU) else _LOCAL_LUAU
HARNESS_PATH = os.path.join(ROOT, "tools", "_bake_runner.luau")

HARNESS = r'''
-- Minimal Roblox DOM + Serializer to run real CarBuilder.luau & WorldBuilder.luau
local function escXml(s)
	s = tostring(s)
	s = s:gsub("&", "&amp;")
	s = s:gsub("<", "&lt;")
	s = s:gsub(">", "&gt;")
	s = s:gsub('"', "&quot;")
	return s
end

-- Math types
local Vector2 = {}
Vector2.__index = Vector2
function Vector2.new(x, y)
	return setmetatable({ _t = "Vector2", X = x or 0, Y = y or 0 }, Vector2)
end

local Vector3 = {}
Vector3.__index = Vector3
function Vector3.new(x, y, z)
	return setmetatable({ _t = "Vector3", X = x or 0, Y = y or 0, Z = z or 0 }, Vector3)
end
Vector3.zero = Vector3.new(0, 0, 0)
Vector3.yAxis = Vector3.new(0, 1, 0)
function Vector3.__add(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
function Vector3.__sub(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
function Vector3.__unm(a) return Vector3.new(-a.X, -a.Y, -a.Z) end
function Vector3.__mul(a, b)
	if type(a) == "number" then return Vector3.new(a * b.X, a * b.Y, a * b.Z) end
	if type(b) == "number" then return Vector3.new(a.X * b, a.Y * b, a.Z * b) end
	return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
function Vector3.__div(a, b) return Vector3.new(a.X / b, a.Y / b, a.Z / b) end
function Vector3:Dot(b) return self.X * b.X + self.Y * b.Y + self.Z * b.Z end
function Vector3:Cross(b)
	return Vector3.new(
		self.Y * b.Z - self.Z * b.Y,
		self.Z * b.X - self.X * b.Z,
		self.X * b.Y - self.Y * b.X
	)
end
function Vector3:Lerp(b, t)
	return Vector3.new(
		self.X + (b.X - self.X) * t,
		self.Y + (b.Y - self.Y) * t,
		self.Z + (b.Z - self.Z) * t
	)
end
function Vector3.__index(self, k)
	if k == "Magnitude" then return math.sqrt(self.X * self.X + self.Y * self.Y + self.Z * self.Z) end
	if k == "Unit" then
		local m = math.sqrt(self.X * self.X + self.Y * self.Y + self.Z * self.Z)
		if m < 1e-6 then return Vector3.zero end
		return Vector3.new(self.X / m, self.Y / m, self.Z / m)
	end
	return Vector3[k]
end

local CFrame = {}
CFrame.__index = CFrame
function CFrame.new(x, y, z)
	if type(x) == "table" and x._t == "Vector3" then
		x, y, z = x.X, x.Y, x.Z
	end
	return setmetatable({
		_t = "CFrame",
		X = x or 0, Y = y or 0, Z = z or 0,
		R00 = 1, R01 = 0, R02 = 0,
		R10 = 0, R11 = 1, R12 = 0,
		R20 = 0, R21 = 0, R22 = 1,
	}, CFrame)
end
function CFrame.fromMatrix(pos, right, up, back)
	return setmetatable({
		_t = "CFrame",
		X = pos.X, Y = pos.Y, Z = pos.Z,
		R00 = right.X, R01 = up.X, R02 = back.X,
		R10 = right.Y, R11 = up.Y, R12 = back.Y,
		R20 = right.Z, R21 = up.Z, R22 = back.Z,
	}, CFrame)
end
function CFrame.lookAt(at, target, upHint)
	local up = upHint or Vector3.new(0, 1, 0)
	local zAxis = (at - target)
	if zAxis.Magnitude < 1e-6 then return CFrame.new(at) end
	zAxis = zAxis.Unit
	local xAxis = up:Cross(zAxis)
	if xAxis.Magnitude < 1e-6 then xAxis = Vector3.new(1, 0, 0) else xAxis = xAxis.Unit end
	local yAxis = zAxis:Cross(xAxis)
	return CFrame.fromMatrix(at, xAxis, yAxis, zAxis)
end
function CFrame.Angles(rx, ry, rz)
	local cx, sx = math.cos(rx or 0), math.sin(rx or 0)
	local cy, sy = math.cos(ry or 0), math.sin(ry or 0)
	local cz, sz = math.cos(rz or 0), math.sin(rz or 0)
	-- R = Rx * Ry * Rz
	local rxm = { {1,0,0}, {0,cx,-sx}, {0,sx,cx} }
	local rym = { {cy,0,sy}, {0,1,0}, {-sy,0,cy} }
	local rzm = { {cz,-sz,0}, {sz,cz,0}, {0,0,1} }
	local function mm(a, b)
		local r = {}
		for i=1,3 do
			r[i] = {}
			for j=1,3 do
				r[i][j] = a[i][1]*b[1][j] + a[i][2]*b[2][j] + a[i][3]*b[3][j]
			end
		end
		return r
	end
	local m = mm(mm(rxm, rym), rzm)
	return setmetatable({
		_t = "CFrame",
		X = 0, Y = 0, Z = 0,
		R00 = m[1][1], R01 = m[1][2], R02 = m[1][3],
		R10 = m[2][1], R11 = m[2][2], R12 = m[2][3],
		R20 = m[3][1], R21 = m[3][2], R22 = m[3][3],
	}, CFrame)
end
function CFrame.__index(self, k)
	if k == "Position" then return Vector3.new(self.X, self.Y, self.Z) end
	if k == "RightVector" then return Vector3.new(self.R00, self.R10, self.R20) end
	if k == "UpVector" then return Vector3.new(self.R01, self.R11, self.R21) end
	if k == "LookVector" then return Vector3.new(-self.R02, -self.R12, -self.R22) end
	return CFrame[k]
end
function CFrame.__add(a, v)
	return setmetatable({
		_t = "CFrame",
		X = a.X + v.X, Y = a.Y + v.Y, Z = a.Z + v.Z,
		R00 = a.R00, R01 = a.R01, R02 = a.R02,
		R10 = a.R10, R11 = a.R11, R12 = a.R12,
		R20 = a.R20, R21 = a.R21, R22 = a.R22,
	}, CFrame)
end
function CFrame.__sub(a, v)
	return setmetatable({
		_t = "CFrame",
		X = a.X - v.X, Y = a.Y - v.Y, Z = a.Z - v.Z,
		R00 = a.R00, R01 = a.R01, R02 = a.R02,
		R10 = a.R10, R11 = a.R11, R12 = a.R12,
		R20 = a.R20, R21 = a.R21, R22 = a.R22,
	}, CFrame)
end
function CFrame.__mul(a, b)
	if b._t == "Vector3" then
		return Vector3.new(
			a.R00 * b.X + a.R01 * b.Y + a.R02 * b.Z + a.X,
			a.R10 * b.X + a.R11 * b.Y + a.R12 * b.Z + a.Y,
			a.R20 * b.X + a.R21 * b.Y + a.R22 * b.Z + a.Z
		)
	end
	return setmetatable({
		_t = "CFrame",
		X = a.R00*b.X + a.R01*b.Y + a.R02*b.Z + a.X,
		Y = a.R10*b.X + a.R11*b.Y + a.R12*b.Z + a.Y,
		Z = a.R20*b.X + a.R21*b.Y + a.R22*b.Z + a.Z,
		R00 = a.R00*b.R00 + a.R01*b.R10 + a.R02*b.R20,
		R01 = a.R00*b.R01 + a.R01*b.R11 + a.R02*b.R21,
		R02 = a.R00*b.R02 + a.R01*b.R12 + a.R02*b.R22,
		R10 = a.R10*b.R00 + a.R11*b.R10 + a.R12*b.R20,
		R11 = a.R10*b.R01 + a.R11*b.R11 + a.R12*b.R21,
		R12 = a.R10*b.R02 + a.R11*b.R12 + a.R12*b.R22,
		R20 = a.R20*b.R00 + a.R21*b.R10 + a.R22*b.R20,
		R21 = a.R20*b.R01 + a.R21*b.R11 + a.R22*b.R21,
		R22 = a.R20*b.R02 + a.R21*b.R12 + a.R22*b.R22,
	}, CFrame)
end

local Color3 = {}
Color3.__index = Color3
function Color3.fromRGB(r, g, b) return setmetatable({ _t = "Color3", R = (r or 0)/255, G = (g or 0)/255, B = (b or 0)/255 }, Color3) end
function Color3.new(r, g, b) return setmetatable({ _t = "Color3", R = r or 0, G = g or 0, B = b or 0 }, Color3) end
function Color3:Lerp(other, alpha)
	local a = alpha or 0
	return Color3.new(self.R + (other.R - self.R) * a, self.G + (other.G - self.G) * a, self.B + (other.B - self.B) * a)
end

local UDim = {}
function UDim.new(s, o) return { _t = "UDim", Scale = s or 0, Offset = o or 0 } end
local UDim2 = {}
function UDim2.new(xs, xo, ys, yo) return { _t = "UDim2", XS = xs or 0, XO = xo or 0, YS = ys or 0, YO = yo or 0 } end
function UDim2.fromScale(xs, ys) return UDim2.new(xs, 0, ys, 0) end
function UDim2.fromOffset(xo, yo) return UDim2.new(0, xo, 0, yo) end

local NumberRange = { new = function(a, b) return { _t = "NumberRange", Min = a, Max = b or a } end }
local NumberSequenceKeypoint = { new = function(t, v, e) return { Time = t, Value = v, Envelope = e or 0 } end }
local NumberSequence = { new = function(a) return { _t = "NumberSequence", Keypoints = (type(a) == "table") and a or { {Time=0, Value=a, Envelope=0}, {Time=1, Value=a, Envelope=0} } } end }
local ColorSequenceKeypoint = { new = function(t, c) return { Time = t, Value = c } end }
local ColorSequence = {
	new = function(a)
		if type(a) == "table" and a._t == "Color3" then
			return { _t = "ColorSequence", Keypoints = { {Time=0, Value=a}, {Time=1, Value=a} } }
		elseif type(a) == "table" and a[1] and a[1].Time ~= nil then
			return { _t = "ColorSequence", Keypoints = a }
		end
		return { _t = "ColorSequence", Keypoints = { {Time=0, Value=a}, {Time=1, Value=a} } }
	end
}
local PhysicalProperties = { new = function(d, f, e, fw, ew) return { _t = "PhysicalProperties", d=d, f=f, e=e, fw=fw or 1, ew=ew or 1 } end }

-- Exact Roblox Enum token values
local ENUM_TOKENS = {
	Material = { Plastic=256, SmoothPlastic=272, Neon=288, Wood=512, Slate=800, Concrete=816, CorrugatedMetal=1040, DiamondPlate=1056, Metal=1088, Grass=1280, Asphalt=1376, Glass=1568 },
	SurfaceType = { Smooth=0 },
	PartType = { Ball=0, Block=1, Cylinder=2 },
	NormalId = { Right=0, Top=1, Back=2, Left=3, Bottom=4, Front=5 },
	Font = { Legacy=0, Gotham=17, GothamMedium=18, GothamBold=19, GothamBlack=20 },
	TextXAlignment = { Left=0, Right=1, Center=2 },
	TextYAlignment = { Top=0, Center=1, Bottom=2 },
	SurfaceGuiSizingMode = { FixedSize=0, PixelsPerStud=1 },
	KeyCode = { E=101 },
	ActuatorRelativeTo = { Attachment0=0, Attachment1=1, World=2 },
	VelocityConstraintMode = { Line=0, Plane=1, Vector=2 },
	OrientationAlignmentMode = { OneAttachment=0, TwoAttachment=1 },
}

local Enum = setmetatable({}, {
	__index = function(_, group)
		local g = ENUM_TOKENS[group] or {}
		return setmetatable({}, {
			__index = function(_, item)
				return { _t = "EnumItem", Group = group, Name = item, Value = g[item] or 0 }
			end,
		})
	end,
})

-- Instance mock
local nextRef = 1
local InstanceMT = {}
local function makeInstance(className)
	local ref = "RBX" .. tostring(nextRef)
	nextRef += 1
	local inst = {
		_ref = ref,
		ClassName = className,
		Name = className,
		_props = { Name = className },
		_attrs = {},
		_children = {},
		_parent = nil,
	}
	if className == "Part" or className == "WedgePart" or className == "SpawnLocation" or className == "VehicleSeat" then
		inst._props.Anchored = false
		inst._props.CanCollide = true
		inst._props.Transparency = 0
		inst._props.Size = Vector3.new(4, 1, 2)
		inst._props.CFrame = CFrame.new(0, 0, 0)
		inst._props.Color = Color3.fromRGB(163, 162, 165)
		inst._props.Material = Enum.Material.SmoothPlastic
		if className == "Part" then
			inst._props.Shape = Enum.PartType.Block
		end
	end
	return setmetatable(inst, InstanceMT)
end

function InstanceMT.__index(self, k)
	if k == "Parent" then return rawget(self, "_parent") end
	if k == "FindFirstChild" then
		return function(s, name, recursive)
			for _, ch in ipairs(rawget(s, "_children")) do
				if rawget(ch, "Name") == name or rawget(ch, "_props").Name == name then return ch end
				if recursive then
					local f = ch:FindFirstChild(name, true)
					if f then return f end
				end
			end
			return nil
		end
	end
	if k == "WaitForChild" then
		return function(s, name)
			return s:FindFirstChild(name)
		end
	end
	if k == "GetChildren" then return function() return self._children end end
	if k == "GetDescendants" then
		return function()
			local out = {}
			local function walk(n)
				for _, ch in ipairs(n._children) do
					table.insert(out, ch)
					walk(ch)
				end
			end
			walk(self)
			return out
		end
	end
	if k == "SetAttribute" then return function(_, ak, av) self._attrs[ak] = av end end
	if k == "GetAttribute" then return function(_, ak) return self._attrs[ak] end end
	if k == "Destroy" then
		return function()
			local p = self._parent
			if p then
				for i, ch in ipairs(p._children) do
					if ch == self then table.remove(p._children, i); break end
				end
				self._parent = nil
			end
		end
	end
	if k == "IsA" then return function(_, cn) return self.ClassName == cn end end
	return self._props[k]
end

function InstanceMT.__newindex(self, k, v)
	if k == "Parent" then
		local old = rawget(self, "_parent")
		if old then
			for i, ch in ipairs(old._children) do
				if ch == self then table.remove(old._children, i); break end
			end
		end
		rawset(self, "_parent", v)
		if v then table.insert(v._children, self) end
		return
	end
	if k == "Name" then
		rawset(self, "Name", v)
	end
	self._props[k] = v
end

local Instance = { new = makeInstance }

-- Services
local workspace = makeInstance("Workspace")
local Lighting = makeInstance("Lighting")
local ReplicatedStorage = makeInstance("ReplicatedStorage")
ReplicatedStorage.Name = "ReplicatedStorage"
local Shared = makeInstance("Folder")
Shared.Name = "Shared"
Shared.Parent = ReplicatedStorage
local game = {
	GetService = function(_, s)
		if s == "Lighting" then return Lighting end
		if s == "ReplicatedStorage" then return ReplicatedStorage end
		if s == "Workspace" then return workspace end
		return makeInstance(s)
	end
}

-- Inject globals
local env = {
	Instance = Instance,
	Vector2 = Vector2,
	Vector3 = Vector3,
	CFrame = CFrame,
	Color3 = Color3,
	UDim = UDim,
	UDim2 = UDim2,
	NumberRange = NumberRange,
	NumberSequence = NumberSequence,
	NumberSequenceKeypoint = NumberSequenceKeypoint,
	ColorSequence = ColorSequence,
	ColorSequenceKeypoint = ColorSequenceKeypoint,
	PhysicalProperties = PhysicalProperties,
	Enum = Enum,
	workspace = workspace,
	game = game,
	os = os,
	math = math,
	string = string,
	table = table,
	tostring = tostring,
	tonumber = tonumber,
	type = type,
	ipairs = ipairs,
	pairs = pairs,
	next = next,
	print = print,
	warn = warn,
	error = error,
	pcall = pcall,
	assert = assert,
	setmetatable = setmetatable,
	getmetatable = getmetatable,
}

local loaded = {}
local function loadMod(name, code)
	if loaded[name] then return loaded[name] end
	local fn, err = loadstring(code, name)
	if not fn then error("Load failed " .. name .. ": " .. tostring(err)) end
	local modEnv = setmetatable({
		require = function(target)
			if type(target) == "table" then
				local n = rawget(target, "Name") or (rawget(target, "_props") and rawget(target, "_props").Name)
				if n and loaded[n] then return loaded[n] end
			end
			return loaded[target]
		end,
	}, { __index = env })
	setfenv(fn, modEnv)
	local res = fn()
	loaded[name] = res
	local stub = makeInstance("ModuleScript")
	stub.Name = name
	stub.Parent = Shared
	return res
end

-- Placeholders injected by Python
__LOAD_MODULES__

-- Build 16 detailed cars into CarTemplates
local CarCatalog = loaded["CarCatalog"]
local CarBuilder = loaded["CarBuilder"]
local WorldBuilder = loaded["WorldBuilder"]

local templates = makeInstance("Folder")
templates.Name = "CarTemplates"

local totalCarParts = 0
for _, carDef in ipairs(CarCatalog.LIST) do
	local m = CarBuilder.buildCar(carDef.id, nil, CFrame.new(0, 2, 0), nil, false)
	m.Name = carDef.id
	m.Parent = templates
	for _, d in ipairs(m:GetDescendants()) do
		if d.ClassName == "Part" or d.ClassName == "WedgePart" then
			totalCarParts += 1
		end
	end
end

-- Build DriftWorld (BLUR Holographic Lobby Studio)
WorldBuilder.build("IstanbulPark")
local driftWorld = workspace:FindFirstChild("DriftWorld")

-- XML serializer
local function propXml(k, v)
	if type(v) == "boolean" then
		return string.format('<bool name="%s">%s</bool>', k, v and "true" or "false")
	elseif type(v) == "string" then
		if k == "SoundId" or k == "Texture" then
			return string.format('<Content name="%s"><url>%s</url></Content>', k, escXml(v))
		end
		return string.format('<string name="%s">%s</string>', k, escXml(v))
	elseif type(v) == "number" then
		if k == "ZIndex" or k == "LayoutOrder" or k == "BorderSizePixel" or k == "MaxActivationDistance" then
			if k == "MaxActivationDistance" then
				return string.format('<float name="%s">%.4f</float>', k, v)
			end
			return string.format('<int name="%s">%d</int>', k, math.floor(v))
		end
		return string.format('<float name="%s">%.5f</float>', k, v)
	elseif type(v) == "table" then
		if v._t == "Vector3" then
			if k == "Color" then return "" end
			return string.format('<Vector3 name="%s"><X>%.4f</X><Y>%.4f</Y><Z>%.4f</Z></Vector3>', k, v.X, v.Y, v.Z)
		elseif v._t == "Vector2" then
			return string.format('<Vector2 name="%s"><X>%.4f</X><Y>%.4f</Y></Vector2>', k, v.X, v.Y)
		elseif v._t == "Color3" then
			return string.format('<Color3 name="%s"><R>%.5f</R><G>%.5f</G><B>%.5f</B></Color3>', k, v.R, v.G, v.B)
		elseif v._t == "CFrame" then
			return string.format(
				'<CoordinateFrame name="%s"><X>%.4f</X><Y>%.4f</Y><Z>%.4f</Z><R00>%.5f</R00><R01>%.5f</R01><R02>%.5f</R02><R10>%.5f</R10><R11>%.5f</R11><R12>%.5f</R12><R20>%.5f</R20><R21>%.5f</R21><R22>%.5f</R22></CoordinateFrame>',
				k, v.X, v.Y, v.Z, v.R00, v.R01, v.R02, v.R10, v.R11, v.R12, v.R20, v.R21, v.R22
			)
		elseif v._t == "UDim2" then
			return string.format('<UDim2 name="%s"><XS>%.4f</XS><XO>%d</XO><YS>%.4f</YS><YO>%d</YO></UDim2>', k, v.XS, math.floor(v.XO), v.YS, math.floor(v.YO))
		elseif v._t == "EnumItem" then
			if k == "Shape" then
				return string.format('<token name="shape">%d</token>', v.Value)
			end
			return string.format('<token name="%s">%d</token>', k, v.Value)
		elseif v._t == "NumberRange" then
			return string.format('<NumberRange name="%s">%.3f %.3f </NumberRange>', k, v.Min, v.Max)
		elseif v._t == "NumberSequence" then
			local parts = {}
			for _, kp in ipairs(v.Keypoints) do
				table.insert(parts, string.format("%.3f %.3f %.3f", kp.Time, kp.Value, kp.Envelope or 0))
			end
			return string.format('<NumberSequence name="%s">%s </NumberSequence>', k, table.concat(parts, " "))
		elseif v._t == "ColorSequence" then
			local parts = {}
			for _, kp in ipairs(v.Keypoints) do
				table.insert(parts, string.format("%.3f %.4f %.4f %.4f 0", kp.Time, kp.Value.R, kp.Value.G, kp.Value.B))
			end
			return string.format('<ColorSequence name="%s">%s </ColorSequence>', k, table.concat(parts, " "))
		elseif v._t == "PhysicalProperties" then
			return string.format('<PhysicalProperties name="%s"><CustomPhysics>true</CustomPhysics><Density>%.3f</Density><Friction>%.3f</Friction><Elasticity>%.3f</Elasticity><FrictionWeight>%.3f</FrictionWeight><ElasticityWeight>%.3f</ElasticityWeight></PhysicalProperties>', k, v.d, v.f, v.e, v.fw, v.ew)
		elseif v._ref then
			return string.format('<Ref name="%s">%s</Ref>', k, v._ref)
		end
	end
	return ""
end

local SKIP_PROPS = {
	Parent = true,
	HeadsUpDisplay = true,
	PrimaryPart = true,
	Neutral = true,
}

local function serialize(inst, buf)
	local cn = inst.ClassName
	table.insert(buf, string.format('<Item class="%s" referent="%s"><Properties>', cn, inst._ref))
	for k, v in pairs(inst._props) do
		if not SKIP_PROPS[k] then
			local pk = k
			if cn == "Part" or cn == "WedgePart" or cn == "SpawnLocation" or cn == "VehicleSeat" then
				if k == "Size" then pk = "size" end
			end
			if cn == "WeldConstraint" then
				if k == "Part0" then pk = "Part0Internal" end
				if k == "Part1" then pk = "Part1Internal" end
			end
			if k == "Color" and type(v) == "table" and v._t == "Color3" then
				table.insert(buf, string.format('<Color3 name="Color3uint8"><R>%.5f</R><G>%.5f</G><B>%.5f</B></Color3>', v.R, v.G, v.B))
				table.insert(buf, string.format('<Color3 name="Color"><R>%.5f</R><G>%.5f</G><B>%.5f</B></Color3>', v.R, v.G, v.B))
			else
				local s = propXml(pk, v)
				if s ~= "" then table.insert(buf, s) end
			end
		end
	end
	-- Special Model PrimaryPart
	if cn == "Model" and inst._props.PrimaryPart then
		table.insert(buf, string.format('<Ref name="PrimaryPart">%s</Ref>', inst._props.PrimaryPart._ref))
	end
	table.insert(buf, '</Properties>')
	for _, ch in ipairs(inst._children) do
		serialize(ch, buf)
	end
	table.insert(buf, '</Item>')
end

local function emitMarker(tag, rootInst)
	local buf = { '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" version="4">' }
	serialize(rootInst, buf)
	table.insert(buf, '</roblox>')
	print("<<<FILE:" .. tag .. ">>>")
	print(table.concat(buf, ""))
	print("<<<END:" .. tag .. ">>>")
end

local worldParts = 0
for _, d in ipairs(driftWorld:GetDescendants()) do
	if d.ClassName == "Part" or d.ClassName == "WedgePart" or d.ClassName == "SpawnLocation" then
		worldParts += 1
	end
end
print("STATS: worldParts=" .. tostring(worldParts) .. " carTemplates=" .. tostring(#templates._children) .. " totalCarParts=" .. tostring(totalCarParts))

emitMarker("DriftWorld.rbxmx", driftWorld)
emitMarker("CarTemplates.rbxmx", templates)
'''

def main():
    mod_files = [
        ("GameConfig", os.path.join(ROOT, "src", "shared", "GameConfig.luau")),
        ("RoadNetwork", os.path.join(ROOT, "src", "shared", "RoadNetwork.luau")),
        ("CarCatalog", os.path.join(ROOT, "src", "shared", "CarCatalog.luau")),
        ("ModCatalog", os.path.join(ROOT, "src", "shared", "ModCatalog.luau")),
        ("CarBuilder", os.path.join(ROOT, "src", "shared", "CarBuilder.luau")),
        ("WorldBuilder", os.path.join(ROOT, "src", "server", "WorldBuilder.luau")),
    ]
    loads = []
    for name, fp in mod_files:
        with open(fp, "r", encoding="utf-8") as f:
            code = f.read()
        # Use Python JSON string escaped? Better: Lua long bracket with unique level
        eq = "=" * 6
        loads.append(f'loadMod("{name}", [{eq}[\n{code}\n]{eq}])')

    runner_src = HARNESS.replace("__LOAD_MODULES__", "\n".join(loads))
    with open(HARNESS_PATH, "w", encoding="utf-8") as f:
        f.write(runner_src)

    proc = subprocess.run([LUAU_BIN, HARNESS_PATH], capture_output=True, text=True)
    if proc.returncode != 0:
        print("LUAU ERROR:")
        print(proc.stdout[:1000])
        print(proc.stderr)
        sys.exit(1)

    out = proc.stdout
    for line in out.splitlines():
        if line.startswith("STATS:"):
            print(line)

    for tag in ["DriftWorld.rbxmx", "CarTemplates.rbxmx"]:
        s_mark = f"<<<FILE:{tag}>>>\n"
        e_mark = f"\n<<<END:{tag}>>>"
        si = out.find(s_mark)
        ei = out.find(e_mark)
        if si == -1 or ei == -1:
            raise RuntimeError(f"Missing output for {tag}")
        xml = out[si + len(s_mark):ei]
        # Clean Color3uint8 (Rojo prefers standard Color3)
        import re
        xml = re.sub(r'<Color3 name="Color3uint8">.*?</Color3>', '', xml)
        out_path = os.path.join(ASSETS, tag)
        with open(out_path, "w", encoding="utf-8") as f:
            f.write(xml)
        print(f"OK: {out_path} ({len(xml)/1024:.1f} KB)")

    os.remove(HARNESS_PATH)

if __name__ == "__main__":
    main()
