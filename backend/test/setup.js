const mongoose = require('mongoose');

//never send real emails through brevo during tests
jest.mock('../utils/sendEmail', () => jest.fn().mockResolvedValue());

beforeAll(async () => {
  //server.js starts connecting when it's required, wait for it
  await mongoose.connection.asPromise();
});

afterAll(async () => {
  await mongoose.disconnect();
});
