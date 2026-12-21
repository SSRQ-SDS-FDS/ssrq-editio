CREATE TABLE IF NOT EXISTS collaborateurs
(
    id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    forename TEXT NOT NULL,
    namelink TEXT NULL,
    surname TEXT NOT NULL,
    volume_id TEXT NOT NULL,
    FOREIGN KEY (volume_id) REFERENCES volumes (id)
);

CREATE UNIQUE INDEX idx_collaborateurs_name
ON collaborateurs (volume_id, forename, COALESCE(namelink, ''), surname);
