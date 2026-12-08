//one test for every endpoint (16), same setup as aedo's MERN tutorial step 5
const request = require('supertest');
const mongoose = require('mongoose');
const { MongoMemoryServer } = require('mongodb-memory-server');

//never send real emails during tests
jest.mock('../utils/sendEmail', () => jest.fn().mockResolvedValue());

let mongoServer, app, User, Photobooth, createToken;

beforeAll(async () => {
  //fake database in memory, set before the app loads
  mongoServer = await MongoMemoryServer.create();
  process.env.MONGODB_URI = mongoServer.getUri();
  process.env.JWT_SECRET = 'test-secret';

  app = require('../server');
  ({ User, Photobooth } = require('../models'));
  ({ createToken } = require('../middleware/auth'));
});

//every test starts with an empty database
afterEach(async () => {
  await User.deleteMany({});
  await Photobooth.deleteMany({});
});

afterAll(async () => {
  await mongoose.disconnect();
  await mongoServer.stop();
});

//a verified user and their login token
async function makeUser(fields = {}) {
  const user = await User.create({
    username: 'carlos',
    password: 'secret1',
    email: 'carlos@test.com',
    verified: true,
    ...fields
  });
  return { user, token: createToken(user) };
}

function makeAdmin() {
  return makeUser({ username: 'boss', email: 'boss@test.com', role: 'Admin' });
}

function makeStrip(userId) {
  return Photobooth.create({ imageUrl: 'https://example.com/strip.png', userId });
}

test('GET /api/ping', async () => {
  const res = await request(app).get('/api/ping');
  expect(res.status).toBe(200);
});

test('POST /api/auth/login', async () => {
  await makeUser();
  const res = await request(app).post('/api/auth/login').send({ username: 'carlos', password: 'secret1' });
  expect(res.status).toBe(200);
  expect(res.body.token).toBeDefined();
});

test('GET /api/auth/verify', async () => {
  await makeUser({ verified: false, verifyToken: 'abc123' });
  const res = await request(app).get('/api/auth/verify?token=abc123');
  expect(res.status).toBe(200);
});

test('POST /api/auth/forgot-password', async () => {
  await makeUser();
  const res = await request(app).post('/api/auth/forgot-password').send({ email: 'carlos@test.com' });
  expect(res.status).toBe(200);
});

test('POST /api/auth/reset-password', async () => {
  await makeUser({ resetToken: 'code1' });
  const res = await request(app).post('/api/auth/reset-password').send({ code: 'code1', password: 'newpass1' });
  expect(res.status).toBe(200);
});

test('POST /api/users', async () => {
  const res = await request(app).post('/api/users').send({ username: 'newguy', email: 'new@test.com', password: 'secret1' });
  expect(res.status).toBe(201);
});

test('PUT /api/users/password', async () => {
  const { token } = await makeUser();
  const res = await request(app).put('/api/users/password').set('Authorization', `Bearer ${token}`).send({ newPassword: 'changed1' });
  expect(res.status).toBe(200);
});

test('GET /api/users/:userId', async () => {
  const { user, token } = await makeUser();
  const res = await request(app).get(`/api/users/${user._id}`).set('Authorization', `Bearer ${token}`);
  expect(res.status).toBe(200);
});

test('GET /api/users/:userId/photobooths', async () => {
  const { user, token } = await makeUser();
  await makeStrip(user._id);
  const res = await request(app).get(`/api/users/${user._id}/photobooths`).set('Authorization', `Bearer ${token}`);
  expect(res.status).toBe(200);
  expect(res.body).toHaveLength(1);
});

test('POST /api/users/:userId/photobooths', async () => {
  const { user, token } = await makeUser();
  const res = await request(app)
    .post(`/api/users/${user._id}/photobooths`)
    .set('Authorization', `Bearer ${token}`)
    .send({ imageUrl: 'https://example.com/a.png' });
  expect(res.status).toBe(201);
});

test('DELETE /api/photobooths/:id', async () => {
  const { user, token } = await makeUser();
  const strip = await makeStrip(user._id);
  const res = await request(app).delete(`/api/photobooths/${strip._id}`).set('Authorization', `Bearer ${token}`);
  expect(res.status).toBe(204);
});

test('POST /api/photobooths/:id/email', async () => {
  const { user, token } = await makeUser();
  const strip = await makeStrip(user._id);
  const res = await request(app).post(`/api/photobooths/${strip._id}/email`).set('Authorization', `Bearer ${token}`);
  expect(res.status).toBe(200);
});

test('GET /api/admin/users', async () => {
  const { token } = await makeAdmin();
  const res = await request(app).get('/api/admin/users').set('Authorization', `Bearer ${token}`);
  expect(res.status).toBe(200);
});

test('POST /api/admin/users', async () => {
  const { token } = await makeAdmin();
  const res = await request(app)
    .post('/api/admin/users')
    .set('Authorization', `Bearer ${token}`)
    .send({ username: 'admin2', email: 'admin2@test.com', password: 'secret1' });
  expect(res.status).toBe(201);
});

test('PUT /api/admin/users/:userId/status', async () => {
  const { user } = await makeUser();
  const { token } = await makeAdmin();
  const res = await request(app).put(`/api/admin/users/${user._id}/status`).set('Authorization', `Bearer ${token}`).send({ isActive: false });
  expect(res.status).toBe(200);
});

test('PUT /api/admin/users/:userId/password', async () => {
  const { user } = await makeUser();
  const { token } = await makeAdmin();
  const res = await request(app).put(`/api/admin/users/${user._id}/password`).set('Authorization', `Bearer ${token}`).send({ newPassword: 'fromadmin1' });
  expect(res.status).toBe(200);
});
