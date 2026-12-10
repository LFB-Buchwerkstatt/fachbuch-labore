(Server as text, Datenbank as text, Region as text, OptionalNotiz as logical) as table =>
    let
        Quelle = Sql.Database(Server, Datenbank){[Schema = "dbo", Item = "PqBetriebLieferung"]}[Data],
        Monatsfilter = Table.SelectRows(Quelle, each [ErfasstAm] >= #datetime(2026, 2, 1, 0, 0, 0)
            and [ErfasstAm] < #datetime(2026, 3, 1, 0, 0, 0)),
        Werksfilter = Table.SelectRows(Monatsfilter, each [Region] = Region),
        Felder = if OptionalNotiz then {"LieferID", "Cent", "Notiz"} else {"LieferID", "Cent"}
    in
        Table.SelectColumns(Werksfilter, Felder)
