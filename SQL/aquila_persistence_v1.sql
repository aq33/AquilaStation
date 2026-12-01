-- Migracja SQL dla modułów trwałości Aquila NSV (Faza 0: #20, #25, #14, #45)
-- Uwaga: SS13_preferences jest tabelą key-value (preferencje trwałych blizn używają tagu "92" bez zmian DDL).

-- 1. Trwałe blizny postaci (#20)
CREATE TABLE IF NOT EXISTS `SS13_character_scars` (
  `id` INT(11) UNSIGNED NOT NULL AUTO_INCREMENT,
  `ckey` VARCHAR(64) NOT NULL,
  `slot` INT(11) UNSIGNED NOT NULL,
  `body_zone` VARCHAR(32) NOT NULL,
  `description` VARCHAR(255) NOT NULL,
  `severity` TINYINT(3) UNSIGNED NOT NULL DEFAULT 1,
  `round_id` INT(11) UNSIGNED NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  INDEX `idx_char_scars_owner` (`ckey`, `slot`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE='utf8mb4_general_ci';

-- 2. Kolekcjonerskie karty postaci (#25 - wyłącznie karty, bez utraty po śmierci)
CREATE TABLE IF NOT EXISTS `SS13_character_cards` (
  `ckey` VARCHAR(64) NOT NULL,
  `slot` INT(11) UNSIGNED NOT NULL,
  `card_id` VARCHAR(64) NOT NULL,
  `foil` TINYINT(1) NOT NULL DEFAULT 0,
  `quantity` SMALLINT(5) UNSIGNED NOT NULL DEFAULT 1,
  `acquired_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`ckey`, `slot`, `card_id`, `foil`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE='utf8mb4_general_ci';

-- 3. Postęp wędkarski graczy (#14)
CREATE TABLE IF NOT EXISTS `SS13_fish_progress` (
  `ckey` VARCHAR(64) NOT NULL,
  `fish_id` VARCHAR(64) NOT NULL,
  `best_size` INT(10) UNSIGNED NOT NULL DEFAULT 0,
  `best_weight` INT(10) UNSIGNED NOT NULL DEFAULT 0,
  `catch_count` INT(10) UNSIGNED NOT NULL DEFAULT 1,
  `last_caught` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`ckey`, `fish_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE='utf8mb4_general_ci';

-- 4. Syndimatic - trwałe profile i feed globalny między kampaniami (#45)
CREATE TABLE IF NOT EXISTS `SS13_syndimatic_profiles` (
  `profile_id` CHAR(64) NOT NULL,
  `ckey` VARCHAR(64) NOT NULL,
  `slot` INT(11) UNSIGNED NULL,
  `handle` VARCHAR(64) NOT NULL,
  `display_name` VARCHAR(96) NOT NULL,
  `avatar_media_id` VARCHAR(64) NULL,
  `bio` VARCHAR(255) NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`profile_id`),
  UNIQUE KEY `uniq_syndimatic_handle` (`handle`),
  INDEX `idx_syndimatic_ckey` (`ckey`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE='utf8mb4_general_ci';

CREATE TABLE IF NOT EXISTS `SS13_syndimatic_posts` (
  `post_id` CHAR(36) NOT NULL,
  `profile_id` CHAR(64) NOT NULL,
  `ckey` VARCHAR(64) NOT NULL,
  `campaign_tag` VARCHAR(64) NULL,
  `media_id` VARCHAR(64) NOT NULL,
  `caption` VARCHAR(512) NOT NULL,
  `round_id` INT(11) UNSIGNED NOT NULL,
  `likes_count` INT(10) UNSIGNED NOT NULL DEFAULT 0,
  `is_deleted` TINYINT(1) NOT NULL DEFAULT 0,
  `expires_round` INT(11) UNSIGNED NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`post_id`),
  INDEX `idx_syndimatic_posts_recent` (`is_deleted`, `created_at` DESC),
  INDEX `idx_syndimatic_posts_profile` (`profile_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE='utf8mb4_general_ci';

CREATE TABLE IF NOT EXISTS `SS13_syndimatic_comments` (
  `comment_id` BIGINT(20) UNSIGNED NOT NULL AUTO_INCREMENT,
  `post_id` CHAR(36) NOT NULL,
  `profile_id` CHAR(64) NOT NULL,
  `body` VARCHAR(280) NOT NULL,
  `score` INT(11) NOT NULL DEFAULT 0,
  `is_deleted` TINYINT(1) NOT NULL DEFAULT 0,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`comment_id`),
  INDEX `idx_syndimatic_comments_post` (`post_id`, `is_deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE='utf8mb4_general_ci';

CREATE TABLE IF NOT EXISTS `SS13_syndimatic_follows` (
  `follower_profile_id` CHAR(64) NOT NULL,
  `target_profile_id` CHAR(64) NOT NULL,
  `notify_mode` TINYINT(3) UNSIGNED NOT NULL DEFAULT 1,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`follower_profile_id`, `target_profile_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE='utf8mb4_general_ci';

CREATE TABLE IF NOT EXISTS `SS13_syndimatic_blocks` (
  `blocker_ckey` VARCHAR(64) NOT NULL,
  `target_profile_id` CHAR(64) NOT NULL,
  `reason` VARCHAR(128) NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`blocker_ckey`, `target_profile_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE='utf8mb4_general_ci';

CREATE TABLE IF NOT EXISTS `SS13_syndimatic_likes` (
  `post_id` CHAR(36) NOT NULL,
  `ckey` VARCHAR(64) NOT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`post_id`, `ckey`),
  INDEX `idx_syndimatic_likes_ckey` (`ckey`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE='utf8mb4_general_ci';

CREATE TABLE IF NOT EXISTS `SS13_syndimatic_comment_votes` (
  `comment_id` BIGINT(20) UNSIGNED NOT NULL,
  `ckey` VARCHAR(64) NOT NULL,
  `vote` TINYINT(4) NOT NULL,
  PRIMARY KEY (`comment_id`, `ckey`),
  INDEX `idx_syndimatic_votes_ckey` (`ckey`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE='utf8mb4_general_ci';
