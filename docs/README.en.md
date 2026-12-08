[Русский](README.md) · **English**

# DBVM documentation

DBVM database management system documentation (a fork of Altibase Community
Edition): tutorials, how-to guides, reference, protocol description, release
notes.

## About DBVM

DBVM is a general-purpose relational hybrid DBMS: data can be stored both on
disk and in memory. Its architecture, features and SQL syntax follow the
baseline functionality of Oracle Database; the project is being developed
as an alternative to Oracle Database.

**Documentation versions:**

- [Russian version](ru/README.md) — primary.
- [English version](en/README.md) — translation of the Russian version.

## Documentation structure

```
docs/
├── README.md                  # Russian overview of the project and rules (RU)
├── README.en.md               # this file — overview of the project and rules (EN)
├── AGENTS.md                  # process requirements for the AI agent
├── LICENSE                    # documentation license (Apache 2.0)
├── NOTICE                     # copyright notices
├── ru/                        # Russian documentation (primary)
│   ├── README.md              # RU index and entry point to the documentation
│   ├── tutorials/             # tutorials: quick-start, first-database
│   ├── how-to/                # guides: install, configure, backup, replication, dblink,
│   │                          #   migration-oracle, performance-tuning, monitoring, troubleshooting
│   ├── reference/             # reference: SQL, utilities, drivers, integrations,
│   │                          #   parameters, data dictionary, error codes, protocol
│   ├── explanation/           # architecture, storage, mvcc, backup-recovery, replication,
│   │                          #   startup-shutdown, memory-tablespaces, protocol
│   └── release-notes/         # release notes
└── en/                        # English documentation (translation of ru/)
```

## Languages

- `ru/` — **primary documentation**. Text is written and edited here, and
  content decisions are made here. Database terms are used in their established
  form.
- `en/` — **translation of the Russian version**. `en/` has no sources of
  truth of its own: the content of an English document is defined by its `ru/`
  counterpart.
- If `ru/` and `en/` diverge, `ru/` is correct; `en/` is brought in line.
- Work order: first edit the document in `ru/`, then translate its counterpart
  in `en/`. A new document appears in `ru/` first.
- If a translation is not ready yet, a stub in `en/` may point to the Russian
  original.
- Links within a language are relative. Language switches are provided only in
  the root `README.md` and `README.en.md`; documents and section indexes do not
  link between `ru/` and `en/`.

## Sections

Documentation follows [Diátaxis](https://diataxis.fr/). A section is defined
by the reader's request.

| Section | Request | What goes in | What must not |
|---|---|---|---|
| `tutorials/` | "teach me" | step-by-step lessons from scratch built around one end-to-end example | reference tables, option round-ups |
| `how-to/` | "how do I do X" | instructions for a prepared reader | theory, learning from scratch |
| `reference/` | "what is this" | SQL, parameters, system catalogs, error codes, formats | scenarios and reasoning |
| `explanation/` | "why is it so" | architecture, MVCC, storage, log, replication | step-by-step instructions |
| `release-notes/` | "what changed" | changes by version, incompatibilities, upgrade order | general documentation |

Diátaxis applies to user documentation: `tutorials`,
`how-to`, `reference` and `explanation`. Other materials — release notes,
the protocol specification, internal standards and other areas — may have
their own structure and do not have to fit into these four categories.

Rules:

1. A new document goes into the section matching the reader's request, not the
   subsystem.
2. A how-to is named after the task: "make a cold backup", not "backup
   subsystem".
3. Reference must be complete and unambiguous.
4. The protocol is split into a reference part (frames, opcodes) and an
   explanation (session handling, handshake).

## Structure rules

1. Language sections `ru/` and `en/` mirror each other: the same topic has the
   same relative path and the same file name in both directories.
2. File and directory names are Latin in kebab-case (`sql-reference.md`,
   `reference/frames.md`), with no spaces and no transliteration.
3. Every section has a `README.md` — an index with a table of contents and
   links.
4. Images and attachments go into an `assets/` subdirectory next to the
   document.
5. Temporary and personal files (`.bak`, `*.old`, drafts) are not added to
   `docs/`; unfinished material lives on a separate branch.
6. The `docs/` directory holds documentation only: generated files, builds and
   local environments are not added to it.
7. Unfinished pages are marked `> Status: draft.` (RU:
   `> Статус: заготовка.`) and contain one sentence about the future content.

## Text formatting

- Markdown, ATX headings (`#`, `##`, ...), one `#` per document.
- Code and file names in backticks; code blocks with a language.
- Tables for parameters, error codes and mappings; not for long text.
- The glossary uses an “index + term cards” format; both the index and the
  cards are kept in alphabetical order.
- Write in technical language: use established DBMS and database terms, avoid
  colloquial wording. When in doubt, follow the glossary and the documents in
  `reference/`.
- After the navigation line, a document starts with a title and a short purpose
  (1–3 lines).
- Each documentation page describes only current behavior: change history,
  previous bugs and “it used to be” wording are not included. The exception is
  the release notes, where per-version changes are recorded by design.
- Links to sections are relative, with no absolute paths.
- UTF-8 encoding, LF line endings.

## Examples: local environment and container

1. Containers are allowed in all documentation sections and in CI.
2. The container demo is described in `tutorials/quick-start`.
3. Every container example must have: a pinned image version and a cleanup
   command.
4. Never give `--rm` or remove a container without an explicit warning about
   data loss.
5. Container examples must be tested in CI when CI is configured.

## License

Documentation is licensed under the
[Apache License 2.0](LICENSE). Copyright notices are in [NOTICE](NOTICE).
