// Arranque: perfil guardado, ajustes y bucle principal. Se expone el juego para pruebas y depuración.
Profile.load();
window.__tb = Game;
window.__mk = (fig, team) => { const m = makeFigura({ team: team || "A", isBot: false }); dressFigura(m, { fig, equip: Object.assign({}, DEFAULT_EQUIP, { personaje: "fig_" + fig.id }), number: 7, club: "TRAPO" }); return m; }; // pruebas: construye una figura suelta
Game.dbg = { get HL() { return HL; }, get HW() { return HW; }, mouthOf, C, THREE, Profile, Music, Showcase, Snap, FIGS, ROSTER, DEFAULT_EQUIP, CATALOG, figOf };
Game.init();
