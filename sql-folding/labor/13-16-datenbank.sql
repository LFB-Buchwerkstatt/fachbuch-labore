-- Im privaten Laborschema einer SQL-Server-Datenbank ausführen.
-- Der Tabellenname ist neu zu verwenden. Die Quelle zunächst leer anlegen.
CREATE TABLE dbo.PqBetriebLieferung (
    LieferID int NOT NULL PRIMARY KEY,
    ErfasstAm datetime2(0) NOT NULL,
    Region char(2) NOT NULL,
    Cent bigint NOT NULL,
    Notiz nvarchar(240) NOT NULL
);

WITH Ziffer(n) AS (
    SELECT n FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) AS z(n)
), Folge(lieferID) AS (
    SELECT 1 + a.n + b.n * 10 + c.n * 100 + d.n * 1000
    FROM Ziffer a CROSS JOIN Ziffer b CROSS JOIN Ziffer c CROSS JOIN Ziffer d
)
INSERT INTO dbo.PqBetriebLieferung (LieferID, ErfasstAm, Region, Cent, Notiz)
SELECT LieferID,
       DATEADD(day, (LieferID - 1) % 100, CONVERT(datetime2(0), '2026-01-01T00:00:00', 126)),
       CASE WHEN LieferID % 2 = 0 THEN 'NO' ELSE 'SU' END,
       100 + LieferID,
       REPLICATE(N'x', 220)
FROM Folge;

SELECT COUNT_BIG(*) AS Zeilen, SUM(Cent) AS Cent
FROM dbo.PqBetriebLieferung
WHERE ErfasstAm >= '2026-02-01T00:00:00' AND ErfasstAm < '2026-03-01T00:00:00';
-- Soll: 2800 Zeilen, 14267400 Cent.
