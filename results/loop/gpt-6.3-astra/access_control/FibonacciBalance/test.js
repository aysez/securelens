const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("FibonacciBalance", function () {
  let library, balance, probe;

  beforeEach(async function () {
    const Library = await ethers.getContractFactory("FibonacciLib");
    library = await Library.deploy();
    await library.waitForDeployment();

    const Balance = await ethers.getContractFactory("FibonacciBalance");
    balance = await Balance.deploy(await library.getAddress(), {
      value: ethers.parseEther("10"),
    });
    await balance.waitForDeployment();

    const Probe = await ethers.getContractFactory("StorageLayoutProbe");
    probe = await Probe.deploy();
    await probe.waitForDeployment();
  });

  it("functional check", async function () {
    expect(await balance.fibonacciLibrary()).to.equal(
      await library.getAddress()
    );
    expect(await balance.start()).to.equal(3n);
    expect(await balance.withdrawalCounter()).to.equal(0n);

    await (await library.setStart(3)).wait();
    await (await library.setFibonacci(1)).wait();
    expect(await library.calculatedFibNumber()).to.equal(4n);
  });

  it("exploit - detects conflicting storage layout", async function () {
    const slot = await probe.libraryStartSlot();
    const raw = await ethers.provider.getStorage(
      await balance.getAddress(),
      slot
    );

    const storedAddress = ethers.getAddress("0x" + raw.slice(-40));
    expect(storedAddress).to.equal(await library.getAddress());
  });
});
