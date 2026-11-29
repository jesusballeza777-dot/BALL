local fs = require("@lune/fs")
local process = require("@lune/process")
local H = require("../harness")
local S = H.shared("Content/Strings")
for _, k in process.args do
	print(k, "=", S.get(k, "es", {n="{n}", t="{t}", who="{who}"}))
end
