package model

import "time"

type User struct {
	ID        string     `json:"id"`
	Nickname  string     `json:"nickname"`
	Mood      string     `json:"mood"`
	SpaceID   *string    `json:"spaceId"`
	CreatedAt time.Time  `json:"createdAt"`
	UpdatedAt time.Time  `json:"updatedAt"`
}

type Space struct {
	ID          string     `json:"id"`
	InviteCode  string     `json:"inviteCode"`
	MemberIDs   []string   `json:"memberIds"`
	PairedAt    time.Time  `json:"pairedAt"`
	Anniversary *time.Time `json:"anniversary"`
}

func (s Space) IsFull() bool {
	return len(s.MemberIDs) >= 2
}

type Session struct {
	Token string `json:"token"`
	User  User   `json:"user"`
}

type PairingView struct {
	User    User   `json:"user"`
	Space   *Space `json:"space"`
	Partner *User  `json:"partner"`
}

type Letter struct {
	ID         string    `json:"id"`
	SpaceID    string    `json:"spaceId"`
	FromUserID string    `json:"fromUserId"`
	Body       string    `json:"body"`
	CreatedAt  time.Time `json:"createdAt"`
	Read       bool      `json:"read"`
}
