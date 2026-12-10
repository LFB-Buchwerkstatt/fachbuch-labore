(Server as text, Datenbank as text) as table =>
    let
        Quelle = Sql.Database(Server, Datenbank){[Schema = "dbo", Item = "PqBetriebLieferung"]}[Data],
        Auswahl = Table.SelectRows(Quelle, each [ErfasstAm] >= #datetime(2026, 2, 1, 0, 0, 0)
            and [ErfasstAm] < #datetime(2026, 3, 1, 0, 0, 0)),
        Projektion = Table.SelectColumns(Auswahl, {"LieferID", "ErfasstAm", "Cent"}),
        LokaleBasis = Table.StopFolding(Projektion),
        Ausgabe = Table.AddColumn(LokaleBasis, "Beleg", each "L-" & Text.From([LieferID], "de-DE"), type text)
    in
        Ausgabe
