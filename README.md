# Canine Lineage, Inventory & Asset Tracking Database (T-SQL)

A relational Microsoft SQL Server backend designed to manage dog registrations, multi-generational pedigree lineage, kennel inventory, and marketplace listings. All write operations are encapsulated in transactional stored procedures built for clean REST API integration.

## Repository Structure

```text
├── 01_schema.sql          # Core tables, primary/foreign keys, and constraints
├── 02_views.sql           # Read-only views for lineage lookups and active listings
├── 03_stored_procs.sql    # Transactional API stored procedures with validation & error handling
├── 04_seed_data.sql       # Sample records for local testing
└── README.md
```

## Key Features & Business Rules

* **Transactional Integrity:** Every write procedure uses explicit `BEGIN TRANSACTION` / `COMMIT` blocks with `TRY/CATCH` rollbacks so partial writes never corrupt relational state.
* **API-Ready Error Handling:** Validation failures throw standardized custom error codes (`50001`–`50012`) with descriptive messages so the application layer can return accurate HTTP responses without parsing raw SQL exceptions.
* **Pedigree & Biological Validation (`usp_AddDog`):**
  * Verifies Sire (`M`) and Dam (`F`) registry codes and sex constraints prior to registration.
  * Enforces timeline rules ensuring offspring birth dates occur after parent birth dates and prior to a Dam's death date.
  * Enforces a 65-day post-mortem gestation limit for natural breedings while supporting a `@IsFrozenSemenBreeding` override flag.
* **Ownership & Approval Workflows:**
  * Automatically sets Sire/Dam approval status to `Approved` when the registering user owns the parent dog, or flags it as `Pending` for third-party verification.
  * Validates record ownership (`WHERE DogId = @DogId AND OwnerId = @OwnerId`) before allowing profile updates and prevents deceased animals from being listed as `Available` or `Reserved`.
* **Security-First User Management:** Expects pre-hashed passwords and security answers from the API layer (`usp_CreateUserProfile`, `usp_ResetUserPassword`) and never stores plaintext credentials.

## Stored Procedures Overview

| Procedure | Purpose |
| :--- | :--- |
| `dbo.usp_CreateUserProfile` | Creates a new user account with pre-hashed credentials and returns `NewUserId`. |
| `dbo.usp_ResetUserPassword` | Updates a user's password hash after API-level security verification. |
| `dbo.usp_AddDog` | Validates lineage, dates, and breeding rules, inserts a new dog record, and flips `IsDogOwner` on the user profile. |
| `dbo.usp_UpdateDogProfile` | Verifies ownership and updates dog metadata, kennel assignment, and sale status. |

## Setup & Execution

1. Open **SQL Server Management Studio (SSMS)** or **Azure Data Studio** connected to an MS SQL Server instance.
2. Create a target database (e.g., `CREATE DATABASE CanineLineageDB;`).
3. Execute the scripts in numerical order:
   1. `01_schema.sql`
   2. `02_views.sql`
   3. `03_stored_procs.sql`
   4. `04_seed_data.sql` *(optional)*

## Repository Contents
* `schema.sql` — DDL script creating tables, primary/foreign key constraints, `CHECK` constraints, and non-clustered indexes.
