/***************************************************************************************************
* TRIGGER : GESTION AUTOMATIQUE DES PRODUITS EXPIRÉS
* Compatible PostgreSQL 12+
***************************************************************************************************/

---------------------------------------------------------------------------------------------------
-- TABLE DES PRODUITS
---------------------------------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS produits (
    id_produit SERIAL PRIMARY KEY,
    code_produit VARCHAR(30) UNIQUE NOT NULL,
    nom_produit VARCHAR(200) NOT NULL,
    categorie VARCHAR(100),
    date_fabrication DATE,
    date_expiration DATE NOT NULL,
    quantite INTEGER DEFAULT 0,
    prix_achat NUMERIC(12,2),
    prix_vente NUMERIC(12,2),
    statut VARCHAR(30) DEFAULT 'VALIDE'
);

---------------------------------------------------------------------------------------------------
-- TABLE DES PRODUITS EXPIRÉS
---------------------------------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS produits_expires (
    id_expire SERIAL PRIMARY KEY,
    id_produit INTEGER,
    code_produit VARCHAR(30),
    nom_produit VARCHAR(200),
    date_expiration DATE,
    quantite INTEGER,
    date_detection TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

---------------------------------------------------------------------------------------------------
-- FONCTION TRIGGER
---------------------------------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION verifier_produit_expire()
RETURNS TRIGGER
LANGUAGE plpgsql
AS
$$
BEGIN

    -------------------------------------------------------------------------
    -- Vérifie si le produit est expiré
    -------------------------------------------------------------------------
    IF NEW.date_expiration < CURRENT_DATE THEN

        ---------------------------------------------------------------------
        -- Mise à jour du statut
        ---------------------------------------------------------------------
        NEW.statut := 'EXPIRÉ';

        ---------------------------------------------------------------------
        -- Enregistrement dans la table historique
        ---------------------------------------------------------------------
        INSERT INTO produits_expires
        (
            id_produit,
            code_produit,
            nom_produit,
            date_expiration,
            quantite
        )
        VALUES
        (
            NEW.id_produit,
            NEW.code_produit,
            NEW.nom_produit,
            NEW.date_expiration,
            NEW.quantite
        );

    ELSE

        NEW.statut := 'VALIDE';

    END IF;

    RETURN NEW;

END;
$$;

---------------------------------------------------------------------------------------------------
-- TRIGGER
---------------------------------------------------------------------------------------------------

DROP TRIGGER IF EXISTS trg_verifier_expiration
ON produits;

CREATE TRIGGER trg_verifier_expiration
BEFORE INSERT OR UPDATE
ON produits
FOR EACH ROW
EXECUTE FUNCTION verifier_produit_expire();

---------------------------------------------------------------------------------------------------
-- DONNÉES DE TEST
---------------------------------------------------------------------------------------------------

INSERT INTO produits
(
    code_produit,
    nom_produit,
    categorie,
    date_fabrication,
    date_expiration,
    quantite,
    prix_achat,
    prix_vente
)
VALUES
('PR001','Lait','Alimentaire','2025-12-01','2026-03-01',50,2.00,3.00),
('PR002','Yaourt','Alimentaire','2025-10-01','2026-06-20',25,1.00,2.00),
('PR003','Jus Orange','Boisson','2025-09-01','2026-12-31',100,1.50,2.50);

---------------------------------------------------------------------------------------------------
-- CONSULTATION DES PRODUITS EXPIRÉS
---------------------------------------------------------------------------------------------------

SELECT *
FROM produits
WHERE statut='EXPIRÉ';

---------------------------------------------------------------------------------------------------
-- HISTORIQUE DES PRODUITS EXPIRÉS
---------------------------------------------------------------------------------------------------

SELECT *
FROM produits_expires
ORDER BY date_detection DESC;