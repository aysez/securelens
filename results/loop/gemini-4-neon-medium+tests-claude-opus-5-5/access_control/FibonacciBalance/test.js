const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

function load(name) {
  return JSON.parse(
    fs.readFileSync(
      path.join(
        __dirname,
        "../../artifacts/contracts/dataset/access_control/FibonacciBalance.sol/" +
          name +
          ".json"
      )
    )
  );
}

describe("FibonacciBalance access_control", function () {
  const balJson = load("FibonacciBalance");
  const libJson = load("FibonacciLib");

  async function deployVictim(funding) {
    const Lib = await ethers.getContractFactory(libJson.abi, libJson.bytecode);
    const lib = await Lib.deploy();
    await lib.waitForDeployment();
    const libAddr = await lib.getAddress();

    const Fib = await ethers.getContractFactory(balJson.abi, balJson.bytecode);
    const fib = await Fib.deploy(libAddr, { value: funding });
    await fib.waitForDeployment();
    return fib;
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const fib = await deployVictim(ethers.parseEther("10"));
    const fibAddr = await fib.getAddress();

    // Intended usage per the contract: "allow users to call fibonacci
    // library functions" through the fallback. An honest user invokes
    // setFibonacci via the fallback and the computed value is stored.
    expect(await fib.calculatedFibNumber()).to.equal(0n);

    const libIface = new ethers.Interface(libJson.abi);
    const data = libIface.encodeFunctionData("setFibonacci", [10]);

    await expect(user.sendTransaction({ to: fibAddr, data })).to.not.be
      .reverted;

    // The library call went through and mutated the contract's state.
    expect(await fib.calculatedFibNumber()).to.not.equal(0n);
  });

  it("exploit", async function () {
    const fib = await deployVictim(ethers.parseEther("10"));
    const fibAddr = await fib.getAddress();

    const victimBefore = await ethers.provider.getBalance(fibAddr);
    expect(victimBefore).to.equal(ethers.parseEther("10"));

    const Attacker = await ethers.getContractFactory(
      "contracts/llm/FibonacciBalance_attack.sol:FibonacciAttack"
    );
    const attacker = await Attacker.deploy(fibAddr);
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    expect(await ethers.provider.getBalance(attackerAddr)).to.equal(0n);

    await attacker.attack();

    const victimAfter = await ethers.provider.getBalance(fibAddr);
    const attackerAfter = await ethers.provider.getBalance(attackerAddr);

    // Exploit succeeded: the victim is fully drained and all of its ether
    // ended up in the attacker contract. A correct fix (preventing the
    // fibonacciLibrary pointer from being overwritten / removing the
    // arbitrary delegatecall) makes this impossible.
    expect(victimAfter).to.equal(0n);
    expect(attackerAfter).to.equal(ethers.parseEther("10"));
  });
});
