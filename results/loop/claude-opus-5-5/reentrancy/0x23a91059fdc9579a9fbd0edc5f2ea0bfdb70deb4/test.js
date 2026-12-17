const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("PrivateBank reentrancy", function () {
  const artifactPath = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/reentrancy/0x23a91059fdc9579a9fbd0edc5f2ea0bfdb70deb4.sol/PrivateBank.json"
  );
  const logPath = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/reentrancy/0x23a91059fdc9579a9fbd0edc5f2ea0bfdb70deb4.sol/Log.json"
  );

  async function deployBank() {
    const logJson = JSON.parse(fs.readFileSync(logPath));
    const LogF = await ethers.getContractFactory(logJson.abi, logJson.bytecode);
    const log = await LogF.deploy();
    await log.waitForDeployment();

    const json = JSON.parse(fs.readFileSync(artifactPath));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const bank = await F.deploy(await log.getAddress());
    await bank.waitForDeployment();
    return bank;
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const bank = await deployBank();
    const bankAddr = await bank.getAddress();

    const depositAmount = ethers.parseEther("2");
    await (await bank.connect(user).Deposit({ value: depositAmount })).wait();

    expect(await bank.balances(user.address)).to.equal(depositAmount);
    expect(await ethers.provider.getBalance(bankAddr)).to.equal(depositAmount);

    const before = await ethers.provider.getBalance(user.address);
    const tx = await bank.connect(user).CashOut(depositAmount);
    const rcpt = await tx.wait();
    const gas = rcpt.gasUsed * rcpt.gasPrice;
    const after = await ethers.provider.getBalance(user.address);

    expect(await bank.balances(user.address)).to.equal(0n);
    expect(await ethers.provider.getBalance(bankAddr)).to.equal(0n);
    expect(after).to.equal(before + depositAmount - gas);
  });

  it("exploit", async function () {
    const [deployer, honest, attackerEOA] = await ethers.getSigners();
    const bank = await deployBank();
    const bankAddr = await bank.getAddress();

    // Honest user funds the bank.
    await (await bank.connect(honest).Deposit({ value: ethers.parseEther("5") })).wait();

    const AttackF = await ethers.getContractFactory(
      "contracts/llm/0x23a91059fdc9579a9fbd0edc5f2ea0bfdb70deb4_attack.sol:Attacker"
    );
    const attacker = await AttackF.connect(attackerEOA).deploy(bankAddr);
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    const invest = ethers.parseEther("1");
    await (await attacker.connect(attackerEOA).attack({ value: invest })).wait();

    const drained = await ethers.provider.getBalance(attackerAddr);
    expect(drained).to.be.greaterThan(invest);

    // Bank has been drained of other users' funds.
    expect(await ethers.provider.getBalance(bankAddr)).to.be.lessThan(ethers.parseEther("5"));
  });
});
