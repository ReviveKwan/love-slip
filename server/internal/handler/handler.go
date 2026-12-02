package handler

import (
	"encoding/json"
	"errors"
	"net/http"

	"love_slip/server/internal/middleware"
	"love_slip/server/internal/response"
	"love_slip/server/internal/store"
)

type API struct {
	Store *store.Store
}

func (a *API) Health(w http.ResponseWriter, _ *http.Request) {
	response.JSON(w, http.StatusOK, map[string]string{"status": "ok"})
}

type guestReq struct {
	Nickname string `json:"nickname"`
}

func (a *API) SignInGuest(w http.ResponseWriter, r *http.Request) {
	var req guestReq
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		response.Error(w, http.StatusBadRequest, "请求格式错误")
		return
	}
	sess, err := a.Store.CreateGuest(r.Context(), req.Nickname)
	if err != nil {
		response.Error(w, http.StatusBadRequest, err.Error())
		return
	}
	response.JSON(w, http.StatusOK, sess)
}

func (a *API) Me(w http.ResponseWriter, r *http.Request) {
	user, ok := middleware.UserFrom(r.Context())
	if !ok {
		response.Error(w, http.StatusUnauthorized, "未登录")
		return
	}
	view, err := a.Store.Pairing(r.Context(), user.ID)
	if err != nil {
		writeStoreErr(w, err)
		return
	}
	response.JSON(w, http.StatusOK, view)
}

type moodReq struct {
	Mood string `json:"mood"`
}

func (a *API) UpdateMood(w http.ResponseWriter, r *http.Request) {
	user, ok := middleware.UserFrom(r.Context())
	if !ok {
		response.Error(w, http.StatusUnauthorized, "未登录")
		return
	}
	var req moodReq
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		response.Error(w, http.StatusBadRequest, "请求格式错误")
		return
	}
	updated, err := a.Store.UpdateMood(r.Context(), user.ID, req.Mood)
	if err != nil {
		writeStoreErr(w, err)
		return
	}
	response.JSON(w, http.StatusOK, updated)
}

func (a *API) CreateSpace(w http.ResponseWriter, r *http.Request) {
	user, ok := middleware.UserFrom(r.Context())
	if !ok {
		response.Error(w, http.StatusUnauthorized, "未登录")
		return
	}
	space, err := a.Store.CreateSpace(r.Context(), user.ID)
	if err != nil {
		writeStoreErr(w, err)
		return
	}
	response.JSON(w, http.StatusOK, space)
}

type joinReq struct {
	InviteCode string `json:"inviteCode"`
}

func (a *API) JoinSpace(w http.ResponseWriter, r *http.Request) {
	user, ok := middleware.UserFrom(r.Context())
	if !ok {
		response.Error(w, http.StatusUnauthorized, "未登录")
		return
	}
	var req joinReq
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		response.Error(w, http.StatusBadRequest, "请求格式错误")
		return
	}
	space, err := a.Store.JoinSpace(r.Context(), user.ID, req.InviteCode)
	if err != nil {
		writeStoreErr(w, err)
		return
	}
	response.JSON(w, http.StatusOK, space)
}

func (a *API) Unpair(w http.ResponseWriter, r *http.Request) {
	user, ok := middleware.UserFrom(r.Context())
	if !ok {
		response.Error(w, http.StatusUnauthorized, "未登录")
		return
	}
	if err := a.Store.Unpair(r.Context(), user.ID); err != nil {
		writeStoreErr(w, err)
		return
	}
	response.JSON(w, http.StatusOK, map[string]bool{"unpaired": true})
}

type demoPartnerReq struct {
	Nickname string `json:"nickname"`
}

func (a *API) DemoPartner(w http.ResponseWriter, r *http.Request) {
	user, ok := middleware.UserFrom(r.Context())
	if !ok {
		response.Error(w, http.StatusUnauthorized, "未登录")
		return
	}
	var req demoPartnerReq
	_ = json.NewDecoder(r.Body).Decode(&req)
	sess, err := a.Store.CreateDemoPartner(r.Context(), user.ID, req.Nickname)
	if err != nil {
		writeStoreErr(w, err)
		return
	}
	response.JSON(w, http.StatusOK, sess)
}

func (a *API) ListLetters(w http.ResponseWriter, r *http.Request) {
	user, ok := middleware.UserFrom(r.Context())
	if !ok {
		response.Error(w, http.StatusUnauthorized, "未登录")
		return
	}
	list, err := a.Store.ListLetters(r.Context(), user.ID)
	if err != nil {
		writeStoreErr(w, err)
		return
	}
	response.JSON(w, http.StatusOK, map[string]interface{}{"items": list})
}

type sendLetterReq struct {
	Body string `json:"body"`
}

func (a *API) SendLetter(w http.ResponseWriter, r *http.Request) {
	user, ok := middleware.UserFrom(r.Context())
	if !ok {
		response.Error(w, http.StatusUnauthorized, "未登录")
		return
	}
	var req sendLetterReq
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		response.Error(w, http.StatusBadRequest, "请求格式错误")
		return
	}
	letter, err := a.Store.SendLetter(r.Context(), user.ID, req.Body)
	if err != nil {
		writeStoreErr(w, err)
		return
	}
	response.JSON(w, http.StatusOK, letter)
}

func (a *API) MarkLetterRead(w http.ResponseWriter, r *http.Request) {
	user, ok := middleware.UserFrom(r.Context())
	if !ok {
		response.Error(w, http.StatusUnauthorized, "未登录")
		return
	}
	id := r.PathValue("id")
	if id == "" {
		response.Error(w, http.StatusBadRequest, "缺少信件 id")
		return
	}
	if err := a.Store.MarkLetterRead(r.Context(), user.ID, id); err != nil {
		writeStoreErr(w, err)
		return
	}
	response.JSON(w, http.StatusOK, map[string]bool{"read": true})
}

func writeStoreErr(w http.ResponseWriter, err error) {
	switch {
	case errors.Is(err, store.ErrNotFound):
		response.Error(w, http.StatusNotFound, "资源不存在")
	case errors.Is(err, store.ErrInviteInvalid):
		response.Error(w, http.StatusBadRequest, err.Error())
	case errors.Is(err, store.ErrSpaceFull),
		errors.Is(err, store.ErrAlreadyPaired),
		errors.Is(err, store.ErrNeedSpace):
		response.Error(w, http.StatusConflict, err.Error())
	default:
		response.Error(w, http.StatusBadRequest, err.Error())
	}
}
