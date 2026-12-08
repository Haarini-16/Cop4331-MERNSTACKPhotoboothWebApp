//jest setup from aedo's unit testing slides, changed for our commonjs backend
module.exports = {
  testEnvironment: 'node',
  //one in-memory mongodb for the tests so they never touch the real database
  globalSetup: '<rootDir>/test/globalSetup.js',
  globalTeardown: '<rootDir>/test/globalTeardown.js',
  setupFilesAfterEnv: ['<rootDir>/test/setup.js'],
  testTimeout: 30000
};
