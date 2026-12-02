package store

import (
	"context"
	"crypto/rand"
	"database/sql"
	"errors"
	"fmt"
	"math/big"
	"strings"
	"time"

	"github.com/google/uuid"

	"love_slip/server/internal/model"
)

var (
	ErrNotFound      = errors.New("not found")
	ErrInviteInvalid = errors.New("邀请码无效")
	ErrSpaceFull     = errors.New("这个空间已经满员啦")
	ErrAlreadyPaired = errors.New("已配对")
	ErrNeedSpace     = errors.New("请先创建空间")
)

type Store struct {
	db *sql.DB
}

func New(db *sql.DB) *Store {
	return &Store{db: db}
}

func (s *Store) CreateGuest(ctx context.Context, nickname string) (model.Session, error) {
	nickname = strings.TrimSpace(nickname)
	if nickname == "" {
		return model.Session{}, fmt.Errorf("昵称不能为空")
	}
	if len([]rune(nickname)) > 32 {
		return model.Session{}, fmt.Errorf("昵称过长")
	}

	now := time.Now()
	user := model.User{
		ID:        uuid.NewString(),
		Nickname:  nickname,
		Mood:      "calm",
		CreatedAt: now,
		UpdatedAt: now,
	}
	token, err := randomToken(32)
	if err != nil {
		return model.Session{}, err
	}

	_, err = s.db.ExecContext(ctx, `
		INSERT INTO users (id, nickname, mood, space_id, token, created_at, updated_at)
		VALUES (?, ?, ?, NULL, ?, ?, ?)`,
		user.ID, user.Nickname, user.Mood, token, user.CreatedAt, user.UpdatedAt,
	)
	if err != nil {
		return model.Session{}, err
	}
	return model.Session{Token: token, User: user}, nil
}

func (s *Store) UserByToken(ctx context.Context, token string) (model.User, error) {
	token = strings.TrimSpace(token)
	if token == "" {
		return model.User{}, ErrNotFound
	}
	return s.scanUser(ctx, `
		SELECT id, nickname, mood, space_id, created_at, updated_at
		FROM users WHERE token = ?`, token)
}

func (s *Store) UserByID(ctx context.Context, id string) (model.User, error) {
	return s.scanUser(ctx, `
		SELECT id, nickname, mood, space_id, created_at, updated_at
		FROM users WHERE id = ?`, id)
}

func (s *Store) UpdateMood(ctx context.Context, userID, mood string) (model.User, error) {
	mood = strings.TrimSpace(mood)
	allowed := map[string]bool{
		"happy": true, "love": true, "calm": true,
		"tired": true, "sad": true, "miss": true,
	}
	if !allowed[mood] {
		return model.User{}, fmt.Errorf("无效心情")
	}
	res, err := s.db.ExecContext(ctx, `
		UPDATE users SET mood = ?, updated_at = ? WHERE id = ?`,
		mood, time.Now(), userID,
	)
	if err != nil {
		return model.User{}, err
	}
	n, _ := res.RowsAffected()
	if n == 0 {
		return model.User{}, ErrNotFound
	}
	return s.UserByID(ctx, userID)
}

func (s *Store) CreateSpace(ctx context.Context, userID string) (model.Space, error) {
	user, err := s.UserByID(ctx, userID)
	if err != nil {
		return model.Space{}, err
	}
	if user.SpaceID != nil {
		return s.GetSpace(ctx, *user.SpaceID)
	}

	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return model.Space{}, err
	}
	defer func() { _ = tx.Rollback() }()

	now := time.Now()
	spaceID := uuid.NewString()
	code, err := uniqueInviteCode(ctx, tx)
	if err != nil {
		return model.Space{}, err
	}
	anniv := now.Truncate(24 * time.Hour)

	if _, err := tx.ExecContext(ctx, `
		INSERT INTO couple_spaces (id, invite_code, paired_at, anniversary, created_at, updated_at)
		VALUES (?, ?, ?, ?, ?, ?)`,
		spaceID, code, now, anniv, now, now,
	); err != nil {
		return model.Space{}, err
	}
	if _, err := tx.ExecContext(ctx, `
		INSERT INTO space_members (space_id, user_id, joined_at) VALUES (?, ?, ?)`,
		spaceID, userID, now,
	); err != nil {
		return model.Space{}, err
	}
	if _, err := tx.ExecContext(ctx, `
		UPDATE users SET space_id = ?, updated_at = ? WHERE id = ?`,
		spaceID, now, userID,
	); err != nil {
		return model.Space{}, err
	}
	if err := tx.Commit(); err != nil {
		return model.Space{}, err
	}
	return s.GetSpace(ctx, spaceID)
}

func (s *Store) JoinSpace(ctx context.Context, userID, inviteCode string) (model.Space, error) {
	code := strings.ToUpper(strings.TrimSpace(inviteCode))
	if len(code) != 6 {
		return model.Space{}, ErrInviteInvalid
	}

	user, err := s.UserByID(ctx, userID)
	if err != nil {
		return model.Space{}, err
	}

	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return model.Space{}, err
	}
	defer func() { _ = tx.Rollback() }()

	var spaceID string
	var pairedAt time.Time
	var anniversary sql.NullTime
	err = tx.QueryRowContext(ctx, `
		SELECT id, paired_at, anniversary FROM couple_spaces WHERE invite_code = ? FOR UPDATE`,
		code,
	).Scan(&spaceID, &pairedAt, &anniversary)
	if errors.Is(err, sql.ErrNoRows) {
		return model.Space{}, ErrInviteInvalid
	}
	if err != nil {
		return model.Space{}, err
	}

	members, err := memberIDsTx(ctx, tx, spaceID)
	if err != nil {
		return model.Space{}, err
	}
	for _, id := range members {
		if id == userID {
			if err := tx.Commit(); err != nil {
				return model.Space{}, err
			}
			return s.GetSpace(ctx, spaceID)
		}
	}
	if len(members) >= 2 {
		return model.Space{}, ErrSpaceFull
	}
	if user.SpaceID != nil && *user.SpaceID != spaceID {
		return model.Space{}, ErrAlreadyPaired
	}

	now := time.Now()
	if _, err := tx.ExecContext(ctx, `
		INSERT INTO space_members (space_id, user_id, joined_at) VALUES (?, ?, ?)`,
		spaceID, userID, now,
	); err != nil {
		return model.Space{}, err
	}
	if _, err := tx.ExecContext(ctx, `
		UPDATE users SET space_id = ?, updated_at = ? WHERE id = ?`,
		spaceID, now, userID,
	); err != nil {
		return model.Space{}, err
	}
	if err := tx.Commit(); err != nil {
		return model.Space{}, err
	}
	return s.GetSpace(ctx, spaceID)
}

func (s *Store) GetSpace(ctx context.Context, spaceID string) (model.Space, error) {
	var sp model.Space
	var anniversary sql.NullTime
	err := s.db.QueryRowContext(ctx, `
		SELECT id, invite_code, paired_at, anniversary
		FROM couple_spaces WHERE id = ?`, spaceID,
	).Scan(&sp.ID, &sp.InviteCode, &sp.PairedAt, &anniversary)
	if errors.Is(err, sql.ErrNoRows) {
		return model.Space{}, ErrNotFound
	}
	if err != nil {
		return model.Space{}, err
	}
	if anniversary.Valid {
		t := anniversary.Time
		sp.Anniversary = &t
	}
	members, err := s.memberIDs(ctx, spaceID)
	if err != nil {
		return model.Space{}, err
	}
	sp.MemberIDs = members
	return sp, nil
}

func (s *Store) Pairing(ctx context.Context, userID string) (model.PairingView, error) {
	user, err := s.UserByID(ctx, userID)
	if err != nil {
		return model.PairingView{}, err
	}
	view := model.PairingView{User: user}
	if user.SpaceID == nil {
		return view, nil
	}
	space, err := s.GetSpace(ctx, *user.SpaceID)
	if err != nil {
		return model.PairingView{}, err
	}
	view.Space = &space
	for _, mid := range space.MemberIDs {
		if mid == userID {
			continue
		}
		partner, err := s.UserByID(ctx, mid)
		if err != nil {
			return model.PairingView{}, err
		}
		view.Partner = &partner
		break
	}
	return view, nil
}

func (s *Store) Unpair(ctx context.Context, userID string) error {
	user, err := s.UserByID(ctx, userID)
	if err != nil {
		return err
	}
	if user.SpaceID == nil {
		return nil
	}
	spaceID := *user.SpaceID

	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer func() { _ = tx.Rollback() }()

	members, err := memberIDsTx(ctx, tx, spaceID)
	if err != nil {
		return err
	}

	now := time.Now()
	if _, err := tx.ExecContext(ctx, `
		DELETE FROM space_members WHERE space_id = ? AND user_id = ?`,
		spaceID, userID,
	); err != nil {
		return err
	}
	if _, err := tx.ExecContext(ctx, `
		UPDATE users SET space_id = NULL, updated_at = ? WHERE id = ?`,
		now, userID,
	); err != nil {
		return err
	}

	remaining := make([]string, 0, len(members))
	for _, id := range members {
		if id != userID {
			remaining = append(remaining, id)
		}
	}
	if len(remaining) == 0 {
		if _, err := tx.ExecContext(ctx, `DELETE FROM couple_spaces WHERE id = ?`, spaceID); err != nil {
			return err
		}
	} else {
		// 另一半也解除配对（与现有 Flutter 本机仓库行为一致）
		for _, mid := range remaining {
			if _, err := tx.ExecContext(ctx, `
				DELETE FROM space_members WHERE space_id = ? AND user_id = ?`,
				spaceID, mid,
			); err != nil {
				return err
			}
			if _, err := tx.ExecContext(ctx, `
				UPDATE users SET space_id = NULL, updated_at = ? WHERE id = ?`,
				now, mid,
			); err != nil {
				return err
			}
		}
		if _, err := tx.ExecContext(ctx, `DELETE FROM couple_spaces WHERE id = ?`, spaceID); err != nil {
			return err
		}
	}
	return tx.Commit()
}

func (s *Store) CreateDemoPartner(ctx context.Context, myUserID, partnerNickname string) (model.Session, error) {
	me, err := s.UserByID(ctx, myUserID)
	if err != nil {
		return model.Session{}, err
	}
	if me.SpaceID == nil {
		return model.Session{}, ErrNeedSpace
	}
	space, err := s.GetSpace(ctx, *me.SpaceID)
	if err != nil {
		return model.Session{}, err
	}
	if space.IsFull() {
		return model.Session{}, ErrAlreadyPaired
	}

	partnerNickname = strings.TrimSpace(partnerNickname)
	if partnerNickname == "" {
		partnerNickname = "小熊"
	}

	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return model.Session{}, err
	}
	defer func() { _ = tx.Rollback() }()

	now := time.Now()
	partnerID := uuid.NewString()
	token, err := randomToken(32)
	if err != nil {
		return model.Session{}, err
	}
	if _, err := tx.ExecContext(ctx, `
		INSERT INTO users (id, nickname, mood, space_id, token, created_at, updated_at)
		VALUES (?, ?, 'love', ?, ?, ?, ?)`,
		partnerID, partnerNickname, space.ID, token, now, now,
	); err != nil {
		return model.Session{}, err
	}
	if _, err := tx.ExecContext(ctx, `
		INSERT INTO space_members (space_id, user_id, joined_at) VALUES (?, ?, ?)`,
		space.ID, partnerID, now,
	); err != nil {
		return model.Session{}, err
	}
	if err := tx.Commit(); err != nil {
		return model.Session{}, err
	}
	user, err := s.UserByID(ctx, partnerID)
	if err != nil {
		return model.Session{}, err
	}
	return model.Session{Token: token, User: user}, nil
}

func (s *Store) scanUser(ctx context.Context, query string, args ...interface{}) (model.User, error) {
	var u model.User
	var spaceID sql.NullString
	err := s.db.QueryRowContext(ctx, query, args...).Scan(
		&u.ID, &u.Nickname, &u.Mood, &spaceID, &u.CreatedAt, &u.UpdatedAt,
	)
	if errors.Is(err, sql.ErrNoRows) {
		return model.User{}, ErrNotFound
	}
	if err != nil {
		return model.User{}, err
	}
	if spaceID.Valid {
		v := spaceID.String
		u.SpaceID = &v
	}
	return u, nil
}

func (s *Store) memberIDs(ctx context.Context, spaceID string) ([]string, error) {
	rows, err := s.db.QueryContext(ctx, `
		SELECT user_id FROM space_members WHERE space_id = ? ORDER BY joined_at ASC`, spaceID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var ids []string
	for rows.Next() {
		var id string
		if err := rows.Scan(&id); err != nil {
			return nil, err
		}
		ids = append(ids, id)
	}
	return ids, rows.Err()
}

func memberIDsTx(ctx context.Context, tx *sql.Tx, spaceID string) ([]string, error) {
	rows, err := tx.QueryContext(ctx, `
		SELECT user_id FROM space_members WHERE space_id = ? ORDER BY joined_at ASC`, spaceID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var ids []string
	for rows.Next() {
		var id string
		if err := rows.Scan(&id); err != nil {
			return nil, err
		}
		ids = append(ids, id)
	}
	return ids, rows.Err()
}

func uniqueInviteCode(ctx context.Context, tx *sql.Tx) (string, error) {
	for i := 0; i < 20; i++ {
		code, err := genInviteCode()
		if err != nil {
			return "", err
		}
		var exists int
		err = tx.QueryRowContext(ctx, `
			SELECT 1 FROM couple_spaces WHERE invite_code = ? LIMIT 1`, code,
		).Scan(&exists)
		if errors.Is(err, sql.ErrNoRows) {
			return code, nil
		}
		if err != nil {
			return "", err
		}
	}
	return "", fmt.Errorf("无法生成邀请码")
}

func genInviteCode() (string, error) {
	const chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	out := make([]byte, 6)
	for i := range out {
		n, err := rand.Int(rand.Reader, big.NewInt(int64(len(chars))))
		if err != nil {
			return "", err
		}
		out[i] = chars[n.Int64()]
	}
	return string(out), nil
}

func randomToken(nBytes int) (string, error) {
	b := make([]byte, nBytes)
	if _, err := rand.Read(b); err != nil {
		return "", err
	}
	const hex = "0123456789abcdef"
	out := make([]byte, nBytes*2)
	for i, v := range b {
		out[i*2] = hex[v>>4]
		out[i*2+1] = hex[v&0x0f]
	}
	return string(out), nil
}

func (s *Store) ListLetters(ctx context.Context, userID string) ([]model.Letter, error) {
	user, err := s.UserByID(ctx, userID)
	if err != nil {
		return nil, err
	}
	if user.SpaceID == nil {
		return []model.Letter{}, nil
	}
	rows, err := s.db.QueryContext(ctx, `
		SELECT id, space_id, from_user_id, body, is_read, created_at
		FROM letters
		WHERE space_id = ?
		ORDER BY created_at DESC
		LIMIT 200`, *user.SpaceID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	out := make([]model.Letter, 0)
	for rows.Next() {
		var l model.Letter
		var readInt int
		if err := rows.Scan(&l.ID, &l.SpaceID, &l.FromUserID, &l.Body, &readInt, &l.CreatedAt); err != nil {
			return nil, err
		}
		l.Read = readInt == 1
		out = append(out, l)
	}
	return out, rows.Err()
}

func (s *Store) SendLetter(ctx context.Context, userID, body string) (model.Letter, error) {
	body = strings.TrimSpace(body)
	if body == "" {
		return model.Letter{}, fmt.Errorf("内容不能为空")
	}
	if len([]rune(body)) > 2000 {
		return model.Letter{}, fmt.Errorf("内容过长")
	}
	user, err := s.UserByID(ctx, userID)
	if err != nil {
		return model.Letter{}, err
	}
	if user.SpaceID == nil {
		return model.Letter{}, ErrNeedSpace
	}

	now := time.Now()
	letter := model.Letter{
		ID:         uuid.NewString(),
		SpaceID:    *user.SpaceID,
		FromUserID: userID,
		Body:       body,
		CreatedAt:  now,
		Read:       false,
	}
	_, err = s.db.ExecContext(ctx, `
		INSERT INTO letters (id, space_id, from_user_id, body, is_read, created_at)
		VALUES (?, ?, ?, ?, 0, ?)`,
		letter.ID, letter.SpaceID, letter.FromUserID, letter.Body, letter.CreatedAt,
	)
	if err != nil {
		return model.Letter{}, err
	}
	return letter, nil
}

func (s *Store) MarkLetterRead(ctx context.Context, userID, letterID string) error {
	user, err := s.UserByID(ctx, userID)
	if err != nil {
		return err
	}
	if user.SpaceID == nil {
		return ErrNeedSpace
	}
	res, err := s.db.ExecContext(ctx, `
		UPDATE letters SET is_read = 1
		WHERE id = ? AND space_id = ? AND from_user_id <> ?`,
		letterID, *user.SpaceID, userID,
	)
	if err != nil {
		return err
	}
	n, _ := res.RowsAffected()
	if n == 0 {
		return ErrNotFound
	}
	return nil
}
