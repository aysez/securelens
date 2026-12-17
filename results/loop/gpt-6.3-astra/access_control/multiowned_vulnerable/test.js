const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("MultiOwnable access control", function () {
  async function deployTarget() {
    const json = JSON.parse(fs.readFileSync(path.join(
      __dirname,
      "../../artifacts/contracts/dataset/access_control/multiowned_vulnerable.sol/TestContract.json"
    )));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const target = await F.deploy();
    await target.waitForDeployment();
    return target;
  }

  it("functional check", async function () {
    const [root] = await ethers.getSigners();
    const target = await deployTarget();
    const amount = ethers.parseEther("1");

    await expect(root.sendTransaction({
      to: await target.getAddress(),
      value: amount
    })).to.changeEtherBalances([root, target], [-amount, amount]);

    await expect(target.connect(root).withdrawAll())
      .to.changeEtherBalances([target, root], [-amount, amount]);

    expect(await ethers.provider.getBalance(await target.getAddress()))
      .to.equal(0n);
  });

  it("exploit", async function () {
    const [, outsider] = await ethers.getSigners();
    const target = await deployTarget();

    const Probe = await ethers.getContractFactory(
      "contracts/llm/multiowned_vulnerable_attack.sol:MultiOwnedAccessProbe"
    );
    const probe = await Probe.connect(outsider).deploy();
    await probe.waitForDeployment();

    const probeAddress = await probe.getAddress();

    expect(await target.owners(probeAddress)).to.equal(ethers.ZeroAddress);
    expect(await target.owners(outsider.address)).to.equal(ethers.ZeroAddress);

    // The regression witness is unauthorized acquisition of owner privileges.
    await expect(
      probe.connect(outsider).attemptRegistration(await target.getAddress())
    ).to.not.be.reverted;

    expect(await target.owners(probeAddress)).to.equal(probeAddress);
  });
});
