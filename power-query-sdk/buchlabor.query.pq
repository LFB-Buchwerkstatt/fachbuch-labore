let
    Ergebnis = Table.Buffer(Buchlabor.Contents()),
    Fehler = Table.SelectRows(Ergebnis, each [Bestanden] <> true)
in
    if Table.RowCount(Ergebnis) = 70 and Table.IsEmpty(Fehler)
    then Ergebnis
    else error Error.Record("Buchlabor.Pruefung",
        Text.Combine(List.Transform(Table.ToRecords(Fehler), each
            [Fall] & " | " & Text.From([Fehlergrund] ?? "Erwartung") & " | " &
            Text.From([Nachricht] ?? "Erwartete Ausnahme war nicht sichtbar.")), "#(lf)"), Fehler)
