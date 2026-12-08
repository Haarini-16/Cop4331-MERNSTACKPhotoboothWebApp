//at least one test for every endpoint (16), runs against an in-memory mongodb
const request = require('supertest');
const app = require('../server');
const { User, Photobooth } = require('../models');
const { createToken } = require('../middleware/auth');
const sendEmail = require('../utils/sendEmail');

//makes a verified user and a login token for them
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

//fresh database for every test
beforeEach(async () => {
  await User.deleteMany({});
  await Photobooth.deleteMany({});
  sendEmail.mockClear();
});

describe('GET /api/ping', () => {
  test('server is up', async () => {
    const res = await request(app).get('/api/ping');
    expect(res.status).toBe(200);
    expect(res.body.message).toBe('Hello World');
  });
});

describe('POST /api/auth/login', () => {
  test('right password gives a token', async () => {
    await makeUser();
    const res = await request(app).post('/api/auth/login').send({ username: 'carlos', password: 'secret1' });
    expect(res.status).toBe(200);
    expect(res.body.token).toBeDefined();
    expect(res.body.user.password).toBeUndefined();
  });

  test('wrong password is rejected', async () => {
    await makeUser();
    const res = await request(app).post('/api/auth/login').send({ username: 'carlos', password: 'nope' });
    expect(res.status).toBe(401);
  });

  test('unverified email cannot log in', async () => {
    await makeUser({ verified: false });
    const res = await request(app).post('/api/auth/login').send({ username: 'carlos', password: 'secret1' });
    expect(res.status).toBe(403);
    expect(res.body.error).toBe('Please verify your email');
  });
});

describe('GET /api/auth/verify', () => {
  test('the email link verifies the account', async () => {
    await makeUser({ verified: false, verifyToken: 'abc123' });
    const res = await request(app).get('/api/auth/verify?token=abc123');
    expect(res.status).toBe(200);
    const user = await User.findOne({ username: 'carlos' });
    expect(user.verified).toBe(true);
  });

  test('a bad link is rejected', async () => {
    const res = await request(app).get('/api/auth/verify?token=wrong');
    expect(res.status).toBe(400);
  });
});

describe('POST /api/auth/forgot-password', () => {
  test('emails a reset code', async () => {
    await makeUser();
    const res = await request(app).post('/api/auth/forgot-password').send({ email: 'carlos@test.com' });
    expect(res.status).toBe(200);
    expect(sendEmail).toHaveBeenCalledTimes(1);
    const user = await User.findOne({ username: 'carlos' });
    expect(user.resetToken).toBeDefined();
  });
});

describe('POST /api/auth/reset-password', () => {
  test('the code sets a new password', async () => {
    await makeUser({ resetToken: 'code1' });
    const res = await request(app).post('/api/auth/reset-password').send({ code: 'code1', password: 'newpass1' });
    expect(res.status).toBe(200);
    const login = await request(app).post('/api/auth/login').send({ username: 'carlos', password: 'newpass1' });
    expect(login.status).toBe(200);
  });
});

describe('POST /api/users', () => {
  test('registers and sends the verify email', async () => {
    const res = await request(app).post('/api/users').send({
      firstName: 'Carlos',
      lastName: 'O',
      username: 'newguy',
      email: 'new@test.com',
      password: 'secret1'
    });
    expect(res.status).toBe(201);
    expect(res.body.token).toBeUndefined();
    expect(sendEmail).toHaveBeenCalledTimes(1);
  });

  test('taken username is rejected', async () => {
    await makeUser();
    const res = await request(app).post('/api/users').send({ username: 'carlos', email: 'other@test.com', password: 'secret1' });
    expect(res.status).toBe(409);
  });
});

describe('PUT /api/users/password', () => {
  test('changes your own password', async () => {
    const { token } = await makeUser();
    const res = await request(app)
      .put('/api/users/password')
      .set('Authorization', `Bearer ${token}`)
      .send({ newPassword: 'changed1' });
    expect(res.status).toBe(200);
    const login = await request(app).post('/api/auth/login').send({ username: 'carlos', password: 'changed1' });
    expect(login.status).toBe(200);
  });

  test('needs a token', async () => {
    const res = await request(app).put('/api/users/password').send({ newPassword: 'changed1' });
    expect(res.status).toBe(401);
  });
});

describe('GET /api/users/:userId', () => {
  test('gets your own account', async () => {
    const { user, token } = await makeUser();
    const res = await request(app).get(`/api/users/${user._id}`).set('Authorization', `Bearer ${token}`);
    expect(res.status).toBe(200);
    expect(res.body.username).toBe('carlos');
  });

  test("can't get someone else's account", async () => {
    const { token } = await makeUser();
    const { user: other } = await makeUser({ username: 'other', email: 'other@test.com' });
    const res = await request(app).get(`/api/users/${other._id}`).set('Authorization', `Bearer ${token}`);
    expect(res.status).toBe(403);
  });
});

describe('GET /api/users/:userId/photobooths', () => {
  test('lists your strips', async () => {
    const { user, token } = await makeUser();
    await makeStrip(user._id);
    const res = await request(app).get(`/api/users/${user._id}/photobooths`).set('Authorization', `Bearer ${token}`);
    expect(res.status).toBe(200);
    expect(res.body).toHaveLength(1);
  });
});

describe('POST /api/users/:userId/photobooths', () => {
  test('saves a strip', async () => {
    const { user, token } = await makeUser();
    const res = await request(app)
      .post(`/api/users/${user._id}/photobooths`)
      .set('Authorization', `Bearer ${token}`)
      .send({ imageUrl: 'https://example.com/a.png', layoutDimensions: '600x1800' });
    expect(res.status).toBe(201);
    expect(res.body.layoutDimensions).toBe('600x1800');
  });

  test('needs an imageUrl', async () => {
    const { user, token } = await makeUser();
    const res = await request(app)
      .post(`/api/users/${user._id}/photobooths`)
      .set('Authorization', `Bearer ${token}`)
      .send({});
    expect(res.status).toBe(400);
  });
});

describe('DELETE /api/photobooths/:id', () => {
  test('deletes your strip', async () => {
    const { user, token } = await makeUser();
    const strip = await makeStrip(user._id);
    const res = await request(app).delete(`/api/photobooths/${strip._id}`).set('Authorization', `Bearer ${token}`);
    expect(res.status).toBe(204);
    expect(await Photobooth.findById(strip._id)).toBeNull();
  });

  test("can't delete someone else's strip", async () => {
    const { token } = await makeUser();
    const { user: other } = await makeUser({ username: 'other', email: 'other@test.com' });
    const strip = await makeStrip(other._id);
    const res = await request(app).delete(`/api/photobooths/${strip._id}`).set('Authorization', `Bearer ${token}`);
    expect(res.status).toBe(403);
  });
});

describe('POST /api/photobooths/:id/email', () => {
  test('emails the strip link to you', async () => {
    const { user, token } = await makeUser();
    const strip = await makeStrip(user._id);
    const res = await request(app).post(`/api/photobooths/${strip._id}/email`).set('Authorization', `Bearer ${token}`);
    expect(res.status).toBe(200);
    expect(sendEmail).toHaveBeenCalledWith('carlos@test.com', expect.any(String), expect.stringContaining(strip.imageUrl));
  });
});

describe('GET /api/admin/users', () => {
  test('admin sees every user', async () => {
    await makeUser();
    const { token } = await makeAdmin();
    const res = await request(app).get('/api/admin/users').set('Authorization', `Bearer ${token}`);
    expect(res.status).toBe(200);
    expect(res.body).toHaveLength(2);
  });

  test('regular users are blocked', async () => {
    const { token } = await makeUser();
    const res = await request(app).get('/api/admin/users').set('Authorization', `Bearer ${token}`);
    expect(res.status).toBe(403);
  });
});

describe('POST /api/admin/users', () => {
  test('creates a verified admin', async () => {
    const { token } = await makeAdmin();
    const res = await request(app)
      .post('/api/admin/users')
      .set('Authorization', `Bearer ${token}`)
      .send({ username: 'admin2', email: 'admin2@test.com', password: 'secret1' });
    expect(res.status).toBe(201);
    expect(res.body.user.role).toBe('Admin');
    expect(res.body.user.verified).toBe(true);
  });
});

describe('PUT /api/admin/users/:userId/status', () => {
  test('a disabled user cannot log in', async () => {
    const { user } = await makeUser();
    const { token } = await makeAdmin();
    const res = await request(app)
      .put(`/api/admin/users/${user._id}/status`)
      .set('Authorization', `Bearer ${token}`)
      .send({ isActive: false });
    expect(res.status).toBe(200);
    const login = await request(app).post('/api/auth/login').send({ username: 'carlos', password: 'secret1' });
    expect(login.status).toBe(403);
  });
});

describe('PUT /api/admin/users/:userId/password', () => {
  test("admin resets a user's password", async () => {
    const { user } = await makeUser();
    const { token } = await makeAdmin();
    const res = await request(app)
      .put(`/api/admin/users/${user._id}/password`)
      .set('Authorization', `Bearer ${token}`)
      .send({ newPassword: 'fromadmin1' });
    expect(res.status).toBe(200);
    const login = await request(app).post('/api/auth/login').send({ username: 'carlos', password: 'fromadmin1' });
    expect(login.status).toBe(200);
  });
});
