// ═══════════════════════════════════════════════════════════════════════════
// Catálogo de la vista previa [U-08] — tablero «Proyecto Alejandría»: 26 personajes, camisetas, pantalones, botas,
// expresiones, coronas, auriculares, gafas, alas, auras, estelas, balones, efectos de gol, celebraciones, emotes,
// escudos y títulos. Solo estética: ningún artículo cambia velocidad, tamaño de choque ni fuerza (sin pago para ganar).
// El esquema de cada artículo es el del DOC 12 (id, ranura, nombre, rareza, obtención, diseño); los parámetros de
// dibujo viven aparte, en LOOK, para que el catálogo no pueda llevar efectos de juego.
// ═══════════════════════════════════════════════════════════════════════════
const RARITY = {
	Comun: { label: 'Común', color: '#9A938A' }, PocoComun: { label: 'Poco común', color: '#3B9A5E' }, Raro: { label: 'Raro', color: '#2F8FE0' },
	Epico: { label: 'Épico', color: '#7B4BB7' }, Legendario: { label: 'Legendario', color: '#E39B1C' }, EdicionEspecial: { label: 'Edición especial', color: '#C8323A' },
};
const RARITY_ORDER = ['Comun', 'PocoComun', 'Raro', 'Epico', 'Legendario'];
// Ranuras del inventario. `req` = no se puede quitar (siempre hay uno puesto).
const SLOTS = [
	{ id: 'personaje', label: 'Personaje', icon: '🧑‍🎤', req: true }, { id: 'cuerpo', label: 'Camiseta', icon: '👕', req: true },
	{ id: 'pantalon', label: 'Pantalón', icon: '🩳', req: true }, { id: 'botas', label: 'Botas', icon: '👟', req: true },
	{ id: 'rostro', label: 'Expresión', icon: '🙂', req: true }, { id: 'cabeza', label: 'Cabeza', icon: '👑' },
	{ id: 'gafas', label: 'Gafas', icon: '🕶️' }, { id: 'cuello', label: 'Cuello', icon: '🎀' }, { id: 'munecas', label: 'Muñecas', icon: '🧤' },
	{ id: 'espalda', label: 'Alas y espalda', icon: '🪽' }, { id: 'cintura', label: 'Cintura', icon: '🔘' }, { id: 'aura', label: 'Aura', icon: '🔮' },
	{ id: 'efecto', label: 'Estela al correr', icon: '✨' }, { id: 'balon', label: 'Balón', icon: '⚽', req: true }, { id: 'rastro', label: 'Estela del balón', icon: '☄️', req: true },
	{ id: 'gol', label: 'Efecto de gol', icon: '🎆', req: true }, { id: 'celebracion', label: 'Celebración', icon: '🎉', req: true },
	{ id: 'emote', label: 'Emote', icon: '💬', req: true }, { id: 'emblema', label: 'Escudo', icon: '🛡️', req: true }, { id: 'titulo', label: 'Título', icon: '🏷️', req: true },
];
// Pestañas del inventario (cada una agrupa ranuras).
const LOCKER_TABS = [
	{ id: 'personajes', label: 'Personajes', icon: '🧑‍🎤', slots: ['personaje'] },
	{ id: 'equipacion', label: 'Equipación', icon: '👕', slots: ['cuerpo', 'pantalon', 'botas'] },
	{ id: 'cara', label: 'Cara y cabeza', icon: '😎', slots: ['rostro', 'cabeza', 'gafas', 'cuello', 'munecas'] },
	{ id: 'aura', label: 'Alas y auras', icon: '🪽', slots: ['espalda', 'cintura', 'aura', 'efecto'] },
	{ id: 'jugadas', label: 'Jugadas', icon: '⚽', slots: ['balon', 'rastro', 'gol', 'celebracion', 'emote'] },
	{ id: 'identidad', label: 'Identidad', icon: '🛡️', slots: ['emblema', 'titulo'] },
];
const it = (id, slot, name, rarity, acq, design) => ({ id, slot, name, rarity, acq, design });
const ACQ = {
	ini: { kind: 'inicial' }, niv: (n) => ({ kind: 'nivel', value: n }), par: (n) => ({ kind: 'partidos', value: n }), vic: (n) => ({ kind: 'victorias', value: n }),
	logro: (id) => ({ kind: 'logro', value: id }), ret: { kind: 'retales' }, gem: { kind: 'gemas' }, cofre: { kind: 'cofre' },
};

// ── Los 26 personajes: peinado, color de pelo, piel y ojos (el uniforme siempre lleva los colores del equipo) ──
// sig = aura de firma que lleva por defecto si no te pones otra.
const ROSTER = [
	['rayo', 'Rayo', 'pinchos', '#15151c', '#f2c9a0', '#3a7bff', 'Comun', ACQ.ini, 'Pelo de pinchos negro. El de siempre.'],
	['zafiro', 'Zafiro', 'pinchos', '#2e6bff', '#f6d2b0', '#1c5cff', 'Comun', ACQ.ini, 'Pinchos azul eléctrico.'],
	['neon', 'Neón', 'largo', '#8a4dff', '#e8b890', '#c06cff', 'Comun', ACQ.ini, 'Melena violeta de neón.'],
	['alba', 'Alba', 'lado', '#f3d98b', '#fadcc0', '#3aa0ff', 'Comun', ACQ.ini, 'Rubio con flequillo de lado.'],
	['castano', 'Castaño', 'corto', '#6b3b1e', '#f1c49a', '#3a2a1a', 'Comun', ACQ.ini, 'Pelo revuelto de toda la vida.'],
	['hielo', 'Hielo', 'pinchos_largos', '#eef4ff', '#fadcc4', '#59c8ff', 'PocoComun', ACQ.niv(3), 'Pelo blanco como la nieve.'],
	['solana', 'Solana', 'coleta', '#ffb02e', '#c98a5e', '#6a3a1a', 'PocoComun', ACQ.niv(4), 'Coleta naranja de verano.'],
	['chicle', 'Chicle', 'coletas', '#ff5fb8', '#f6d0b6', '#ff3a9a', 'PocoComun', ACQ.niv(5), 'Coletas rosa chicle.'],
	['menta', 'Menta', 'corto', '#3ad8b0', '#f6d6bc', '#1a9a80', 'PocoComun', ACQ.niv(6), 'Pelo corto color menta.'],
	['jade', 'Jade', 'largo', '#1fbf7a', '#f0c8a2', '#0f8a58', 'PocoComun', ACQ.niv(8), 'Melena verde jade.'],
	['ambar', 'Ámbar', 'pinchos', '#ffcd46', '#d9a070', '#a86a10', 'PocoComun', ACQ.niv(9), 'Pinchos dorados.'],
	['bruma', 'Bruma', 'mono', '#aab3d6', '#f1d2c0', '#6a5acd', 'PocoComun', ACQ.ret, 'Moño plateado.'],
	['obsidiana', 'Obsidiana', 'afro', '#1a1a22', '#8a5a3a', '#8a4dff', 'PocoComun', ACQ.ret, 'Rizos de obsidiana.'],
	['coral', 'Coral', 'coletas', '#ff7a59', '#e9b48c', '#ff5a3c', 'PocoComun', ACQ.ret, 'Coletas color coral.'],
	['brasa', 'Brasa', 'flama', '#ff5a1e', '#e0a080', '#ff3a1e', 'Raro', ACQ.gem, 'Pelo en llamas. Llega con su aura de fuego.', 'llamas'],
	['trueno', 'Trueno', 'cresta', '#ffe14d', '#a8704a', '#2a1a0a', 'Raro', ACQ.gem, 'Cresta amarilla eléctrica.'],
	['rubi', 'Rubí', 'largo', '#d9304a', '#f6d2b0', '#ff3a6a', 'Raro', ACQ.gem, 'Melena roja rubí.'],
	['tormenta', 'Tormenta', 'afro', '#3a4a8a', '#7a4a2a', '#59c8ff', 'Raro', ACQ.gem, 'Rizos azul tormenta.'],
	['ceniza', 'Ceniza', 'lado', '#8c8c96', '#e8c4a8', '#b04cff', 'Raro', ACQ.gem, 'Gris ceniza con mechón.'],
	['nebulosa', 'Nebulosa', 'pinchos_largos', '#8a4dff', '#f1d2c0', '#ff4fa3', 'Epico', ACQ.gem, 'Pinchos de nebulosa que brillan.', 'glow'],
	['aurora', 'Aurora', 'largo', '#7af0ff', '#fadcc4', '#3a7bff', 'Epico', ACQ.gem, 'Melena de aurora boreal.', 'glow'],
	['sombra', 'Sombra', 'cresta', '#2b2b3a', '#d9b08c', '#ff3a3a', 'Epico', ACQ.gem, 'Cresta oscura de ojos rojos.'],
	['eclipse', 'Eclipse', 'flama', '#7a3cff', '#c89a78', '#ffffff', 'Legendario', ACQ.logro('aguja'), 'Llamas violeta. Gana a un equipo Aguja.', 'rayos'],
	['diamante', 'Diamante', 'pinchos_largos', '#b8e8ff', '#fadcc4', '#ffffff', 'Legendario', ACQ.vic(50), 'Pinchos de cristal. 50 victorias.', 'glow'],
	['rey', 'Rey', 'lado', '#f5c542', '#f2c9a0', '#3a2a1a', 'Legendario', ACQ.logro('trotamundos'), 'Rubio dorado de corona. Gana en los 8 estadios.', 'glow'],
	['estrella', 'Estrella', 'coletas', '#ffd700', '#f6d0b6', '#ff4fa3', 'Legendario', ACQ.logro('campeon_copa'), 'Coletas de oro. Campeona de la Copa.', 'glow'],
];
// [U-11] Prompt 24: los personajes son los de las láminas (moldes de Config.Molds, con su arquetipo de peluche).
// Las 26 figuras de U-08 quedan guardadas como histórico (ROSTER_U08) y ya no se eligen. Economía pendiente: todos disponibles.
const ROSTER_U08 = ROSTER.slice();
ROSTER.length = 0;
for (const mid of C.Molds.Order) { const d = C.Molds.List[mid], b = d.base ? C.Molds.List[d.base] : d; ROSTER.push(['m_' + mid.toLowerCase(), d.name, 'corto', '#000000', d.fur || b.fur, d.eyes || b.eyes || '#1b1626', 'Comun', ACQ.ini, (d.species || b.species || 'Blandito') + ' · ' + (d.collection || b.collection), null]); }
const FIGS = Object.fromEntries(ROSTER.map(([id, name, hair, hairColor, skin, eyes, rarity, acq, design, sig]) => [id, { id, name, hair, hairColor, skin, eyes, rarity, acq, design, sig: sig || null }]));

const CATALOG = [];
for (const mid of C.Molds.Order) FIGS['m_' + mid.toLowerCase()].mold = mid;
for (const f of ROSTER) CATALOG.push(it('fig_' + f[0], 'personaje', f[1], f[6], f[7], f[8]));
CATALOG.push(
	// Camisetas (diseño sobre el color del equipo, que siempre manda)
	it('cuerpo_lona_de_entreno', 'cuerpo', 'Equipo Clásico', 'Comun', ACQ.ini, 'Los colores del equipo'),
	it('cuerpo_calcetin_rayado', 'cuerpo', 'Rayas Finas', 'Comun', ACQ.niv(3), 'Rayas blancas finas'),
	it('cuerpo_saco_de_patatas', 'cuerpo', 'Arpillera', 'Comun', ACQ.par(10), 'Tejido de saco con sello'),
	it('cuerpo_toalla_de_playa', 'cuerpo', 'Toalla de Playa', 'Comun', ACQ.ret, 'Franjas de rizo'),
	it('cuerpo_pana_otonal', 'cuerpo', 'Pana Otoñal', 'PocoComun', ACQ.niv(10), 'Pana con coderas'),
	it('cuerpo_vaquero_remendado', 'cuerpo', 'Vaquero Remendado', 'PocoComun', ACQ.ret, 'Parches de colores'),
	it('cuerpo_punto_de_abuela', 'cuerpo', 'Punto de Abuela', 'PocoComun', ACQ.ret, 'Ganchillo de cuadros'),
	it('cuerpo_diagonal', 'cuerpo', 'Franja Diagonal', 'PocoComun', ACQ.niv(12), 'Banda diagonal blanca'),
	it('cuerpo_cuadros', 'cuerpo', 'Cuadros de Campeón', 'PocoComun', ACQ.niv(14), 'Tablero de cuadros'),
	it('cuerpo_lona_de_circo', 'cuerpo', 'Lona de Circo', 'Raro', ACQ.gem, 'Rayas verticales y flecos'),
	it('cuerpo_fieltro_arcade', 'cuerpo', 'Fieltro Arcade', 'Raro', ACQ.gem, 'Píxeles de neón'),
	it('cuerpo_plata_lunar', 'cuerpo', 'Plata Lunar', 'Raro', ACQ.gem, 'Ribetes de plata'),
	it('cuerpo_llamas', 'cuerpo', 'Llamas', 'Raro', ACQ.gem, 'Llamas en el bajo'),
	it('cuerpo_degradado', 'cuerpo', 'Degradado Alba', 'Raro', ACQ.gem, 'De oscuro a brillante'),
	it('cuerpo_retal_de_campeon', 'cuerpo', 'Retal de Campeón', 'Raro', ACQ.vic(50), 'Parches dorados'),
	it('cuerpo_neon', 'cuerpo', 'Neón Nocturno', 'Epico', ACQ.gem, 'Líneas de neón cian y violeta'),
	it('cuerpo_galaxia', 'cuerpo', 'Galaxia', 'Epico', ACQ.gem, 'Estrellas y nebulosa'),
	it('cuerpo_dorsal_oro', 'cuerpo', 'Dorsal de Oro', 'Epico', ACQ.gem, 'Ribetes y dorsal dorados'),
	it('cuerpo_escudo_real', 'cuerpo', 'Escudo Real', 'Legendario', ACQ.cofre, 'Corona grande en el pecho'),
	// Pantalones
	it('pant_equipo', 'pantalon', 'Pantalón de Equipo', 'Comun', ACQ.ini, 'Oscuro, a juego'),
	it('pant_negro', 'pantalon', 'Negro', 'Comun', ACQ.niv(2), 'Negro intenso'),
	it('pant_blanco', 'pantalon', 'Blanco', 'Comun', ACQ.ret, 'Blanco nieve'),
	it('pant_marino', 'pantalon', 'Azul Marino', 'PocoComun', ACQ.ret, 'Azul marino'),
	it('pant_morado', 'pantalon', 'Morado Neón', 'Raro', ACQ.gem, 'Violeta eléctrico'),
	it('pant_dorado', 'pantalon', 'Dorado', 'Epico', ACQ.gem, 'Dorado brillante'),
	// Botas
	it('bot_rojas', 'botas', 'Botas Rojas', 'Comun', ACQ.ini, 'Rojas con suela blanca'),
	it('bot_azules', 'botas', 'Botas Azules', 'Comun', ACQ.niv(2), 'Azules con franja'),
	it('bot_blancas', 'botas', 'Botas Blancas', 'Comun', ACQ.niv(4), 'Blancas y limpias'),
	it('bot_negras', 'botas', 'Negras Neón', 'PocoComun', ACQ.ret, 'Negras con franja neón'),
	it('bot_neon', 'botas', 'Neón Cian', 'Raro', ACQ.gem, 'Cian brillante'),
	it('bot_doradas', 'botas', 'Doradas', 'Epico', ACQ.gem, 'Blancas y doradas'),
	// Expresiones (los ids antiguos se conservan)
	it('cara_sonrisa_cosida', 'rostro', 'Alegre', 'Comun', ACQ.ini, 'Sonrisa abierta'),
	it('cara_botones_curiosos', 'rostro', 'Curioso', 'Comun', ACQ.ini, 'Ojos desiguales'),
	it('cara_ceno_de_capitan', 'rostro', 'Enfadado', 'Comun', ACQ.niv(5), 'Cejas de capitán'),
	it('cara_dormido', 'rostro', 'Dormilón', 'Comun', ACQ.par(5), 'Ojos cerrados'),
	it('cara_lengua_fuera', 'rostro', 'Lengua Fuera', 'Comun', ACQ.ret, 'Tirando la lengua'),
	it('cara_guino', 'rostro', 'Guiño', 'PocoComun', ACQ.ret, 'Guiño y sonrisa'),
	it('cara_corazones', 'rostro', 'Ojos de Corazón', 'PocoComun', ACQ.ret, 'Enamorado del balón'),
	it('cara_llorando', 'rostro', 'Llorón', 'PocoComun', ACQ.niv(7), 'Ríos de lágrimas'),
	it('cara_boca_de_cremallera', 'rostro', 'Cara de Póker', 'PocoComun', ACQ.niv(20), 'Ni se inmuta'),
	it('cara_picaro', 'rostro', 'Pícaro', 'PocoComun', ACQ.niv(16), 'Media sonrisa'),
	it('cara_fiero', 'rostro', 'Fiero', 'Raro', ACQ.gem, 'Dientes de campeón'),
	it('cara_estrellas_en_los_ojos', 'rostro', 'Ojos de Estrella', 'Raro', ACQ.logro('primer_trapogol'), 'Ojos estrellados'),
	it('cara_lagrima_de_alegria', 'rostro', 'Lágrimas de Risa', 'Raro', ACQ.logro('remontada'), 'Muerto de risa'),
	// Cabeza
	it('acc_gorro_con_pompon', 'cabeza', 'Gorro con Pompón', 'Comun', ACQ.ini, 'Pompón que bota'),
	it('acc_gorra_roja', 'cabeza', 'Gorra Roja', 'Comun', ACQ.ret, 'Gorra con visera'),
	it('acc_diadema_de_sudor', 'cabeza', 'Diadema de Sudor', 'Comun', ACQ.niv(4), 'Rizo a rayas'),
	it('acc_gorra_de_visera', 'cabeza', 'Gorra Azul', 'Comun', ACQ.ret, 'Tela con botón'),
	it('acc_corona_mini', 'cabeza', 'Corona Menuda', 'PocoComun', ACQ.ret, 'Pequeña y dorada'),
	it('acc_auriculares_blancos', 'cabeza', 'Auriculares Blancos', 'PocoComun', ACQ.ret, 'Blancos con aro de luz'),
	it('acc_auriculares_oscuros', 'cabeza', 'Auriculares Oscuros', 'PocoComun', ACQ.niv(15), 'Negros con luz azul'),
	it('acc_antenas_de_limpiapipas', 'cabeza', 'Antenas de Limpiapipas', 'Raro', ACQ.gem, 'Espirales'),
	it('acc_casco_vikingo_de_fieltro', 'cabeza', 'Casco Vikingo de Fieltro', 'Raro', ACQ.gem, 'Cuernos blandos'),
	it('acc_helice_de_gorro', 'cabeza', 'Hélice de Gorro', 'Raro', ACQ.gem, 'Gira al correr'),
	it('acc_auriculares_azules', 'cabeza', 'Auriculares Neón', 'Raro', ACQ.gem, 'Azules con luz'),
	it('acc_halo_rosa', 'cabeza', 'Halo Rosa', 'Raro', ACQ.gem, 'Aro rosa flotando'),
	it('acc_corona_azul', 'cabeza', 'Corona de Zafiro', 'Epico', ACQ.gem, 'Corona azul con joyas'),
	it('acc_corona_rosa', 'cabeza', 'Corona Rosa', 'Epico', ACQ.gem, 'Corona rosa con joyas'),
	it('acc_corona_negra', 'cabeza', 'Corona de Obsidiana', 'Epico', ACQ.gem, 'Corona negra de borde rojo'),
	it('acc_halo', 'cabeza', 'Halo Dorado', 'Epico', ACQ.gem, 'Aro dorado flotando'),
	it('acc_corona_dorada', 'cabeza', 'Corona Dorada', 'Legendario', ACQ.cofre, 'La corona del campeón'),
	// Gafas
	it('acc_gafas_de_sol', 'gafas', 'Gafas de Sol', 'PocoComun', ACQ.ret, 'Oscuras y con estilo'),
	it('acc_gafas_naranja', 'gafas', 'Gafas Atardecer', 'PocoComun', ACQ.niv(10), 'Cristales naranja'),
	it('acc_gafas_azules', 'gafas', 'Gafas Cristal', 'Raro', ACQ.gem, 'Cristales azules'),
	it('acc_gafas_visor', 'gafas', 'Visor Neón', 'Epico', ACQ.gem, 'Visor con luz cian'),
	// Cuello, muñecas, cintura
	it('acc_pajarita', 'cuello', 'Pajarita', 'Comun', ACQ.ret, 'Cuadros'),
	it('acc_silbato_colgante', 'cuello', 'Silbato Colgante', 'PocoComun', ACQ.logro('primeros_pasos'), 'De juguete'),
	it('acc_bufanda', 'cuello', 'Bufanda de Equipo', 'PocoComun', ACQ.niv(11), 'En los colores del equipo'),
	it('acc_munequeras', 'munecas', 'Muñequeras', 'Comun', ACQ.niv(6), 'Rizo'),
	it('acc_cinturon_de_botones', 'cintura', 'Cinturón de Botones', 'PocoComun', ACQ.ret, '6 botones'),
	// Espalda y alas
	it('acc_mochila_mini', 'espalda', 'Mochila Mini', 'PocoComun', ACQ.ret, 'Lona con chapa'),
	it('acc_alas_rojas', 'espalda', 'Alas de Brasa', 'Raro', ACQ.gem, 'Plumas de fuego'),
	it('acc_alas_blancas', 'espalda', 'Alas de Ángel', 'Epico', ACQ.gem, 'Plumas blancas'),
	it('acc_alas_azules', 'espalda', 'Alas de Energía', 'Epico', ACQ.gem, 'Cristales azules brillantes'),
	it('acc_alas_moradas', 'espalda', 'Alas de Nebulosa', 'Epico', ACQ.gem, 'Plumas violeta con estrellas'),
	it('acc_alas_doradas', 'espalda', 'Alas Doradas', 'Legendario', ACQ.cofre, 'Plumas de oro'),
	// Auras
	it('aura_aro_azul', 'aura', 'Aro Azul', 'Raro', ACQ.gem, 'Anillos de energía azul'),
	it('aura_aro_rosa', 'aura', 'Aro Rosa', 'Raro', ACQ.gem, 'Anillos de energía rosa'),
	it('aura_llamas', 'aura', 'Llamas', 'Raro', ACQ.gem, 'Fuego alrededor'),
	it('aura_escarcha', 'aura', 'Escarcha', 'Raro', ACQ.gem, 'Llama helada'),
	it('aura_orbe_morado', 'aura', 'Orbes de Nebulosa', 'Epico', ACQ.gem, 'Esferas violeta en órbita'),
	it('aura_orbe_dorado', 'aura', 'Orbes Solares', 'Epico', ACQ.gem, 'Esferas doradas en órbita'),
	it('aura_cristales', 'aura', 'Cristales Violeta', 'Epico', ACQ.gem, 'Cristales flotando'),
	it('aura_rayos', 'aura', 'Rayos', 'Legendario', ACQ.cofre, 'Descargas eléctricas'),
	// Estelas al correr
	it('efx_confeti_de_retales', 'efecto', 'Confeti de Retales', 'Comun', ACQ.ini, 'Confeti de tela'),
	it('efx_pelusa', 'efecto', 'Pelusa', 'Comun', ACQ.niv(9), 'Nube de pelusa'),
	it('efx_burbujas', 'efecto', 'Burbujas', 'PocoComun', ACQ.ret, 'Burbujas'),
	it('efx_botones_saltarines', 'efecto', 'Botones Saltarines', 'PocoComun', ACQ.ret, 'Botones que rebotan'),
	it('efx_estrellas', 'efecto', 'Estela de Estrellas', 'Raro', ACQ.gem, 'Estrellitas doradas'),
	it('efx_cometa', 'efecto', 'Estela de Cometa', 'Raro', ACQ.gem, 'Chispas azules'),
	it('efx_fuegos_de_fieltro', 'efecto', 'Fuegos de Fieltro', 'Epico', ACQ.gem, 'Fuegos de tela'),
	it('efx_anillos', 'efecto', 'Anillos de Energía', 'Epico', ACQ.gem, 'Anillos violeta'),
	// Balones
	it('bal_trapo', 'balon', 'Balón de Trapo', 'Comun', ACQ.ini, 'El de siempre'),
	it('bal_neon', 'balon', 'Balón Neón', 'Raro', ACQ.gem, 'Negro con luz verde'),
	it('bal_corona', 'balon', 'Balón Corona', 'Epico', ACQ.gem, 'Negro con corona dorada'),
	it('bal_galaxia', 'balon', 'Balón Galaxia', 'Epico', ACQ.gem, 'Nebulosa y estrellas'),
	it('bal_oro', 'balon', 'Balón de Oro', 'Legendario', ACQ.cofre, 'Oro puro'),
	// Estela del balón
	it('ras_estandar', 'rastro', 'Estela Clásica', 'Comun', ACQ.ini, 'Humo blanco'),
	it('ras_fuego', 'rastro', 'Bola de Fuego', 'Raro', ACQ.gem, 'Cola de llamas'),
	it('ras_cometa', 'rastro', 'Cometa Azul', 'Raro', ACQ.gem, 'Cola azul eléctrica'),
	it('ras_anillos', 'rastro', 'Anillos Violeta', 'Epico', ACQ.gem, 'Anillos que se expanden'),
	it('ras_estrellas', 'rastro', 'Lluvia Dorada', 'Epico', ACQ.gem, 'Estrellas doradas'),
	// Efectos de gol
	it('gol_confeti', 'gol', 'Confeti', 'Comun', ACQ.ini, 'Confeti de equipo'),
	it('gol_fuegos', 'gol', 'Fuegos Artificiales', 'Raro', ACQ.gem, 'Estallidos de colores'),
	it('gol_rayos', 'gol', 'Tormenta', 'Raro', ACQ.gem, 'Rayos sobre el campo'),
	it('gol_corona', 'gol', 'Estallido de Corona', 'Epico', ACQ.gem, 'Corona dorada y rayos de luz'),
	// Celebraciones
	it('cele_brazos_al_cielo', 'celebracion', 'Brazos al Cielo', 'Comun', ACQ.ini, 'Salto'),
	it('cele_avioncito', 'celebracion', 'Avioncito', 'Comun', ACQ.niv(7), 'Brazos abiertos'),
	it('cele_gusano', 'celebracion', 'Gusano', 'PocoComun', ACQ.ret, 'Ondear en el suelo'),
	it('cele_deslizada', 'celebracion', 'Deslizada', 'PocoComun', ACQ.ret, 'De rodillas por el césped'),
	it('cele_desmayo_teatral', 'celebracion', 'Desmayo Teatral', 'Raro', ACQ.gem, 'Cae rígido'),
	it('cele_puno', 'celebracion', 'Puño de Campeón', 'Raro', ACQ.gem, 'Puños al cielo'),
	it('cele_baile', 'celebracion', 'Baile del Rey', 'Epico', ACQ.gem, 'Pasos de campeón'),
	it('cele_corona', 'celebracion', 'Reverencia Real', 'Epico', ACQ.gem, 'Manos sobre la cabeza'),
	// Emotes
	it('emo_gg', 'emote', 'GG', 'Comun', ACQ.ini, 'Buen juego'),
	it('emo_pulgar', 'emote', 'Pulgar', 'Comun', ACQ.ini, 'Muy bien'),
	it('emo_estrella', 'emote', 'Estrella', 'Comun', ACQ.niv(3), 'Eres una estrella'),
	it('emo_fuego', 'emote', 'Fuego', 'Comun', ACQ.niv(5), 'Estás en llamas'),
	it('emo_corona', 'emote', 'Corona', 'PocoComun', ACQ.niv(10), 'Rey de la cancha'),
	// Escudos
	it('emb_estrella_oro', 'emblema', 'Estrella de Oro', 'Comun', ACQ.ini, 'Escudo dorado con estrella'),
	it('emb_estrella_azul', 'emblema', 'Estrella Azul', 'Comun', ACQ.niv(5), 'Escudo azul con estrella'),
	it('emb_balon', 'emblema', 'Balón Real', 'PocoComun', ACQ.ret, 'Escudo con balón'),
	it('emb_corona_violeta', 'emblema', 'Corona Violeta', 'PocoComun', ACQ.niv(15), 'Escudo violeta con corona'),
	it('emb_rayo', 'emblema', 'Rayo', 'Raro', ACQ.gem, 'Escudo con rayo'),
	it('emb_corona_oro', 'emblema', 'Corona de Oro', 'Raro', ACQ.logro('campeon_copa'), 'Escudo dorado con corona'),
	// Títulos
	it('tit_novato', 'titulo', 'Novato de Trapo', 'Comun', ACQ.ini, 'Título'),
	it('tit_goleador', 'titulo', 'Goleador de Trapo', 'Raro', ACQ.logro('hat_trick'), 'Título'),
	it('tit_canonero', 'titulo', 'Cañonero', 'Raro', ACQ.logro('canonazo'), 'Título'),
	it('tit_muro', 'titulo', 'Muro de Algodón', 'Raro', ACQ.logro('paradon'), 'Título'),
	it('tit_retador', 'titulo', 'Retador', 'Raro', ACQ.logro('retador'), 'Título'),
	it('tit_perfecto', 'titulo', 'Tiro Perfecto', 'Raro', ACQ.logro('tiro_perfecto'), 'Título'),
	it('tit_comodin', 'titulo', 'Comodín', 'Epico', ACQ.logro('comodin'), 'Título'),
	it('tit_trotamundos', 'titulo', 'Trotamundos', 'Epico', ACQ.logro('trotamundos'), 'Título'),
	it('tit_afilado', 'titulo', 'Afilado como una Aguja', 'Epico', ACQ.logro('aguja'), 'Título'),
	it('tit_coleccionista', 'titulo', 'Coleccionista', 'Epico', ACQ.logro('coleccionista'), 'Título'),
	it('tit_habitual', 'titulo', 'Habitual', 'PocoComun', ACQ.niv(30), 'Título (nivel 30)'),
	it('tit_veterano', 'titulo', 'Veterano', 'Legendario', ACQ.niv(50), 'Título (nivel 50)'),
	it('tit_rey', 'titulo', 'Rey de la Cancha', 'Legendario', ACQ.logro('campeon_copa'), 'Título'),
);
const CATALOG_BY = Object.fromEntries(CATALOG.map((x) => [x.id, x]));
const DEFAULT_EQUIP = {
	personaje: 'fig_m_m00', cuerpo: 'cuerpo_lona_de_entreno', pantalon: 'pant_equipo', botas: 'bot_rojas', rostro: 'cara_sonrisa_cosida',
	cabeza: null, gafas: null, cuello: null, munecas: null, espalda: null, cintura: null, aura: null, efecto: null,
	balon: 'bal_trapo', rastro: 'ras_estandar', gol: 'gol_confeti', celebracion: 'cele_brazos_al_cielo', emote: 'emo_gg', emblema: 'emb_estrella_oro', titulo: 'tit_novato',
};
const slotOf = (id) => (CATALOG_BY[id] || {}).slot;
const isReq = (slot) => !!(SLOTS.find((s) => s.id === slot) || {}).req;
const figOf = (itemId) => FIGS[String(itemId || 'fig_m_m00').replace('fig_', '')] || FIGS.m_m00;

// ── Parámetros de dibujo (aparte del catálogo) ───────────────────────────────────────────────────────
const LOOK = {
	// Camisetas: diseño y color de ribete
	cuerpo_lona_de_entreno: { design: 'clasica', trim: '#ffffff' }, cuerpo_calcetin_rayado: { design: 'rayas', trim: '#ffffff' }, cuerpo_saco_de_patatas: { design: 'arpillera', trim: '#d8bc88' },
	cuerpo_toalla_de_playa: { design: 'franjas', trim: '#fff3dc' }, cuerpo_pana_otonal: { design: 'pana', trim: '#ffcf9a' }, cuerpo_vaquero_remendado: { design: 'parches', trim: '#4a6fa5' },
	cuerpo_punto_de_abuela: { design: 'ganchillo', trim: '#ffd0a0' }, cuerpo_diagonal: { design: 'diagonal', trim: '#ffffff' }, cuerpo_cuadros: { design: 'cuadros', trim: '#ffffff' },
	cuerpo_lona_de_circo: { design: 'circo', trim: '#ffc23c' }, cuerpo_fieltro_arcade: { design: 'pixeles', trim: '#3fe0ff' }, cuerpo_plata_lunar: { design: 'ribete', trim: '#dfe6f5' },
	cuerpo_llamas: { design: 'llamas', trim: '#ffb02e' }, cuerpo_degradado: { design: 'degradado', trim: '#ffffff' }, cuerpo_retal_de_campeon: { design: 'retales', trim: '#f4d27a' },
	cuerpo_neon: { design: 'neon', trim: '#3fe0ff' }, cuerpo_galaxia: { design: 'galaxia', trim: '#d9c2ff' }, cuerpo_dorsal_oro: { design: 'ribete', trim: '#ffc23c', gold: true },
	cuerpo_escudo_real: { design: 'corona', trim: '#ffc23c', gold: true },
	pant_equipo: { color: null }, pant_negro: { color: '#17171f' }, pant_blanco: { color: '#f4f4f8' }, pant_marino: { color: '#14284f' }, pant_morado: { color: '#6a34d6', glow: '#b07cff' }, pant_dorado: { color: '#d9a21c', glow: '#ffe08a' },
	bot_rojas: { color: '#d9302c', sole: '#ffffff' }, bot_azules: { color: '#2a62e8', sole: '#ffffff' }, bot_blancas: { color: '#f4f4f8', sole: '#9a9aa8' },
	bot_negras: { color: '#16161e', sole: '#3a3a48', glow: '#b04cff' }, bot_neon: { color: '#1fb8d8', sole: '#ffffff', glow: '#3fe0ff' }, bot_doradas: { color: '#f4efe4', sole: '#d9a21c', glow: '#ffd36a' },
	// Expresiones
	cara_sonrisa_cosida: { face: 'alegre' }, cara_botones_curiosos: { face: 'curioso' }, cara_ceno_de_capitan: { face: 'enfadado' }, cara_dormido: { face: 'dormido' }, cara_lengua_fuera: { face: 'lengua' },
	cara_guino: { face: 'guino' }, cara_corazones: { face: 'corazones' }, cara_llorando: { face: 'llorando' }, cara_boca_de_cremallera: { face: 'poker' }, cara_picaro: { face: 'picaro' },
	cara_fiero: { face: 'fiero' }, cara_estrellas_en_los_ojos: { face: 'estrellas' }, cara_lagrima_de_alegria: { face: 'risa' },
	// Alas, auras, estelas, balones, goles, celebraciones, escudos
	acc_alas_blancas: { wings: 'angel' }, acc_alas_azules: { wings: 'energia' }, acc_alas_doradas: { wings: 'oro' }, acc_alas_moradas: { wings: 'nebulosa' }, acc_alas_rojas: { wings: 'brasa' },
	aura_aro_azul: { aura: 'aro', color: '#3fb8ff' }, aura_aro_rosa: { aura: 'aro', color: '#ff4fa3' }, aura_llamas: { aura: 'llamas', color: '#ff7a1e' }, aura_escarcha: { aura: 'llamas', color: '#59c8ff' },
	aura_orbe_morado: { aura: 'orbes', color: '#a05cff' }, aura_orbe_dorado: { aura: 'orbes', color: '#ffc23c' }, aura_cristales: { aura: 'cristales', color: '#b07cff' }, aura_rayos: { aura: 'rayos', color: '#c9a0ff' },
	efx_confeti_de_retales: { trail: 'confeti' }, efx_pelusa: { trail: 'pelusa' }, efx_burbujas: { trail: 'burbujas' }, efx_botones_saltarines: { trail: 'botones' }, efx_estrellas: { trail: 'estrellas' },
	efx_cometa: { trail: 'cometa' }, efx_fuegos_de_fieltro: { trail: 'fuego' }, efx_anillos: { trail: 'anillos' },
	bal_trapo: { ball: 'trapo' }, bal_neon: { ball: 'neon' }, bal_corona: { ball: 'corona' }, bal_galaxia: { ball: 'galaxia' }, bal_oro: { ball: 'oro' },
	ras_estandar: { rastro: 'humo', color: '#fff3dc' }, ras_fuego: { rastro: 'fuego', color: '#ff8a1e' }, ras_cometa: { rastro: 'cometa', color: '#59c8ff' }, ras_anillos: { rastro: 'anillos', color: '#b07cff' }, ras_estrellas: { rastro: 'estrellas', color: '#ffd36a' },
	gol_confeti: { gol: 'confeti' }, gol_fuegos: { gol: 'fuegos' }, gol_rayos: { gol: 'rayos' }, gol_corona: { gol: 'corona' },
	emo_gg: { emote: 'gg' }, emo_pulgar: { emote: 'pulgar' }, emo_estrella: { emote: 'estrella' }, emo_fuego: { emote: 'fuego' }, emo_corona: { emote: 'corona' },
	emb_estrella_oro: { shield: 'estrella', c1: '#ffc23c', c2: '#b87a10' }, emb_estrella_azul: { shield: 'estrella', c1: '#59a8ff', c2: '#1c4aa8' }, emb_balon: { shield: 'balon', c1: '#e8eeff', c2: '#3a4a8a' },
	emb_corona_violeta: { shield: 'corona', c1: '#b07cff', c2: '#5a2ab0' }, emb_rayo: { shield: 'rayo', c1: '#ffe14d', c2: '#c8601c' }, emb_corona_oro: { shield: 'corona', c1: '#ffc23c', c2: '#b87a10' },
};

// ── Objetos de la lámina «Objetos y recompensas»: cofres, trofeos y medallas de división ───────────────
const CHEST_ICON = { Madera: '#B0773A', Plata: '#C9D2E6', Oro: '#FFC23C', Violeta: '#8A4DFF' };
const CUPS = {
	oro: { label: 'Copa de Oro', c1: '#ffe27a', c2: '#c8860a' },
	plata: { label: 'Copa de Plata', c1: '#e8f2ff', c2: '#6a86b8' },
	morada: { label: 'Copa Invicta', c1: '#d9b0ff', c2: '#6a34d6' },
};
