(Server as text, Datenbank as text) as table =>
    let
        Ziel = Sql.Database(Server, Datenbank),
        Basis = Value.NativeQuery(Ziel,
            "SELECT LieferID, ErfasstAm, Region, Cent FROM dbo.PqBetriebLieferung WHERE Region = 'NO'",
            null, [EnableFolding = true]),
        Zeitraum = Table.SelectRows(Basis, each [ErfasstAm] >= #datetime(2026, 2, 1, 0, 0, 0)
            and [ErfasstAm] < #datetime(2026, 3, 1, 0, 0, 0)),
        Projektion = Table.SelectColumns(Zeitraum, {"LieferID", "ErfasstAm", "Cent"})
    in
        Projektion
