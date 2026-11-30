package journey

import (
	"container/heap"
	"fmt"
	"math"

	"github.com/metromate/api/internal/models"
)

// Graph represents the metro network graph where nodes are station-line pairs.
type Graph struct {
	Nodes       map[string]*Node   // nodeID -> Node
	StationMap  map[string][]string // stationID -> slice of nodeIDs at this station
	Adjacency   map[string][]*Edge  // nodeID -> slice of outgoing Edges
}

// Node represents a station on a specific line.
type Node struct {
	ID          string
	StationID   string
	LineID      string
	StationName string
	LineName    string
	LineColor   string
	SequenceIdx int
}

// Edge represents a directed connection between two nodes.
type Edge struct {
	ToNodeID            string
	WeightMinutes       float64
	DistanceMeters      float64
	EdgeType            string // "rail", "transfer", "walking"
	AccessibilityStatus string // "accessible", "limited", "inaccessible", "unknown"
	Direction           string
}

// RoutePreference specifies user routing parameters.
type RoutePreference struct {
	Mode                string  // "fastest", "fewest_interchanges", "least_walking", "accessible"
	TransferPenalty     float64 // Additional cost penalty in minutes for an interchange
	WalkingMultiplier   float64 // Multiplier on walking distance/time
	StrictAccessibility bool    // If true, completely disallow inaccessible or unknown transfers
}

// DefaultPreferences returns standard preferences for a given mode.
func DefaultPreferences(mode string) RoutePreference {
	switch mode {
	case "fewest_interchanges":
		return RoutePreference{
			Mode:                mode,
			TransferPenalty:     15.0, // High penalty ensures algorithm prefers longer train ride over changing trains
			WalkingMultiplier:   1.0,
			StrictAccessibility: false,
		}
	case "least_walking":
		return RoutePreference{
			Mode:                mode,
			TransferPenalty:     8.0,
			WalkingMultiplier:   3.0, // Penalize walking heavy transfers
			StrictAccessibility: false,
		}
	case "accessible":
		return RoutePreference{
			Mode:                mode,
			TransferPenalty:     5.0,
			WalkingMultiplier:   1.0,
			StrictAccessibility: true,
		}
	case "fastest":
		fallthrough
	default:
		return RoutePreference{
			Mode:                "fastest",
			TransferPenalty:     4.0, // Realistic moderate transfer wait/walk
			WalkingMultiplier:   1.0,
			StrictAccessibility: false,
		}
	}
}

// NewGraph initializes an empty graph.
func NewGraph() *Graph {
	return &Graph{
		Nodes:      make(map[string]*Node),
		StationMap: make(map[string][]string),
		Adjacency:  make(map[string][]*Edge),
	}
}

// AddNode adds a station-line node to the graph.
func (g *Graph) AddNode(n *Node) {
	g.Nodes[n.ID] = n
	g.StationMap[n.StationID] = append(g.StationMap[n.StationID], n.ID)
	if _, exists := g.Adjacency[n.ID]; !exists {
		g.Adjacency[n.ID] = make([]*Edge, 0)
	}
}

// AddEdge adds a directed edge between nodes.
func (g *Graph) AddEdge(fromID string, edge *Edge) {
	g.Adjacency[fromID] = append(g.Adjacency[fromID], edge)
}

// Priority Queue item for Dijkstra
type pqItem struct {
	nodeID   string
	cost     float64
	minutes  float64
	transfers int
	index    int
}

type priorityQueue []*pqItem

func (pq priorityQueue) Len() int           { return len(pq) }
func (pq priorityQueue) Less(i, j int) bool { return pq[i].cost < pq[j].cost }
func (pq priorityQueue) Swap(i, j int) {
	pq[i], pq[j] = pq[j], pq[i]
	pq[i].index = i
	pq[j].index = j
}
func (pq *priorityQueue) Push(x interface{}) {
	n := len(*pq)
	item := x.(*pqItem)
	item.index = n
	*pq = append(*pq, item)
}
func (pq *priorityQueue) Pop() interface{} {
	old := *pq
	n := len(old)
	item := old[n-1]
	old[n-1] = nil
	item.index = -1
	*pq = old[0 : n-1]
	return item
}

// PlanRoute finds the optimal path between sourceStationID and destStationID.
func (g *Graph) PlanRoute(sourceStationID, destStationID string, pref RoutePreference) (*models.RouteResult, error) {
	if sourceStationID == "" || destStationID == "" {
		return nil, fmt.Errorf("source and destination station IDs are required")
	}

	if sourceStationID == destStationID {
		nodeIDs := g.StationMap[sourceStationID]
		stationName := "Same Station"
		if len(nodeIDs) > 0 && g.Nodes[nodeIDs[0]] != nil {
			stationName = g.Nodes[nodeIDs[0]].StationName
		}
		return &models.RouteResult{
			SourceStationID:      sourceStationID,
			DestinationStationID: destStationID,
			TotalMinutes:         0,
			TotalStops:           0,
			TotalTransfers:       0,
			Preference:           pref.Mode,
			Steps: []models.RouteStep{
				{
					Type:            "exit",
					FromStationID:   sourceStationID,
					FromStationName: stationName,
					ToStationID:     destStationID,
					ToStationName:   stationName,
					DurationMinutes: 0,
					IsTransfer:      false,
				},
			},
		}, nil
	}

	startNodeIDs := g.StationMap[sourceStationID]
	if len(startNodeIDs) == 0 {
		return nil, fmt.Errorf("source station has no active lines/nodes in network")
	}

	destNodeIDs := g.StationMap[destStationID]
	if len(destNodeIDs) == 0 {
		return nil, fmt.Errorf("destination station has no active lines/nodes in network")
	}

	destNodeSet := make(map[string]bool)
	for _, id := range destNodeIDs {
		destNodeSet[id] = true
	}

	// Cost maps
	dist := make(map[string]float64)
	timeMap := make(map[string]float64)
	transferCountMap := make(map[string]int)

	type parentInfo struct {
		fromNodeID string
		edge       *Edge
	}
	prev := make(map[string]parentInfo)

	for id := range g.Nodes {
		dist[id] = math.Inf(1)
		timeMap[id] = math.Inf(1)
		transferCountMap[id] = 0
	}

	pq := make(priorityQueue, 0)
	heap.Init(&pq)

	for _, startID := range startNodeIDs {
		dist[startID] = 0
		timeMap[startID] = 0
		transferCountMap[startID] = 0
		heap.Push(&pq, &pqItem{
			nodeID:   startID,
			cost:     0,
			minutes:  0,
			transfers: 0,
		})
	}

	var bestDestNodeID string

	for pq.Len() > 0 {
		curr := heap.Pop(&pq).(*pqItem)
		u := curr.nodeID

		if curr.cost > dist[u] {
			continue
		}

		if destNodeSet[u] {
			bestDestNodeID = u
			break
		}

		for _, edge := range g.Adjacency[u] {
			v := edge.ToNodeID

			// Accessibility restriction check
			if pref.StrictAccessibility && edge.EdgeType == "transfer" {
				if edge.AccessibilityStatus == "inaccessible" || edge.AccessibilityStatus == "unknown" {
					continue
				}
			}

			// Calculate edge cost based on preferences
			edgeCost := edge.WeightMinutes
			isTransfer := edge.EdgeType == "transfer"

			if isTransfer {
				edgeCost += pref.TransferPenalty
				if edge.DistanceMeters > 0 {
					edgeCost += (edge.DistanceMeters / 60.0) * (pref.WalkingMultiplier - 1.0)
				}
			}

			newCost := dist[u] + edgeCost
			if newCost < dist[v] {
				dist[v] = newCost
				timeMap[v] = timeMap[u] + edge.WeightMinutes
				newTransfers := transferCountMap[u]
				if isTransfer {
					newTransfers++
				}
				transferCountMap[v] = newTransfers

				prev[v] = parentInfo{
					fromNodeID: u,
					edge:       edge,
				}

				heap.Push(&pq, &pqItem{
					nodeID:    v,
					cost:      newCost,
					minutes:   timeMap[v],
					transfers: newTransfers,
				})
			}
		}
	}

	if bestDestNodeID == "" || math.IsInf(dist[bestDestNodeID], 1) {
		return nil, fmt.Errorf("no viable route found between selected stations")
	}

	// Reconstruct path
	type pathHop struct {
		fromNodeID string
		toNodeID   string
		edge       *Edge
	}

	var hops []pathHop
	currNodeID := bestDestNodeID
	for {
		p, exists := prev[currNodeID]
		if !exists {
			break
		}
		hops = append([]pathHop{{
			fromNodeID: p.fromNodeID,
			toNodeID:   currNodeID,
			edge:       p.edge,
		}}, hops...)
		currNodeID = p.fromNodeID
	}

	// Build user-friendly RouteSteps
	var steps []models.RouteStep
	totalStops := 0
	totalTransfers := 0

	for i := 0; i < len(hops); i++ {
		hop := hops[i]
		fromNode := g.Nodes[hop.fromNodeID]
		toNode := g.Nodes[hop.toNodeID]

		if hop.edge.EdgeType == "transfer" {
			totalTransfers++
			steps = append(steps, models.RouteStep{
				Type:            "transfer",
				FromStationID:   fromNode.StationID,
				FromStationName: fromNode.StationName,
				ToStationID:     toNode.StationID,
				ToStationName:   toNode.StationName,
				LineID:          toNode.LineID,
				LineName:        toNode.LineName,
				LineColor:       toNode.LineColor,
				DurationMinutes: hop.edge.WeightMinutes,
				IsTransfer:      true,
			})
		} else {
			// Rail edge (riding along a line)
			// Compress consecutive rail hops along same line
			railDuration := hop.edge.WeightMinutes
			stopsOnSegment := 1
			lastToNode := toNode
			direction := hop.edge.Direction

			for i+1 < len(hops) && hops[i+1].edge.EdgeType == "rail" && g.Nodes[hops[i+1].fromNodeID].LineID == fromNode.LineID {
				i++
				railDuration += hops[i].edge.WeightMinutes
				stopsOnSegment++
				lastToNode = g.Nodes[hops[i].toNodeID]
			}

			totalStops += stopsOnSegment

			stepType := "ride"
			if len(steps) == 0 {
				stepType = "board"
			}

			steps = append(steps, models.RouteStep{
				Type:            stepType,
				FromStationID:   fromNode.StationID,
				FromStationName: fromNode.StationName,
				ToStationID:     lastToNode.StationID,
				ToStationName:   lastToNode.StationName,
				LineID:          fromNode.LineID,
				LineName:        fromNode.LineName,
				LineColor:       fromNode.LineColor,
				Direction:       direction,
				DurationMinutes: math.Round(railDuration*10) / 10,
				StopsCount:      stopsOnSegment,
				IsTransfer:      false,
			})
		}
	}

	// Append arrival/exit step
	destNode := g.Nodes[bestDestNodeID]
	steps = append(steps, models.RouteStep{
		Type:            "exit",
		FromStationID:   destNode.StationID,
		FromStationName: destNode.StationName,
		ToStationID:     destNode.StationID,
		ToStationName:   destNode.StationName,
		DurationMinutes: 0,
		IsTransfer:      false,
	})

	fare := CalculateFare(totalStops, totalTransfers)

	return &models.RouteResult{
		SourceStationID:      sourceStationID,
		DestinationStationID: destStationID,
		TotalMinutes:         math.Round(timeMap[bestDestNodeID]*10) / 10,
		TotalStops:           totalStops,
		TotalTransfers:       totalTransfers,
		FareINR:              fare,
		Steps:                steps,
		Preference:           pref.Mode,
	}, nil
}
