const phoneGuide = document.querySelector("#phone-guide");
const dismissGuide = document.querySelector("#phone-guide-dismiss");
const portraitTouch = matchMedia("(pointer: coarse) and (orientation: portrait)");
let portraitAllowed = false;

function updatePhoneGuide() {
	const showGuide = portraitTouch.matches && !portraitAllowed;
	if (showGuide && phoneGuide.hidden) {
		phoneGuide.hidden = false;
		dismissGuide.focus({ preventScroll: true });
	} else if (!showGuide && !phoneGuide.hidden) {
		phoneGuide.hidden = true;
		document.querySelector("#canvas").focus({ preventScroll: true });
	}
}

portraitTouch.addEventListener("change", updatePhoneGuide);
dismissGuide.addEventListener("click", () => {
	portraitAllowed = true;
	updatePhoneGuide();
});
updatePhoneGuide();
