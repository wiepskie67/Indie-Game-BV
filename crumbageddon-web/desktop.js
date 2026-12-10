(() => {
	const desktop = matchMedia("(hover: hover) and (pointer: fine)");
	const canvas = document.getElementById("canvas");
	const fullscreen = document.getElementById("fullscreen");

	// Keep the full CSS viewport while limiting the GPU's backing buffer on high-DPI monitors.
	const pixelBudget = 2560 * 1440;
	window.crumbageddonPixelRatio = () => {
		const ratio = window.devicePixelRatio || 1;
		const area = Math.max(1, window.innerWidth * window.innerHeight);
		return desktop.matches ? Math.min(ratio, Math.sqrt(pixelBudget / area)) : ratio;
	};

	fullscreen.addEventListener("click", async () => {
		try {
			await canvas.requestFullscreen();
		} catch {
			fullscreen.hidden = true;
		} finally {
			canvas.focus({ preventScroll: true });
		}
	});

	canvas.addEventListener("contextmenu", event => event.preventDefault());
})();
