// Arranque: perfil guardado, ajustes y bucle principal. Se expone el juego para pruebas y depuración.
Profile.load();
window.__tb = Game;
Game.dbg = { get HL() { return HL; }, get HW() { return HW; }, mouthOf, C, Profile, Music, Showcase, Snap, FIGS, ROSTER, DEFAULT_EQUIP, CATALOG, figOf };
Game.init();
