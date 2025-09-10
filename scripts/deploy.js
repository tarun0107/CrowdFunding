const { ethers } = require("hardhat");

async function main() {
    console.log("abc");
  const goalEth = "1.5";                 // change as needed
  const durationSeconds = 7 * 24 * 3600; // 7 days

  const goal = ethers.parseEther(goalEth);
  const Cf = await ethers.getContractFactory("Crowdfund");
  const cf = await Cf.deploy(goal, durationSeconds);
  await cf.waitForDeployment();

  console.log("Crowdfund deployed at:", await cf.getAddress());
  console.log("Goal (wei):", goal.toString());
}
main().catch((e) => { console.error(e); process.exit(1); });
