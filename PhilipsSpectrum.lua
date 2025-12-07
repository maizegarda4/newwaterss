-- Originally apart of IcyMonstrosity's FFT Philips Ocean
-- IcyMonstrosity, 2023 @ https:devforum.roblox.com/t/fft-phillips-ocean/2950964 & https://github.com/Icy-Monster

local g: number = 9.81

return function(config)
	local WIND = config.WIND
	local RNG = config.RNG
	local FOURIER_SIZE = config.FOURIER_SIZE
	local WAVE_AMPLITUDE = config.WAVE_AMPLITUDE
	
	local WIND_SPEED = WIND.Magnitude
	local WIND_DIRECTION: Vector2 = WIND.Unit
	
	-- Spectrums that will be transformed
	-- into wave height/slopes
	local Spectrum: {Vector2} = table.create(FOURIER_SIZE*FOURIER_SIZE)
	local SpectrumConj: {Vector2} = table.create(FOURIER_SIZE*FOURIER_SIZE)

	-- Holds data so the spectrum can be precomputed
	local Dispersions: {number} = table.create(FOURIER_SIZE*FOURIER_SIZE)
	
	-- Precomputed since it's used many times
	local k: number = math.pi / FOURIER_SIZE
	local Lambda = -1

	--// Returns a randomly distributed Guessian Vector2
	local function GaussianRandomVariable(): Vector2
		local x1, x2, w

		repeat
			x1 = 2 * RNG:NextNumber() - 1
			x2 = 2 * RNG:NextNumber() - 1
			w = x1 * x1 + x2 * x2
		until w < 1

		w = math.sqrt((-2 * math.log(w)) / w)

		return Vector2.new(x1 * w, x2 * w)
	end


	--// Gets the spectrum value for the grid position
	local function PhillipsSpectrum(X: number, Y: number): number
		local K: Vector2 = Vector2.new((2 * X - FOURIER_SIZE), (2 * Y - FOURIER_SIZE)) * k

		local KLength = K.Magnitude
		if KLength < 0.000001 then
			return 0
		end

		local KLength2: number = KLength * KLength
		local KLength4: number = KLength2 * KLength2

		K = K.Unit

		local KDotW: number = K:Dot(WIND_DIRECTION)
		local KDotW2: number = KDotW * KDotW * KDotW * KDotW * KDotW * KDotW

		local L: number = WIND_SPEED * WIND_SPEED / g
		local L2: number = L * L

		local Damping: number = 0.001
		local l2: number = L2 * Damping * Damping

		return WAVE_AMPLITUDE * math.exp(-1 / (KLength2 * L2)) / KLength4 * KDotW2 * math.exp(-KLength2 * l2)
	end


	--// Gets the spectrum value for the grid position
	local function GetSpectrum(X: number, Y: number): Vector2
		return GaussianRandomVariable() * math.sqrt(PhillipsSpectrum(X, Y) / 2)
	end


	--// Returns a dispersion number for X,Y
	local w_0: number = math.pi / 100

	local function Dispersion(X: number, Y: number): number
		local kx: number = (2 * X - FOURIER_SIZE) * k
		local kz: number = (2 * Y - FOURIER_SIZE) * k

		return math.floor(math.sqrt(g * math.sqrt(kx * kx + kz * kz)) / w_0) * w_0
	end
	
	for X = 0, FOURIER_SIZE-1 do
		for Y = 0, FOURIER_SIZE-1 do
			table.insert(Dispersions, Dispersion(X, Y))

			table.insert(Spectrum, GetSpectrum(X, Y))
			table.insert(SpectrumConj, GetSpectrum(-X, -Y) * Vector2.new(1, -1))
		end
	end
	
	--// Inits the spectrum for time period t
	local function InitSpectrum(t: number, Index: number): Vector2
		local OmegaT: number = Dispersions[Index] * t

		local cos: number = math.cos(OmegaT)
		local sin: number = math.sin(OmegaT)

		local ca = cos*(Spectrum[Index].X + SpectrumConj[Index].X) - sin*(Spectrum[Index].Y - SpectrumConj[Index].Y)
		local cb = cos*(Spectrum[Index].Y - SpectrumConj[Index].Y) + sin*(Spectrum[Index].X + SpectrumConj[Index].X)

		return Vector2.new(ca, cb)
	end
	
	return InitSpectrum	
end