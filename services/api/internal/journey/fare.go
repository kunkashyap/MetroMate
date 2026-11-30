package journey

// CalculateFare returns the Delhi Metro fare in INR based on number of stops travelled.
// Fare slabs are based on DMRC's publicly known distance-based fare structure.
// All values are labelled as "estimated" for the demo dataset.
//
// Official DMRC fare slabs (approximate, as of 2024):
//
//	0–2  km  → ₹10
//	2–5  km  → ₹20
//	5–12 km  → ₹30
//	12–21km  → ₹40
//	21–32km  → ₹50
//	>32  km  → ₹60
//
// We approximate distance by stops, assuming ~1.5 km per stop average.
func CalculateFare(totalStops int, totalTransfers int) int {
	// Estimate distance: ~1.5 km per stop, add 0.5 km per transfer (walking between platforms)
	estimatedKm := float64(totalStops)*1.5 + float64(totalTransfers)*0.5

	switch {
	case estimatedKm <= 2:
		return 10
	case estimatedKm <= 5:
		return 20
	case estimatedKm <= 12:
		return 30
	case estimatedKm <= 21:
		return 40
	case estimatedKm <= 32:
		return 50
	default:
		return 60
	}
}
