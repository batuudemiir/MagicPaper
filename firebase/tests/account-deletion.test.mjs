import { randomUUID } from 'node:crypto';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { deleteApp, initializeApp } from 'firebase/app';
import {
  connectAuthEmulator, createUserWithEmailAndPassword, deleteUser,
  EmailAuthProvider, getAuth, reauthenticateWithCredential, signInWithEmailAndPassword,
} from 'firebase/auth';
import {
  connectFirestoreEmulator, deleteDoc, doc, getDocFromServer, getFirestore,
  serverTimestamp, setDoc, Timestamp, writeBatch,
} from 'firebase/firestore';

test('emülatör hesapları yeniden giriş yapıp üyelik ve kurucu verisini kapsamına göre siler', async (t) => {
  assert.ok(process.env.FIREBASE_AUTH_EMULATOR_HOST);
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST);
  const [host, port] = process.env.FIRESTORE_EMULATOR_HOST.split(':');
  const password = 'demo-account-password';

  async function createAccount(role) {
    const email = `${role}-${randomUUID()}@example.invalid`;
    const app = initializeApp({ apiKey: 'demo', projectId: 'demo-magicpaper' }, email);
    t.after(() => deleteApp(app));
    const auth = getAuth(app);
    connectAuthEmulator(auth, `http://${process.env.FIREBASE_AUTH_EMULATOR_HOST}`, { disableWarnings: true });
    const store = getFirestore(app);
    connectFirestoreEmulator(store, host, Number(port));
    const { user } = await createUserWithEmailAndPassword(auth, email, password);
    return { auth, email, store, user };
  }

  async function freshSignIn(account) {
    await reauthenticateWithCredential(account.user, EmailAuthProvider.credential(account.email, password));
  }

  async function assertAccountDeleted(account) {
    await deleteUser(account.user);
    await assert.rejects(signInWithEmailAndPassword(account.auth, account.email, password), {
      code: 'auth/user-not-found',
    });
  }

  const founder = await createAccount('founder');
  const member = await createAccount('member');
  const familyID = founder.user.uid;
  const memberID = member.user.uid;
  const invite = 'ABCDEFGH';
  await setDoc(doc(founder.store, 'invites', invite), {
    familyID, role: 'parent', inviterName: 'Kurucu',
    expiresAt: Timestamp.fromMillis(Date.now() + 86_400_000), createdAt: serverTimestamp(),
  });

  const join = writeBatch(member.store);
  const memberRow = doc(member.store, 'families', familyID, 'members', memberID);
  const membership = doc(member.store, 'memberships', memberID);
  join.set(memberRow, { role: 'parent', displayName: 'Üye', joinedAt: serverTimestamp(), invite });
  join.set(membership, { familyID, joinedAt: serverTimestamp() });
  join.delete(doc(member.store, 'invites', invite));
  await join.commit();

  const story = doc(founder.store, 'families', familyID, 'stories', 'demo-story');
  await setDoc(story, {
    payload: '{}', deleted: false, updatedAt: Date.now(), serverUpdatedAt: serverTimestamp(), schemaVersion: 1,
  });

  await freshSignIn(member);
  const remove = writeBatch(member.store);
  remove.delete(doc(member.store, 'families', familyID, 'voiceConsents', memberID));
  remove.delete(memberRow);
  remove.delete(membership);
  await remove.commit();
  await assertAccountDeleted(member);
  assert.equal((await getDocFromServer(story)).exists(), true);

  await freshSignIn(founder);
  await deleteDoc(story);
  assert.equal((await getDocFromServer(story)).exists(), false);
  await assertAccountDeleted(founder);
});
