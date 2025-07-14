const Casino = artifacts.require("./Casino.sol");

module.exports = function (deployer, network, accounts) {
  // Deploy with minimumBet = 0.1 ether
  deployer.deploy(Casino, web3.utils.toWei("0.1", "ether"));
};
