-- =====================================================================
-- Cultural Facilities Database (Oracle SQL / PL-SQL)
-- Models provinces, municipalities, cultural facilities and the
-- activities hosted at each facility.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. TABLES
-- ---------------------------------------------------------------------
CREATE TABLE PROVINCE (
    ProvinceID    NUMBER PRIMARY KEY,
    ProvinceName  VARCHAR2(100) NOT NULL
);

CREATE TABLE MUNICIPALITY (
    MunicipalityID    NUMBER PRIMARY KEY,
    MunicipalityName  VARCHAR2(100) NOT NULL,
    Population        NUMBER,
    ProvinceID        NUMBER,
    FOREIGN KEY (ProvinceID) REFERENCES PROVINCE(ProvinceID)
);

CREATE TABLE CULTURAL_FACILITY (
    FacilityID      NUMBER PRIMARY KEY,
    FacilityName    VARCHAR2(100) NOT NULL,
    Capacity        NUMBER,
    MunicipalityID  NUMBER,
    FOREIGN KEY (MunicipalityID) REFERENCES MUNICIPALITY(MunicipalityID)
);

CREATE TABLE ACTIVITY (
    ActivityID    NUMBER PRIMARY KEY,
    ActivityName  VARCHAR2(100) NOT NULL
);

-- Link table: which activities take place at which facility (many-to-many)
CREATE TABLE USES (
    FacilityID  NUMBER,
    ActivityID  NUMBER,
    PRIMARY KEY (FacilityID, ActivityID),
    FOREIGN KEY (FacilityID) REFERENCES CULTURAL_FACILITY(FacilityID),
    FOREIGN KEY (ActivityID) REFERENCES ACTIVITY(ActivityID)
);

-- ---------------------------------------------------------------------
-- 2. SEQUENCES (auto-numbering for primary keys)
-- ---------------------------------------------------------------------
CREATE SEQUENCE province_seq     START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE municipality_seq START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE facility_seq     START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE activity_seq     START WITH 1 INCREMENT BY 1 NOCACHE;

-- ---------------------------------------------------------------------
-- 3. SAMPLE DATA
-- ---------------------------------------------------------------------
INSERT INTO PROVINCE (ProvinceID, ProvinceName) VALUES (province_seq.NEXTVAL, 'Gauteng');
INSERT INTO PROVINCE (ProvinceID, ProvinceName) VALUES (province_seq.NEXTVAL, 'Western Cape');
INSERT INTO PROVINCE (ProvinceID, ProvinceName) VALUES (province_seq.NEXTVAL, 'KwaZulu-Natal');

INSERT INTO MUNICIPALITY (MunicipalityID, MunicipalityName, Population, ProvinceID)
VALUES (municipality_seq.NEXTVAL, 'Johannesburg', 5500000,
        (SELECT ProvinceID FROM PROVINCE WHERE ProvinceName = 'Gauteng'));
INSERT INTO MUNICIPALITY (MunicipalityID, MunicipalityName, Population, ProvinceID)
VALUES (municipality_seq.NEXTVAL, 'Tshwane', 3300000,
        (SELECT ProvinceID FROM PROVINCE WHERE ProvinceName = 'Gauteng'));
INSERT INTO MUNICIPALITY (MunicipalityID, MunicipalityName, Population, ProvinceID)
VALUES (municipality_seq.NEXTVAL, 'Cape Town', 4300000,
        (SELECT ProvinceID FROM PROVINCE WHERE ProvinceName = 'Western Cape'));
INSERT INTO MUNICIPALITY (MunicipalityID, MunicipalityName, Population, ProvinceID)
VALUES (municipality_seq.NEXTVAL, 'eThekwini', 3900000,
        (SELECT ProvinceID FROM PROVINCE WHERE ProvinceName = 'KwaZulu-Natal'));

INSERT INTO CULTURAL_FACILITY (FacilityID, FacilityName, Capacity, MunicipalityID)
VALUES (facility_seq.NEXTVAL, 'Joburg Theatre', 1500,
        (SELECT MunicipalityID FROM MUNICIPALITY WHERE MunicipalityName = 'Johannesburg'));
INSERT INTO CULTURAL_FACILITY (FacilityID, FacilityName, Capacity, MunicipalityID)
VALUES (facility_seq.NEXTVAL, 'Tshwane Community Hall', 800,
        (SELECT MunicipalityID FROM MUNICIPALITY WHERE MunicipalityName = 'Tshwane'));
INSERT INTO CULTURAL_FACILITY (FacilityID, FacilityName, Capacity, MunicipalityID)
VALUES (facility_seq.NEXTVAL, 'Artscape', 2000,
        (SELECT MunicipalityID FROM MUNICIPALITY WHERE MunicipalityName = 'Cape Town'));
INSERT INTO CULTURAL_FACILITY (FacilityID, FacilityName, Capacity, MunicipalityID)
VALUES (facility_seq.NEXTVAL, 'Durban ICC', 3500,
        (SELECT MunicipalityID FROM MUNICIPALITY WHERE MunicipalityName = 'eThekwini'));

INSERT INTO ACTIVITY (ActivityID, ActivityName) VALUES (activity_seq.NEXTVAL, 'Music');
INSERT INTO ACTIVITY (ActivityID, ActivityName) VALUES (activity_seq.NEXTVAL, 'Drama');
INSERT INTO ACTIVITY (ActivityID, ActivityName) VALUES (activity_seq.NEXTVAL, 'Art Exhibition');

-- USES has a composite primary key, so no sequence is needed
INSERT INTO USES (FacilityID, ActivityID)
VALUES ((SELECT FacilityID FROM CULTURAL_FACILITY WHERE FacilityName = 'Joburg Theatre'),
        (SELECT ActivityID FROM ACTIVITY WHERE ActivityName = 'Music'));
INSERT INTO USES (FacilityID, ActivityID)
VALUES ((SELECT FacilityID FROM CULTURAL_FACILITY WHERE FacilityName = 'Joburg Theatre'),
        (SELECT ActivityID FROM ACTIVITY WHERE ActivityName = 'Drama'));
INSERT INTO USES (FacilityID, ActivityID)
VALUES ((SELECT FacilityID FROM CULTURAL_FACILITY WHERE FacilityName = 'Artscape'),
        (SELECT ActivityID FROM ACTIVITY WHERE ActivityName = 'Drama'));
INSERT INTO USES (FacilityID, ActivityID)
VALUES ((SELECT FacilityID FROM CULTURAL_FACILITY WHERE FacilityName = 'Durban ICC'),
        (SELECT ActivityID FROM ACTIVITY WHERE ActivityName = 'Art Exhibition'));

COMMIT;

-- ---------------------------------------------------------------------
-- 4. QUERIES
-- ---------------------------------------------------------------------

-- 4.1 How many municipalities have NO facility that hosts music?
--     (Includes municipalities with no facilities at all.)
SELECT COUNT(*) AS No_Music_Municipalities
FROM MUNICIPALITY M
WHERE NOT EXISTS (
    SELECT 1
    FROM CULTURAL_FACILITY F
    JOIN USES U     ON F.FacilityID = U.FacilityID
    JOIN ACTIVITY A ON U.ActivityID = A.ActivityID
    WHERE F.MunicipalityID = M.MunicipalityID
      AND LOWER(A.ActivityName) LIKE '%music%'
);

-- 4.2 Which provinces have an average municipal population of
--     4 million or more?
SELECT P.ProvinceName, ROUND(AVG(M.Population)) AS AvgPopulation
FROM PROVINCE P
JOIN MUNICIPALITY M ON P.ProvinceID = M.ProvinceID
GROUP BY P.ProvinceName
HAVING AVG(M.Population) >= 4000000;

-- ---------------------------------------------------------------------
-- 5. STORED PROCEDURE: capacity utilization per province
--    Utilization % = (number of activities / total seating capacity) * 100
--    Facility activity counts are worked out first so that a facility's
--    capacity is not counted once per activity.
--    Run with:  SET SERVEROUTPUT ON;  EXEC Province_Capacity_Utilization;
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE Province_Capacity_Utilization AS
BEGIN
    FOR rec IN (
        SELECT
            P.ProvinceName,
            COUNT(FA.FacilityID)  AS FacilityCount,
            SUM(FA.Capacity)      AS TotalCapacity,
            SUM(FA.ActivityCount) AS ActivityCount,
            ROUND(SUM(FA.ActivityCount) / NULLIF(SUM(FA.Capacity), 0) * 100, 2)
                AS UtilizationPercentage
        FROM PROVINCE P
        JOIN MUNICIPALITY M ON P.ProvinceID = M.ProvinceID
        JOIN (
            SELECT F.FacilityID, F.MunicipalityID, F.Capacity,
                   COUNT(U.ActivityID) AS ActivityCount
            FROM CULTURAL_FACILITY F
            LEFT JOIN USES U ON F.FacilityID = U.FacilityID
            GROUP BY F.FacilityID, F.MunicipalityID, F.Capacity
        ) FA ON M.MunicipalityID = FA.MunicipalityID
        GROUP BY P.ProvinceName
        ORDER BY UtilizationPercentage DESC
    ) LOOP
        DBMS_OUTPUT.PUT_LINE('Province: '         || rec.ProvinceName);
        DBMS_OUTPUT.PUT_LINE('Facilities: '       || rec.FacilityCount);
        DBMS_OUTPUT.PUT_LINE('Total Capacity: '   || rec.TotalCapacity);
        DBMS_OUTPUT.PUT_LINE('Total Activities: ' || rec.ActivityCount);
        DBMS_OUTPUT.PUT_LINE('Utilization %: '    || rec.UtilizationPercentage);
        DBMS_OUTPUT.PUT_LINE('--------------------------------------------');
    END LOOP;
END;
/
