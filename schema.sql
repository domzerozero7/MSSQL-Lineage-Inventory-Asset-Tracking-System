-- 1. Users (Unified account table for prospective buyers, breeders, and owners)
CREATE TABLE dbo.Users (
    UserId INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Username     VARCHAR(50)  NOT NULL UNIQUE,
    PasswordHash VARCHAR(255) NOT NULL,
    SecurityQuestion   VARCHAR(150) NOT NULL,
    SecurityAnswerHash VARCHAR(255) NOT NULL,
    FirstName VARCHAR(50) NOT NULL,
    LastName VARCHAR(50) NOT NULL,
    Phone VARCHAR(20) NULL,
    Email VARCHAR(100) NULL,
    Address1 VARCHAR(100) NULL,
    Address2 VARCHAR(100) NULL,
    City VARCHAR(50) NULL,
    State CHAR(2) NULL,
    ZipCode VARCHAR(10) NULL,
    IsDogOwner         BIT          NOT NULL DEFAULT 0,
    CreatedAt          DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME()
    
);

GO
    -- 2. Roles (Application-level RBAC roles)
CREATE TABLE dbo.Roles (
    RoleId   INT IDENTITY(1, 1) NOT NULL PRIMARY KEY,
    RoleName VARCHAR(30) NOT NULL UNIQUE
);
GO

INSERT INTO dbo.Roles (RoleName)
VALUES ('Member'), ('Verifier'), ('Admin');
GO

-- 3. UserRoles (Many-to-many role assignments per user)
CREATE TABLE dbo.UserRoles (
    UserId     INT NOT NULL,
    RoleId     INT NOT NULL,
    AssignedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT PK_UserRoles PRIMARY KEY (UserId, RoleId),
    CONSTRAINT FK_UserRoles_Users FOREIGN KEY (UserId) REFERENCES dbo.Users(UserId) ON DELETE CASCADE,
    CONSTRAINT FK_UserRoles_Roles FOREIGN KEY (RoleId) REFERENCES dbo.Roles(RoleId)
);

-- 4. Kennels (Breeding facilities / organizations)
CREATE TABLE dbo.Kennels (
    KennelId INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    KennelName VARCHAR(100) NOT NULL,
     City       VARCHAR(50)  NULL,
    State      CHAR(2)      NULL,
    Phone      VARCHAR(20)  NULL,
    Email      VARCHAR(100) NOT NULL UNIQUE,
    Website VARCHAR(255) NULL,
    Description VARCHAR(500) NULL,
    CreatedAt  DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME()
);
GO
-- 5. Registry (Static lookup table for official kennel clubs)

 CREATE TABLE dbo.Registry (
    RegistryId   INT IDENTITY(1,1) PRIMARY KEY,
    RegistryCode VARCHAR(15)  NOT NULL UNIQUE,
    RegistryName VARCHAR(100) NOT NULL UNIQUE
);
GO
 -- Seed standard kennel registries
INSERT INTO dbo.Registry (RegistryCode, RegistryName)
VALUES
    ('AKC', 'American Kennel Club'),
    ('UKC', 'United Kennel Club'),
    ('CKC', 'Canadian Kennel Club'),
    ('FCI', 'Federation Cynologique Internationale'),
    ('ABKC', 'American Bully Kennel Club');
GO
    
-- 6. Dogs (Core asset, inventory, and self-referencing pedigree table)
CREATE TABLE dbo.Dogs (
    DogId INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    PublicRegistryCode AS ('REG-' + RIGHT('000000' + CAST(DogId AS VARCHAR(6)), 6)) PERSISTED UNIQUE,
    OwnerId INT NOT NULL,
    IsFrozenSemenBreeding BIT NOT NULL DEFAULT 0,

    KennelId           INT           NULL,
    RegistryId         INT           NULL,
    RegistryNumber     VARCHAR(50)   NULL,
    DogName VARCHAR(100) NOT NULL,
    Breed VARCHAR(50) NOT NULL,
    Sex CHAR(1) NOT NULL CHECK (Sex IN ('M', 'F')),
    Color              VARCHAR(50)   NULL,
    BirthDate          DATE          NOT NULL,
    DeathDate          DATE          NULL,
    SireId INT NULL,
    DamId INT NULL,

     SireApprovalStatus VARCHAR(20)   NOT NULL DEFAULT 'Not Applicable'
        CHECK (SireApprovalStatus IN ('Not Applicable', 'Pending', 'Approved', 'Rejected')),
    DamApprovalStatus  VARCHAR(20)   NOT NULL DEFAULT 'Not Applicable'
        CHECK (DamApprovalStatus IN ('Not Applicable', 'Pending', 'Approved', 'Rejected')),
    SaleStatus         VARCHAR(20)   NOT NULL DEFAULT 'Not For Sale'
        CHECK (SaleStatus IN ('Available', 'Reserved', 'Sold', 'Not For Sale')),
    SalePrice          DECIMAL(10,2) NULL CHECK (SalePrice >= 0),
    CreatedAt          DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT FK_Dogs_Users    FOREIGN KEY (OwnerId)    REFERENCES dbo.Users(UserId),
    CONSTRAINT FK_Dogs_Kennels  FOREIGN KEY (KennelId)   REFERENCES dbo.Kennels(KennelId),
    CONSTRAINT FK_Dogs_Registry FOREIGN KEY (RegistryId) REFERENCES dbo.Registry(RegistryId),
    CONSTRAINT FK_Dogs_Sire     FOREIGN KEY (SireId)     REFERENCES dbo.Dogs(DogId),
    CONSTRAINT FK_Dogs_Dam      FOREIGN KEY (DamId)      REFERENCES dbo.Dogs(DogId),
    CONSTRAINT CK_Dogs_NotOwnParent CHECK (SireId <> DogId AND DamId <> DogId),
    CONSTRAINT CK_Dogs_DistinctParents CHECK (SireId IS NULL OR DamId IS NULL OR SireId <> DamId),
    CONSTRAINT CK_Dogs_ValidLifespan CHECK (DeathDate IS NULL OR DeathDate >= BirthDate)
    );


-- 7. Measurements (Physical Dimensions)
CREATE TABLE dbo.Measurements (
    MeasurementId    INT IDENTITY(1,1) PRIMARY KEY,
    DogId            INT          NOT NULL,
    WeightLbs        DECIMAL(5,2) NOT NULL CHECK (WeightLbs > 0 AND WeightLbs <= 400),
    ScalePhotoUrl    VARCHAR(500) NULL,
    HeightInches     DECIMAL(5,2) NULL     CHECK (HeightInches > 0 AND HeightInches <= 60),
    HeightPhotoUrl   VARCHAR(500) NULL,
    BackLengthInches DECIMAL(5,2) NULL     CHECK (BackLengthInches > 0 AND BackLengthInches <= 72),
    BackPhotoUrl     VARCHAR(500) NULL,
    ChestWidthInches DECIMAL(5,2) NULL     CHECK (ChestWidthInches > 0 AND ChestWidthInches <= 48),
    ChestPhotoUrl    VARCHAR(500) NULL,
    Notes            VARCHAR(255) NULL,
    RecordedAt       DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),

    CONSTRAINT FK_Measurements_Dogs FOREIGN KEY (DogId)
        REFERENCES dbo.Dogs(DogId) ON DELETE CASCADE
);

-- ============================================================================
-- Performance & Lookup Indexes
-- ============================================================================
CREATE UNIQUE INDEX IX_Dogs_PublicRegistryCode ON dbo.Dogs(PublicRegistryCode);
CREATE INDEX IX_Dogs_OwnerId                   ON dbo.Dogs(OwnerId);
CREATE INDEX IX_Dogs_SireId                    ON dbo.Dogs(SireId);
CREATE INDEX IX_Dogs_DamId                     ON dbo.Dogs(DamId);
CREATE INDEX IX_Dogs_SaleStatus                ON dbo.Dogs(SaleStatus);
CREATE INDEX IX_Measurements_DogId_RecordedAt  ON dbo.Measurements(DogId, RecordedAt DESC);
GO
