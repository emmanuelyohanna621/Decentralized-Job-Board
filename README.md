# 🚀 Decentralized Job Board

A blockchain-based job marketplace built on Stacks where employers can post jobs with bounty-based payouts and freelancers can apply and complete work with trustless escrow payments.

## ✨ Features

- 💼 **Job Posting**: Employers can create job listings with STX bounties held in escrow
- 🎯 **Job Applications**: Workers can apply for jobs with custom messages
- 🔒 **Trustless Escrow**: Automatic payment release upon work approval
- 👤 **User Profiles**: Reputation system tracking completed jobs and ratings
- 🏆 **Reputation System**: Build credibility through successful job completions
- 💰 **Platform Fees**: Configurable fee structure for platform sustainability
- ⚡ **Job Management**: Complete workflow from posting to completion

## 🛠 Contract Functions

### User Management
- `create-profile(username)` - Create a user profile with username
- `get-user-profile(user)` - View user profile and reputation

### Job Lifecycle
- `post-job(title, description, bounty)` - Create new job with STX bounty
- `apply-for-job(job-id, message)` - Apply for a job with application message
- `assign-job(job-id, worker)` - Assign job to selected applicant
- `submit-work(job-id)` - Worker submits completed work
- `approve-work(job-id)` - Employer approves work and releases payment
- `reject-work(job-id)` - Employer rejects work, job becomes available again
- `cancel-job(job-id)` - Cancel job and refund bounty to poster

### Read Functions
- `get-job(job-id)` - Get job details
- `get-job-application(job-id, applicant)` - View specific application
- `get-job-count()` - Total number of jobs posted
- `get-platform-fee()` - Current platform fee percentage
- `get-escrow-amount(job-id)` - Amount held in escrow for job

## 🎮 Usage Examples

### Creating a Profile
```clarity
(contract-call? .job-board create-profile "alice-dev")
```

### Posting a Job
```clarity
(contract-call? .job-board post-job 
  "Build React Component" 
  "Need a responsive navbar component with dark mode support" 
  u1000000)
```

### Applying for Work
```clarity
(contract-call? .job-board apply-for-job 
  u1 
  "I have 5 years React experience and can deliver in 2 days")
```

### Complete Workflow
1. 👨‍💼 Employer posts job with bounty (funds locked in escrow)
2. 👩‍💻 Workers apply with their proposals
3. 👨‍💼 Employer reviews applications and assigns job
4. 👩‍💻 Worker completes and submits work
5. 👨‍💼 Employer approves work
6. 💸 Payment automatically released to worker
7. 📈 Both parties gain reputation points

## 🔧 Job Statuses

- **open** - Accepting applications
- **assigned** - Worker assigned, work in progress
- **submitted** - Work submitted, awaiting approval
- **completed** - Work approved, payment released
- **cancelled** - Job cancelled by poster

## 💎 Reputation System

- Workers earn 5 reputation points per completed job
- Employers earn 1 reputation point per job posted
- Reputation helps build trust in the marketplace

## 🏗 Development

Deploy with Clarinet:

```bash
clarinet deploy
```

Run tests:

```bash
clarinet test
```

## 📝 License

MIT License - Build the future of work! 🌟
```

**Git Commit Message:**
```
feat: implement decentralized job board MVP with bounty-based payments and escrow system
```

**GitHub Pull Request Title:**
```
🚀 Add Decentralized Job Board MVP - Bounty-based Freelance Marketplace
```

**GitHub Pull Request Description:**
```
## 🎯 Overview
Implements a complete decentralized job board smart contract enabling trustless freelance work with bounty-based payments.

## ✅ Features Added
- Job posting with STX bounty escrow system
- Worker application and assignment workflow  
- Trustless payment release upon work approval
- User profiles with reputation tracking
- Platform fee mechanism for sustainability
- Complete job lifecycle management (open → assigned → submitted → completed)

## 🔧 Technical Implementation
- 150+ lines of production-ready Clarity code
- Comprehensive error handling and validation
- Secure escrow fund management
- Reputation system for trust building
- Gas-optimized contract design

## 🧪 Ready for Testing
- All core MVP functionality implemented
- Clean, minimal codebase without unnecessary complexity
- Comprehensive README with usage examples
- Ready for Clarinet deployment and testing

This creates a solid foundation for a decentralized freelance marketplace on Stacks! 🌟
