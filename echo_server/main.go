package main

import (
	"log"
	"net/http"
	"os"

	"github.com/gorilla/websocket"
)

var upgrader = websocket.Upgrader{
	CheckOrigin: func(r *http.Request) bool { return true },
}

func main() {
	http.HandleFunc("/echo", func(w http.ResponseWriter, r *http.Request) {
		conn, err := upgrader.Upgrade(w, r, nil)
		if err != nil {
			log.Printf("upgrade error: %v", err)
			return
		}
		log.Printf("client connected: %s", r.RemoteAddr)
		defer func() {
			conn.Close()
			log.Printf("client disconnected: %s", r.RemoteAddr)
		}()

		for {
			mt, msg, err := conn.ReadMessage()
			if err != nil {
				log.Printf("read closed (%s): %v", r.RemoteAddr, err)
				return
			}
			log.Printf("echo (%s): %s", r.RemoteAddr, string(msg))
			if err := conn.WriteMessage(mt, msg); err != nil {
				log.Printf("write error (%s): %v", r.RemoteAddr, err)
				return
			}
		}
	})

	addr := os.Getenv("ECHO_ADDR")
	if addr == "" {
		addr = ":8081"
	}
	log.Printf("WebSocket echo server listening on %s/echo", addr)
	log.Fatal(http.ListenAndServe(addr, nil))
}
