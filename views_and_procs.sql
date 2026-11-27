-- ============================================================================
-- Canine Lineage, Inventory & Asset Tracking System - Stored Procedures (T-SQL)
-- ============================================================================

-- 1. Create a new user account (Password & security answer arrive pre-hashed from API)
CREATE PROCEDURE dbo.usp_CreateUserProfile
    @Username           VARCHAR(50),
    @PasswordHash       VARCHAR(255),
    @SecurityQuestion   VARCHAR(150),
    @SecurityAnswerHash VARCHAR(255),
    @FirstName          VARCHAR(50),
    @LastName           VARCHAR(50),
    @Email              VARCHAR(100),
    @Phone              VARCHAR(20)  = NULL,
    @Address1           VARCHAR(100) = NULL,
    @Address2           VARCHAR(100) = NULL,
    @City               VARCHAR(50)  = NULL,
    @State              CHAR(2)      = NULL,
    @ZipCode            VARCHAR(10)  = NULL
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO dbo.Users (
            Username, PasswordHash, SecurityQuestion, SecurityAnswerHash,
            FirstName, LastName, Email, Phone, Address1, Address2, City, State, ZipCode
        )
        VALUES (
            @Username, @PasswordHash, @SecurityQuestion, @SecurityAnswerHash,
            @FirstName, @LastName, @Email, @Phone, @Address1, @Address2, @City, @State, @ZipCode
        );

        SELECT SCOPE_IDENTITY() AS NewUserId;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- 2. Reset a user's password (after API verifies SecurityAnswerHash)
CREATE PROCEDURE dbo.usp_ResetUserPassword
    @UserId          INT,
    @NewPasswordHash VARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE dbo.Users
        SET PasswordHash = @NewPasswordHash
        WHERE UserId = @UserId;

        IF @@ROWCOUNT = 0
            THROW 50001, 'User account not found.', 1;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- 3. Register a new dog (Validates Sire/Dam sex & DeathDate timelines, sets approvals, flips IsDogOwner)


CREATE PROCEDURE dbo.usp_AddDog
    @OwnerId               INT,
    @DogName               VARCHAR(100),
    @Breed                 VARCHAR(50),
    @Sex                   CHAR(1),
    @BirthDate             DATE,
    @DeathDate             DATE          = NULL,
    @IsFrozenSemenBreeding BIT           = 0,    -- 1. ADD PARAMETER HERE (= 0)
    @Color                 VARCHAR(50)   = NULL,
    @KennelId              INT           = NULL,
    @RegistryId            INT           = NULL,
    @RegistryNumber        VARCHAR(50)   = NULL,
    @SirePublicCode        VARCHAR(20)   = NULL,
    @DamPublicCode         VARCHAR(20)   = NULL,
    @SaleStatus            VARCHAR(20)   = 'Not For Sale',
    @SalePrice             DECIMAL(10,2) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @SireId INT = NULL, @SireOwnerId INT = NULL, @SireSex CHAR(1) = NULL, @SireBirth DATE = NULL, @SireDeath DATE = NULL;
    DECLARE @DamId  INT = NULL, @DamOwnerId  INT = NULL, @DamSex  CHAR(1) = NULL, @DamBirth  DATE = NULL, @DamDeath  DATE = NULL;
    DECLARE @SireApproval VARCHAR(20) = 'Not Applicable';
    DECLARE @DamApproval  VARCHAR(20) = 'Not Applicable';
    DECLARE @NewDogId INT;

    BEGIN TRY
        IF @DeathDate IS NOT NULL AND @SaleStatus IN ('Available', 'Reserved')
            THROW 50002, 'A deceased dog cannot be listed as Available or Reserved.', 1;

        -- Lookup & validate Sire if provided
        IF @SirePublicCode IS NOT NULL AND LTRIM(RTRIM(@SirePublicCode)) <> ''
        BEGIN
            SELECT @SireId = DogId, @SireOwnerId = OwnerId, @SireSex = Sex,
                   @SireBirth = BirthDate, @SireDeath = DeathDate
            FROM dbo.Dogs
            WHERE PublicRegistryCode = @SirePublicCode;

            IF @SireId IS NULL
                THROW 50003, 'Sire PublicRegistryCode was not found.', 1;
            IF @SireSex <> 'M'
                THROW 50004, 'Selected Sire must be Male (M).', 1;
            IF @BirthDate <= @SireBirth
                THROW 50005, 'Puppy BirthDate must be after the Sire''s BirthDate.', 1;

            -- 2. CHECK THE FLAG HERE (Only enforce 65-day post-death rule if NOT frozen semen)
            IF @IsFrozenSemenBreeding = 0
               AND @SireDeath IS NOT NULL
               AND @BirthDate > DATEADD(DAY, 65, @SireDeath)
                THROW 50006, 'Puppy BirthDate exceeds 65 days after Sire''s DeathDate. Enable IsFrozenSemenBreeding if applicable.', 1;

            SET @SireApproval = CASE WHEN @SireOwnerId = @OwnerId THEN 'Approved' ELSE 'Pending' END;
        END

        -- Lookup & validate Dam if provided
        IF @DamPublicCode IS NOT NULL AND LTRIM(RTRIM(@DamPublicCode)) <> ''
        BEGIN
            SELECT @DamId = DogId, @DamOwnerId = OwnerId, @DamSex = Sex,
                   @DamBirth = BirthDate, @DamDeath = DeathDate
            FROM dbo.Dogs
            WHERE PublicRegistryCode = @DamPublicCode;

            IF @DamId IS NULL
                THROW 50007, 'Dam PublicRegistryCode was not found.', 1;
            IF @DamSex <> 'F'
                THROW 50008, 'Selected Dam must be Female (F).', 1;
            IF @BirthDate <= @DamBirth
                THROW 50009, 'Puppy BirthDate must be after the Dam''s BirthDate.', 1;
            IF @DamDeath IS NOT NULL AND @BirthDate > @DamDeath
                THROW 50010, 'Puppy BirthDate cannot be after the Dam''s DeathDate.', 1;

            SET @DamApproval = CASE WHEN @DamOwnerId = @OwnerId THEN 'Approved' ELSE 'Pending' END;
        END

        BEGIN TRANSACTION;

        INSERT INTO dbo.Dogs (
            OwnerId, KennelId, RegistryId, RegistryNumber, DogName, Breed, Sex,
            Color, BirthDate, DeathDate, IsFrozenSemenBreeding, -- 3. ADD COLUMN NAME HERE
            SireId, DamId, SireApprovalStatus, DamApprovalStatus, SaleStatus, SalePrice
        )
        VALUES (
            @OwnerId, @KennelId, @RegistryId, @RegistryNumber, @DogName, @Breed, @Sex,
            @Color, @BirthDate, @DeathDate, @IsFrozenSemenBreeding, -- 4. ADD VARIABLE HERE
            @SireId, @DamId, @SireApproval, @DamApproval, @SaleStatus, @SalePrice
        );

        SET @NewDogId = SCOPE_IDENTITY();

        UPDATE dbo.Users
        SET IsDogOwner = 1
        WHERE UserId = @OwnerId AND IsDogOwner = 0;

        SELECT DogId, PublicRegistryCode, IsFrozenSemenBreeding, SireApprovalStatus, DamApprovalStatus
        FROM dbo.Dogs
        WHERE DogId = @NewDogId;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO


