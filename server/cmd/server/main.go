package main

import (
	"log"
	"net/http"
	"os"
	"time"

	"github.com/joho/godotenv"

	"love_slip/server/internal/config"
	"love_slip/server/internal/db"
	"love_slip/server/internal/handler"
	"love_slip/server/internal/middleware"
	"love_slip/server/internal/store"
)

func main() {
	_ = godotenv.Load()
	_ = godotenv.Load(".env")

	cfg := config.Load()
	sqlDB, err := db.Open(cfg.MySQLDSN)
	if err != nil {
		log.Fatalf("mysql: %v", err)
	}
	defer sqlDB.Close()

	st := store.New(sqlDB)
	api := &handler.API{Store: st}
	auth := middleware.Auth(st)

	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", api.Health)
	mux.HandleFunc("POST /api/v1/auth/guest", api.SignInGuest)
	mux.Handle("GET /api/v1/me", auth(http.HandlerFunc(api.Me)))
	mux.Handle("PATCH /api/v1/me/mood", auth(http.HandlerFunc(api.UpdateMood)))
	mux.Handle("POST /api/v1/spaces", auth(http.HandlerFunc(api.CreateSpace)))
	mux.Handle("POST /api/v1/spaces/join", auth(http.HandlerFunc(api.JoinSpace)))
	mux.Handle("DELETE /api/v1/spaces/me", auth(http.HandlerFunc(api.Unpair)))
	mux.Handle("POST /api/v1/spaces/demo-partner", auth(http.HandlerFunc(api.DemoPartner)))
	mux.Handle("GET /api/v1/letters", auth(http.HandlerFunc(api.ListLetters)))
	mux.Handle("POST /api/v1/letters", auth(http.HandlerFunc(api.SendLetter)))
	mux.Handle("POST /api/v1/letters/{id}/read", auth(http.HandlerFunc(api.MarkLetterRead)))

	srv := &http.Server{
		Addr:              cfg.HTTPAddr,
		Handler:           withCORS(mux),
		ReadHeaderTimeout: 5 * time.Second,
	}

	log.Printf("Love Slip API listening on %s", cfg.HTTPAddr)
	if err := srv.ListenAndServe(); err != nil && err != http.ErrServerClosed {
		log.Println(err)
		os.Exit(1)
	}
}

func withCORS(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Access-Control-Allow-Origin", "*")
		w.Header().Set("Access-Control-Allow-Headers", "Authorization, Content-Type, X-Auth-Token")
		w.Header().Set("Access-Control-Allow-Methods", "GET, POST, PATCH, DELETE, OPTIONS")
		if r.Method == http.MethodOptions {
			w.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(w, r)
	})
}
