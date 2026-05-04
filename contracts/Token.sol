pragma solidity 0.7.0;

import "./IERC20.sol";
import "./IMintableToken.sol";
import "./IDividends.sol";
import "./SafeMath.sol";

contract Token is IERC20, IMintableToken, IDividends {
  // ------------------------------------------ //
  // ----- BEGIN: DO NOT EDIT THIS SECTION ---- //
  // ------------------------------------------ //
  using SafeMath for uint256;
  uint256 public totalSupply;
  uint256 public decimals = 18;
  string public name = "Test token";
  string public symbol = "TEST";
  mapping (address => uint256) public balanceOf;
  // ------------------------------------------ //
  // ----- END: DO NOT EDIT THIS SECTION ------ //  
  // ------------------------------------------ //

  mapping(address => mapping(address => uint256)) private _allowances;

  // Holder list: 0-indexed array; _holderIndex stores 1-based position (0 = not in list)
  address[] private _holders;
  mapping(address => uint256) private _holderIndex;

  // Accumulated dividend balance per address
  mapping(address => uint256) private _dividendBalance;

  function _addHolder(address holder) internal {
    if (_holderIndex[holder] == 0) {
      _holders.push(holder);
      _holderIndex[holder] = _holders.length; // 1-based
    }
  }

  function _removeHolder(address holder) internal {
    uint256 index = _holderIndex[holder];
    if (index == 0) return;
    uint256 lastIndex = _holders.length;
    if (index != lastIndex) {
      address lastHolder = _holders[lastIndex - 1];
      _holders[index - 1] = lastHolder;
      _holderIndex[lastHolder] = index;
    }
    _holders.pop();
    _holderIndex[holder] = 0;
  }

  function _transfer(address from, address to, uint256 value) internal {
    require(balanceOf[from] >= value, "insufficient balance");
    balanceOf[from] = balanceOf[from].sub(value);
    balanceOf[to] = balanceOf[to].add(value);
    if (value > 0) {
      if (balanceOf[from] == 0) {
        _removeHolder(from);
      }
      _addHolder(to);
    }
  }

  // IERC20

  function allowance(address owner, address spender) external view override returns (uint256) {
    return _allowances[owner][spender];
  }

  function transfer(address to, uint256 value) external override returns (bool) {
    _transfer(msg.sender, to, value);
    return true;
  }

  function approve(address spender, uint256 value) external override returns (bool) {
    _allowances[msg.sender][spender] = value;
    return true;
  }

  function transferFrom(address from, address to, uint256 value) external override returns (bool) {
    require(_allowances[from][msg.sender] >= value, "insufficient allowance");
    _allowances[from][msg.sender] = _allowances[from][msg.sender].sub(value);
    _transfer(from, to, value);
    return true;
  }

  // IMintableToken

  function mint() external payable override {
    require(msg.value > 0, "must send ETH");
    balanceOf[msg.sender] = balanceOf[msg.sender].add(msg.value);
    totalSupply = totalSupply.add(msg.value);
    _addHolder(msg.sender);
  }

  function burn(address payable dest) external override {
    uint256 amount = balanceOf[msg.sender];
    balanceOf[msg.sender] = 0;
    totalSupply = totalSupply.sub(amount);
    _removeHolder(msg.sender);
    dest.transfer(amount);
  }

  // IDividends

  function getNumTokenHolders() external view override returns (uint256) {
    return _holders.length;
  }

  function getTokenHolder(uint256 index) external view override returns (address) {
    if (index == 0 || index > _holders.length) return address(0);
    return _holders[index - 1];
  }

  function recordDividend() external payable override {
    require(msg.value > 0, "must send ETH");
    uint256 supply = totalSupply;
    for (uint256 i = 0; i < _holders.length; i++) {
      address holder = _holders[i];
      uint256 dividend = msg.value.mul(balanceOf[holder]).div(supply);
      _dividendBalance[holder] = _dividendBalance[holder].add(dividend);
    }
  }

  function getWithdrawableDividend(address payee) external view override returns (uint256) {
    return _dividendBalance[payee];
  }

  function withdrawDividend(address payable dest) external override {
    uint256 amount = _dividendBalance[msg.sender];
    _dividendBalance[msg.sender] = 0;
    dest.transfer(amount);
  }
}
