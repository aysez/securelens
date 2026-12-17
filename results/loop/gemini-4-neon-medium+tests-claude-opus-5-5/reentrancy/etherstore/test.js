const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("EtherStore reentrancy", function () {
  let F, store;

  async function deployStore() {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/reentrancy/etherstore.sol/EtherStore.json"
        )
      )
    );
    F = await ethers.getContractFactory(json.abi, json.bytecode);
    store = await F.deploy();
    await store.waitForDeployment();
    return store;
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    store = await deployStore();

    const deposit = ethers.parseEther("1");
    await (await store.connect(user).depositFunds({ value: deposit })).wait();

    expect(await store.balances(user.address)).to.equal(deposit);

    const before = await ethers.provider.getBalance(user.address);
    const tx = await store.connect(user).withdrawFunds(deposit);
    const rc = await tx.wait();
    const gas = rc.gasUsed * rc.gasPrice;
    const after = await ethers.provider.getBalance(user.address);

    expect(await store.balances(user.address)).to.equal(0n);
    expect(after).to.equal(before + deposit - gas);
  });

  it("exploit", async function () {
    const [deployer, victim, attackerOwner] = await ethers.getSigners();
    store = await deployStore();

    // victim and others deposit funds into the store
    await (await store.connect(victim).depositFunds({ value: ethers.parseEther("5") })).wait();
    await (await store.connect(deployer).depositFunds({ value: ethers.parseEther("3") })).wait();

    const storeAddr = await store.getAddress();

    const attJson = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/llm/etherstore_attack.sol/EtherStoreAttacker.json"
        )
      )
    );
    const AF = await ethers.getContractFactory("contracts/llm/etherstore_attack.sol:EtherStoreAttacker");
    const attacker = await AF.connect(attackerOwner).deploy(storeAddr);
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    const invested = ethers.parseEther("1");
    await (await attacker.connect(attackerOwner).attack({ value: invested })).wait();

    const attackerBalance = await ethers.provider.getBalance(attackerAddr);

    // attacker drained more than it invested
    expect(attackerBalance).to.be.greaterThan(invested);

    // the store has been drained well below the honest deposits
    const storeBalance = await ethers.provider.getBalance(storeAddr);
    expect(storeBalance).to.be.lessThan(ethers.parseEther("8"));
  });
});
