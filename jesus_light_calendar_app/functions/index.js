const crypto = require("node:crypto");
const {initializeApp} = require("firebase-admin/app");
const {FieldPath, FieldValue, getFirestore} = require("firebase-admin/firestore");
const {getAuth} = require("firebase-admin/auth");
const {HttpsError, onCall} = require("firebase-functions/v2/https");

initializeApp();

const db = getFirestore();
const auth = getAuth();
const region = "us-central1";

async function requireAdmin(request) {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "로그인이 필요합니다.");
  }

  const adminDoc = await db.collection("users").doc(request.auth.uid).get();
  if (adminDoc.data()?.role !== "admin") {
    throw new HttpsError("permission-denied", "교사만 사용할 수 있습니다.");
  }
}

const temporaryPassword = () => crypto.randomBytes(18).toString("base64url");

/** 올해 5~19세가 되는 연도인지 한국 시간으로 확인한다. */
function isStudentBirthYear(birthYear) {
  const thisYear = new Date(Date.now() + 9 * 60 * 60 * 1000).getUTCFullYear();
  const age = thisYear - birthYear + 1;
  return Number.isInteger(birthYear) && age >= 5 && age <= 19;
}

/** 요청에 적힌 학생의 문서를 찾는다. 교사 계정은 찾지 않는다. */
async function findStudent(request) {
  const studentUid = typeof request.data?.studentUid === "string" ?
    request.data.studentUid.trim() : "";
  if (!studentUid) {
    throw new HttpsError("invalid-argument", "학생 계정을 선택해 주세요.");
  }

  const student = await db.collection("users").doc(studentUid).get();
  if (student.data()?.role !== "student") {
    throw new HttpsError("not-found", "학생 계정을 찾을 수 없습니다.");
  }
  return student;
}

exports.createStudentAccount = onCall({region}, async (request) => {
  await requireAdmin(request);

  const name = typeof request.data?.name === "string" ?
    request.data.name.trim() : "";
  const email = typeof request.data?.email === "string" ?
    request.data.email.trim().toLowerCase() : "";
  // 태어난 연도를 보내지 않는 예전 앱에서도 학생을 추가할 수 있게 둔다.
  const birthYear = request.data?.birthYear ?? null;

  if (!name || name.length > 80) {
    throw new HttpsError("invalid-argument", "학생 이름을 확인해 주세요.");
  }
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || email.length > 254) {
    throw new HttpsError("invalid-argument", "학생 이메일을 확인해 주세요.");
  }

  if (birthYear !== null && !isStudentBirthYear(birthYear)) {
    throw new HttpsError("invalid-argument", "태어난 연도를 확인해 주세요.");
  }

  const password = temporaryPassword();
  let user;
  try {
    user = await auth.createUser({email, password, displayName: name});
  } catch (error) {
    if (error.code === "auth/email-already-exists") {
      throw new HttpsError("already-exists", "이미 등록된 이메일입니다.");
    }
    throw error;
  }

  try {
    await db.collection("users").doc(user.uid).set({
      email,
      role: "student",
      name,
      ...(birthYear === null ? {} : {birthYear}),
      managedStudent: true,
      requirePasswordChange: true,
      createdAt: FieldValue.serverTimestamp(),
    });
  } catch (error) {
    try {
      await auth.deleteUser(user.uid);
    } catch (rollbackError) {
      console.error("Could not remove Auth user after profile write failed", {
        uid: user.uid,
        rollbackError,
      });
    }
    throw error;
  }

  return {uid: user.uid, email, password};
});

exports.reissueStudentPassword = onCall({region}, async (request) => {
  await requireAdmin(request);
  const student = await findStudent(request);

  const password = temporaryPassword();
  const before = student.data().requirePasswordChange === true;
  await student.ref.update({requirePasswordChange: true});
  try {
    await auth.updateUser(student.id, {password});
  } catch (error) {
    // 비밀번호가 그대로이므로 학생에게 변경을 요구하지 않는다.
    await student.ref.update({requirePasswordChange: before});
    throw error;
  }
  return {password};
});

exports.completeStudentPasswordChange = onCall({region}, async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "로그인이 필요합니다.");
  }

  const password = typeof request.data?.password === "string" ?
    request.data.password : "";
  if (password.length < 8 || password.length > 128) {
    throw new HttpsError(
        "invalid-argument",
        "비밀번호는 8자 이상 128자 이하여야 합니다.",
    );
  }

  const userRef = db.collection("users").doc(request.auth.uid);
  const userDoc = await userRef.get();
  if (userDoc.data()?.requirePasswordChange !== true) {
    throw new HttpsError("failed-precondition", "변경이 필요한 계정이 아닙니다.");
  }

  await auth.updateUser(request.auth.uid, {password});
  await userRef.update({requirePasswordChange: false});
  return {changed: true};
});

exports.deleteStudentRosterAndAttendance = onCall({
  region,
  timeoutSeconds: 540,
  memory: "512MiB",
}, async (request) => {
  await requireAdmin(request);

  const student = await findStudent(request);
  const studentUid = student.id;

  let batch = db.batch();
  let operationCount = 0;
  const commitIfNeeded = async () => {
    if (operationCount === 0) return;
    await batch.commit();
    batch = db.batch();
    operationCount = 0;
  };
  const queueDelete = async (ref) => {
    batch.delete(ref);
    operationCount++;
    if (operationCount >= 400) await commitIfNeeded();
  };
  const queueUpdate = async (ref, updates) => {
    batch.update(ref, ...updates);
    operationCount++;
    if (operationCount >= 400) await commitIfNeeded();
  };

  // 달 문서("2027-01")는 하위 days만 있고 문서 자체는 없다.
  // get()에는 나오지 않으므로 listDocuments()로 찾는다.
  const attendance = await db.collection("attendance").listDocuments();
  for (const month of attendance) {
    if (month.id.startsWith(`${studentUid}_`)) {
      await queueDelete(month);
      continue;
    }

    const days = await month.collection("days").get();
    for (const day of days.docs) {
      const data = day.data();
      const updates = [];
      for (const field of ["status", "attendees"]) {
        const values = data[field];
        if (values && Object.prototype.hasOwnProperty.call(values, studentUid)) {
          updates.push(new FieldPath(field, studentUid), FieldValue.delete());
        }
      }
      if (updates.length > 0) await queueUpdate(day.ref, updates);
    }
  }

  await commitIfNeeded();

  try {
    await auth.deleteUser(studentUid);
  } catch (error) {
    if (error.code !== "auth/user-not-found") throw error;
  }

  // 명단은 맨 마지막에 지운다. 중간에 실패해도 다시 눌러 이어서 지울 수 있다.
  await student.ref.delete();

  return {deleted: true};
});
