# Firestore Database Schema

## Overview
Complete Firestore schema for SalahGuard freemium SaaS system. Real-time sync, automatic scaling, built-in security.

---

## Collections & Documents

### 1. `users/` Collection
Primary user data collection. Each user has their own document.

```
users/
├── {userId}/                           [Document]
│   ├── userId: string                  "uuid-from-firebase-auth"
│   ├── deviceId: string                "device-uuid-for-ad-targeting"
│   ├── plan: string                    "free" | "pro" | "family"
│   ├── isActive: boolean               true
│   ├── createdAt: timestamp            2024-04-28T10:00:00Z
│   ├── updatedAt: timestamp            2024-04-28T10:00:00Z
│   ├── lastActiveAt: timestamp         2024-04-28T15:30:00Z
│   ├── familyId: string (optional)     "family-uuid" (null if not in family)
│   ├── fullPhoneLock: boolean          false
│   ├── renewedAt: timestamp (optional) 2024-04-28T10:00:00Z
│   ├── downgradedAt: timestamp (optional) 2024-04-28T10:00:00Z
│   ├── upgradedAt: timestamp (optional) 2024-04-28T10:00:00Z
│   │
│   ├── blocked_apps/ [Subcollection]
│   │   └── list/ [Document]
│   │       ├── apps: array
│   │       │   ├── [0]:
│   │       │   │   ├── packageName: string     "com.instagram.android"
│   │       │   │   ├── appName: string        "Instagram"
│   │       │   │   └── addedAt: timestamp     2024-04-28T10:00:00Z
│   │       │   └── [...]
│   │       ├── updatedAt: timestamp          2024-04-28T10:00:00Z
│   │       └── count: number                 2
│   │
│   └── activities/ [Subcollection]
│       ├── {activityId}/
│       │   ├── type: string                  "app_blocked_added"
│       │   ├── timestamp: timestamp          2024-04-28T10:00:00Z
│       │   ├── data: map
│       │   │   ├── appName: string
│       │   │   ├── packageName: string
│       │   │   └── [...]
│       │   └── [more activities...]
│       └── [...]
```

**Indexes Needed:**
- `users` collection: index on `familyId` (for finding family members)
- `users` collection: index on `createdAt` (for analytics)
- `users` collection: index on `plan` (for subscription reports)

---

### 2. `families/` Collection
Family account management. Each family has owner and members.

```
families/
├── {familyId}/                         [Document]
│   ├── familyId: string                "uuid"
│   ├── ownerId: string                 "user-id-of-owner"
│   ├── familyName: string              "Smith Family"
│   ├── plan: string                    "family"
│   ├── isActive: boolean               true
│   ├── createdAt: timestamp            2024-04-28T10:00:00Z
│   ├── inviteCode: string              "ABC12345"
│   ├── inviteCodeExpiry: timestamp     2024-05-05T10:00:00Z
│   ├── memberCount: number             3
│   ├── members: array
│   │   ├── [0]:
│   │   │   ├── memberId: string        "user-id"
│   │   │   ├── memberName: string      "John Smith"
│   │   │   ├── memberEmail: string     "john@example.com"
│   │   │   ├── isOwner: boolean        true
│   │   │   ├── joinedAt: timestamp     2024-04-28T10:00:00Z
│   │   │   └── settings: map
│   │   │       ├── notificationsEnabled: boolean
│   │   │       ├── vibrationEnabled: boolean
│   │   │       └── [...]
│   │   └── [...]
│   └── memberIds: array                ["user-1", "user-2", "user-3"]
```

**Indexes Needed:**
- `families` collection: index on `ownerId` (for owner's families)
- `families` collection: index on `inviteCode` (for joining)
- `families` collection: index on `isActive` (for active families)

---

### 3. `subscriptions/` Collection
Subscription and billing data (optional - managed by RevenueCat/Play Billing).

```
subscriptions/
├── {userId}/                           [Document]
│   ├── userId: string                  "user-id"
│   ├── plan: string                    "pro" | "family"
│   ├── billingPeriod: string           "monthly" | "yearly"
│   ├── isActive: boolean               true
│   ├── startDate: timestamp            2024-04-28T10:00:00Z
│   ├── endDate: timestamp              2024-05-28T10:00:00Z
│   ├── renewDate: timestamp            2024-05-28T10:00:00Z
│   ├── productId: string               "salatguard_pro_monthly"
│   ├── price: number                   199
│   ├── currency: string                "INR"
│   ├── autoRenew: boolean              true
│   ├── source: string                  "revenuecat" | "play_billing"
│   ├── externalSubscriptionId: string  "subscription-id-from-provider"
│   ├── updatedAt: timestamp            2024-04-28T10:00:00Z
│   └── metadata: map
│       ├── paymentMethod: string
│       ├── transactionId: string
│       └── [...]
```

---

### 4. `config/` Collection
App-wide configuration (read-only for users).

```
config/
├── app_version/                        [Document]
│   ├── current: string                 "1.0.0"
│   ├── minRequired: string             "0.9.0"
│   ├── latestUrl: string               "https://play.google.com/store/..."
│   └── releaseNotes: string            "Fixes and improvements"
│
├── pricing/                            [Document]
│   ├── pro:
│   │   ├── monthly: number             199
│   │   └── yearly: number              1199
│   ├── family:
│   │   ├── monthly: number             499
│   │   └── yearly: number              2999
│   └── updatedAt: timestamp
│
└── features/                           [Document]
    ├── appBlocking:
    │   ├── free: number                2
    │   ├── pro: number                 999
    │   └── family: number              999
    ├── fullPhoneLock:
    │   ├── free: boolean               false
    │   ├── pro: boolean                true
    │   └── family: boolean             true
    └── [...]
```

---

## Data Flow & Operations

### User Creation
```
1. User installs app
2. Firebase Anonymous Auth creates user
3. user_repository.getOrCreateUserId() fires
4. Creates /users/{userId} document with:
   - userId
   - deviceId (for ad targeting)
   - plan: "free"
   - createdAt: now
   - isActive: true
   - fullPhoneLock: false
   - empty blocked_apps list
```

### Adding Blocked App
```
1. User selects app from AppSelectionScreen
2. System checks: count < max_for_plan?
3. If yes:
   a. Create BlockedApp object
   b. Append to /users/{userId}/blocked_apps/list
   c. Update count field
   d. Log activity to /users/{userId}/activities
4. If no:
   - Show upgrade dialog
   - Track failed attempt
```

### Family Creation
```
1. User taps "Create Family"
2. System creates /families/{familyId} with:
   - ownerId: currentUserId
   - members: [owner]
   - memberCount: 1
   - inviteCode: generated UUID
   - inviteCodeExpiry: now + 7 days
3. Update /users/{userId}:
   - familyId: {familyId}
   - plan: "family"
```

### Family Member Joins
```
1. Member enters invite code
2. System queries /families where inviteCode = code
3. If found:
   a. Check expiry
   b. Check member limit (< 4)
   c. Add to members array
   d. Update memberCount
   e. Update /users/{memberId}:
      - familyId: {familyId}
      - plan: "family"
```

### Subscription Upgrade
```
1. User completes payment (via RevenueCat/Play Billing)
2. Backend Cloud Function writes to /subscriptions/{userId}
3. App polls for change or receives webhook
4. Update /users/{userId}:
   - plan: "pro" | "family"
   - isActive: true
   - upgradedAt: now
```

### Subscription Downgrade
```
1. via EdgeCaseHandler.handleDowngrade()
2. Check if in family - if owner, prevent; if member, remove
3. Remove extra blocked apps (keep only 2)
4. Disable fullPhoneLock
5. Update /users/{userId}:
   - plan: "free"
   - downgradedAt: now
```

---

## Firestore Rules (Security)

Already created in `firestore.rules`:

```
✅ User data isolated (only owner can read/write)
✅ Family data isolated (only members can read)
✅ Activities private (user-specific)
✅ Blocked apps private (user-specific)
✅ Admin-only subscription writes
✅ Public config read-only
✅ Default deny all other access
```

---

## Storage & Costs

### Estimated Monthly Costs (10k users):

| Operation | Reads/Month | Writes/Month | Cost |
|-----------|------------|-------------|------|
| User creation | 10k | 10k | $0.03 |
| Login (read user) | 300k | 0 | $0.15 |
| App blocking | 100k | 20k | $0.06 |
| Family management | 50k | 10k | $0.03 |
| Activities logging | 0 | 100k | $0.05 |
| **Total** | **460k** | **140k** | **~$0.32** |

**Much cheaper than traditional SQL database + hosting**

---

## Firestore Advantages for This Project

1. **Real-time sync** - Family members see updates instantly
2. **Scalability** - Handles 1M+ users without changes
3. **Security rules** - No backend needed for auth
4. **Subcollections** - Clean data structure
5. **Transactions** - Atomic operations (family changes)
6. **Offline support** - Flutter already has offline SDK
7. **No server costs** - Only pay for operations
8. **Automatic backups** - Built-in disaster recovery

---

## Backup & Recovery

Firestore automatically:
- ✅ Backs up all data daily
- ✅ Maintains 35-day version history
- ✅ Replicates across regions
- ✅ Can restore to any point in time

---

## Monitoring & Analytics

### Key Metrics to Track:
```
- Daily active users (DAU)
- Users per plan (free vs pro vs family)
- Average blocked apps per user
- Family creation rate
- Subscription churn rate
- Device ID unique counts (for ads)
```

### Sample Query:
```javascript
// Firebase Console
db.collection('users')
  .where('plan', '==', 'pro')
  .where('isActive', '==', true)
  .get()
```

---

## Migration (if needed later)

If you ever need to migrate to another database:
- Export Firestore data as JSON
- Transform to target schema
- All business logic already abstracted in repositories

---

## Summary

✅ **Firestore is perfect for this system**
✅ **All collections and subcollections set up**
✅ **Security rules implemented**
✅ **Real-time sync enabled**
✅ **Cost-effective at scale**
✅ **No additional backend needed**

All repositories in the codebase use `FirebaseFirestore` instance:
- `user_repository.dart`
- `app_blocking_repository.dart`
- `family_repository.dart`

**Database is production-ready!** 🚀
