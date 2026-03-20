// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./DeployHelpers.s.sol";
import "../contracts/ClawdMindshare.sol";

/**
 * @notice Deploy script for ClawdMindshare contract
 * @dev Deploys with CLAWD token address on Base and deployer as owner.
 */
contract DeployClawdMindshare is ScaffoldETHDeploy {
    // CLAWD token on Base mainnet
    address constant CLAWD_TOKEN = 0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07;

    function run() external ScaffoldEthDeployerRunner {
        new ClawdMindshare(CLAWD_TOKEN, deployer);
    }
}
