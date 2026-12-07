# 0001: engine and repository

- Date: 2026-12-07
- Initials: pending

## Context
The requirement changed from Unity to Godot after the first foundation phases.

## Options
GDScript or C#. Godot's documentation describes C# export to Android as experimental.

## Decision
- Godot 4.7.2 stable, standard build, GDScript.
- Compatibility renderer, for low-end phones.
- The repository root is the project folder. Local study notes and the throwaway prototype sit inside that folder and are excluded: both are in `.gitignore`, the notes folder has a `.gdignore`, and the prototype is a separate Godot project, which Godot skips.
- Git host: not decided.

## Consequences
- The Unity code is not carried over.
- The plan wanted the repository outside any folder holding studied material. It is not, so every build must be checked for foreign content until the folders are moved.

## Verification
`git status` and the APK file list show nothing from the excluded folders.
