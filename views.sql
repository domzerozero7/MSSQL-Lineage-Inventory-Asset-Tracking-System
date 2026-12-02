CREATE OR ALTER VIEW dbo.vw_DogPedigreeAncestors
AS
WITH PedigreeCTE AS (
    -- Anchor: direct parents (1 generation back)
    SELECT
        d.DogId,
        d.PublicRegistryCode AS SubjectCode,
        d.DogName          AS SubjectName,
        p.DogId            AS AncestorId,
        p.PublicRegistryCode AS AncestorCode,
        p.DogName          AS AncestorName,
        CAST(role_map.RoleName AS VARCHAR(10)) AS AncestorRole,
        1                  AS GenerationsBack,
        CAST(
            d.PublicRegistryCode + ' > ' + role_map.RoleName + ':' + p.PublicRegistryCode
            AS VARCHAR(500)
        )                  AS LineagePath
    FROM dbo.Dogs AS d
    CROSS APPLY (
        VALUES ('Sire', d.SireId), ('Dam', d.DamId)
    ) AS role_map(RoleName, ParentId)
    INNER JOIN dbo.Dogs AS p
        ON p.DogId = role_map.ParentId

    UNION ALL

    -- Recursive step: walk further up SireId / DamId up to 6 generations back
    SELECT
        cte.DogId,
        cte.SubjectCode,
        cte.SubjectName,
        p.DogId            AS AncestorId,
        p.PublicRegistryCode AS AncestorCode,
        p.DogName          AS AncestorName,
        CAST(role_map.RoleName AS VARCHAR(10)) AS AncestorRole,
        cte.GenerationsBack + 1,
        CAST(
            cte.LineagePath + ' > ' + role_map.RoleName + ':' + p.PublicRegistryCode
            AS VARCHAR(500)
        )
    FROM PedigreeCTE AS cte
    INNER JOIN dbo.Dogs AS cur
        ON cur.DogId = cte.AncestorId
    CROSS APPLY (
        VALUES ('Sire', cur.SireId), ('Dam', cur.DamId)
    ) AS role_map(RoleName, ParentId)
    INNER JOIN dbo.Dogs AS p
        ON p.DogId = role_map.ParentId
    WHERE cte.GenerationsBack < 6
)
SELECT
    DogId,
    SubjectCode,
    SubjectName,
    GenerationsBack,
    AncestorRole,
    AncestorId,
    AncestorCode,
    AncestorName,
    LineagePath
FROM PedigreeCTE;
GO
