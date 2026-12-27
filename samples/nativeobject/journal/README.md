# Journal

`TPHPClass.NativeObject`: each PHP object owns a `TJournalFile`, freed by
`close()` or when PHP destroys the object. Clones share it.

    make test-samples
