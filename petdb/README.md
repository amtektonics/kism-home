# PetDB maintenance schema

Copy these files into a PetDB instance's `config/sql/` folder, or paste them into the admin console:

- `tables.json` creates `people` and `tasks`
- `queries.json` publishes `open_tasks`, `completed_tasks`, and `active_people`
- `functions.json` publishes `create_task`, `update_task`, `complete_task`, `add_person`, and `set_person_active`

`complete_task` records who finished the work. If the task repeats, it inserts the same kind of task due `interval_days` after completion.
