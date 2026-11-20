-- Server entry point. Require server modules from here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

print(("[Outbreak] server started (v%s)"):format(Config.Version))
