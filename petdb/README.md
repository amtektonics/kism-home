# PetDB maintenance schema

Copy these files into a PetDB instance's `config/sql/` folder, or paste them into the admin console:

- `tables.json` creates `people`, `groups`, `person_groups`, and `tasks`
- `queries.json` publishes `open_tasks`, `completed_tasks`, `active_people`, `active_groups`, and `person_group_links`
- `functions.json` publishes task, people, and group functions, including `create_group`, `set_group_active`, and `set_person_groups`

`complete_task` records who finished the work. If the task repeats, it inserts the same kind of task due `interval_days` after completion, keeping the same group. A task with no `group_id` is for every group. Restart PetDB after copying these files so the new columns, views, and functions are published. If PetDB still has the old `create_task` or `update_task` signatures, drop those leftover overloads in Postgres.
