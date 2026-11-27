-- 1. Kennels (Parent Table)
CREATE TABLE Kennels (
    KennelId INT IDENTITY(1,1) NOT NULL PRIMARY KEY, -- Automatically creates Clustered Index
    KennelName VARCHAR(100) NOT NULL,
    Website VARCHAR(255) NULL,
    Description VARCHAR(500) NULL
);

-- 2. DogOwner (References Kennels)
CREATE TABLE Users (
    UserId INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Username     VARCHAR(50)  NOT NULL UNIQUE,
    PasswordHash VARCHAR(255) NOT NULL,
    KennelId INT NULL,
    FirstName VARCHAR(50) NOT NULL,
    LastName VARCHAR(50) NOT NULL,
    Phone VARCHAR(20) NULL,
    Email VARCHAR(100) NULL,
    Address1 VARCHAR(100) NULL,
    Address2 VARCHAR(100) NULL,
    City VARCHAR(50) NULL,
    State CHAR(2) NULL,
    ZipCode VARCHAR(10) NULL,
    IsDogOwner BIT          NOT NULL DEFAULT 0,
    CreatedAt  DATETIME2    NOT NULL DEFAULT
    CONSTRAINT FK_DogOwner_Kennels FOREIGN KEY (KennelId) REFERENCES Kennels(KennelId)
);

-- 3. Registry (Lookup Table for Kennel Clubs e.g., AKC, UKC)
CREATE TABLE Registry (
    RegistryId INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    RegistryName VARCHAR(100) NOT NULL,
    City VARCHAR(50) NULL,
    State CHAR(2) NULL
);

-- 4. Measurements (Physical Dimensions)
CREATE TABLE Measurements (
    MeasurementId INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    HeadSize DECIMAL(5,2) NULL,
    Height DECIMAL(5,2) NULL,
    Width DECIMAL(5,2) NULL,
    NeckGirth DECIMAL(5,2) NULL,
    ChestSpan DECIMAL(5,2) NULL,
    BackLength DECIMAL(5,2) NULL,
    Weight DECIMAL(5,2) NULL,
    TailLength DECIMAL(5,2) NULL,
    SnoutLength DECIMAL(5,2) NULL,
    MeasuredDate DATE NOT NULL DEFAULT GETDATE()
);

-- 5. Dogs (Core Entity with Self-Referencing Pedigree FKs)
CREATE TABLE Dogs (
    DogId INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
     PublicRegistryCode AS ('REG-' + RIGHT('000000' + CAST(DogId AS VARCHAR(6)), 6)) PERSISTED UNIQUE,
    DogName VARCHAR(100) NOT NULL,
    OwnerId INT NOT NULL,
    Breed VARCHAR(50) NOT NULL,
    Sex CHAR(1) NOT NULL CHECK (Sex IN ('M', 'F')),
    SireId INT NULL,
    DamId INT NULL,
    MeasurementId INT NULL,
    RegistryId INT NULL,
    CertificateNumber VARCHAR(50) NULL,
    DateOfBirth DATE NULL,
    DateOfDeath DATE NULL,
    SaleStatus VARCHAR(20) NOT NULL DEFAULT 'Not For Sale' 
        CHECK (SaleStatus IN ('Available', 'Reserved', 'Sold', 'Not For Sale')),
    AskingPrice DECIMAL(10,2) NULL,
    --get certification that parents are infact parents
    SireApprovalStatus VARCHAR(20) NOT NULL DEFAULT 'Not Applicable'
       CHECK (SireApprovalStatus IN ('Not Applicable', 'Pending', 'Approved', 'Rejected')),
    DamApprovalStatus VARCHAR(20) NOT NULL DEFAULT 'Not Applicable'
        CHECK (DamApprovalStatus IN ('Not Applicable', 'Pending', 'Approved', 'Rejected')),

    

    CONSTRAINT FK_Dogs_DogOwner FOREIGN KEY (OwnerId) REFERENCES DogOwner(OwnerId),
    CONSTRAINT FK_Dogs_Sire FOREIGN KEY (SireId) REFERENCES Dogs(DogId),
    CONSTRAINT FK_Dogs_Dam FOREIGN KEY (DamId) REFERENCES Dogs(DogId),
    CONSTRAINT FK_Dogs_Measurements FOREIGN KEY (MeasurementId) REFERENCES Measurements(MeasurementId),
    CONSTRAINT FK_Dogs_Registry FOREIGN KEY (RegistryId) REFERENCES Registry(RegistryId)
);

-- Non-Clustered Indexes for Foreign Keys & Common Searches
CREATE NONCLUSTERED INDEX IX_Dogs_OwnerId ON Dogs(OwnerId);
CREATE NONCLUSTERED INDEX IX_Dogs_SireId ON Dogs(SireId);
CREATE NONCLUSTERED INDEX IX_Dogs_DamId ON Dogs(DamId);
CREATE NONCLUSTERED INDEX IX_Dogs_SaleStatus_Breed ON Dogs(SaleStatus, Breed);
CREATE NONCLUSTERED INDEX IX_DogOwner_LastName ON DogOwner(LastName);
