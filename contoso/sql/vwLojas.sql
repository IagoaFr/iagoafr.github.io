-- Dimensão de lojas: todas as lojas (ativas e fechadas) com país e continente.
-- LEFT JOIN para não perder loja sem geografia cadastrada.
CREATE VIEW vwLojas AS
SELECT
    Lojas.StoreKey,
    Lojas.StoreName,
    Lojas.StoreType,
    Lojas.[Status],
    Geografia.RegionCountryName AS 'Country',
    Geografia.ContinentName     AS 'Continent'
FROM DimStore Lojas
LEFT JOIN DimGeography Geografia
    ON Lojas.GeographyKey = Geografia.GeographyKey;
