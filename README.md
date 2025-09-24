# Interview Task – Code Review

## Intro

The goal is to review code written by a fictional intern.  
Let’s pretend that the intern, without prior experience, was supposed to work on a task with a senior engineer. However, the engineer got sick with Dragon Pox. The intern prepared some code in the `task` branch within a couple of days on their own and thinks it satisfies the requirements described below.

Your task is to do a **formal code review** and suggest improvements (if any) by opening a completely new PR.

---

## What to do

1. **Fork this repository.**  
2. **Untick** “Copy the `main` branch only” since the task is in the `task` branch.  
3. **Create a PR** from the `task` branch of your fork into the `main` branch of your fork.  
4. **Comment on your PR**:  
   - Add comments on specific lines where you see issues or room for improvement.  
   - Leave general comments for broader feedback.  
5. **Submit your review.** (If you don’t submit it, we won’t see your comments.)  

📘 If you’re unfamiliar with GitHub PRs, see an existing PR for reference or check the [official GitHub documentation](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/reviewing-changes-in-pull-requests).

---

## Review Guidelines

- The goal is to ensure the service is **production ready** and that the intern can **learn from their mistakes**.  
- Each topic you raise should be a separate comment (either line-specific or general).  
- Even if you think a method or approach should be removed entirely, still suggest improvements within it (e.g., variable naming, formatting). This way the intern learns as much as possible.

---

## Original Requirements (for context)

⚠️ **Important:** Your task is not to implement this service.  
You only need to review the intern’s attempt against these requirements.

As part of the property management system (PMS), customers can currently define their own exchange rates. Some customers requested the ability to use official exchange rates.

The project requires an **HTTP service** that:
- Accepts a source currency and target currencies.  
- Returns the latest exchange rates.  
- For the first iteration, only supports **CZK** as a source currency (making the source optional for now).  
- Uses CNB’s publicly available structured data endpoint (recommended).  

### Target currencies for the first iteration:
- USD  
- EUR  
- JPY  
- SAR  
- KES  

The service will be used by the PMS to fetch the latest exchange rates. The pilot will target only hotels using CZK. The service must be **production ready** and **scalable** to avoid any reputation loss.
