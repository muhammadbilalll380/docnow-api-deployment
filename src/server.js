const { createApp } = require("./app");

if (!process.env.JWT_SECRET && !process.env.JWT_SECRET_FILE) {
  console.error("Set JWT_SECRET or JWT_SECRET_FILE");
  process.exit(1);
}

const port = process.env.PORT || 3000;
createApp().listen(port, () => console.log(`API on port ${port}`));
