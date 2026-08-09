import bcrypt from "bcrypt"

async function main() {
  const hash = await bcrypt.hash("exsdemo123", 10)
  console.log(hash)
}

main()