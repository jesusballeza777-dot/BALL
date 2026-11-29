--[[
	Types — tipos compartidos de TRAPOBALL (DOC 06 §6.5, DOC 12 §12.12).
	Solo declaraciones: este módulo no tiene lógica.
]]

export type TeamKey = "A" | "B"
export type PositionKey = "Ancla" | "Muelle" | "Corredor"
export type HandSide = "L" | "R"

-- DOC 02 §2.1 (diagrama de estados del cuerpo)
export type BodyState =
	"Erguido"
	| "Corriendo"
	| "Tambaleo"
	| "Caido"
	| "Levantandose"
	| "Aire"
	| "Lanzado"
	| "Agarrado"
	| "Arrastrado"
	| "Colgado"
	| "Expulsado"

-- DOC 02 §2.2 (estados de cada mano)
export type HandState = "Libre" | "Buscando" | "Sujetando" | "Lanzando"
export type GrabKind = "Libre" | "Balon" | "Companero" | "Rival" | "Estructura"

-- DOC 06 §6.2 (diagrama de MatchState)
export type MatchState =
	"Lobby"
	| "Emparejando"
	| "Presentacion"
	| "Saque"
	| "EnJuego"
	| "Falta"
	| "Descanso"
	| "Gol"
	| "Repeticion"
	| "GolDeOro"
	| "Tiros"
	| "Final"
	| "Resultados"

-- DOC 04 §4.2 (faltas)
export type FoulKind =
	"PlacajeFantasma"
	| "PlacajeEspalda"
	| "SujecionDoble"
	| "MurallaAreaPropia"
	| "SujetarCaido"
	| "PermanenciaArea"

export type TackleKind = "Empujon" | "Carrera" | "Plancha" | "Doble"

export type MatchMode = "Casual" | "Ranked" | "Entreno" | "Tutorial" | "Torneo" | "Privado"
export type BotLevel = "Pelusa" | "Boton" | "Hilo" | "Aguja"
export type ClubType = "Abierto" | "Solicitud" | "Cerrado"

export type Rarity = "Comun" | "PocoComun" | "Raro" | "Epico" | "Legendario" | "EdicionEspecial"
export type Exclusivity = "P" | "T" | "L" | "E"

-- DOC 12 §12.2 ranuras (+ "patron" y "rostro_acc", ver DOC11_PENDIENTES P-13/P-14)
export type Slot =
	"cuerpo"
	| "patron"
	| "rostro"
	| "rostro_acc"
	| "cabeza"
	| "cuello"
	| "espalda"
	| "munecas"
	| "cintura"
	| "efecto"
	| "entrada"
	| "presentacion"
	| "pose"
	| "celebracion"
	| "gesto"
	| "victoria"
	| "derrota"

export type Acquisition = {
	kind: "inicial"
		| "nivel"
		| "partidos"
		| "victorias"
		| "precio"
		| "pase"
		| "logro"
		| "evento"
		| "club"
		| "kitclub"
		| "tutorial"
		| "temporada",
	value: any?,
	track: ("free" | "premium")?,
	text: string?,
}

-- DOC 12 §12.12: {itemId, slot, rarity, assetRefs, animDuration, acquisition, exclusivity, season}
export type CatalogItem = {
	itemId: string,
	name: string,
	slot: Slot,
	category: string,
	rarity: Rarity,
	design: string,
	assetRefs: { [string]: any },
	animDuration: number?,
	acquisition: Acquisition,
	exclusivity: Exclusivity,
	season: number?,
	collection: string?,
}

-- DOC 06 §6.5 Jugador v1
export type PlayerDataV1 = {
	schemaVersion: number,
	level: number,
	xp: number,
	stats: { [string]: number },
	techniques: { [string]: { uses: number, ranked: number, tier: string } },
	league: { division: string, points: number, mmr: number, season: number, protection: number },
	clubId: string?,
	settings: { [string]: any },
	cosmetics: {
		owned: { string },
		equipped: { [string]: string },
		outfits: { any },
		favorites: { string },
	},
}

-- DOC 06 §6.5 Club v1
export type ClubV1 = {
	schemaVersion: number,
	id: string,
	name: string,
	emblem: { shape: number, symbol: number, pattern: number, colors: { number } },
	members: { [string]: { rank: string, joined: number, name: string } },
	ranks: { [string]: { [string]: boolean } },
	history: { any },
	trophies: { any },
}

return {}
