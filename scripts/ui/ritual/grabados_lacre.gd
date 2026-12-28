extends RefCounted
## Matrices del códice. Coordenadas centradas en el campo interior del lacre (40 px).
## Cada pareja contiene el contorno y las zonas de talla profunda.
const MATRICES := {
	# Cirio extinguido, muralla, cráneo, ojo del abismo y carta consagrada.
	"AC_MARTIR": [
		"M-14 12Q0 18 14 12M-7 13V-3Q-2 0 6 -3V14M0 -2V-6Q-8 -11 2 -14Q7 -16 4 -19M-3 1V8M3 0V4",
		"M-8 -4Q-2 -1 7 -5V3Q4 7 3 2L-1 3Q-3 13 -5 5L-8 4Z"],
	"AC_BASTION": [
		"M-14 -11V-4L-11 -2L-13 12H13L11 -2L14 -4V-11H9V-6H3V-13H-3V-6H-9V-11ZM-11 0H11M-6 0V5M6 0V5M-12 6H-5M5 6H12",
		"M-3 12V7Q0 1 3 7V12Z"],
	"AC_VERDUGO": [
		"M-12 0C-17 -20 17 -20 12 0L10 5L5 6L4 13H-4L-5 6L-10 5ZM-2 9V14M2 9V14M-15 4L-8 13M15 4L8 13",
		"M-10 -4Q-5 -5 -2 -2Q-4 4 -9 1ZM10 -4Q5 -5 2 -2Q4 4 9 1ZM0 1L-2 5H2Z"],
	"AC_DESCENSO": [
		"M-18 0Q0 -16 18 0Q0 16 -18 0ZM-6 0A6 6 0 1 0 6 0A6 6 0 1 0 -6 0M0 -11V-18M-6 -10L-9 -15M6 -10L9 -15M-13 -7L-16 -10M13 -7L16 -10M-6 10L-8 14M6 10L8 14",
		"M0 -5L2 0L0 5L-2 0ZM0 9Q-7 19 0 19Q6 19 0 9"],
	"AC_DEVOTO": [
		"M-10 -5V14H10V-5M-6 -8H6M0 -13V-19M-6 -12L-9 -16M6 -12L9 -16M-11 -8L-15 -11M11 -8L15 -11",
		"M0 -6L2 1L8 3L2 5L0 12L-2 5L-8 3L-2 1Z"],
	# Escudo intacto, espada clavada, huella de sabueso.
	"AV_PERFECTO": [
		"M0 -15Q6 -9 14 -10C14 3 10 10 0 17C-10 10 -14 3 -14 -10Q-6 -9 0 -15ZM-10 -6Q-9 5 0 12Q9 5 10 -6",
		"M0 -10L2 -3L7 -1L2 1L0 8L-2 1L-7 -1L-2 -3Z"],
	"AV_PALIDO": [
		"M0 -17V-7M-9 -9L-7 -6H7L9 -9M-3 -5V7L0 14L3 7V-5M-12 10L-6 8M12 10L6 8M-8 14L-3 13M8 14L3 13",
		"M0 -19L3 -16L0 -13L-3 -16ZM-8 -7H8V-4H-8Z"],
	"AV_JAURIA": [
		"M-16 -7L-14 -4M-7 -16L-6 -13M7 -16L6 -13M16 -7L14 -4",
		"M-10 9Q0 -10 10 9Q13 17 0 13Q-13 17 -10 9M-9 -9C-9 -14 -2 -12 -2 -4Q-6 3 -9 -9M9 -9C9 -14 2 -12 2 -4Q6 3 9 -9M-16 -1Q-15 -6 -10 0Q-8 8 -16 -1M16 -1Q15 -6 10 0Q8 8 16 -1"],
	# Hoz, campo en barbecho, espiga.
	"AV_COSECHA": [
		"M-6 6L-13 12M-11 3L-4 10",
		"M-9 4C-21 -12 6 -24 16 -5C4 -15 -13 -6 -6 2L-3 6L-12 14L-15 11Z"],
	"AV_SEGADOR": [
		"M-17 3Q-2 -2 17 3M-14 9L-7 4M-8 14L-3 5M0 17V5M8 14L3 5M14 9L7 4M-7 -4A7 7 0 0 1 7 -4M0 -14V-18M-10 -10L-13 -13M10 -10L13 -13",
		"M-14 -4H-9V-2H-14ZM9 -4H14V-2H9Z"],
	"AV_ESPIGA": [
		"M-3 18Q2 4 0 -10M-10 -4L-12 -11M10 -4L12 -11M-6 -9L-7 -16M6 -9L7 -16",
		"M0 -7Q-5 -12 0 -19Q5 -12 0 -7M0 0Q-7 -1 -8 -10Q-1 -7 0 0M0 0Q7 -1 8 -10Q1 -7 0 0M0 7Q-10 6 -12 -4Q-4 -2 0 7M0 7Q10 6 12 -4Q4 -2 0 7M-1 13Q-10 13 -14 4Q-4 5 -1 13M-1 13Q10 13 14 4Q4 5 -1 13"],
	# Aguja, vidriera, boca cosida y cruceta de marioneta rota.
	"AV_COSTURA": [
		"M8 -10C-10 -22 -20 3 -8 4S-1 -15 -15 -8M-2 11Q4 18 13 10",
		"M-13 15L6 -13C12 -20 16 -13 11 -9ZM7 -9L11 -13L8 -12Z"],
	"AV_VIDRIO": [
		"M-11 12V-2Q-10 -10 0 -17Q10 -10 11 -2V12ZM-14 13H14M0 -11V-6L-4 -2L3 2L-1 6V12M-10 0L-4 -2M3 2L10 -4",
		"M-7 -4L-6 -8L-2 -11L-3 -6ZM5 6L9 2V10Z"],
	"AV_LENGUA": [
		"M-17 -4Q-6 -13 0 -9Q6 -13 17 -4Q13 2 9 3M-17 -4Q-13 2 -9 3M-16 -4H16M-12 -7L-10 -1M10 -7L12 -1M-5 -8L-3 -1M3 -8L5 -1",
		"M-7 -2H7C10 17 -4 21 -8 9Q-5 12 -2 8Z"],
	"AV_TESTIGO": [
		"M-12 -5V2L-15 6M12 -5V4L15 2M0 -6V-1L3 2M-10 14L-12 11M10 14L12 8M-1 17V9L-4 7",
		"M-15 -10L0 -8L15 -10V-6L0 -4L-15 -6ZM-2 -18H2V-7H-2Z"],
	"AV_CAPITAN": [
		"M-13 11L10 -12M13 11L-10 -12M-13 4L-5 12M13 4L5 12",
		"M-14 -13L-7 -10L8 7L-10 -6ZM14 -13L7 -10L-8 7L10 -6Z"],
	"AV_JUEZ": [
		"M0 -15V13M-7 14H7M-12 -5L12 -9M-11 -5L-16 4H-6ZM11 -9L6 0H16Z",
		"M-17 4Q-11 14 -5 4ZM5 0Q11 10 17 0ZM0 -18L3 -14L0 -10L-3 -14Z"],
	"AV_VALS": [
		"M-10 -12Q-4 -5 4 -8L10 -14M-6 -9L7 0M5 -8L-5 -1M-4 0Q0 2 6 0M-9 14L-4 10M9 14L6 11",
		"M-6 0Q2 4 7 0L4 12L0 17L-4 14Z"],
	"AV_CORO": [
		"M-14 -4Q-7 -9 0 -5Q7 -9 14 -4L10 8L0 15L-10 8ZM-4 7H4",
		"M-10 -1L-2 1Q-7 6 -10 -1M10 -1L2 1Q7 6 10 -1M-16 -7L-14 -11L-12 -8ZM-12 -11L-9 -15L-7 -11ZM-7 -12L-5 -18L-3 -12ZM-2 -12L0 -19L2 -12ZM3 -12L5 -18L7 -12ZM7 -11L9 -15L12 -11ZM12 -8L14 -11L16 -7Z"]
}
static var cache := {}

static func textura(id: String) -> Texture2D:
	if not MATRICES.has(id): return null
	if cache.has(id): return cache[id]
	var trazos: Array = MATRICES[id]
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="44" height="44" viewBox="-22 -22 44 44"><path d="%s" fill="none" stroke="white" stroke-width="2.05" stroke-linejoin="round" stroke-linecap="round"/><path d="%s" fill="white" fill-rule="evenodd"/></svg>' % trazos
	var imagen := Image.new()
	if imagen.load_svg_from_string(svg, 3.) != OK: return null
	imagen.generate_mipmaps()
	cache[id] = ImageTexture.create_from_image(imagen)
	return cache[id]
