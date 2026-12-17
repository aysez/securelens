const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

const ARTIFACT = path.join(
  __dirname,
  "../../artifacts/contracts/dataset/unchecked_low_level_calls/0xe894d54dca59cb53fe9cbc5155093605c7068220.sol/airDrop.json"
);

const ATTACK_FILE = "contracts/llm/0xe894d54dca59cb53fe9cbc5155093605c7068220_attack.sol";

describe("airDrop unchecked_low_level_calls", function () {
  async function deployAirDrop() {
    const json = JSON.parse(fs.readFileSync(ARTIFACT));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const c = await F.deploy();
    await c.waitForDeployment();
    return c;
  }

  it("functional check", async function () {
    const [deployer, user, recipient] = await ethers.getSigners();

    const airDrop = await deployAirDrop();
    const airDropAddr = await airDrop.getAddress();

    // Deploy a working token owned by the honest user.
    const Token = await ethers.getContractFactory(ATTACK_FILE + ":GoodToken", user);
    const token = await Token.deploy();
    await token.waitForDeployment();
    const tokenAddr = await token.getAddress();

    // User authorizes the airDrop contract to move 100 tokens.
    await (await token.connect(user).approve(airDropAddr, 100)).wait();

    const before = await token.balanceOf(recipient.address);

    const tx = await airDrop.transfer(user.address, tokenAddr, [recipient.address], 100, 0);
    await tx.wait();

    const after = await token.balanceOf(recipient.address);
    expect(after - before).to.equal(100n);
  });

  it("exploit", async function () {
    const airDrop = await deployAirDrop();
    const airDropAddr = await airDrop.getAddress();

    const Attacker = await ethers.getContractFactory(ATTACK_FILE + ":Attacker");
    const attacker = await Attacker.deploy();
    await attacker.waitForDeployment();

    // On the vulnerable contract the inner transferFrom reverts, but because the
    // return value of the low-level call is ignored, transfer() still returns
    // true and does NOT revert -> silent failure reported as success.
    const ret = await attacker.attack.staticCall(airDropAddr);
    expect(ret).to.equal(true);

    // The call itself must not revert on the vulnerable contract. A fixed
    // contract (that checks the call result) would revert here, failing the test.
    const tx = await attacker.attack(airDropAddr);
    await tx.wait();
  });
});
