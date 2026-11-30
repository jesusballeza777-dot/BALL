// ═══════════════════════════════════════════════════════════════════════════
// Música sintetizada (sin archivos): tema del menú, tema del partido y su variante de «Recta final».
// Secuenciador con planificación anticipada (WebAudio) por el canal de música; volumen en Ajustes.
// ═══════════════════════════════════════════════════════════════════════════
const Music = {
	track: null, step: 0, nextT: 0, timer: 0, intense: false,
	// Progresiones (grados en semitonos sobre la tónica) y melodías pentatónicas de 16 pasos (null = silencio).
	TRACKS: {
		menu: { bpm: 96, root: 55, chords: [[0, 4, 7], [-3, 0, 4], [5, 9, 12], [7, 11, 14]], mel: [12, null, 16, null, 19, 16, null, 14, 12, null, 9, null, 7, 9, null, null], drums: 'suave' },
		match: { bpm: 124, root: 57, chords: [[0, 4, 7], [7, 11, 14], [9, 12, 16], [5, 9, 12]], mel: [12, 14, 16, null, 19, null, 16, 14, 12, null, 16, 19, 21, null, 19, 16], drums: 'fiesta' },
	},
	midi(n) { return 440 * Math.pow(2, (n - 69) / 12); },
	play(name) {
		if (this.track === name) return;
		this.track = name; this.step = 0;
		if (!Sound.ctx) return; // arranca cuando haya audio (tras la primera pulsación)
		this.nextT = Sound.ctx.currentTime + 0.1;
		clearInterval(this.timer);
		this.timer = setInterval(() => this.schedule(), 60);
	},
	stop() { this.track = null; clearInterval(this.timer); },
	setIntense(on) { this.intense = !!on; },
	note(freq, t, dur, type, vol, slide) {
		const c = Sound.ctx, o = c.createOscillator(), g = c.createGain();
		o.type = type; o.frequency.setValueAtTime(freq, t);
		if (slide) o.frequency.exponentialRampToValueAtTime(Math.max(30, freq * slide), t + dur);
		g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(vol, t + 0.012); g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
		o.connect(g).connect(Sound.out('music')); o.start(t); o.stop(t + dur + 0.03);
	},
	hit(t, dur, vol, hp) {
		const c = Sound.ctx, n = Math.floor(c.sampleRate * dur), buf = c.createBuffer(1, n, c.sampleRate), d = buf.getChannelData(0);
		for (let i = 0; i < n; i++) d[i] = (Math.random() * 2 - 1) * (1 - i / n);
		const s = c.createBufferSource(), g = c.createGain(), f = c.createBiquadFilter();
		f.type = 'highpass'; f.frequency.value = hp; g.gain.value = vol; s.buffer = buf;
		s.connect(f).connect(g).connect(Sound.out('music')); s.start(t);
	},
	schedule() {
		const c = Sound.ctx;
		if (!c || !this.track || !Sound.on) { if (c) this.nextT = c.currentTime + 0.1; return; }
		const T = this.TRACKS[this.track], bpm = T.bpm * (this.intense ? 1.12 : 1), st = 60 / bpm / 4;
		if (this.nextT < c.currentTime - 0.2) this.nextT = c.currentTime + 0.05;
		while (this.nextT < c.currentTime + 0.25) {
			const i = this.step % 16, bar = Math.floor(this.step / 16) % T.chords.length, ch = T.chords[bar], t = this.nextT;
			// Bajo en tiempos 1 y 3 (y corcheas en la Recta final).
			if (i % 8 === 0 || (this.intense && i % 4 === 2)) this.note(this.midi(T.root - 12 + ch[0]), t, st * 3, 'triangle', 0.16);
			// Acordes en contratiempo (pulsación de fieltro).
			if (i % 4 === 2) for (const n of ch) this.note(this.midi(T.root + n), t, st * 1.6, 'square', 0.022);
			// Melodía.
			const m = T.mel[i];
			if (m !== null && (this.track === 'match' || bar % 2 === 0)) this.note(this.midi(T.root + m + (bar === 3 ? 2 : 0)), t, st * 1.8, 'triangle', 0.05);
			// Batería.
			if (T.drums === 'fiesta') {
				if (i % 4 === 0) this.note(150, t, 0.16, 'sine', 0.22, 0.3);
				if (i % 8 === 4) this.hit(t, 0.12, 0.09, 1200);
				if (i % 2 === 0 || this.intense) this.hit(t, 0.03, this.intense ? 0.05 : 0.035, 7000);
			} else if (i % 8 === 0) this.note(120, t, 0.2, 'sine', 0.12, 0.4);
			this.step++; this.nextT += st;
		}
	},
};
// Cuando el audio arranca (primera pulsación), suena la pista pendiente.
Sound.onReady = () => { const tr = Music.track; Music.track = null; if (tr) Music.play(tr); };
