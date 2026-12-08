//runs once after all the tests
module.exports = async () => {
  await globalThis.__MONGO__.stop();
};
