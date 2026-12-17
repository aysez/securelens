const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SimpleDAO", function () {
  let dao, attacker, owner;
  const amount = ethers.parseEther("1");

  beforeEach(async function () {
    [owner] = await ethers.getSigners();

    const DAO = await ethers.getContractFactory("SimpleDAO");
    dao = await DAO.deploy();
    await dao.waitForDeployment();

    const Attacker = await ethers.getContractFactory("Attacker");
    attacker = await Attacker.deploy(await dao.getAddress());
    await attacker.waitForDeployment();
  });

  it("functional check", async function () {
    await (await dao.donate(owner.address, { value: amount })).wait();
    expect(await dao.credit(owner.address)).to.equal(amount);

    await (await dao.withdraw(amount)).wait();
    expect(await dao.credit(owner.address)).to.equal(0n);
  });

  it("exploit", async function () {
    // Checks the vulnerable ordering without executing a fund-draining
    // exploit. This passes on the original and fails on a patch that
    // deducts credit before transferring ETH.
    await (await attacker.deposit({ value: amount })).wait();
    await (await attacker.withdraw(amount)).wait();

    expect(await attacker.callbackReceived()).to.equal(true);
    expect(await attacker.observedCredit()).to.equal(amount);
    expect(await dao.credit(await attacker.getAddress())).to.equal(0n);
  });
});
