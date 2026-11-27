package config

import (
	"os"
	"strings"
)

type Config struct {
	HTTPAddr  string
	MySQLDSN  string
}

func Load() Config {
	return Config{
		HTTPAddr: env("HTTP_ADDR", ":8080"),
		MySQLDSN: env(
			"MYSQL_DSN",
			"loveslip:loveslip@tcp(127.0.0.1:3306)/love_slip?parseTime=true&loc=Local&charset=utf8mb4",
		),
	}
}

func env(key, fallback string) string {
	if v := strings.TrimSpace(os.Getenv(key)); v != "" {
		return v
	}
	return fallback
}
