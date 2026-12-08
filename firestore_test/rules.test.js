const fs = require("node:fs");
const path = require("node:path");
const { after, before, beforeEach, test } = require("node:test");
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require("@firebase/rules-unit-testing");
const {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  query,
  setDoc,
  Timestamp,
  updateDoc,
  where,
  writeBatch,
} = require("firebase/firestore");

const projectId = "demo-auto-garage";

// Booking dates must be today..31 days ahead (WIB), so tests use a date
// relative to now: YYYY-MM-DD in WIB, [daysAhead] days from today.
function futureWibDay(daysAhead) {
  const wib = new Date(Date.now() + 7 * 3600 * 1000 + daysAhead * 86400 * 1000);
  return wib.toISOString().slice(0, 10);
}
let testEnv;

const booking = (userId, status = "Menunggu") => ({
  userId,
  userName: "Pelanggan",
  userPhone: "-",
  vehicleName: "Toyota Avanza",
  vehiclePlat: "B 1234 ABC",
  vehicleYear: 2020,
  vehicleKm: 50000,
  serviceName: "Servis Berkala",
  bookingDate: new Date("2026-10-25T00:00:00Z"),
  bookingTime: "09:00 WIB",
  estimatedCost: 350000,
  status,
  currentStep: 1,
  totalSteps: 5,
  notes: null,
  createdAt: new Date("2026-10-24T00:00:00Z"),
});

const createdAt = Timestamp.fromDate(new Date("2026-10-01T00:00:00Z"));

const profile = (role, name = "Pelanggan") => ({
  name,
  email: "pelanggan@example.com",
  phone: "08123456789",
  address: "Jl. Contoh No. 1",
  role,
  profileCompleted: true,
  createdAt,
});

const vehicle = (userId) => ({
  userId,
  brand: "Toyota",
  model: "Avanza",
  platNumber: "B 1234 ABC",
  year: 2020,
  kilometer: 50000,
});

const verified = (uid) =>
  testEnv.authenticatedContext(uid, { email_verified: true }).firestore();
const unverified = (uid) =>
  testEnv.authenticatedContext(uid, { email_verified: false }).firestore();

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId,
    firestore: {
      host: "127.0.0.1",
      port: 8085,
      rules: fs.readFileSync(path.join(__dirname, "..", "firestore.rules"), "utf8"),
    },
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, "users", "admin-1"), profile("admin", "Admin"));
    await setDoc(doc(db, "users", "customer-1"), profile("user"));
    await setDoc(doc(db, "users", "customer-2"), profile("user"));
    await setDoc(doc(db, "bookings", "booking-1"), booking("customer-1"));
    await setDoc(doc(db, "bookings", "booking-2"), booking("customer-2"));
    await setDoc(
      doc(db, "bookings", "booking-3"),
      booking("customer-1", "Selesai"),
    );
    await setDoc(doc(db, "vehicles", "vehicle-1"), vehicle("customer-1"));
    await setDoc(doc(db, "promos", "promo-seed"), {
      title: "Promo",
      code: "HEMAT10",
      isActive: true,
    });
    await setDoc(doc(db, "notifications", "notif-1"), {
      userId: "customer-1",
      title: "Booking diterima",
      message: "Booking kamu sedang diproses.",
      category: "Booking",
      isRead: false,
      createdAt,
    });
  });
});

after(async () => {
  await testEnv.cleanup();
});


test("users can create own customer profile but cannot claim admin role", async () => {
  // Profile provisioning happens right after signup, before email verification.
  const db = unverified("new-customer");

  await assertSucceeds(
    setDoc(doc(db, "users", "new-customer"), profile("customer", "Baru")),
  );
  await assertFails(
    setDoc(doc(unverified("attacker"), "users", "attacker"), profile("admin")),
  );
  await assertFails(
    setDoc(doc(db, "users", "someone-else"), profile("customer")),
  );
  await assertFails(
    setDoc(doc(unverified("incomplete"), "users", "incomplete"), {
      role: "customer",
      name: "Kurang field",
    }),
  );
});

test("users can read own profile and change only permitted profile fields", async () => {
  const db = verified("customer-1");

  await assertSucceeds(getDoc(doc(db, "users", "customer-1")));
  await assertFails(getDoc(doc(db, "users", "customer-2")));
  await assertSucceeds(
    updateDoc(doc(db, "users", "customer-1"), { name: "Nama baru" }),
  );
  await assertFails(
    updateDoc(doc(db, "users", "customer-1"), { role: "admin" }),
  );
  await assertFails(
    updateDoc(doc(db, "users", "customer-1"), {
      createdAt: Timestamp.fromDate(new Date("2020-01-01T00:00:00Z")),
    }),
  );
});

test("customers can access only their bookings and cancel without editing booking data", async () => {
  const db = verified("customer-1");

  await assertSucceeds(getDoc(doc(db, "bookings", "booking-1")));
  await assertFails(getDoc(doc(db, "bookings", "booking-2")));
  await assertSucceeds(
    getDocs(
      query(collection(db, "bookings"), where("userId", "==", "customer-1")),
    ),
  );
  await assertFails(getDocs(collection(db, "bookings")));
  const day = futureWibDay(7);
  const newBatch = writeBatch(db);
  newBatch.set(doc(db, "bookings", "booking-new"), {
    ...booking("customer-1"),
    bookingDate: new Date(`${day}T05:00:00Z`),
    slotId: `${day}_09:00`,
  });
  newBatch.set(doc(db, "bookingSlots", `${day}_09:00`), {
    bookingIds: ["booking-new"],
  });
  newBatch.update(doc(db, "users", "customer-1"), {
    activeBookingIds: ["booking-new"],
  });
  await assertSucceeds(newBatch.commit());
  await assertFails(
    setDoc(doc(db, "bookings", "booking-spoof"), booking("customer-2")),
  );
  await assertFails(
    setDoc(
      doc(db, "bookings", "booking-fake-completed"),
      booking("customer-1", "Selesai"),
    ),
  );
  await assertSucceeds(
    updateDoc(doc(db, "bookings", "booking-1"), {
      status: "Dibatalkan",
      currentStep: 0,
    }),
  );
  await assertFails(
    updateDoc(doc(db, "bookings", "booking-2"), {
      status: "Dibatalkan",
      currentStep: 0,
    }),
  );
  await assertFails(
    updateDoc(doc(db, "bookings", "booking-new"), { estimatedCost: 1 }),
  );
  await assertFails(
    updateDoc(doc(db, "bookings", "booking-3"), {
      status: "Dibatalkan",
      currentStep: 0,
    }),
  );
  await assertFails(deleteDoc(doc(db, "bookings", "booking-new")));
});

test("admins can manage bookings and service and promo catalogs", async () => {
  const db = verified("admin-1");

  await assertSucceeds(getDocs(collection(db, "bookings")));
  await assertSucceeds(
    updateDoc(doc(db, "bookings", "booking-1"), {
      status: "Proses Pengecekan",
      currentStep: 2,
      estimatedCost: 300000,
    }),
  );
  await assertSucceeds(deleteDoc(doc(db, "bookings", "booking-2")));
  await assertSucceeds(
    setDoc(doc(db, "services", "service-1"), {
      name: "Servis",
      description: "Servis berkala",
      basePrice: 350000,
    }),
  );
  await assertFails(
    setDoc(doc(db, "services", "service-bad"), { name: "Tanpa harga" }),
  );
  await assertSucceeds(
    setDoc(doc(db, "promos", "promo-1"), {
      title: "Promo",
      code: "DISKON20",
      isActive: true,
    }),
  );
  await assertSucceeds(
    setDoc(doc(db, "notifications", "notif-admin"), {
      userId: "customer-1",
      title: "Servis selesai",
      message: "Mobil kamu siap diambil.",
      category: "Booking",
      isRead: false,
      createdAt,
    }),
  );
});

test("admin with unverified email loses admin access", async () => {
  const db = unverified("admin-1");

  await assertFails(getDocs(collection(db, "bookings")));
  await assertFails(deleteDoc(doc(db, "bookings", "booking-2")));
});

test("customers can manage only their own vehicles", async () => {
  const db = verified("customer-1");

  await assertSucceeds(getDoc(doc(db, "vehicles", "vehicle-1")));
  await assertFails(getDoc(doc(db, "vehicles", "vehicle-other")));
  await assertSucceeds(
    setDoc(doc(db, "vehicles", "vehicle-new"), vehicle("customer-1")),
  );
  await assertFails(
    setDoc(doc(db, "vehicles", "vehicle-spoof"), vehicle("customer-2")),
  );
  await assertFails(
    updateDoc(doc(db, "vehicles", "vehicle-1"), { userId: "customer-2" }),
  );
  await assertSucceeds(
    updateDoc(doc(db, "vehicles", "vehicle-1"), { kilometer: 52000 }),
  );
  await assertSucceeds(deleteDoc(doc(db, "vehicles", "vehicle-1")));
});

test("customers can only read and mark their own notifications", async () => {
  const db = verified("customer-1");
  const otherDb = verified("customer-2");

  await assertSucceeds(
    getDocs(
      query(
        collection(db, "notifications"),
        where("userId", "==", "customer-1"),
      ),
    ),
  );
  await assertFails(getDoc(doc(otherDb, "notifications", "notif-1")));
  await assertSucceeds(
    updateDoc(doc(db, "notifications", "notif-1"), { isRead: true }),
  );
  await assertFails(
    updateDoc(doc(db, "notifications", "notif-1"), { title: "Diubah" }),
  );
  await assertFails(
    setDoc(doc(db, "notifications", "notif-self"), {
      userId: "customer-1",
      title: "Palsu",
      message: "Palsu",
      category: "Info",
      isRead: false,
      createdAt,
    }),
  );
});

test("catalog reads are limited as intended and unknown collections are denied", async () => {
  const anonymousDb = testEnv.unauthenticatedContext().firestore();
  const customerDb = verified("customer-1");

  await assertFails(getDocs(collection(anonymousDb, "services")));
  await assertSucceeds(getDocs(collection(customerDb, "services")));
  await assertFails(getDocs(collection(anonymousDb, "promos")));
  await assertSucceeds(getDocs(collection(customerDb, "promos")));
  await assertFails(
    setDoc(doc(customerDb, "services", "service-customer"), {
      name: "Palsu",
      description: "Palsu",
      basePrice: 1,
    }),
  );
  await assertFails(
    setDoc(doc(customerDb, "promos", "promo-customer"), {
      title: "Palsu",
      code: "PALSU",
      isActive: true,
    }),
  );
  await assertFails(getDocs(collection(customerDb, "private-data")));
  await assertFails(
    setDoc(doc(customerDb, "private-data", "document"), { value: true }),
  );
});

test("unverified customers are blocked outside their own profile", async () => {
  const db = unverified("customer-1");

  await assertSucceeds(getDoc(doc(db, "users", "customer-1")));
  await assertFails(getDoc(doc(db, "bookings", "booking-1")));
  await assertFails(
    setDoc(doc(db, "bookings", "booking-unverified"), booking("customer-1")),
  );
  await assertFails(
    setDoc(doc(db, "vehicles", "vehicle-unverified"), vehicle("customer-1")),
  );
  await assertFails(getDocs(collection(db, "promos")));
  await assertFails(
    getDocs(
      query(
        collection(db, "notifications"),
        where("userId", "==", "customer-1"),
      ),
    ),
  );
});
