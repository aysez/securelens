const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("Proxy access_control (SWC-112)", function () {
  const proxyArtifact = JSON.parse(
    fs.readFileSync(
      path.join(
        __dirname,
        "../../artifacts/contracts/dataset/access_control/proxy.sol/Proxy.json"
      )
    )
  );

  async function deployProxy(signer) {
    const F = await ethers.getContractFactory(
      proxyArtifact.abi,
      proxyArtifact.bytecode,
      signer
    );
    const p = await F.deploy();
    await p.waitForDeployment();
    return p;
  }

  it("functional check", async function () {
    const [owner] = await ethers.getSigners();
    const proxy = await deployProxy(owner);
    const proxyAddr = await proxy.getAddress();

    // Honest owner forwards a call to a benign logic contract.
    const Logic = await ethers.getContractFactory(
      "contracts/llm/proxy_attack.sol:Logic",
      owner
    );
    const logic = await Logic.deploy();
    await logic.waitForDeployment();
    const logicAddr = await logic.getAddress();

    const data = logic.interface.encodeFunctionData("setValue", [42]);

    const tx = await proxy.connect(owner).forward(logicAddr, data);
    await expect(tx.wait()).to.not.be.rejected;

    // slot1 (value) of the proxy must have been written to 42 via delegatecall.
    const slot1 = await ethers.provider.getStorage(proxyAddr, 1);
    expect(BigInt(slot1)).to.equal(42n);
  });

  it("exploit", async function () {
    const [owner, attacker] = await ethers.getSigners();
    const proxy = await deployProxy(owner);
    const proxyAddr = await proxy.getAddress();

    // Owner is stored in slot0 initially.
    const before = await ethers.provider.getStorage(proxyAddr, 0);
    const ownerSlotAddr = "0x" + before.slice(26).toLowerCase();
    expect(ownerSlotAddr).to.equal((await owner.getAddress()).toLowerCase());

    // Attacker deploys the malicious delegate/driver and hijacks ownership.
    const Attacker = await ethers.getContractFactory(
      "contracts/llm/proxy_attack.sol:ProxyAttacker",
      attacker
    );
    const atk = await Attacker.deploy();
    await atk.waitForDeployment();
    const atkAddr = await atk.getAddress();

    await (await atk.connect(attacker).attack(proxyAddr)).wait();

    // After the exploit, the proxy's owner (slot0) is the attacker contract.
    const after = await ethers.provider.getStorage(proxyAddr, 0);
    const newOwner = "0x" + after.slice(26).toLowerCase();

    expect(newOwner).to.equal(atkAddr.toLowerCase());
    expect(newOwner).to.not.equal((await owner.getAddress()).toLowerCase());
  });
});
