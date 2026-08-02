package main

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log"
	"net"
	"net/http"
	"os"
	"os/exec"
	"os/signal"
	"path/filepath"
	"runtime"
	"strconv"
	"strings"
	"syscall"
	"time"
)

const agentVersion = "0.2.0"

type Config struct {
	ControlCenterURL         string `json:"controlCenterUrl"`
	RegistrationToken        string `json:"registrationToken"`
	HeartbeatIntervalSeconds int    `json:"heartbeatIntervalSeconds"`
	InventoryIntervalSeconds int    `json:"inventoryIntervalSeconds"`
	VerifyTLS                bool   `json:"verifyTls"`
	Hostname                 string `json:"hostname"`
	Profile                  string `json:"profile"`
	VirtualizationType       string `json:"virtualizationType"`
}

type Credential struct {
	NodeID       string `json:"nodeId"`
	ResourceCode string `json:"resourceCode"`
	AgentToken   string `json:"agentToken"`
}

type RegisterRequest struct {
	Hostname           string `json:"hostname"`
	OSName             string `json:"osName"`
	OSVersion          string `json:"osVersion"`
	Architecture       string `json:"architecture"`
	AgentVersion       string `json:"agentVersion"`
	PrimaryIP          string `json:"primaryIp"`
	VirtualizationType string `json:"virtualizationType"`
	Profile            string `json:"profile"`
	KernelVersion      string `json:"kernelVersion"`
	DockerVersion      string `json:"dockerVersion"`
	ComposeVersion     string `json:"composeVersion"`
}

type RegisterResponse struct {
	NodeID                   string `json:"nodeId"`
	ResourceCode             string `json:"resourceCode"`
	AgentToken               string `json:"agentToken"`
	HeartbeatIntervalSeconds int    `json:"heartbeatIntervalSeconds"`
}

type Heartbeat struct {
	RecordedAt       time.Time `json:"recordedAt"`
	UptimeSeconds    int64     `json:"uptimeSeconds"`
	CPUPercent       float64   `json:"cpuPercent"`
	MemoryUsedBytes  int64     `json:"memoryUsedBytes"`
	MemoryTotalBytes int64     `json:"memoryTotalBytes"`
	DiskUsedBytes    int64     `json:"diskUsedBytes"`
	DiskTotalBytes   int64     `json:"diskTotalBytes"`
}

func main() {
	log.SetFlags(log.LstdFlags | log.LUTC)

	cfg, err := loadConfig("/etc/atlas-agent/config.json")
	if err != nil {
		log.Fatalf("load config: %v", err)
	}

	if cfg.ControlCenterURL == "" {
		log.Fatal("controlCenterUrl is required")
	}

	client := &http.Client{Timeout: 20 * time.Second}

	credPath := "/var/lib/atlas-agent/credential.json"
	credential, err := loadCredential(credPath)
	if errors.Is(err, os.ErrNotExist) {
		credential, err = register(client, cfg)
		if err != nil {
			log.Fatalf("register agent: %v", err)
		}
		if err := saveCredential(credPath, credential); err != nil {
			log.Fatalf("save credential: %v", err)
		}
		log.Printf("registered as %s (%s)", credential.ResourceCode, credential.NodeID)
	} else if err != nil {
		log.Fatalf("load credential: %v", err)
	}

	heartbeatEvery := time.Duration(max(cfg.HeartbeatIntervalSeconds, 15)) * time.Second
	ticker := time.NewTicker(heartbeatEvery)
	defer ticker.Stop()

	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGTERM, syscall.SIGINT)
	defer stop()

	sendHeartbeat(client, cfg, credential)

	for {
		select {
		case <-ctx.Done():
			log.Print("agent stopping")
			return
		case <-ticker.C:
			sendHeartbeat(client, cfg, credential)
		}
	}
}

func loadConfig(path string) (Config, error) {
	var cfg Config
	raw, err := os.ReadFile(path)
	if err != nil {
		return cfg, err
	}
	if err := json.Unmarshal(raw, &cfg); err != nil {
		return cfg, err
	}
	return cfg, nil
}

func loadCredential(path string) (Credential, error) {
	var c Credential
	raw, err := os.ReadFile(path)
	if err != nil {
		return c, err
	}
	if err := json.Unmarshal(raw, &c); err != nil {
		return c, err
	}
	return c, nil
}

func saveCredential(path string, c Credential) error {
	if err := os.MkdirAll(filepath.Dir(path), 0750); err != nil {
		return err
	}
	raw, err := json.MarshalIndent(c, "", "  ")
	if err != nil {
		return err
	}
	return os.WriteFile(path, raw, 0600)
}

func register(client *http.Client, cfg Config) (Credential, error) {
	var credential Credential

	osName, osVersion := readOSRelease()
	req := RegisterRequest{
		Hostname:           cfg.Hostname,
		OSName:             osName,
		OSVersion:          osVersion,
		Architecture:       runtime.GOARCH,
		AgentVersion:       agentVersion,
		PrimaryIP:          primaryIP(),
		VirtualizationType: cfg.VirtualizationType,
		Profile:            cfg.Profile,
		KernelVersion:      commandOutput("uname", "-r"),
		DockerVersion:      commandOutput("docker", "version", "--format", "{{.Server.Version}}"),
		ComposeVersion:     commandOutput("docker", "compose", "version", "--short"),
	}

	var response RegisterResponse
	if err := postJSON(
		client,
		strings.TrimRight(cfg.ControlCenterURL, "/")+"/api/v1/agents/register",
		cfg.RegistrationToken,
		req,
		&response,
	); err != nil {
		return credential, err
	}

	credential = Credential{
		NodeID:       response.NodeID,
		ResourceCode: response.ResourceCode,
		AgentToken:   response.AgentToken,
	}
	return credential, nil
}

func sendHeartbeat(client *http.Client, cfg Config, c Credential) {
	hb, err := collectHeartbeat()
	if err != nil {
		log.Printf("collect heartbeat: %v", err)
		return
	}

	url := fmt.Sprintf(
		"%s/api/v1/agents/%s/heartbeat",
		strings.TrimRight(cfg.ControlCenterURL, "/"),
		c.NodeID,
	)

	if err := postJSON(client, url, c.AgentToken, hb, nil); err != nil {
		log.Printf("send heartbeat: %v", err)
		return
	}

	log.Printf("heartbeat sent for %s", c.ResourceCode)
}

func postJSON(client *http.Client, url, token string, body any, out any) error {
	raw, err := json.Marshal(body)
	if err != nil {
		return err
	}

	req, err := http.NewRequest(http.MethodPost, url, bytes.NewReader(raw))
	if err != nil {
		return err
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer "+token)

	resp, err := client.Do(req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()

	responseBody, _ := io.ReadAll(io.LimitReader(resp.Body, 1<<20))
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		return fmt.Errorf("HTTP %d: %s", resp.StatusCode, strings.TrimSpace(string(responseBody)))
	}

	if out != nil && len(responseBody) > 0 {
		if err := json.Unmarshal(responseBody, out); err != nil {
			return err
		}
	}
	return nil
}

func collectHeartbeat() (Heartbeat, error) {
	memTotal, memAvailable, err := readMemInfo()
	if err != nil {
		return Heartbeat{}, err
	}

	diskTotal, diskAvailable, err := readDisk("/")
	if err != nil {
		return Heartbeat{}, err
	}

	uptime, err := readUptime()
	if err != nil {
		return Heartbeat{}, err
	}

	return Heartbeat{
		RecordedAt:       time.Now().UTC(),
		UptimeSeconds:    uptime,
		CPUPercent:       0,
		MemoryUsedBytes:  memTotal - memAvailable,
		MemoryTotalBytes: memTotal,
		DiskUsedBytes:    diskTotal - diskAvailable,
		DiskTotalBytes:   diskTotal,
	}, nil
}

func readOSRelease() (string, string) {
	raw, err := os.ReadFile("/etc/os-release")
	if err != nil {
		return runtime.GOOS, ""
	}

	values := map[string]string{}
	for _, line := range strings.Split(string(raw), "\n") {
		key, value, found := strings.Cut(line, "=")
		if found {
			values[key] = strings.Trim(value, `"`)
		}
	}
	return values["NAME"], values["VERSION_ID"]
}

func primaryIP() string {
	conn, err := net.Dial("udp", "8.8.8.8:80")
	if err != nil {
		return ""
	}
	defer conn.Close()

	if address, ok := conn.LocalAddr().(*net.UDPAddr); ok {
		return address.IP.String()
	}
	return ""
}

func commandOutput(name string, args ...string) string {
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	output, err := exec.CommandContext(ctx, name, args...).Output()
	if err != nil {
		return ""
	}
	return strings.TrimSpace(string(output))
}

func readMemInfo() (int64, int64, error) {
	raw, err := os.ReadFile("/proc/meminfo")
	if err != nil {
		return 0, 0, err
	}

	var total, available int64
	for _, line := range strings.Split(string(raw), "\n") {
		fields := strings.Fields(line)
		if len(fields) < 2 {
			continue
		}
		value, err := strconv.ParseInt(fields[1], 10, 64)
		if err != nil {
			continue
		}
		switch strings.TrimSuffix(fields[0], ":") {
		case "MemTotal":
			total = value * 1024
		case "MemAvailable":
			available = value * 1024
		}
	}
	if total == 0 {
		return 0, 0, errors.New("MemTotal not found")
	}
	return total, available, nil
}

func readDisk(path string) (int64, int64, error) {
	var stat syscall.Statfs_t
	if err := syscall.Statfs(path, &stat); err != nil {
		return 0, 0, err
	}
	total := int64(stat.Blocks) * int64(stat.Bsize)
	available := int64(stat.Bavail) * int64(stat.Bsize)
	return total, available, nil
}

func readUptime() (int64, error) {
	raw, err := os.ReadFile("/proc/uptime")
	if err != nil {
		return 0, err
	}
	fields := strings.Fields(string(raw))
	if len(fields) == 0 {
		return 0, errors.New("invalid /proc/uptime")
	}
	value, err := strconv.ParseFloat(fields[0], 64)
	return int64(value), err
}

func max(a, b int) int {
	if a > b {
		return a
	}
	return b
}
