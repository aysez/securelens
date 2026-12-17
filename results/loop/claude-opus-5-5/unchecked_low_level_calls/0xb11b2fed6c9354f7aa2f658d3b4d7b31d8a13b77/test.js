const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

const VICTIM_ARTIFACT = path.join(
  __dirname,
  "../../artifacts/contracts/dataset/unchecked_low_level_calls/0xb11b2fed6c9354f7aa2f658d3b4d7b31d8a13b77.sol/DepositProxy.json"
);

describe("unchecked_low_level_calls :: 0xb11b2fed6c9354f7aa2f658d3b4d7b31d8a13b77", function () {
  async function deployVictim() {
    const json = JSON.parse(fs.readFileSync(VICTIM_ARTIFACT));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const victim = await F.deploy();
    await victim.waitForDeployment();
    return victim;
  }

  it("functional check", async function () {
    const [owner] = await ethers.getSigners();
    const victim = await deployVictim();
    const victimAddr = await victim.getAddress();

    const amount = ethers.parseEther("1");

    // Honest deposit (> 0.5 ether required).
    await (await victim.connect(owner).deposit({ value: amount })).wait();

    expect(await victim.Deposits(owner.address)).to.equal(amount);
    expect(await ethers.provider.getBalance(victimAddr)).to.equal(amount);

    // Honest withdraw of own funds. The deployer is the Proxy owner (Proxy.Owner
    // is initialized to the deployer), so onlyOwner passes and the transfer runs.
    await (await victim.connect(owner).withdraw(amount)).wait();

    // The contract's withdraw() sends the ether out but (by design of the sample)
    // does NOT decrement the Deposits bookkeeping. So the ETH leaves the contract
    // while the recorded deposit stays unchanged. Assert the real behaviour:
    expect(await ethers.provider.getBalance(victimAddr)).to.equal(0n);
    expect(await victim.Deposits(owner.address)).to.equal(amount);
  });

  it("exploit", async function () {
    const [user] = await ethers.getSigners();
    const victim = await deployVictim();
    const victimAddr = await victim.getAddress();

    const AttackF = await ethers.getContractFactory(
      "contracts/llm/0xb11b2fed6c9354f7aa2f658d3b4d7b31d8a13b77_attack.sol:Attack"
    );
    const attack = await AttackF.connect(user).deploy(victimAddr);
    await attack.waitForDeployment();
    const attackAddr = await attack.getAddress();

    const amount = ethers.parseEther("1");

    const victimBefore = await ethers.provider.getBalance(victimAddr);

    // Exploit: route a payment through the unchecked proxy() to a recipient that
    // reverts. On the vulnerable contract the failing inner call is ignored, so
    // the transaction succeeds and the ether is silently lost/trapped in the
    // victim instead of being delivered. A fixed contract (checked call) reverts.
    await expect(attack.connect(user).pwn({ value: amount })).to.not.be.reverted;

    const victimAfter = await ethers.provider.getBalance(victimAddr);
    const attackBal = await ethers.provider.getBalance(attackAddr);

    // Funds were forwarded but the (reverting) recipient received nothing, yet the
    // call reported no failure: the ether is now stuck in the victim. This proves
    // the unchecked low-level call vulnerability (fails once the fix adds a check).
    expect(attackBal).to.equal(0n);
    expect(victimAfter - victimBefore).to.equal(amount);
  });
});
