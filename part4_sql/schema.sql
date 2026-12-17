
PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS violations;
DROP TABLE IF EXISTS inspections;
DROP TABLE IF EXISTS establishments;
DROP TABLE IF EXISTS violation_codes;

CREATE TABLE establishments (
    est_id TEXT PRIMARY KEY NOT NULL,
    name TEXT,
    address TEXT,
    borough TEXT,
    zip_code TEXT,
    cuisine TEXT,
    group_outlets INTEGER,
    permit_date TEXT
);

CREATE TABLE violation_codes (
    violation_code TEXT PRIMARY KEY NOT NULL,
    description TEXT,
    category TEXT,
    is_critical INTEGER NOT NULL CHECK (is_critical IN (0, 1)),
    points INTEGER NOT NULL CHECK (points >= 0)
);

CREATE TABLE inspections (
    inspection_id TEXT PRIMARY KEY NOT NULL,
    est_id TEXT NOT NULL,
    inspection_date TEXT NOT NULL,
    inspection_type TEXT,
    action TEXT,
    score INTEGER NOT NULL CHECK (score >= 0),
    grade TEXT,
    score_band TEXT CHECK (score_band IN ('A', 'B', 'C')),
    year INTEGER CHECK (year BETWEEN 2022 AND 2025),
    month INTEGER CHECK (month BETWEEN 1 AND 12),
    FOREIGN KEY (est_id) REFERENCES establishments(est_id)
);

CREATE TABLE violations (
    violation_id TEXT PRIMARY KEY NOT NULL,
    inspection_id TEXT NOT NULL,
    violation_code TEXT NOT NULL,
    critical_flag INTEGER NOT NULL CHECK (critical_flag IN (0, 1)),
    FOREIGN KEY (inspection_id) REFERENCES inspections(inspection_id),
    FOREIGN KEY (violation_code) REFERENCES violation_codes(violation_code)
);

CREATE INDEX idx_ins_est ON inspections(est_id);
CREATE INDEX idx_vio_ins ON violations(inspection_id);
CREATE INDEX idx_vio_code ON violations(violation_code);
