const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("dos_simple denial of service", function () {
  let DosFactory;

  before(async function () {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/denial_of_service/dos_simple.sol/DosOneFunc.json"
        )
      )
    );
    DosFactory = await ethers.getContractFactory(json.abi, json.bytecode);
  });

  it("functional check", async function () {
    // An honest user invokes the intended functionality. It must not revert.
    const dos = await DosFactory.deploy();
    await dos.waitForDeployment();

    const tx = await dos.ifillArray();
    const receipt = await tx.wait();

    // Transaction succeeded (status === 1) => normal behaviour works.
    expect(receipt.status).to.equal(1);
  });

  it("exploit", async function () {
    const dos = await DosFactory.deploy();
    await dos.waitForDeployment();

    const AttackerFactory = await ethers.getContractFactory(
      "contracts/llm/dos_simple_attack.sol:DosAttacker"
    );
    const attacker = await AttackerFactory.deploy(await dos.getAddress());
    await attacker.waitForDeployment();

    // Fire the vulnerable function through the attacker and measure gas.
    const tx = await attacker.attack();
    const receipt = await tx.wait();

    // The unbounded loop pushing to storage makes a *single* call cost a
    // huge amount of gas (hundreds of ~20k SSTOREs). This is the
    // denial-of-service: the operation approaches/exceeds sane gas budgets.
    // On a proper fix (bounded work) the gas used drops far below this.
    const DOS_GAS_THRESHOLD = 1000000n;
    expect(receipt.gasUsed).to.be.greaterThan(DOS_GAS_THRESHOLD);
  });
});
