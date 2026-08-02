package main

import (
	"encoding/json"
	"fmt"
	"os"
	"runtime"
	"time"
)

type Inventory struct {
	Hostname  string    `json:"hostname"`
	OS        string    `json:"os"`
	Arch      string    `json:"arch"`
	Timestamp time.Time `json:"timestamp"`
}

func main() {
	hostname, err := os.Hostname()
	if err != nil {
		fmt.Fprintf(os.Stderr, "hostname: %v\n", err)
		os.Exit(1)
	}

	inventory := Inventory{
		Hostname:  hostname,
		OS:        runtime.GOOS,
		Arch:      runtime.GOARCH,
		Timestamp: time.Now().UTC(),
	}

	output, err := json.MarshalIndent(inventory, "", "  ")
	if err != nil {
		fmt.Fprintf(os.Stderr, "marshal inventory: %v\n", err)
		os.Exit(1)
	}

	fmt.Println(string(output))
}
