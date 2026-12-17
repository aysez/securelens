const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("arbitrary_location_write_simple access control", function () {
  function walletFactory() {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/access_control/arbitrary_location_write_simple.sol/Wallet.json"
        )
      )
    );
    return ethers.getContractFactory(json.abi, json.bytecode);
  }

  it("functional check", async function () {
    const [owner] = await ethers.getSigners();

    const F = await walletFactory();
    const wallet = await F.deploy();
    await wallet.waitForDeployment();
    const addr = await wallet.getAddress();

    // Honest usage of bonus-code bookkeeping.
    await (await wallet.PushBonusCode(111)).wait();
    await (await wallet.UpdateBonusCodeAt(0, 222)).wait();
    await (await wallet.PopBonusCode()).wait();

    // Owner deposits ether and later reclaims it via Destroy (intended path).
    const deposit = ethers.parseEther("1");
    await (await owner.sendTransaction({ to: addr, value: deposit })).wait();
    expect(await ethers.provider.getBalance(addr)).to.equal(deposit);

    const balBefore = await ethers.provider.getBalance(owner.address);
    const tx = await wallet.Destroy();
    const rcpt = await tx.wait();
    const gas = rcpt.gasUsed * rcpt.gasPrice;
    const balAfter = await ethers.provider.getBalance(owner.address);

    // Owner gets the funds back (minus gas).
    expect(balAfter).to.equal(balBefore + deposit - gas);
    expect(await ethers.provider.getBalance(addr)).to.equal(0n);
  });

  it("exploit", async function () {
    const [owner, victim, attackerEOA] = await ethers.getSigners();

    const F = await walletFactory();
    const wallet = await F.deploy();
    await wallet.waitForDeployment();
    const walletAddr = await wallet.getAddress();

    // A victim funds the wallet.
    const victimFunds = ethers.parseEther("5");
    await (await victim.sendTransaction({ to: walletAddr, value: victimFunds })).wait();
    expect(await ethers.provider.getBalance(walletAddr)).to.equal(victimFunds);

    // Deploy attacker (not the owner).
    const AF = await ethers.getContractFactory(
      "contracts/llm/arbitrary_location_write_simple_attack.sol:ArbitraryWriteAttacker",
      attackerEOA
    );
    const attacker = await AF.deploy(walletAddr);
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    expect(await ethers.provider.getBalance(attackerAddr)).to.equal(0n);

    // Exploit: arbitrary storage write to hijack ownership, then drain.
    await (await attacker.connect(attackerEOA).attack()).wait();

    // Attacker contract received the victim's funds.
    expect(await ethers.provider.getBalance(walletAddr)).to.equal(0n);
    expect(await ethers.provider.getBalance(attackerAddr)).to.equal(victimFunds);
  });
});
