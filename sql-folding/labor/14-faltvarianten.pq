(Server as text, Datenbank as text, LokalErzwingen as logical) as table =>
    let
        Quelle = Sql.Database(Server, Datenbank){[Schema = "dbo", Item = "PqBetriebLieferung"]}[Data],
        Basis = if LokalErzwingen then Table.StopFolding(Quelle) else Quelle,
        Auswahl = Table.SelectRows(Basis, each [ErfasstAm] >= #datetime(2026, 2, 1, 0, 0, 0)
            and [ErfasstAm] < #datetime(2026, 3, 1, 0, 0, 0)),
        Ausgabe = Table.SelectColumns(Auswahl, {"LieferID", "ErfasstAm", "Cent"})
    in
        Ausgabe
