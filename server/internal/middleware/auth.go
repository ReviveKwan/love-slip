package middleware

import (
	"context"
	"net/http"
	"strings"

	"love_slip/server/internal/model"
	"love_slip/server/internal/response"
	"love_slip/server/internal/store"
)

type ctxKey int

const userKey ctxKey = 1

func Auth(st *store.Store) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			token := bearerToken(r)
			if token == "" {
				response.Error(w, http.StatusUnauthorized, "未登录")
				return
			}
			user, err := st.UserByToken(r.Context(), token)
			if err != nil {
				response.Error(w, http.StatusUnauthorized, "登录已失效")
				return
			}
			ctx := context.WithValue(r.Context(), userKey, user)
			next.ServeHTTP(w, r.WithContext(ctx))
		})
	}
}

func UserFrom(ctx context.Context) (model.User, bool) {
	u, ok := ctx.Value(userKey).(model.User)
	return u, ok
}

func bearerToken(r *http.Request) string {
	h := r.Header.Get("Authorization")
	if strings.HasPrefix(strings.ToLower(h), "bearer ") {
		return strings.TrimSpace(h[7:])
	}
	return strings.TrimSpace(r.Header.Get("X-Auth-Token"))
}
