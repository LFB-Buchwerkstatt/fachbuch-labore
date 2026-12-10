let
    Ergebnis = Table.Buffer(Buchlabor.Contents()),
    Fehler = Table.SelectRows(Ergebnis, each [Bestanden] <> true)
in
    if Table.RowCount(Ergebnis) = 69 and Table.IsEmpty(Fehler)
    then Ergebnis
    else error Error.Record("Buchlabor.Pruefung", "Mindestens ein Fall weicht ab.", Fehler)
