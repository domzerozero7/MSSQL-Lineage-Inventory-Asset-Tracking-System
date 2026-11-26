# MSSQL-Lineage-Inventory-Asset-Tracking-System
Lineage Database for dogs meant for Kennel owners to display their dogs available stud measurements and lineage
# Canine Pedigree Registry & Sales Management System (T-SQL)

A normalized relational database designed in **Microsoft SQL Server (T-SQL)** to track multi-generation canine lineage, physical conformation measurements, kennel affiliations, ownership history, and sales inventory.

## Architecture & Design Highlights
* **Self-Referencing Lineage:** The `Dogs` table uses self-referencing foreign keys (`SireId` and `DamId`) pointing back to `DogId`, enabling multi-generation pedigree queries without duplicating parent records.
* **Data Integrity & Constraints:** Enforces domain rules via `CHECK` constraints (`Sex`, `SaleStatus`), `FOREIGN KEY` referential integrity, and proper data types (`DATE` for birth/death tracking, `DECIMAL` for physical measurements, and `VARCHAR` for phone/ZIP codes to preserve leading zeros and prevent integer overflow).
* **Indexing Strategy:** Leverages automatic **Clustered Indexes** on surrogate `IDENTITY` primary keys for sequential write efficiency, paired with targeted **Non-Clustered Indexes** on foreign keys (`OwnerId`, `SireId`, `DamId`) and filtered sales/breed lookups (`SaleStatus`, `Breed`).

## Entity-Relationship Diagram (ERD)

```mermaid
erDiagram
    Kennels ||--o{ DogOwner : "affiliates"
    DogOwner ||--o{ Dogs : "owns"
    Registry ||--o{ Dogs : "registers"
    Measurements ||--o| Dogs : "records"
    Dogs ||--o{ Dogs : "sire / dam lineage"

    Kennels {
        int KennelId PK
        varchar KennelName
        varchar Website
        varchar Description
    }
    DogOwner {
        int OwnerId PK
        int KennelId FK
        varchar FirstName
        varchar LastName
        varchar Phone
        varchar Email
        varchar City
        char State
        varchar ZipCode
    }
    Registry {
        int RegistryId PK
        varchar RegistryName
        varchar City
        char State
    }
    Measurements {
        int MeasurementId PK
        decimal HeadSize
        decimal Height
        decimal Weight
        date MeasuredDate
    }
    Dogs {
        int DogId PK
        varchar DogName
        int OwnerId FK
        varchar Breed
        char Sex
        int SireId FK
        int DamId FK
        int MeasurementId FK
        int RegistryId FK
        varchar CertificateNumber
        date DateOfBirth
        varchar SaleStatus
        decimal AskingPrice
    }
```

## Repository Contents
* `schema.sql` — DDL script creating tables, primary/foreign key constraints, `CHECK` constraints, and non-clustered indexes.