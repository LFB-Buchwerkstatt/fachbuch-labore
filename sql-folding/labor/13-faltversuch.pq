(Server as text, Datenbank as text) as table =>
    let
        Quelle = Sql.Database(Server, Datenbank),
        Lieferungen = Quelle{[Schema = "dbo", Item = "PqBetriebLieferung"]}[Data],
        Auswahl = Table.SelectRows(Lieferungen, each [ErfasstAm] >= #datetime(2026, 2, 1, 0, 0, 0)
            and [ErfasstAm] < #datetime(2026, 3, 1, 0, 0, 0)),
        Ausgabe = Table.SelectColumns(Auswahl, {"LieferID", "ErfasstAm", "Cent"})
    in
        Ausgabe
