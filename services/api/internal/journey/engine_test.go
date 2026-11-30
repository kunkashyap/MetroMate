package journey

import (
	"testing"
)

// setupTestGraph builds a test network:
// Line 1 (Yellow): S1 -> S2 -> S3 -> S4
// Line 2 (Blue):   S5 -> S2 -> S6
// S2 is an interchange station.
func setupTestGraph() *Graph {
	g := NewGraph()

	// S1: Station 1 on Yellow (Node N1)
	g.AddNode(&Node{ID: "N1", StationID: "S1", LineID: "L_YELLOW", StationName: "Station 1", LineName: "Yellow Line", LineColor: "#F4C430", SequenceIdx: 1})
	// S2: Station 2 on Yellow (Node N2_Y) and on Blue (Node N2_B)
	g.AddNode(&Node{ID: "N2_Y", StationID: "S2", LineID: "L_YELLOW", StationName: "Station 2", LineName: "Yellow Line", LineColor: "#F4C430", SequenceIdx: 2})
	g.AddNode(&Node{ID: "N2_B", StationID: "S2", LineID: "L_BLUE", StationName: "Station 2", LineName: "Blue Line", LineColor: "#2563EB", SequenceIdx: 2})
	// S3: Station 3 on Yellow (Node N3)
	g.AddNode(&Node{ID: "N3", StationID: "S3", LineID: "L_YELLOW", StationName: "Station 3", LineName: "Yellow Line", LineColor: "#F4C430", SequenceIdx: 3})
	// S4: Station 4 on Yellow (Node N4)
	g.AddNode(&Node{ID: "N4", StationID: "S4", LineID: "L_YELLOW", StationName: "Station 4", LineName: "Yellow Line", LineColor: "#F4C430", SequenceIdx: 4})

	// S5: Station 5 on Blue (Node N5)
	g.AddNode(&Node{ID: "N5", StationID: "S5", LineID: "L_BLUE", StationName: "Station 5", LineName: "Blue Line", LineColor: "#2563EB", SequenceIdx: 1})
	// S6: Station 6 on Blue (Node N6)
	g.AddNode(&Node{ID: "N6", StationID: "S6", LineID: "L_BLUE", StationName: "Station 6", LineName: "Blue Line", LineColor: "#2563EB", SequenceIdx: 3})

	// Rail edges on Yellow (bi-directional)
	addBiRail := func(n1, n2 string, mins float64) {
		g.AddEdge(n1, &Edge{ToNodeID: n2, WeightMinutes: mins, EdgeType: "rail", Direction: "Forward"})
		g.AddEdge(n2, &Edge{ToNodeID: n1, WeightMinutes: mins, EdgeType: "rail", Direction: "Backward"})
	}
	addBiRail("N1", "N2_Y", 3.0)
	addBiRail("N2_Y", "N3", 4.0)
	addBiRail("N3", "N4", 3.0)

	// Rail edges on Blue (bi-directional)
	addBiRail("N5", "N2_B", 5.0)
	addBiRail("N2_B", "N6", 4.0)

	// Transfer at S2 between Yellow and Blue (5 min, accessible)
	g.AddEdge("N2_Y", &Edge{ToNodeID: "N2_B", WeightMinutes: 5.0, DistanceMeters: 100, EdgeType: "transfer", AccessibilityStatus: "accessible"})
	g.AddEdge("N2_B", &Edge{ToNodeID: "N2_Y", WeightMinutes: 5.0, DistanceMeters: 100, EdgeType: "transfer", AccessibilityStatus: "accessible"})

	return g
}

func TestSameStationRoute(t *testing.T) {
	g := setupTestGraph()
	pref := DefaultPreferences("fastest")

	res, err := g.PlanRoute("S1", "S1", pref)
	if err != nil {
		t.Fatalf("expected no error for same station, got: %v", err)
	}
	if res.TotalMinutes != 0 {
		t.Errorf("expected 0 minutes, got %f", res.TotalMinutes)
	}
	if res.TotalTransfers != 0 {
		t.Errorf("expected 0 transfers, got %d", res.TotalTransfers)
	}
}

func TestSingleLineDirectRoute(t *testing.T) {
	g := setupTestGraph()
	pref := DefaultPreferences("fastest")

	// Route from S1 to S4 on Yellow: S1 -> S2 -> S3 -> S4 = 3 + 4 + 3 = 10 min
	res, err := g.PlanRoute("S1", "S4", pref)
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if res.TotalMinutes != 10.0 {
		t.Errorf("expected 10.0 minutes, got %f", res.TotalMinutes)
	}
	if res.TotalTransfers != 0 {
		t.Errorf("expected 0 transfers, got %d", res.TotalTransfers)
	}
	if res.TotalStops != 3 {
		t.Errorf("expected 3 stops, got %d", res.TotalStops)
	}
}

func TestInterchangeRoute(t *testing.T) {
	g := setupTestGraph()
	pref := DefaultPreferences("fastest")

	// S5 (Blue) -> S2 (transfer Blue to Yellow) -> S3 (Yellow)
	// S5 -> S2_B (5 min) + Transfer S2_B->S2_Y (5 min) + S2_Y->S3 (4 min) = 14 min
	res, err := g.PlanRoute("S5", "S3", pref)
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if res.TotalTransfers != 1 {
		t.Errorf("expected 1 transfer, got %d", res.TotalTransfers)
	}
	if res.TotalMinutes != 14.0 {
		t.Errorf("expected 14.0 minutes, got %f", res.TotalMinutes)
	}
}

func TestUnreachableStation(t *testing.T) {
	g := setupTestGraph()
	// Add disconnected station S7
	g.AddNode(&Node{ID: "N7", StationID: "S7", LineID: "L_ORANGE", StationName: "Isolated Station", LineName: "Orange", LineColor: "#EA580C"})

	pref := DefaultPreferences("fastest")
	_, err := g.PlanRoute("S1", "S7", pref)
	if err == nil {
		t.Fatal("expected error for unreachable station, got nil")
	}
}

func TestAccessibilityFiltering(t *testing.T) {
	g := setupTestGraph()

	// Make transfer inaccessible
	for _, edge := range g.Adjacency["N2_Y"] {
		if edge.EdgeType == "transfer" {
			edge.AccessibilityStatus = "inaccessible"
		}
	}
	for _, edge := range g.Adjacency["N2_B"] {
		if edge.EdgeType == "transfer" {
			edge.AccessibilityStatus = "inaccessible"
		}
	}

	strictPref := RoutePreference{
		Mode:                "accessible",
		TransferPenalty:     5.0,
		WalkingMultiplier:   1.0,
		StrictAccessibility: true,
	}

	_, err := g.PlanRoute("S1", "S6", strictPref)
	if err == nil {
		t.Fatal("expected error when route requires inaccessible transfer, got nil")
	}
}
