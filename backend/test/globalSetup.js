const { MongoMemoryServer } = require('mongodb-memory-server');

//runs once before all the tests
module.exports = async () => {
  const mongo = await MongoMemoryServer.create();
  //server.js reads these when a test loads it
  process.env.MONGODB_URI = mongo.getUri();
  process.env.JWT_SECRET = 'test-secret';
  globalThis.__MONGO__ = mongo;
};
