# Kism Home

Flutter client for tracking continual maintenance in [PetDB](../GO/PetDB). The home board shows overdue tasks first, then work due in the next 7 days.

## PetDB schema

Publish the files in [`petdb/`](petdb/) on the PetDB instance (`tables.json`, `queries.json`, `functions.json`). The people list is published as the `active_people` query, because PetDB saves each query as a view and a view cannot share the `people` table name. The same files are also in the PetDB repo under `config/sql/`. Restart PetDB or save them in the admin console so the tables, views, and functions exist.

## Run

```sh
flutter pub get
flutter run -d windows
flutter run -d android
```

On first launch, enter the PetDB URL or use LAN discovery. Sign in with a PetDB user. Windows is the admin surface: create tasks, manage the people list, and review history. A new task defaults to a calendar due date, with an optional whole number of days from now. People can belong to groups, tasks can be assigned to one group or all groups, and Settings can filter a kiosk or display to one group. Android tablets can turn on kiosk mode in Settings. Leave kiosk mode with the lock button on the board, then enter the kiosk PIN (default `1234`) or the signed-in PetDB password.

Repeat tasks schedule the next copy from the completion time. A yearly task uses 365 days.
