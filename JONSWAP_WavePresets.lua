local JONSWAP = require(script.Parent:WaitForChild("JONSWAP"))

local WavePresets = {}

WavePresets.CalmSea = {
	count = 24,
	deltaF = 0.01,
	peakFrequency = 0.08,  -- longer wavelength (slower waves)
	alpha = 0.005,
	gamma = 1.5,           -- low sharpness
	scale = 0.4
}

WavePresets.OpenOcean = {
	count = 24,
	deltaF = 0.015,
	peakFrequency = 0.12,  -- standard sea frequency
	alpha = 0.0081,
	gamma = 3.3,
	scale = 1
}

WavePresets.ShallowChop = {
	count = 32,
	deltaF = 0.02,
	peakFrequency = 0.16,
	alpha = 0.006,
	gamma = 2.0,
	scale = 0.7
}

WavePresets.Lake = {
	count = 16,
	deltaF = 0.012,
	peakFrequency = 0.06,  -- very long waves
	alpha = 0.004,
	gamma = 1.0,
	scale = 0.25
}

return WavePresets