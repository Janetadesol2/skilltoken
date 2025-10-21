# ⏱️ Skill Token - Tokenized Hourly Services Marketplace

## Overview

**Skill Token** is a revolutionary, production-ready Clarity smart contract that tokenizes professional time, allowing experts to mint fungible "hour tokens" representing their services. Clients can buy, trade, and redeem these tokens for actual consulting sessions—creating a liquid market for professional services.

## 🎯 Revolutionary Innovation

### The Problem with Traditional Consulting:

**Current Issues:**
- ❌ No price discovery (opaque rates)
- ❌ Payment friction (invoicing, delays)
- ❌ No secondary market (can't resell prepaid time)
- ❌ Scheduling complexity
- ❌ No fractional purchases (must buy full hours)
- ❌ Trust issues (prepayment risk)
- ❌ No reputation portability

**Skill Token Solutions:**
✅ Fungible hour tokens (tradeable assets)  
✅ Instant payments (blockchain settlement)  
✅ Secondary market (trade unused tokens)  
✅ Flexible redemption (use when ready)  
✅ Fractional ownership (buy partial hours)  
✅ Smart contract escrow (trustless)  
✅ On-chain reputation (permanent record)  

## 🌟 Groundbreaking Features

### 1. **Tokenized Professional Time**
Revolutionary concept where hours = tokens:
- Professionals mint hour tokens
- Each token = 1 hour of service
- Tokens are fungible and transferable
- Market-driven pricing
- Secondary market trading

### 2. **Three-Phase Lifecycle**
**Phase 1: Minting**
- Professional creates hour tokens
- Sets hourly rate
- Tokens added to their balance

**Phase 2: Trading**
- Buy directly from professional
- Transfer to others
- Secondary market possible
- Price discovery through trading

**Phase 3: Redemption**
- Client burns tokens for service
- Session created on-chain
- Professional delivers service
- Client rates and reviews

### 3. **Comprehensive Rating System**
Build reputation through delivery:
- 5-star rating scale
- Written reviews (300 characters)
- Only verified clients can rate
- Average rating calculation
- Completed session tracking
- Total hours delivered

### 4. **Professional Statistics**
Detailed performance metrics:
- Total clients served
- Total revenue earned
- Completed sessions count
- Average rating
- Total hours delivered
- Active status tracking

### 5. **Session Management**
Complete session lifecycle:
- Create session by redeeming tokens
- Professional completes delivery
- Client rates experience
- Cancel if needed (30-day window)
- On-chain proof of service

### 6. **Security & Flexibility**
Multi-layer protection:
✅ Minimum rate: 10 STX/hour  
✅ Only professional can mint  
✅ Only professional can complete sessions  
✅ Only client can rate  
✅ 30-day cancellation window  
✅ Active/inactive status toggle  

## 💡 Powerful Use Cases

### 1. **Software Developer Consulting**
```clarity
;; Register as professional developer
(contract-call? .skill-token register-professional
  u"Alex Chen"
  u"Senior Blockchain Developer"
  u"10+ years experience in Clarity and Solidity. Specialized in DeFi protocols, NFT marketplaces, and smart contract audits. Former tech lead at major crypto companies."
  u"Clarity, Solidity, Smart Contracts, DeFi, Security Audits"
  u150000000)  ;; 150 STX per hour
;; Returns: (ok u1)

;; Mint 20 hour tokens
(contract-call? .skill-token mint-tokens u1 u20)

;; Client buys 5 hours
(contract-call? .skill-token buy-tokens u1 u5)
;; Pays 750 STX (5 hours × 150 STX)
```

### 2. **Legal Advisor**
```clarity
(contract-call? .skill-token register-professional
  u"Sarah Johnson, Esq."
  u"Crypto & Blockchain Attorney"
  u"Specialized in cryptocurrency regulations, token compliance, and DAO legal structures. Licensed in NY and CA."
  u"Crypto Law, Compliance, Token Regulations, DAO Structure"
  u200000000)  ;; 200 STX per hour

;; Mint tokens
(contract-call? .skill-token mint-tokens u1 u10)
```

### 3. **Marketing Consultant**
```clarity
(contract-call? .skill-token register-professional
  u"Mike Rodriguez"
  u"Web3 Growth Hacker"
  u"Helped 30+ crypto projects achieve 10x growth. Expert in community building, tokenomics strategy, and viral campaigns."
  u"Growth Marketing, Community, Tokenomics, Content Strategy"
  u100000000)  ;; 100 STX per hour

;; Client redeems for session
(contract-call? .skill-token redeem-tokens u1 u3)
;; Burns 3 hour tokens, creates session
```

### 4. **Design Services**
```clarity
(contract-call? .skill-token register-professional
  u"Emma Watson"
  u"UI/UX Designer for Web3"
  u"Award-winning designer specializing in blockchain apps. Portfolio includes work for major DeFi and NFT platforms."
  u"UI/UX Design, Web3 Interface, Figma, User Research"
  u80000000)  ;; 80 STX per hour
```

### 5. **Trading Time Tokens**
```clarity
;; Company buys consulting package
(contract-call? .skill-token buy-tokens u1 u50)  ;; Buy 50 hours

;; Transfer 10 hours to team member
(contract-call? .skill-token transfer-tokens u1 u10 'ST1TEAMMATE...)

;; Team member redeems for session
(contract-call? .skill-token redeem-tokens u1 u2)  ;; Use 2 hours
```

### 6. **Session Completion & Rating**
```clarity
;; Professional completes session
(contract-call? .skill-token complete-session u1)

;; Client rates experience
(contract-call? .skill-token rate-session
  u1
  u5
  u"Exceptional consultant! Provided detailed code review and identified 3 critical security issues. Very responsive and knowledgeable. Highly recommend!")
```

## 🏗️ Technical Architecture

### Core Data Structures

**Professional Profile**
```clarity
{
  owner: principal,                  // Professional's address
  name: string-utf8 100,             // Display name
  title: string-utf8 100,            // Professional title
  bio: string-utf8 500,              // Description
  expertise: string-utf8 200,        // Skills/domains
  hourly-rate: uint,                 // Price per hour token
  tokens-minted: uint,               // Total tokens created
  tokens-redeemed: uint,             // Tokens burned for services
  total-earned: uint,                // Cumulative earnings
  rating-sum: uint,                  // Sum of all ratings
  rating-count: uint,                // Number of ratings
  is-active: bool,                   // Active status
  created-at: uint                   // Registration block
}
```

**Session Record**
```clarity
{
  professional-id: uint,             // Which professional
  client: principal,                 // Who booked
  tokens-redeemed: uint,             // Hours purchased
  session-date: uint,                // Booking date
  status: string-ascii 20,           // pending/completed/cancelled
  rating: optional uint,             // Rating (1-5)
  review: optional string-utf8,      // Written review
  created-at: uint,                  // Creation block
  completed-at: optional uint        // Completion block
}
```

**Professional Statistics**
```clarity
{
  total-clients: uint,               // Unique clients
  total-revenue: uint,               // Total STX earned
  completed-sessions: uint,          // Sessions delivered
  average-rating: uint,              // Average score
  total-hours-delivered: uint        // Hours of service
}
```

## 📖 Complete Usage Guide

### For Professionals

#### Step 1: Register Your Profile
```clarity
(contract-call? .skill-token register-professional
  u"Your Name"
  u"Your Professional Title"
  u"Detailed bio describing your expertise, experience, and what clients can expect..."
  u"Key skills, technologies, domains"
  u100000000)  ;; 100 STX per hour
;; Returns: (ok u1) - your professional ID
```

#### Step 2: Mint Hour Tokens
```clarity
;; Create 50 hour tokens
(contract-call? .skill-token mint-tokens u1 u50)
;; Tokens now in your balance, ready to sell
```

#### Step 3: Manage Your Profile
```clarity
;; Update information
(contract-call? .skill-token update-profile
  u1
  u"Updated Name"
  u"New Title"
  u"Updated bio..."
  u"Updated expertise")

;; Change hourly rate
(contract-call? .skill-token update-hourly-rate u1 u120000000)
;; New rate: 120 STX/hour

;; Toggle availability
(contract-call? .skill-token toggle-active-status u1)
;; Deactivates your profile temporarily
```

#### Step 4: Complete Client Sessions
```clarity
;; Mark session as completed
(contract-call? .skill-token complete-session u1)
```

### For Clients

#### Step 1: Browse Professionals
```clarity
;; View professional profile
(contract-call? .skill-token get-professional u1)

;; Check statistics
(contract-call? .skill-token get-professional-stats u1)

;; Check average rating
(contract-call? .skill-token calculate-average-rating u1)
```

#### Step 2: Purchase Hour Tokens
```clarity
;; Buy 10 hours from professional
(contract-call? .skill-token buy-tokens u1 u10)
;; Automatically transfers payment and tokens
```

#### Step 3: Check Your Balance
```clarity
(contract-call? .skill-token get-token-balance u1 'ST1YOUR...)
;; Returns number of hour tokens you own
```

#### Step 4: Redeem for Service
```clarity
;; Book 3-hour session
(contract-call? .skill-token redeem-tokens u1 u3)
;; Burns tokens, creates session, professional notified
;; Returns: session ID
```

#### Step 5: Rate After Service
```clarity
(contract-call? .skill-token rate-session
  u1  ;; session ID
  u5  ;; rating (1-5 stars)
  u"Excellent service! Very professional and delivered exactly what was promised. Will definitely book again.")
```

#### Optional: Transfer Tokens
```clarity
;; Give unused hours to colleague
(contract-call? .skill-token transfer-tokens
  u1       ;; professional ID
  u5       ;; 5 hours
  'ST1COLLEAGUE...)
```

#### Cancel if Needed
```clarity
;; Cancel pending session (within 30 days)
(contract-call? .skill-token cancel-session u1)
;; Tokens refunded to your balance
```

## 💰 Economic Model

### Pricing
- **Minimum Rate**: 10 STX per hour
- **Market-Driven**: Professionals set own rates
- **Dynamic**: Can update rates anytime
- **Transparent**: All rates visible on-chain

### Token Economics
- **1 Token = 1 Hour** of professional service
- **Fungible**: All tokens from same professional are equal
- **Transferable**: Can trade on secondary markets
- **Burnable**: Redeemed tokens are burned

