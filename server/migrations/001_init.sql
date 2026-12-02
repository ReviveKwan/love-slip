-- Love Slip: users + couple pairing
CREATE DATABASE IF NOT EXISTS love_slip
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_unicode_ci;

USE love_slip;

CREATE TABLE IF NOT EXISTS users (
  id            CHAR(36)     NOT NULL,
  nickname      VARCHAR(64)  NOT NULL,
  mood          VARCHAR(16)  NOT NULL DEFAULT 'calm',
  space_id      CHAR(36)     NULL,
  token         CHAR(64)     NOT NULL,
  created_at    DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at    DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY uk_users_token (token),
  KEY idx_users_space (space_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS couple_spaces (
  id            CHAR(36)     NOT NULL,
  invite_code   CHAR(6)      NOT NULL,
  paired_at     DATETIME(3)  NOT NULL,
  anniversary   DATE         NULL,
  created_at    DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at    DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY uk_spaces_invite (invite_code)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS space_members (
  space_id      CHAR(36)     NOT NULL,
  user_id       CHAR(36)     NOT NULL,
  joined_at     DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (space_id, user_id),
  UNIQUE KEY uk_space_members_user (user_id),
  CONSTRAINT fk_sm_space FOREIGN KEY (space_id) REFERENCES couple_spaces (id) ON DELETE CASCADE,
  CONSTRAINT fk_sm_user  FOREIGN KEY (user_id)  REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS letters (
  id            CHAR(36)     NOT NULL,
  space_id      CHAR(36)     NOT NULL,
  from_user_id  CHAR(36)     NOT NULL,
  body          TEXT         NOT NULL,
  is_read       TINYINT(1)   NOT NULL DEFAULT 0,
  created_at    DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_letters_space_created (space_id, created_at),
  KEY idx_letters_from (from_user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
