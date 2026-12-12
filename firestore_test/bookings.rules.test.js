const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { after, before, beforeEach, test } = require('node:test');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const {
  arrayRemove,
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  setDoc,
  updateDoc,
  writeBatch,
  Timestamp,
} = require('firebase/firestore');

const rules = readFileSync(join(__dirname, '..', 'firestore.rules'), 'utf8');
let testEnv;
let bookingCounter = 0;

// Booking dates must be today..31 days ahead (WIB), so fixtures use a date
// relative to now: YYYY-MM-DD in WIB, [daysAhead] days from today.
function futureWibDay(daysAhead) {
  const wib = new Date(Date.now() + 7 * 3600 * 1000 + daysAhead * 86400 * 1000);
  return wib.toISOString().slice(0, 10);
}
const DAY = futureWibDay(7);

function slotIdFor(dateStr, bookingTime = '09:00 WIB') {
  const wib = new Date(new Date(dateStr).getTime() + 7 * 3600 * 1000);
  const y = wib.getUTCFullYear();
  const m = String(wib.getUTCMonth() + 1).padStart(2, '0');
  const d = String(wib.getUTCDate()).padStart(2, '0');
  return `${y}-${m}-${d}_${bookingTime.split(' ')[0]}`;
}

const SLOT = slotIdFor(`${DAY}T00:00:00Z`);

function booking(overrides = {}) {
  const dateIso = overrides._dateIso || `${DAY}T00:00:00Z`;
  const time = overrides.bookingTime || '09:00 WIB';
  const copy = { ...overrides };
  delete copy._dateIso;
  return {
    userId: 'customer-1',
    // Seeded customer profiles are named after their UID (customerProfile).
    userName: overrides.userId || 'customer-1',
    userPhone: '-',
    vehicleName: 'Toyota Avanza',
    vehiclePlat: 'B 1234 ABC',
    vehicleYear: 2020,
    vehicleKm: 50000,
    serviceName: 'Servis Berkala',
    bookingDate: Timestamp.fromDate(new Date(dateIso)),
    bookingTime: time,
    slotId: slotIdFor(dateIso, time),
    estimatedCost: 350000,
    status: 'Menunggu',
    currentStep: 1,
    totalSteps: 5,
    notes: null,
    createdAt: Timestamp.fromDate(new Date('2026-10-24T00:00:00Z')),
    ...copy,
  };
}

// Mirrors BookingService.createBooking: booking + slot seat + the customer's
// active-booking quota (users/{uid}.activeBookingIds) in one write.
// [keepQuota] lists the quota IDs to keep (default: all currently held).
async function createBookingWithSlot(uid, data, id, { claimQuota = true, keepQuota } = {}) {
  const db = testEnv
    .authenticatedContext(uid, { email_verified: true })
    .firestore();
  const bookingId = id ?? `booking-${Date.now()}-${bookingCounter++}`;
  const slotRef = doc(db, 'bookingSlots', data.slotId);
  const snap = await getDoc(slotRef);
  const existing = snap.exists() ? snap.data().bookingIds || [] : [];
  const batch = writeBatch(db);
  batch.set(doc(db, 'bookings', bookingId), data);
  batch.set(slotRef, { bookingIds: [...existing, bookingId] });
  if (claimQuota) {
    const userRef = doc(db, 'users', uid);
    const held = keepQuota ?? ((await getDoc(userRef)).data().activeBookingIds || []);
    batch.update(userRef, { activeBookingIds: [...held, bookingId] });
  }
  await batch.commit();
  return bookingId;
}

function customerProfile(name) {
  return {
    name,
    email: `${name}@example.com`,
    phone: '0812',
    address: 'Jl. Contoh',
    role: 'customer',
    profileCompleted: true,
    createdAt: Timestamp.fromDate(new Date('2026-10-01T00:00:00Z')),
  };
}

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: 'demo-auto-garage',
    firestore: {
      rules,
      host: '127.0.0.1',
      port: Number(process.env.FIRESTORE_EMULATOR_PORT || 8085),
    },
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'users', 'admin-1'), {
      name: 'Admin',
      email: 'admin@example.com',
      phone: '08111',
      address: 'Bengkel',
      role: 'admin',
      profileCompleted: true,
      createdAt: Timestamp.fromDate(new Date('2026-10-01T00:00:00Z')),
    });
    for (const uid of ['customer-1', 'customer-2', 'customer-3']) {
      await setDoc(doc(db, 'users', uid), customerProfile(uid));
    }
  });
});

after(async () => {
  await testEnv.cleanup();
});

test('allows a booking with catalog price, valid option, and atomic slot claim', async () => {
  await assertSucceeds(createBookingWithSlot('customer-1', booking()));
  await assertSucceeds(
    createBookingWithSlot(
      'customer-1',
      booking({
        bookingTime: '10:00 WIB',
        serviceName: 'Tuning ECU & Remap Stage 1 / 2',
        serviceOption: 'Stage 2',
        estimatedCost: 800000,
      }),
    ),
  );
});

test('rejects forged prices, unsupported fields, and customer booking without slot claim', async () => {
  const db = testEnv
    .authenticatedContext('customer-1', { email_verified: true })
    .firestore();

  // Direct booking write without claiming bookingSlots must fail cleanly.
  const withoutSlot = booking();
  delete withoutSlot.slotId;
  await assertFails(setDoc(doc(db, 'bookings', 'no-slot'), withoutSlot));

  await assertFails(
    createBookingWithSlot('customer-1', booking({ estimatedCost: 999999999 })),
  );
  await assertFails(
    createBookingWithSlot('customer-1', booking({ adminNote: 'untrusted' })),
  );
  await assertFails(
    createBookingWithSlot(
      'customer-1',
      booking({
        serviceName: 'Tuning ECU & Remap Stage 1 / 2',
        estimatedCost: 800000,
      }),
    ),
  );
});

test('enforces max 2 bookings per WIB date+hour slot and blocks timestamp-shift bypass', async () => {
  await assertSucceeds(
    createBookingWithSlot('customer-1', booking({ userId: 'customer-1' }), 'b1'),
  );
  await assertSucceeds(
    createBookingWithSlot('customer-2', booking({ userId: 'customer-2' }), 'b2'),
  );

  // 3rd booking on the same date+hour slot must be rejected.
  await assertFails(
    createBookingWithSlot('customer-3', booking({ userId: 'customer-3' }), 'b3'),
  );

  // Shifting bookingDate by hours/milliseconds within the same WIB day cannot
  // forge an alternate slotId or bypass the full date+hour slot.
  const db3 = testEnv
    .authenticatedContext('customer-3', { email_verified: true })
    .firestore();
  const spoofBatch = writeBatch(db3);
  spoofBatch.set(
    doc(db3, 'bookings', 'b-spoof'),
    booking({
      userId: 'customer-3',
      bookingDate: Timestamp.fromDate(new Date(`${DAY}T05:12:34.567Z`)),
      slotId: `${DAY}_09:00_alt`,
    }),
  );
  spoofBatch.set(doc(db3, 'bookingSlots', `${DAY}_09:00_alt`), {
    bookingIds: ['b-spoof'],
  });
  await assertFails(spoofBatch.commit());
});

test('allows slot release only after cancellation by owner or admin, and frees seat', async () => {
  await createBookingWithSlot('customer-1', booking({ userId: 'customer-1' }), 'b1');
  await createBookingWithSlot('customer-2', booking({ userId: 'customer-2' }), 'b2');

  const db1 = testEnv
    .authenticatedContext('customer-1', { email_verified: true })
    .firestore();
  const db2 = testEnv
    .authenticatedContext('customer-2', { email_verified: true })
    .firestore();

  // Cannot release slot while booking is still active ('Menunggu').
  await assertFails(
    updateDoc(doc(db1, 'bookingSlots', SLOT), {
      bookingIds: ['b2'],
    }),
  );

  // Customer 2 cannot release Customer 1's booking.
  await assertFails(
    updateDoc(doc(db2, 'bookingSlots', SLOT), {
      bookingIds: ['b2'],
    }),
  );

  // Customer 1 cancels b1, then releases b1 from bookingSlots.
  await assertSucceeds(
    updateDoc(doc(db1, 'bookings', 'b1'), {
      status: 'Dibatalkan',
      currentStep: 0,
    }),
  );
  await assertSucceeds(
    updateDoc(doc(db1, 'bookingSlots', SLOT), {
      bookingIds: ['b2'],
    }),
  );

  // Now a 3rd customer CAN book the freed seat!
  await assertSucceeds(
    createBookingWithSlot('customer-3', booking({ userId: 'customer-3' }), 'b3'),
  );
});

test('allows admin walk-in without slotId, allows admin slot release, and caps slot array size', async () => {
  const adminDb = testEnv
    .authenticatedContext('admin-1', { email_verified: true })
    .firestore();

  const walkIn = booking({ userId: 'admin-1' });
  delete walkIn.slotId;
  await assertSucceeds(setDoc(doc(adminDb, 'bookings', 'walkin-1'), walkIn));

  // Admin cancelling a customer booking can also release its slot seat.
  await createBookingWithSlot('customer-1', booking({ userId: 'customer-1' }), 'b-cust');
  await assertSucceeds(
    updateDoc(doc(adminDb, 'bookings', 'b-cust'), {
      status: 'Dibatalkan',
      currentStep: 0,
    }),
  );
  await assertSucceeds(
    updateDoc(doc(adminDb, 'bookingSlots', SLOT), {
      bookingIds: [],
    }),
  );

  // Even admin cannot stuff >2 IDs or non-strings into bookingSlots.
  await assertFails(
    updateDoc(doc(adminDb, 'bookingSlots', SLOT), {
      bookingIds: ['a', 'b', 'c'],
    }),
  );
});

function customerDb(uid, verified = true) {
  return testEnv.authenticatedContext(uid, { email_verified: verified }).firestore();
}

function onDay(daysAhead, time = '09:00 WIB', over = {}) {
  return booking({ _dateIso: `${futureWibDay(daysAhead)}T05:00:00Z`, bookingTime: time, ...over });
}

test('customers can book only from today up to 31 days ahead; admin walk-in is exempt', async () => {
  await assertFails(createBookingWithSlot('customer-1', onDay(-1), 'past'));
  await assertFails(
    createBookingWithSlot('customer-2', booking({ _dateIso: '2021-06-01T05:00:00Z', userId: 'customer-2' }), 'y2021'),
  );
  await assertFails(createBookingWithSlot('customer-3', onDay(40, '09:00 WIB', { userId: 'customer-3' }), 'far'));
  await assertSucceeds(createBookingWithSlot('customer-1', onDay(0), 'today'));
  await assertSucceeds(createBookingWithSlot('customer-1', onDay(30, '10:00 WIB'), 'in30'));

  const walkIn = onDay(-3, '09:00 WIB', { userId: 'admin-1' });
  delete walkIn.slotId;
  await assertSucceeds(setDoc(doc(customerDb('admin-1'), 'bookings', 'walkin-past'), walkIn));
});

test('a customer holds at most 2 active bookings and cannot dodge the quota', async () => {
  const db1 = customerDb('customer-1');
  await assertSucceeds(createBookingWithSlot('customer-1', onDay(3, '09:00 WIB'), 'q1'));
  await assertSucceeds(createBookingWithSlot('customer-1', onDay(3, '10:00 WIB'), 'q2'));

  // Third active booking: over quota, by dropping active IDs, or unclaimed.
  await assertFails(createBookingWithSlot('customer-1', onDay(3, '11:00 WIB'), 'q3'));
  await assertFails(
    createBookingWithSlot('customer-1', onDay(3, '11:00 WIB'), 'q3', { keepQuota: [] }),
  );
  await assertFails(
    createBookingWithSlot('customer-1', onDay(3, '11:00 WIB'), 'q3', { claimQuota: false }),
  );

  // Active IDs cannot be removed directly, and other edits cannot ride along.
  await assertFails(updateDoc(doc(db1, 'users', 'customer-1'), { activeBookingIds: arrayRemove('q2') }));
  await assertFails(
    updateDoc(doc(db1, 'users', 'customer-1'), { name: 'Baru', activeBookingIds: [] }),
  );

  // Another customer cannot fill their list with existing or made-up IDs.
  const db2 = customerDb('customer-2');
  await assertFails(updateDoc(doc(db2, 'users', 'customer-2'), { activeBookingIds: ['q1'] }));
  await assertFails(updateDoc(doc(db2, 'users', 'customer-2'), { activeBookingIds: ['ghost'] }));

  // Cancelling frees a seat: the next booking drops the cancelled ID itself.
  await assertSucceeds(updateDoc(doc(db1, 'bookings', 'q1'), { status: 'Dibatalkan', currentStep: 0 }));
  await assertSucceeds(
    createBookingWithSlot('customer-1', onDay(3, '11:00 WIB'), 'q3', { keepQuota: ['q2'] }),
  );

  // A booking the workshop completed or deleted also stops counting.
  const admin = customerDb('admin-1');
  await assertSucceeds(updateDoc(doc(admin, 'bookings', 'q2'), { status: 'Selesai', currentStep: 5 }));
  await assertSucceeds(updateDoc(doc(db1, 'users', 'customer-1'), { activeBookingIds: arrayRemove('q2') }));
  await assertSucceeds(deleteDoc(doc(admin, 'bookings', 'q3')));
  await assertSucceeds(updateDoc(doc(db1, 'users', 'customer-1'), { activeBookingIds: arrayRemove('q3') }));
});

test('deleting the profile cannot reset the quota, but account deletion still works', async () => {
  const db1 = customerDb('customer-1');
  await createBookingWithSlot('customer-1', onDay(5), 'd1');

  await assertFails(deleteDoc(doc(db1, 'users', 'customer-1')));

  // Account deletion cancels active bookings and deletes the profile together.
  const batch = writeBatch(db1);
  batch.update(doc(db1, 'bookings', 'd1'), { status: 'Dibatalkan', currentStep: 0 });
  batch.delete(doc(db1, 'users', 'customer-1'));
  await assertSucceeds(batch.commit());

  // A recreated profile starts with an empty quota and cannot seed one.
  await assertFails(
    setDoc(doc(db1, 'users', 'customer-1'), { ...customerProfile('customer-1'), activeBookingIds: ['d1'] }),
  );
  await assertSucceeds(setDoc(doc(db1, 'users', 'customer-1'), customerProfile('customer-1')));
});

test('a missing booking can be fetched by ID, but listing stays owner-only', async () => {
  await createBookingWithSlot('customer-1', onDay(4), 'mine');
  await assertSucceeds(getDoc(doc(customerDb('customer-2'), 'bookings', 'does-not-exist')));
  await assertFails(getDoc(doc(customerDb('customer-2', false), 'bookings', 'does-not-exist')));
  await assertFails(getDoc(doc(customerDb('customer-2'), 'bookings', 'mine')));
  await assertFails(getDocs(collection(customerDb('customer-2'), 'bookings')));
});

test('admin reschedules a waiting booking only by moving its slot seat in the same write', async () => {
  const admin = customerDb('admin-1');
  await createBookingWithSlot('customer-1', onDay(5, '09:00 WIB'), 'r1');
  const oldSlot = slotIdFor(`${futureWibDay(5)}T05:00:00Z`, '09:00 WIB');
  const nextIso = `${futureWibDay(6)}T05:00:00Z`;
  const newSlot = slotIdFor(nextIso, '10:00 WIB');
  const moved = {
    bookingDate: Timestamp.fromDate(new Date(nextIso)),
    bookingTime: '10:00 WIB',
    slotId: newSlot,
  };

  // Tanggal atau jam tidak boleh berganti tanpa ikut pindah kursi.
  await assertFails(updateDoc(doc(admin, 'bookings', 'r1'), {
    bookingDate: moved.bookingDate,
    bookingTime: moved.bookingTime,
  }));
  // Pindah slotId tanpa mengambil kursi baru dan melepas kursi lama ditolak.
  await assertFails(updateDoc(doc(admin, 'bookings', 'r1'), moved));
  const keepOld = writeBatch(admin);
  keepOld.update(doc(admin, 'bookings', 'r1'), moved);
  keepOld.set(doc(admin, 'bookingSlots', newSlot), { bookingIds: ['r1'] });
  await assertFails(keepOld.commit());
  // slotId harus cocok dengan tanggal dan jam baru.
  const mismatch = writeBatch(admin);
  mismatch.update(doc(admin, 'bookings', 'r1'), { ...moved, bookingTime: '11:00 WIB' });
  mismatch.set(doc(admin, 'bookingSlots', oldSlot), { bookingIds: [] });
  mismatch.set(doc(admin, 'bookingSlots', newSlot), { bookingIds: ['r1'] });
  await assertFails(mismatch.commit());
  // Pelanggan tidak bisa memindahkan jadwalnya sendiri.
  const db1 = customerDb('customer-1');
  const byCustomer = writeBatch(db1);
  byCustomer.update(doc(db1, 'bookings', 'r1'), moved);
  byCustomer.set(doc(db1, 'bookingSlots', oldSlot), { bookingIds: [] });
  byCustomer.set(doc(db1, 'bookingSlots', newSlot), { bookingIds: ['r1'] });
  await assertFails(byCustomer.commit());

  // Yang benar: booking, kursi lama, dan kursi baru dalam satu tulisan.
  const ok = writeBatch(admin);
  ok.update(doc(admin, 'bookings', 'r1'), moved);
  ok.set(doc(admin, 'bookingSlots', oldSlot), { bookingIds: [] });
  ok.set(doc(admin, 'bookingSlots', newSlot), { bookingIds: ['r1'] });
  await assertSucceeds(ok.commit());

  // Booking yang sudah diproses tidak bisa dipindah lagi.
  await assertSucceeds(updateDoc(doc(admin, 'bookings', 'r1'), { status: 'Proses Pengecekan', currentStep: 2 }));
  const backIso = `${futureWibDay(5)}T05:00:00Z`;
  const late = writeBatch(admin);
  late.update(doc(admin, 'bookings', 'r1'), {
    bookingDate: Timestamp.fromDate(new Date(backIso)),
    bookingTime: '09:00 WIB',
    slotId: oldSlot,
  });
  late.set(doc(admin, 'bookingSlots', newSlot), { bookingIds: [] });
  late.set(doc(admin, 'bookingSlots', oldSlot), { bookingIds: ['r1'] });
  await assertFails(late.commit());
});

test('admin can still move a walk-in booking without a slot', async () => {
  const admin = customerDb('admin-1');
  const walkIn = booking({ userId: 'admin-1' });
  delete walkIn.slotId;
  await assertSucceeds(setDoc(doc(admin, 'bookings', 'w1'), walkIn));
  await assertSucceeds(updateDoc(doc(admin, 'bookings', 'w1'), {
    bookingDate: Timestamp.fromDate(new Date(`${futureWibDay(2)}T05:00:00Z`)),
    bookingTime: '14:00 WIB',
  }));
});

test('customer booking must carry the name from their own profile', async () => {
  await assertFails(
    createBookingWithSlot('customer-1', onDay(2, '09:00 WIB', { userName: 'Admin Bengkel' }), 'spoof'),
  );
  await assertFails(
    createBookingWithSlot('customer-1', onDay(2, '09:00 WIB', { userName: 'customer-2' }), 'other'),
  );
  await assertSucceeds(createBookingWithSlot('customer-1', onDay(2, '09:00 WIB'), 'own'));

  // Admin walk-in keeps the customer name the admin typed in.
  const walkIn = onDay(2, '10:00 WIB', { userId: 'admin-1', userName: 'Pak Joko' });
  delete walkIn.slotId;
  await assertSucceeds(setDoc(doc(customerDb('admin-1'), 'bookings', 'walkin-named'), walkIn));
});
