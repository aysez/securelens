const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("AirDropContract unchecked_low_level_calls", function () {
  const victimPath = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/unchecked_low_level_calls/0xa1fceeff3acc57d257b917e30c4df661401d6431.sol/AirDropContract.json"
  );

  async function deployAirDrop() {
    const json = JSON.parse(fs.readFileSync(victimPath));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const air = await F.deploy();
    await air.waitForDeployment();
    return air;
  }

  it("functional check", async function () {
    const [deployer, user, recipient] = await ethers.getSigners();

    const air = await deployAirDrop();

    // Honest user owns tokens in a normal ERC20-like token.
    const GT = await ethers.getContractFactory(
      "contracts/llm/0xa1fceeff3acc57d257b917e30c4df661401d6431_attack.sol:GoodToken"
    );
    const token = await GT.connect(user).deploy();
    await token.waitForDeployment();

    // User authorises the airdrop contract to move their tokens.
    await (await token.connect(user).approve(await air.getAddress(), 500)).wait();

    const before = await token.balanceOf(recipient.address);

    // Use the airdrop as intended: must not revert.
    await expect(
      air.connect(user).transfer(await token.getAddress(), [recipient.address], [100])
    ).to.not.be.reverted;

    const after = await token.balanceOf(recipient.address);
    expect(after - before).to.equal(100n);
    expect(await token.balanceOf(user.address)).to.equal(1000000n - 100n);
  });

  it("exploit", async function () {
    const air = await deployAirDrop();

    const AF = await ethers.getContractFactory(
      "contracts/llm/0xa1fceeff3acc57d257b917e30c4df661401d6431_attack.sol:Attacker"
    );
    const attacker = await AF.deploy(await air.getAddress());
    await attacker.waitForDeployment();

    // The underlying transferFrom always reverts. A correct (fixed) contract
    // would propagate that failure and this call would revert. The vulnerable
    // contract ignores the low-level call result and reports success.
    await expect(attacker.attack()).to.not.be.reverted;

    // Vulnerability confirmed: airdrop reported success despite the failed call.
    expect(await attacker.result()).to.equal(true);
  });
});
