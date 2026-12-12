# Cultural Facilities Database

A small database project that models South African provinces, municipalities, cultural facilities (theatres, halls, conference centres) and the activities hosted at them. It is built twice to compare approaches:

- **Relational:** Oracle SQL and PL/SQL
- **Document:** MongoDB (mongosh)

## Files

| File | Description |
|------|-------------|
| `oracle_cultural_facilities.sql` | Tables, sequences, sample data, queries and a stored procedure for Oracle |
| `mongodb_cultural_facilities.js` | Collections, sample data and aggregation queries for MongoDB |

## Relational design (Oracle)

```
PROVINCE 1 ──── * MUNICIPALITY 1 ──── * CULTURAL_FACILITY * ──── * ACTIVITY
                                                       (via USES link table)
```

| Table | Key columns |
|-------|-------------|
| `PROVINCE` | `ProvinceID` (PK), `ProvinceName` |
| `MUNICIPALITY` | `MunicipalityID` (PK), `MunicipalityName`, `Population`, `ProvinceID` (FK) |
| `CULTURAL_FACILITY` | `FacilityID` (PK), `FacilityName`, `Capacity`, `MunicipalityID` (FK) |
| `ACTIVITY` | `ActivityID` (PK), `ActivityName` |
| `USES` | `FacilityID` + `ActivityID` (composite PK, both FKs) |

### What it demonstrates
- Primary keys, foreign keys and a many-to-many link table
- Sequences for auto-numbering IDs
- Inserting related rows using sub-selects instead of hard-coded IDs
- `NOT EXISTS` to find municipalities with no music activity
- `GROUP BY` / `HAVING` to filter provinces by average population
- A PL/SQL stored procedure that reports capacity utilization per province

### Running it
Run the script in SQL*Plus, SQL Developer or Oracle Live SQL. To try the procedure:

```sql
SET SERVEROUTPUT ON;
EXEC Province_Capacity_Utilization;
```

### Expected results with the sample data
- Municipalities with no music: **3** (Tshwane, Cape Town, eThekwini)
- Provinces with average municipal population of at least 4 million: **Gauteng** (4.4M) and **Western Cape** (4.3M)

## Document design (MongoDB)

Collections: `provinces`, `municipalities`, `facilities`, `rooms`, `activities`, `activityUse`.
Short codes such as `"GP"` and `"CPT"` are used as `_id` values so joins are easy to read.

### What it demonstrates
- Creating collections and inserting documents with `insertMany`
- `$lookup` to join collections (facility to rooms)
- `$match` and `$project` to filter and shape results
- `$group` with `$avg` for per-province averages
- A four-way `$lookup` chain: activity, facility, municipality, province

### Running it
```bash
mongosh < mongodb_cultural_facilities.js
```

## Notes
- The utilization procedure counts each facility's capacity once. A naive join between facilities and activities would count capacity once per activity and inflate the total, so facility activity counts are calculated in a sub-query first.
- Sample data is illustrative and not official statistics.
