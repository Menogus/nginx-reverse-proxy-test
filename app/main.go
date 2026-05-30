package main

import (
	"fmt"
	"net/http"
	"os"
	"strings"
)

func handler(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "text/plain; charset=utf-8")

	fmt.Fprintln(w, "=== X-Forwarded-For Header ===")

	if xff := r.Header.Get("X-Forwarded-For"); xff != "" {
		ips := strings.Split(xff, ",")
		fmt.Fprintf(w, "IP count in chain: %d\n", len(ips))
		for i, ip := range ips {
			fmt.Fprintf(w, "  [%d] %s\n", i+1, strings.TrimSpace(ip))
		}
	} else {
		fmt.Fprintln(w, "Header is empty (direct request to app)")
	}

	fmt.Fprintln(w)
	fmt.Fprintln(w, "=== Connection Info ===")
	fmt.Fprintf(w, "RemoteAddr: %s\n", r.RemoteAddr)
	fmt.Fprintf(w, "Host: %s\n", r.Host)

	fmt.Fprintln(w)
	fmt.Fprintln(w, "=== All Request Headers ===")
	for name, values := range r.Header {
		for _, value := range values {
			fmt.Fprintf(w, "%s: %s\n", name, value)
		}
	}
}

func main() {
	port := os.Getenv("APP_PORT")
	if port == "" {
		port = "8080"
	}

	fmt.Printf("App started on port %s\n", port)
	if err := http.ListenAndServe(":"+port, http.HandlerFunc(handler)); err != nil {
		fmt.Fprintf(os.Stderr, "Start error: %v\n", err)
		os.Exit(1)
	}
}
