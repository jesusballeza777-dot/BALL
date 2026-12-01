-- [U-16] Peligros de estadio (petición del propietario, 1-dic-2026): cada estadio con sus dos peligros (ola, fauna,
-- rayos, meteoros, cañones, láser), simétricos, anunciados, moderados y neutrales con la portería; y cañones fijos que
-- cambian de sitio por las bandas.
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local Config = H.shared("Config")
	local AR = H.shared("Logic/ArcadeRules")
	local F = Config.Field
	local S = Config.Arcade.StadiumHazards
	local CH = Config.Arcade.FieldFeatures.Cannons.Hop
	local BODY = Config.Body.RootCapsule.radius
	local SIZES = { Amplio = Config.Field.PlaySizes.Amplio.scale, Gigante = Config.Field.PlaySizes.Gigante.scale }

	local function rng(seed)
		local s = seed
		return function()
			s = (s * 1103515245 + 12345) % 2147483648
			return s / 2147483648
		end
	end
	local function dims(size)
		local k = SIZES[size]
		return F.Length / 2 * k, F.Width / 2 * k
	end
	local function inArea(x, r, HL)
		return math.abs(x) + r > HL - F.AreaDepth + 1e-6
	end

	describe("Reparto por estadio [U-16]", function()
		it("cada estadio tiene exactamente 2 peligros, de la biblioteca y distintos", function()
			for _, name in Config.Stadiums.Order do
				local list = AR.hazardKinds(name, Config)
				expect(#list).toBe(2)
				expect(list[1] ~= list[2]).toBeTruthy()
				for _, k in list do
					expect(S.Kinds[k] ~= nil).toBeTruthy()
				end
			end
			expect(#AR.hazardKinds("NoExiste", Config)).toBe(0)
		end)
		it("el reparto es el del PLAN_ESTUDIO: playa con ola y tiburones, rayos en el tejado…", function()
			local function has(st, k)
				return table.find(AR.hazardKinds(st, Config), k) ~= nil
			end
			expect(has("Playa", "Ola") and has("Playa", "Fauna")).toBeTruthy()
			expect(has("Tejado", "Rayos") and has("Tejado", "Canones")).toBeTruthy()
			expect(has("Disco", "Laser")).toBeTruthy()
			expect(AR.hazardParams("Playa", "Fauna", Config).skin).toBe("Tiburones")
			expect(AR.hazardParams("Marino", "Fauna", Config).skin).toBe("Medusas")
			expect(AR.hazardParams("Volcan", "Meteoros", Config).skin).toBe("RocasLava")
		end)
		it("los seis tipos se usan en algún estadio", function()
			local used = {}
			for _, list in S.ByStadium do
				for _, k in list do
					used[k] = true
				end
			end
			for k in S.Kinds do
				expect(used[k]).toBeTruthy()
			end
		end)
		it("la piel cambia solo lo suyo y no toca la Config congelada", function()
			local p = AR.hazardParams("Playa", "Fauna", Config)
			expect(p.speed).toBe(16)
			expect(p.height).toBe(S.Kinds.Fauna.height)
			p.speed = 999
			expect(S.Kinds.Fauna.speed ~= 999).toBeTruthy()
			expect(AR.hazardParams(nil, "Laser", Config).skin).toBe("Laser")
		end)
		it("los valores por cancha se leen bien", function()
			expect(AR.hazardValue(S.Kinds.Ola.width, "Gigante")).toBe(18)
			expect(AR.hazardValue(S.Kinds.Ola.width, "Amplio")).toBe(14)
			expect(AR.hazardValue(S.Kinds.Ola.push, "Gigante")).toBe(S.Kinds.Ola.push)
			expect(AR.hazardValue(S.Kinds.Ola.width, nil)).toBe(14)
		end)
	end)

	describe("Reglas D-40 [U-16]", function()
		it("se anuncian con al menos 2 s (Stadiums.MinWarning) y los rayos marcan el suelo ≥ 1,5 s", function()
			expect(S.Warning >= Config.Stadiums.MinWarning).toBeTruthy()
			expect(S.Kinds.Rayos.warn >= 1.5).toBeTruthy()
			expect(S.Kinds.Meteoros.warn >= 1.5).toBeTruthy()
		end)
		it("son moderados: aturden menos que la habilidad Rayo y la fauna va más lenta que correr", function()
			expect(S.Kinds.Rayos.stun < Config.Arcade.Abilities.Rayo.stun + 1e-9).toBeTruthy()
			expect(S.Kinds.Rayos.stun <= 0.6).toBeTruthy()
			for _, st in Config.Stadiums.Order do
				if table.find(AR.hazardKinds(st, Config), "Fauna") then
					expect(AR.hazardParams(st, "Fauna", Config).speed < Config.Body.SprintSpeed).toBeTruthy()
				end
			end
			-- La ola arrastra menos de lo que corre un Blandito: siempre puedes salir de ella.
			expect(S.Kinds.Ola.push < Config.Body.RunSpeed).toBeTruthy()
		end)
		it("el láser se salta: su alto está por debajo del salto", function()
			expect(S.Kinds.Laser.height < Config.Body.JumpHeight).toBeTruthy()
		end)
	end)

	describe("Sitios válidos [U-16]", function()
		it(
			"ningún rayo ni meteoro cae dentro de un área, ni fuera de la cancha, y su pareja espejo también vale",
			function()
				for size in SIZES do
					local HL, HW = dims(size)
					local r = rng(7)
					for i = 1, 600 do
						local fx = (r() * 2 - 1) * HL -- el balón puede estar en cualquier sitio (también dentro de un área)
						local fz = (r() * 2 - 1) * HW
						local rad = AR.hazardValue(S.Kinds.Rayos.radius, size)
						local x, z = AR.hazardStrikeSpot(r, fx, fz, i % 2 == 0 and 30 or 0, rad, HL, HW, Config)
						expect(inArea(x, rad, HL)).toBe(false)
						expect(math.abs(z) + rad <= HW).toBeTruthy()
						expect(AR.hazardSpotOk(x, z, rad, HL, HW, Config)).toBeTruthy()
						expect(AR.hazardSpotOk(-x, -z, rad, HL, HW, Config)).toBeTruthy()
					end
				end
			end
		)
		it(
			"los rayos «cercanos» caen cerca del balón cuando el balón está en juego lejos de las áreas",
			function()
				local HL, HW = dims("Amplio")
				local r = rng(3)
				for _ = 1, 200 do
					local x, z = AR.hazardStrikeSpot(r, 10, 5, 30, 6, HL, HW, Config)
					expect(math.sqrt((x - 10) ^ 2 + (z - 5) ^ 2) <= 30 + 1e-6).toBeTruthy()
				end
			end
		)
		it("el recorte de un sitio es simétrico", function()
			local HL, HW = dims("Gigante")
			local x, z = AR.hazardClampSpot(500, 300, 6, HL, HW, Config)
			local x2, z2 = AR.hazardClampSpot(-500, -300, 6, HL, HW, Config)
			expect(math.abs(x + x2) < 1e-9 and math.abs(z + z2) < 1e-9).toBeTruthy()
			local cx = AR.hazardClampSpot(0, 0, 6, HL, HW, Config)
			expect(cx >= 7 - 1e-9).toBeTruthy() -- la pareja no se pisa en el centro
		end)
	end)

	describe("Ola [U-16]", function()
		it("nace en la banda y rompe en el centro; empuja siempre hacia la línea media", function()
			local HL, HW = dims("Amplio")
			local w, sp = 14, 26
			local z0, done0 = AR.hazardWaveZ(0, HW, w, sp)
			expect(z0).toBe(-HW + w / 2)
			expect(done0).toBe(false)
			local _, done = AR.hazardWaveZ((HW - w / 2) / sp + 0.01, HW, w, sp)
			expect(done).toBe(true)
			-- Un Blandito en la banda −z (dentro de la ola A) va hacia +z; su espejo (dentro de B) hacia −z.
			local pA = AR.hazardWavePush(20, z0, 0, BODY, z0, w, 10, 3, HL, Config)
			local pB = AR.hazardWavePush(-20, -z0, 0, BODY, z0, w, 10, 3, HL, Config)
			expect(pA).toBe(10)
			expect(pB).toBe(-10)
		end)
		it("no toca dentro de las áreas, ni por encima de la cresta (saltándola), ni lejos de la ola", function()
			local HL, HW = dims("Gigante")
			local z0 = AR.hazardWaveZ(0, HW, 18, 30)
			expect(AR.hazardWavePush(HL - F.AreaDepth + 1, z0, 0, BODY, z0, 18, 10, 3, HL, Config)).toBe(0)
			expect(AR.hazardWavePush(0, z0, 3.5, BODY, z0, 18, 10, 3, HL, Config)).toBe(0)
			expect(AR.hazardWavePush(0, 0, 0, BODY, z0, 18, 10, 3, HL, Config)).toBe(0)
		end)
		it("donde se juntan las dos olas, los empujes se anulan", function()
			local HL = dims("Amplio")
			expect(AR.hazardWavePush(0, 0, 0, BODY, -1, 14, 10, 3, HL, Config)).toBe(0)
		end)
	end)

	describe("Fauna [U-16]", function()
		it("los carriles quedan fuera de las áreas y del círculo central, separados entre sí", function()
			for size in SIZES do
				local HL = dims(size)
				local P = AR.hazardParams("Playa", "Fauna", Config)
				local r = rng(11)
				for _ = 1, 100 do
					local used = {}
					for _ = 1, AR.hazardValue(P.count, size) / 2 do
						local lane = AR.hazardFaunaLane(r, P.radius, P.weave, used, {}, P.laneGap, HL, Config)
						expect(lane ~= nil).toBeTruthy()
						expect(inArea(lane, P.radius + P.weave, HL)).toBe(false)
						expect(math.abs(lane) > F.CenterCircleRadius + P.radius).toBeTruthy()
						for _, u in used do
							expect(math.min(math.abs(lane - u), math.abs(lane + u)) >= P.laneGap - 1e-9).toBeTruthy()
						end
						table.insert(used, lane)
					end
				end
			end
		end)
		it("las criaturas van de banda a banda sin salirse y sin entrar en un área", function()
			local HL, HW = dims("Amplio")
			local P = AR.hazardParams("Marino", "Fauna", Config)
			local lane = AR.hazardFaunaLane(rng(5), P.radius, P.weave, {}, {}, P.laneGap, HL, Config)
			local minZ, maxZ = math.huge, -math.huge
			for i = 0, 1200 do
				local x, z, _, vz = AR.hazardFaunaPos(lane, i * 0.01, 0, 0.3, HW, P, Config)
				expect(inArea(x, P.radius, HL)).toBe(false)
				expect(math.abs(z) + P.radius <= HW - S.EdgeMargin + 1e-6).toBeTruthy()
				expect(math.abs(vz)).toBe(P.speed)
				minZ, maxZ = math.min(minZ, z), math.max(maxZ, z)
			end
			expect(maxZ - minZ > HW).toBeTruthy() -- cruza la cancha
			local _, z0 = AR.hazardFaunaPos(lane, 0, 0, 0, HW, P, Config)
			expect(z0 < 0).toBeTruthy() -- empieza en la banda −z (su pareja, en +z)
		end)
		it("una criatura toca a quien está a su alcance y por debajo de su alto", function()
			expect(AR.hazardTouches(0, 0, 0, BODY, 3, 0, 3, 4)).toBe(true)
			expect(AR.hazardTouches(0, 0, 0, BODY, 8, 0, 3, 4)).toBe(false)
			expect(AR.hazardTouches(0, 0, 5, BODY, 1, 0, 3, 4)).toBe(false)
		end)
	end)

	describe("Rayos, meteoros y balón [U-16]", function()
		it("el balón nunca recibe empuje hacia una portería (solo de lado y hacia arriba)", function()
			local r = rng(9)
			for _ = 1, 200 do
				local vx, vy, vz = (r() * 2 - 1) * 80, (r() * 2 - 1) * 30, (r() * 2 - 1) * 40
				local nvx, nvy, nvz = AR.hazardBallKick(vx, vy, vz, r() * 2 - 1, 10, 20)
				expect(nvx).toBe(vx)
				expect(nvy >= 20 and nvy >= vy).toBeTruthy()
				expect(math.abs(math.abs(nvz - vz) - 10) < 1e-9).toBeTruthy()
			end
		end)
		it("el empujón radial tiene el módulo pedido y es simétrico", function()
			local vx, vz = AR.hazardPush(3, 4, 0, 0, 10)
			expect(math.abs(vx - 6) < 1e-9 and math.abs(vz - 8) < 1e-9).toBeTruthy()
			local wx, wz = AR.hazardPush(-3, -4, 0, 0, 10)
			expect(math.abs(vx + wx) < 1e-9 and math.abs(vz + wz) < 1e-9).toBeTruthy()
			expect(select(1, AR.hazardPush(0, 0, 0, 0, 10))).toBe(0)
		end)
		it("el meteoro baja de su altura al suelo justo al terminar el aviso", function()
			expect(AR.hazardMeteorY(0, 1.8, 60)).toBe(60)
			expect(AR.hazardMeteorY(1.8, 1.8, 60)).toBe(0)
			expect(AR.hazardMeteorY(0.9, 1.8, 60) > 30).toBeTruthy() -- cae cada vez más rápido
		end)
	end)

	describe("Cañones del peligro [U-16]", function()
		it("apuntan hacia dentro, como mucho maxAim grados, y la pareja dispara en espejo", function()
			local P = S.Kinds.Canones
			local r = rng(17)
			for _ = 1, 300 do
				local gx, gz = (r() * 2 - 1) * 150, (r() < 0.5 and -1 or 1) * 90
				local tx, tz = (r() * 2 - 1) * 200, (r() * 2 - 1) * 100
				local dx, dz = AR.hazardGunAim(gx, gz, tx, tz, P.maxAim)
				local ex, ez = AR.hazardGunAim(-gx, -gz, -tx, -tz, P.maxAim)
				expect(math.abs(dx + ex) < 1e-9 and math.abs(dz + ez) < 1e-9).toBeTruthy()
				expect(math.abs(dx * dx + dz * dz - 1) < 1e-9).toBeTruthy()
				expect(dz * gz < 0).toBeTruthy() -- hacia dentro de la cancha
				expect(math.abs(dx) <= math.sin(math.rad(P.maxAim)) + 1e-9).toBeTruthy()
			end
			local dx, dz = AR.hazardGunAim(0, -90, 0, 0, P.maxAim)
			expect(math.abs(dx) < 1e-9 and math.abs(dz - 1) < 1e-9).toBeTruthy()
		end)
	end)

	describe("Láser [U-16]", function()
		it("nunca llega a las áreas ni a las bandas", function()
			for size in SIZES do
				local HL, HW = dims(size)
				local arm = AR.hazardLaserArm(HL, HW, Config)
				expect(arm <= HL - F.AreaDepth).toBeTruthy()
				expect(arm <= HW - S.Kinds.Laser.armInset + 1e-9).toBeTruthy()
			end
		end)
		it("toca (x, z) si y solo si toca (−x, −z), y se libra saltando", function()
			local HL, HW = dims("Amplio")
			local arm, P = AR.hazardLaserArm(HL, HW, Config), S.Kinds.Laser
			local r = rng(13)
			for _ = 1, 400 do
				local x, z, a = (r() * 2 - 1) * HL, (r() * 2 - 1) * HW, r() * math.pi * 2
				local h1 = AR.hazardLaserHits(x, z, 0, BODY, a, arm, P.width, P.height)
				local h2 = AR.hazardLaserHits(-x, -z, 0, BODY, a, arm, P.width, P.height)
				expect(h1).toBe(h2)
			end
			expect(AR.hazardLaserHits(30, 0, 0, BODY, 0, arm, P.width, P.height)).toBe(true)
			expect(AR.hazardLaserHits(30, 0, 2, BODY, 0, arm, P.width, P.height)).toBe(false)
			expect(AR.hazardLaserHits(arm + 5, 0, 0, BODY, 0, arm, P.width, P.height)).toBe(false)
		end)
		it("gira despacio: la punta tarda más de 10 s en dar la vuelta", function()
			expect(2 * math.pi / S.Kinds.Laser.omega > 10).toBeTruthy()
			expect(AR.hazardLaserAngle(2, 1, -1, 0.5)).toBe(0)
		end)
	end)

	describe("Cañones que cambian de sitio [U-16]", function()
		it("el sitio nuevo está junto a una banda, fuera de las áreas y su pareja espejo también vale", function()
			for size in SIZES do
				local HL, HW = dims(size)
				local r = rng(21)
				local R = Config.Arcade.FieldFeatures.Cannons.radius
				for _ = 1, 200 do
					local x, z = AR.cannonPick(r, R, HL, HW, {}, nil, Config)
					expect(x ~= nil).toBeTruthy()
					expect(inArea(x, R, HL)).toBe(false)
					expect(HW - math.abs(z) >= CH.bandInset[1] - 1e-9 and HW - math.abs(z) <= CH.bandInset[2] + 1e-9).toBeTruthy()
					expect(AR.cannonSpotOk(-x, -z, R, HL, HW, {}, Config)).toBeTruthy()
				end
			end
		end)
		it("no en las esquinas de siempre: el sitio nuevo está lejos del viejo y de lo que haya alrededor", function()
			local HL, HW = dims("Amplio")
			local R = Config.Arcade.FieldFeatures.Cannons.radius
			local from = { x = (10 - 56) * 3, z = (6 - 32) * 3 }
			local others = { { x = 0, z = HW - 7 } }
			local r = rng(4)
			for _ = 1, 100 do
				local x, z = AR.cannonPick(r, R, HL, HW, others, from, Config)
				if x then
					local d1 = math.sqrt((x - from.x) ^ 2 + (z - from.z) ^ 2)
					local d2 = math.sqrt((x + from.x) ^ 2 + (z + from.z) ^ 2)
					expect(math.min(d1, d2) >= CH.minMove).toBeTruthy()
					expect(math.sqrt(x ^ 2 + (z - others[1].z) ^ 2) >= CH.clear + R).toBeTruthy()
				end
			end
		end)
		it("sin sitio libre, no se mueve (nil)", function()
			local HL, HW = dims("Amplio")
			local others = {}
			for x = -HL, HL, 4 do
				table.insert(others, { x = x, z = HW - 7 })
				table.insert(others, { x = x, z = -(HW - 7) })
			end
			expect((AR.cannonPick(rng(1), 3.5, HL, HW, others, nil, Config))).toBe(nil)
		end)
	end)
end
