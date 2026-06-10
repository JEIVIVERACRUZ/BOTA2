-- ============================================================
-- BARANGAY SAN ISIDRO MANAGEMENT SYSTEM
-- Database Schema - MySQL 8.0+
-- ============================================================

CREATE DATABASE IF NOT EXISTS barangay_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE barangay_db;

-- ============================================================
-- TABLE: admin_users
-- Stores barangay admin and staff accounts
-- ============================================================
CREATE TABLE IF NOT EXISTS admin_users (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name          VARCHAR(120) NOT NULL,
  email         VARCHAR(180) NOT NULL UNIQUE,
  username      VARCHAR(80)  NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role          ENUM('Administrator','Staff') NOT NULL DEFAULT 'Staff',
  status        ENUM('Active','Inactive') NOT NULL DEFAULT 'Active',
  created_at    DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at    DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- Default admin account  (password: Admin@1234)
INSERT INTO admin_users (name, email, username, password_hash, role, status)
VALUES (
  'Barangay Administrator',
  'admin@barangaysanisidro.gov.ph',
  'admin',
  '$2y$12$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', -- Admin@1234
  'Administrator',
  'Active'
);

-- ============================================================
-- TABLE: residents
-- Core resident / inhabitant records
-- ============================================================
CREATE TABLE IF NOT EXISTS residents (
  id                 INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  barangay_id        VARCHAR(20)  NOT NULL UNIQUE,   -- BRGY-2026-0001
  first_name         VARCHAR(80)  NOT NULL,
  last_name          VARCHAR(80)  NOT NULL,
  email              VARCHAR(180) NOT NULL UNIQUE,
  phone              VARCHAR(30),
  date_of_birth      DATE,
  gender             ENUM('Male','Female','Other'),
  street_address     VARCHAR(200),
  zone_purok         VARCHAR(60),
  house_number       VARCHAR(30),
  occupation         VARCHAR(120),
  workplace          VARCHAR(150),
  years_of_residency INT UNSIGNED DEFAULT 0,
  -- household
  is_household_head  TINYINT(1)   DEFAULT 0,
  household_id       INT UNSIGNED,                   -- FK to households (nullable)
  -- auth
  password_hash      VARCHAR(255) NOT NULL,
  -- meta
  status             ENUM('Verified','Pending','Inactive') NOT NULL DEFAULT 'Pending',
  latitude           DECIMAL(10,7),
  longitude          DECIMAL(10,7),
  created_at         DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at         DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: households
-- Groups family members under one household
-- ============================================================
CREATE TABLE IF NOT EXISTS households (
  id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  household_head INT UNSIGNED,                    -- FK residents.id
  address        VARCHAR(250),
  zone_purok     VARCHAR(60),
  house_number   VARCHAR(30),
  member_count   INT UNSIGNED DEFAULT 1,
  created_at     DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at     DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

ALTER TABLE residents
  ADD CONSTRAINT fk_resident_household
  FOREIGN KEY (household_id) REFERENCES households(id)
  ON DELETE SET NULL;

-- ============================================================
-- TABLE: household_members
-- Individual family/household member details
-- ============================================================
CREATE TABLE IF NOT EXISTS household_members (
  id           INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  household_id INT UNSIGNED NOT NULL,
  resident_id  INT UNSIGNED,               -- NULL if not a registered resident
  full_name    VARCHAR(160) NOT NULL,
  relation     VARCHAR(60)  NOT NULL,      -- Self, Spouse, Son, Daughter, etc.
  age          TINYINT UNSIGNED,
  status       ENUM('Verified','Pending','Inactive') DEFAULT 'Pending',
  created_at   DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (household_id) REFERENCES households(id) ON DELETE CASCADE,
  FOREIGN KEY (resident_id)  REFERENCES residents(id)  ON DELETE SET NULL
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: announcements
-- Admin-created announcements shown to residents
-- ============================================================
CREATE TABLE IF NOT EXISTS announcements (
  id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  title       VARCHAR(200) NOT NULL,
  description TEXT         NOT NULL,
  category    ENUM('Event','Service Update','Advisory','Important Notice','Other') DEFAULT 'Other',
  color       VARCHAR(20)  DEFAULT 'primary',
  publish_date DATE,
  created_by  INT UNSIGNED,               -- FK admin_users.id
  is_active   TINYINT(1) DEFAULT 1,
  created_at  DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at  DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (created_by) REFERENCES admin_users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- Seed announcements
INSERT INTO announcements (title, description, category, color, publish_date, created_by, is_active)
VALUES
  ('Fiesta Celebration',    'Join us for the Feast of St. Isidore on May 25, 2026 at the barangay plaza. There will be food, games, entertainment, and community activities for the whole family.', 'Event',          'primary', '2026-05-22', 1, 1),
  ('Health Clinic Schedule','Free health check-up every Saturday 8AM to 12PM at Health Center. Services include blood pressure screening, vital signs check, and health consultations.',              'Service Update', 'info',    '2026-05-19', 1, 1),
  ('Curfew Advisory',       'Residents are advised to stay at home during flood alerts. Keep emergency contact numbers handy and monitor weather updates regularly.',                                'Advisory',       'warning', '2026-05-21', 1, 1);

-- ============================================================
-- TABLE: document_requests
-- Resident document requests and their status
-- ============================================================
CREATE TABLE IF NOT EXISTS document_requests (
  id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  request_number VARCHAR(20)  NOT NULL UNIQUE,   -- REQ-2026-0001
  resident_id    INT UNSIGNED NOT NULL,
  document_type  ENUM(
    'Barangay Clearance',
    'Certificate of Residency',
    'Barangay ID',
    'Certificate of Indigency',
    'Business Permit',
    'Proof of Residency',
    'Other'
  ) NOT NULL,
  purpose        VARCHAR(250),
  status         ENUM('Pending','Processing','Ready for Pickup','Completed','Rejected') DEFAULT 'Pending',
  requested_date DATE NOT NULL,
  due_date       DATE,
  completed_date DATE,
  remarks        TEXT,
  processed_by   INT UNSIGNED,                   -- FK admin_users.id
  created_at     DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at     DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (resident_id)  REFERENCES residents(id)    ON DELETE CASCADE,
  FOREIGN KEY (processed_by) REFERENCES admin_users(id)  ON DELETE SET NULL
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: appointments
-- Resident appointments at the barangay office
-- ============================================================
CREATE TABLE IF NOT EXISTS appointments (
  id               INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  resident_id      INT UNSIGNED NOT NULL,
  purpose          VARCHAR(200) NOT NULL,
  preferred_date   DATE         NOT NULL,
  preferred_time   VARCHAR(40)  NOT NULL,
  notes            TEXT,
  status           ENUM('Pending','Confirmed','Cancelled','Completed','Rescheduled') DEFAULT 'Pending',
  created_at       DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at       DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (resident_id) REFERENCES residents(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: puroks
-- Geographic zones / puroks defined by admin on the map
-- ============================================================
CREATE TABLE IF NOT EXISTS puroks (
  id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name           VARCHAR(100) NOT NULL,
  description    VARCHAR(250),
  color          VARCHAR(20)  DEFAULT '#34d399',
  coordinates    LONGTEXT,            -- JSON array of [lat,lng] pairs
  resident_count INT UNSIGNED DEFAULT 0,
  created_at     DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at     DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: barangay_settings
-- Key-value store for barangay configuration
-- ============================================================
CREATE TABLE IF NOT EXISTS barangay_settings (
  setting_key   VARCHAR(80) PRIMARY KEY,
  setting_value TEXT,
  updated_at    DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

INSERT INTO barangay_settings (setting_key, setting_value) VALUES
  ('barangay_name',    'Barangay San Isidro'),
  ('address',          '123 Sampaguita St., Zone 2, San Isidro'),
  ('contact_number',   '(02) 555-1234'),
  ('email',            'info@barangaysanisidro.gov.ph'),
  ('logo_path',        'assets/images/logo.jpg'),
  ('theme_color',      '#0066cc'),
  ('resident_id_year', '2026'),
  ('resident_id_seq',  '0');

-- ============================================================
-- TABLE: activity_log
-- Tracks admin actions for audit trail
-- ============================================================
CREATE TABLE IF NOT EXISTS activity_log (
  id         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_type  ENUM('admin','resident') DEFAULT 'admin',
  user_id    INT UNSIGNED,
  action     VARCHAR(200) NOT NULL,
  module     VARCHAR(80),
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ============================================================
-- VIEWS
-- ============================================================

-- Resident full name helper view
CREATE OR REPLACE VIEW v_residents AS
SELECT
  r.id,
  r.barangay_id,
  CONCAT(r.first_name, ' ', r.last_name) AS full_name,
  r.first_name,
  r.last_name,
  r.email,
  r.phone,
  r.date_of_birth,
  TIMESTAMPDIFF(YEAR, r.date_of_birth, CURDATE()) AS age,
  r.gender,
  r.street_address,
  r.zone_purok,
  r.house_number,
  r.occupation,
  r.workplace,
  r.years_of_residency,
  r.is_household_head,
  r.household_id,
  r.status,
  r.latitude,
  r.longitude,
  r.created_at
FROM residents r;

-- Dashboard summary view
CREATE OR REPLACE VIEW v_dashboard_stats AS
SELECT
  (SELECT COUNT(*) FROM residents WHERE status != 'Inactive')          AS total_residents,
  (SELECT COUNT(*) FROM residents WHERE is_household_head = 1)         AS family_heads,
  (SELECT COUNT(*) FROM households)                                     AS total_households,
  (SELECT COUNT(*) FROM document_requests WHERE status IN ('Pending','Processing')) AS pending_requests,
  (SELECT COUNT(*) FROM document_requests)                              AS total_requests;
