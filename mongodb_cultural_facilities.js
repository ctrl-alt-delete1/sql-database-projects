// =====================================================================
// Cultural Facilities Database (MongoDB / mongosh)
// The same domain as the Oracle version, modelled for MongoDB using
// referenced collections and $lookup joins.
// Run with:  mongosh < mongodb_cultural_facilities.js
// =====================================================================

use("cultural_facilities");

// ---------------------------------------------------------------------
// 1. COLLECTIONS
// ---------------------------------------------------------------------
db.createCollection("provinces");
db.createCollection("municipalities");
db.createCollection("facilities");
db.createCollection("rooms");
db.createCollection("activities");
db.createCollection("activityUse");

// ---------------------------------------------------------------------
// 2. SAMPLE DATA  (short codes are used as _id so joins are readable)
// ---------------------------------------------------------------------
db.provinces.insertMany([
  { _id: "GP",  name: "Gauteng" },
  { _id: "WC",  name: "Western Cape" },
  { _id: "KZN", name: "KwaZulu-Natal" }
]);

db.municipalities.insertMany([
  { _id: "JHB", name: "Johannesburg", population: 5500000, provinceCode: "GP" },
  { _id: "TSH", name: "Tshwane",      population: 3300000, provinceCode: "GP" },
  { _id: "CPT", name: "Cape Town",    population: 4300000, provinceCode: "WC" },
  { _id: "DBN", name: "eThekwini",    population: 3900000, provinceCode: "KZN" }
]);

db.facilities.insertMany([
  { _id: "Arts", name: "Artscape Theatre Centre", capacity: 1500,
    address: "D.F. Malan St, Foreshore, Cape Town, 8001", munCode: "CPT" },
  { _id: "ICC",  name: "Durban ICC", capacity: 3500,
    address: "45 Bram Fischer Rd, Durban, 4001", munCode: "DBN" }
]);

db.rooms.insertMany([
  { roomNo: 1, description: "Main Theatre", facilityId: "Arts" },
  { roomNo: 2, description: "Opera House",  facilityId: "Arts" },
  { roomNo: 1, description: "Hall 1",       facilityId: "ICC"  }
]);

db.activities.insertMany([
  { _id: "MUS01", name: "Music Concert" },
  { _id: "EXH01", name: "Art Exhibition" }
]);

db.activityUse.insertMany([
  { facilityId: "Arts", activityRef: "MUS01", useDate: ISODate("2025-05-20T00:00:00Z") },
  { facilityId: "ICC",  activityRef: "EXH01", useDate: ISODate("2025-06-15T00:00:00Z") }
]);

// ---------------------------------------------------------------------
// 3. QUERIES
// ---------------------------------------------------------------------

// 3.1 A facility together with all of its rooms
db.facilities.aggregate([
  { $match: { _id: "Arts" } },
  { $lookup: {
      from: "rooms",
      localField: "_id",
      foreignField: "facilityId",
      as: "rooms"
  } }
]);

// 3.2 Municipalities with a population of 3.5 million or more
db.municipalities.aggregate([
  { $match: { population: { $gte: 3500000 } } },
  { $project: { name: 1, population: 1, provinceCode: 1 } }
]);

// 3.3 Provinces whose average municipal population is 4 million or more
db.municipalities.aggregate([
  { $group: { _id: "$provinceCode", avgPopulation: { $avg: "$population" } } },
  { $match: { avgPopulation: { $gte: 4000000 } } }
]);

// 3.4 Each activity booking with its facility details
db.activityUse.aggregate([
  { $lookup: { from: "facilities", localField: "facilityId",
               foreignField: "_id", as: "facility" } },
  { $unwind: "$facility" },
  { $project: {
      useDate: 1,
      facilityName: "$facility.name",
      capacity: "$facility.capacity",
      address: "$facility.address"
  } }
]);

// 3.5 Full report: activity -> facility -> municipality -> province
db.activityUse.aggregate([
  { $lookup: { from: "activities", localField: "activityRef",
               foreignField: "_id", as: "activity" } },
  { $unwind: "$activity" },

  { $lookup: { from: "facilities", localField: "facilityId",
               foreignField: "_id", as: "facility" } },
  { $unwind: "$facility" },

  { $lookup: { from: "municipalities", localField: "facility.munCode",
               foreignField: "_id", as: "municipality" } },
  { $unwind: "$municipality" },

  { $lookup: { from: "provinces", localField: "municipality.provinceCode",
               foreignField: "_id", as: "province" } },
  { $unwind: "$province" },

  { $project: {
      _id: 0,
      useDate: 1,
      activityName: "$activity.name",
      facilityName: "$facility.name",
      capacity: "$facility.capacity",
      address: "$facility.address",
      municipality: "$municipality.name",
      province: "$province.name"
  } }
]);
